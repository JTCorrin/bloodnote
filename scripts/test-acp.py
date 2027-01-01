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
servers = new["params"]["mcpServers"]
editing = os.getenv("EDIT")
agent = os.getenv("AGENT_MODE")
if editing:
    assert len(servers) == 1
    server = servers[0]
    assert server["env"] == [] and server["name"] == "bloodnote"
    assert Path(server["command"]).samefile(os.environ["BINARY"])
    assert server["args"] == ["--notebook-agent" if agent else "--notebook-mcp", editing]
else:
    assert not servers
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
assert all(s in text for s in ["hello\\world", "Earlier reply", "[1] Blood", "Explain this", "update_cell" if editing else "read-only"])
if editing:
    assert "read-only tutor" not in text and ("AGENT mode" if agent else "EDIT mode") in text and "insert_cell" in text
if os.getenv("ONCE"):
    for n in range(1, 4):
        tool = dict(toolCallId=str(n), title="bloodnote.insert_cell", rawInput=dict(source="Hello 🩸"))
        if n == 1:
            send(method="session/update", params=dict(sessionId=sid, update=dict(sessionUpdate="tool_call", **tool)))
            tool = dict(toolCallId=str(n))
        send(id=f"ask-{n}", method="session/request_permission", params=dict(
            sessionId=sid, toolCall=tool,
            options=[dict(kind="allow_always", name="Always", optionId="permanent"),
                     dict(kind="allow_once", name="Once", optionId='one-"use')]))
        reply = json.loads(input())
        assert reply["id"] == f"ask-{n}"
        result = reply["result"]["outcome"]
        if n == 1:
            assert result == dict(outcome="selected", optionId='one-"use')
        else:
            assert result == dict(outcome="cancelled")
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
if editing:
    import subprocess
    with subprocess.Popen([server["command"], *server["args"]], text=True, stdin=subprocess.PIPE, stdout=subprocess.PIPE) as proc:
        def rpc(method, **params):
            packet = dict(jsonrpc="2.0", method=method, params=params)
            if not method.startswith("notifications/"):
                packet["id"] = 1
            print(json.dumps(packet), file=proc.stdin, flush=True)
            if "id" in packet:
                return json.loads(proc.stdout.readline())["result"]
        rpc("initialize", protocolVersion="2025-11-25", capabilities={}, clientInfo=dict(name="test", version="1"))
        rpc("notifications/initialized")
        tools = rpc("tools/list")["tools"]
        expected = {"read_cell", "update_cell", "insert_cell", "move_cell", "delete_cell"}
        if agent:
            expected.update({"list_cells", "read_output", "run_cell", "run_cells", "check_cell", "search_blood_docs"})
        assert {t["name"] for t in tools} == expected
        def call(name, error=False, **args):
            result = rpc("tools/call", name=name, arguments=args)
            assert result.get("isError", False) == error
            return result["content"][0]["text"]
        assert json.loads(call("read_cell", id=1))["source"] == "42"
        call("update_cell", error=True, id=1, source="oops", path="/other")
        call("move_cell", error=True, id=1, after_id=99)
        call("update_cell", id=1, source="43")
        assert json.loads(call("read_cell", id=1))["source"] == "43"
        assert "cell 3" in call("insert_cell", after_id=1, kind="markdown", source="# New 🩸")
        call("move_cell", id=3, after_id=0)
        call("delete_cell", id=2)
        call("read_cell", error=True, id=2)
        if agent:
            import threading
            import time
            folder = Path(editing)
            assert "[3] markdown" in call("list_cells")
            assert "byte_ids" in call("search_blood_docs", query="vectors")
            call("run_cell", id=3, error=True)
            call("run_cells", ids=[1, 1], error=True)
            call("check_cell", id=1, path="/bad", error=True)
            assert not (folder / "execute.json").exists()
            # Simulate the approval boundary. The UI regression drives the real compiler.
            def desktop():
                for check in [True, False]:
                    path = folder / "execute.json"
                    while not path.exists():
                        time.sleep(.01)
                    request = json.loads(path.read_text())
                    path.unlink()
                    assert request["ids"] == [1] and request["check_only"] == check
                    response = dict(nonce=request["nonce"])
                    if check:
                        response["error"] = "Denied"
                    else:
                        response["results"] = [dict(id=1, ok=True, text="43", elapsed_ms=8)]
                    (folder / "result.json").write_text(json.dumps(response))
            thread = threading.Thread(target=desktop, daemon=True)
            thread.start()
            call("check_cell", id=1, error=True)
            assert json.loads(call("run_cell", id=1))[0]["text"] == "43"
            assert json.loads(call("read_output", id=1))["text"] == "43"
            thread.join(1)
        proc.stdin.close()
        assert proc.wait(timeout=5) == 0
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
        if provider == "OpenCode":
            folder = Path(root) / 'edits "test"'
            folder.mkdir()
            snapshot = json.dumps(dict(title="", next_id=3, cells=[
                dict(id=1, kind="Code", source="42"), dict(id=2, kind="Markdown", source="old")]))
            (folder / "snapshot.json").write_text(snapshot)
            edit = subprocess.run([worker, "--assistant", "--acp"], input=json.dumps(dict(request, edit_dir=str(folder))).encode(),
                                  env=dict(env, EDIT=str(folder), BINARY=worker), capture_output=True, timeout=15, check=True)
            assert edit.stdout.decode() == "First 🩸 second"
            assert (folder / "snapshot.json").read_text() == snapshot
            events = json.loads((folder / "activity.json").read_text())
            assert dict(name="insert_cell", outcome="staged") in events
            assert dict(name="move_cell", outcome="failed") in events
            assert all(set(event) == {"name", "outcome"} for event in events)
            assert "New 🩸" not in str(events)
            assert (folder / "connected").exists() and (folder / "declined").exists()
            plan = json.loads((folder / "changes.json").read_text())
            assert [(e["action"], e["id"]) for e in plan] == [("update", 1), ("insert", 3), ("move", 3), ("delete", 2)]
            assert plan[1]["source"] == "# New 🩸"
            (folder / "changes.json").unlink()
            subprocess.run([worker, "--assistant", "--acp"],
                           input=json.dumps(dict(request, edit_dir=str(folder), agent_limit=6)).encode(),
                           env=dict(env, EDIT=str(folder), BINARY=worker, AGENT_MODE="1"),
                           capture_output=True, timeout=15, check=True)
        if provider == "Antigravity":
            import signal
            signal.alarm(20)
            (folder / "changes.json").unlink()
            with subprocess.Popen([worker, "--assistant", "--acp", "--interactive"], text=True,
                                  env=dict(env, EDIT=str(folder), BINARY=worker, ONCE="1"),
                                  stdin=subprocess.PIPE, stdout=subprocess.PIPE) as proc:
                print(json.dumps(dict(request, edit_dir=str(folder))), file=proc.stdin, flush=True)
                for n, decision in enumerate(("allow-1", "decline-2", "allow-1"), 1):
                    if n == 1:
                        assert json.loads(proc.stdout.readline())["progress"] == "Calling insert_cell…"
                    if n == 3:
                        assert "cancelled" in json.loads(proc.stdout.readline())["progress"]
                    ask = json.loads(proc.stdout.readline())["permission"]
                    assert ask["nonce"] == n and ask["title"] == "bloodnote.insert_cell"
                    assert json.loads(ask["detail"].split("\n\n")[0])["rawInput"]["source"] == "Hello 🩸"
                    print(decision, file=proc.stdin, flush=True)
                frames = [json.loads(line) for line in proc.stdout]
                assert "".join(frame["text"] for frame in frames) == "First 🩸 second"
                assert any(frame.get("progress") == "Thinking…" for frame in frames)
                assert "private thought" not in str(frames)
                assert proc.wait(timeout=5) == 0
            signal.alarm(0)
    failed = subprocess.run(settings + ["Codex"], env=dict(env, AUTH_ERROR="1"), capture_output=True, timeout=15)
    assert failed.returncode == 14 and not failed.stdout
    assert not list(Path(root).glob("bloodnote-acp-*"))
    for provider in ("OpenAI", "Anthropic", "OpenRouter"):
        request["provider"] = provider
        for args in (["--assistant", "--acp"], ["--assistant", "--local"], ["--assistant-settings", "test", provider],
                     ["--assistant-settings", "save", provider]):
            blocked = subprocess.run([worker] + args, env=env, input=json.dumps(request).encode(), capture_output=True, timeout=10)
            assert blocked.returncode == 1 and not blocked.stdout
