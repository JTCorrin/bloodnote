"""Run the packaged worker against isolated ACP executables. No cloud account."""
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

AGENT = r'''#!/usr/bin/env python3
import json
import os
from pathlib import Path
import sys

def send(**fields):
    print(json.dumps(dict(jsonrpc="2.0", **fields)), flush=True)

def read(method):
    msg = json.loads(input())
    assert msg["jsonrpc"] == "2.0" and msg["method"] == method
    return msg

sid = 'notebook-"id'
name = Path(sys.argv[0]).name
assert sys.argv[1:] == {"codex-acp": [], "opencode": ["acp"], "agy": ["acp", "--sandbox"], "gemini": ["--acp"]}[name]
if name == "codex-acp":
    assert os.environ["INITIAL_AGENT_MODE"] == "read-only"
init = read("initialize")
assert init["params"]["clientCapabilities"] == {} and init["params"]["protocolVersion"] == 1
send(id=init["id"], result=dict(protocolVersion=1, agentCapabilities={}))
new = read("session/new")
assert new["params"]["mcpServers"] == []
assert Path(new["params"]["cwd"]).samefile(Path.cwd()) and not list(Path.cwd().iterdir())
if os.getenv("AUTH_ERROR"):
    send(id=new["id"], error=dict(code=-32000, message="never expose this"))
    sys.exit(0)
result = dict(sessionId=sid)
if name == "codex-acp":
    result["configOptions"] = [dict(id="engine", category="model", type="select", options=[
        dict(group="local", options=[dict(value="example/alpha", name="Alpha")])])]
elif name == "opencode":
    result["models"] = dict(availableModels=[dict(modelId="example/alpha", name="Alpha")])
send(id=new["id"], result=result)
if os.getenv("CHECK"):
    assert not sys.stdin.readline()
    sys.exit(0)
if name in ["codex-acp", "opencode"]:
    config = read("session/set_config_option" if name == "codex-acp" else "session/set_model")
    if name == "codex-acp":
        assert config["params"] == dict(sessionId=sid, configId="engine", value="example/alpha")
    else:
        assert config["params"] == dict(sessionId=sid, modelId="example/alpha")
    send(id=config["id"], result={})
prompt = read("session/prompt")
assert prompt["params"]["sessionId"] == sid
text = prompt["params"]["prompt"][0]["text"]
assert all(s in text for s in ["hello\\world", "Earlier reply", "[1] Blood", "Explain this", "read-only"])
send(id="ask", method="session/request_permission", params=dict(sessionId=sid))
reply = json.loads(input())
assert reply["id"] == "ask" and reply["result"]["outcome"]["outcome"] == "cancelled"
for method in ("fs/read_text_file", "fs/write_text_file", "terminal/create"):
    send(id=53, method=method, params={})
    reply = json.loads(input())
    assert reply["id"] == 53 and reply["error"]["code"] == -32601
def update(value, session=sid, kind="agent_message_chunk"):
    send(method="session/update", params=dict(sessionId=session, update=dict(
        sessionUpdate=kind, content=dict(type="text", text=value))))
update("private thought", kind="agent_thought_chunk")
update("unrelated", session="other")
update("First 🩸")
update(" second")
send(id=prompt["id"], result=dict(stopReason="end_turn"))
'''

worker = str(Path(sys.argv[1]).resolve())
with tempfile.TemporaryDirectory() as root:
    env = dict(os.environ, PATH=root + os.pathsep + os.environ["PATH"], TMPDIR=root)
    settings = [worker, "--assistant-settings", "test"]
    for provider, exe in [("Codex", "codex-acp"), ("OpenCode", "opencode"), ("Antigravity", "agy"), ("Gemini CLI", "gemini")]:
        binary = Path(root) / exe
        binary.write_text(AGENT)
        binary.chmod(0o700)
        selected = provider in ("Codex", "OpenCode")
        check = subprocess.run(settings + [provider], env=dict(env, CHECK="1"), capture_output=True, timeout=15, check=True)
        assert json.loads(check.stdout)["models"] == (["example/alpha"] if selected else [])
        request = dict(provider=provider, model="example/alpha" if selected else "",
                       context="hello\\world", sources=[dict(title="Blood", text="example")],
                       history=[dict(question="Question", answer="Earlier reply")], question="Explain this")
        chat = subprocess.run([worker, "--assistant", "--acp"], input=json.dumps(request).encode(),
                              env=env, capture_output=True, timeout=15, check=True)
        assert chat.stdout.decode() == "First 🩸 second"
    failed = subprocess.run(settings + ["Codex"], env=dict(env, AUTH_ERROR="1"), capture_output=True, timeout=15)
    assert failed.returncode == 14 and not failed.stdout
    assert not list(Path(root).glob("bloodnote-acp-*"))
    for provider in ("OpenAI", "Anthropic", "OpenRouter"):
        request["provider"] = provider
        for args in (["--assistant", "--acp"], ["--assistant", "--local"], ["--assistant-settings", "test", provider],
                     ["--assistant-settings", "save", provider]):
            blocked = subprocess.run([worker] + args, env=env, input=json.dumps(request).encode(), capture_output=True, timeout=10)
            assert blocked.returncode == 1 and not blocked.stdout
