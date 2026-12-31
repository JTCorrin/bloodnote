#!/usr/bin/env python3
"""Exercise the packaged Ask → Edit transition with an isolated ACP stand-in."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import time

question = "Create a notebook teaching me to build a tokenizer in Blood"


def agent():
    def reply(method, result):
        request = json.loads(input())
        assert request["method"] == method
        print(json.dumps(dict(jsonrpc="2.0", id=request["id"], result=result)), flush=True)
        return request["params"]

    reply("initialize", dict(protocolVersion=1, agentCapabilities={}))
    servers = reply("session/new", dict(sessionId="example"))["mcpServers"]
    prompt = json.loads(input())
    assert prompt["method"] == "session/prompt"
    text = prompt["params"]["prompt"][0]["text"]
    assert question in text
    home = Path(os.environ["HOME"])
    if not (home / "asked").exists():
        assert not servers and "read-only tutor" in text
        answer = "I am a read-only tutor in chat."
        marker = home / "asked"
    else:
        assert len(servers) == 1 and "read-only tutor" not in text
        assert all(word in text for word in ("insert_cell", "byte_ids", "Map.new()", "struct Point"))
        server = servers[0]
        assert Path(server["command"]).samefile(os.environ["BLOODNOTE_APP"])
        assert server["args"][0] == "--notebook-mcp"
        params = dict(protocolVersion="2025-11-25", capabilities={}, clientInfo=dict(name="fixture", version="1"))
        messages = [
            dict(id=1, method="initialize", params=params),
            dict(method="notifications/initialized"),
            dict(id=2, method="tools/call", params=dict(name="insert_cell", arguments=dict(
                kind="markdown", source="# Tokenizer", after_id=0))),
        ]
        data = "".join(json.dumps(dict(jsonrpc="2.0", **msg)) + "\n" for msg in messages)
        result = subprocess.run([server["command"], *server["args"]], input=data, text=True,
                                capture_output=True, check=True, timeout=12)
        response = json.loads(result.stdout.splitlines()[-1])
        assert response["id"] == 2 and not response["result"].get("isError")
        answer = "Proposed a Markdown heading."
        marker = home / "staged"
    update = dict(sessionUpdate="agent_message_chunk", content=dict(type="text", text=answer))
    print(json.dumps(dict(jsonrpc="2.0", method="session/update",
                          params=dict(sessionId="example", update=update))), flush=True)
    print(json.dumps(dict(jsonrpc="2.0", id=prompt["id"], result=dict(stopReason="end_turn"))), flush=True)
    marker.touch()


def desktop():
    root = Path(os.environ["RUNNER_TEMP"])
    home = root / "edit-home"
    config = home / ".config" / "bloodnote"
    config.mkdir(parents=True)
    (config / "settings.json").write_text(json.dumps(dict(provider="OpenCode", model="")))
    agent_path = home / "opencode"
    shutil.copyfile(__file__, agent_path)
    agent_path.chmod(0o700)
    app = next(root.glob("Bloodnote-*-linux-x86_64/bloodnote"))
    env = dict(os.environ, HOME=str(home), PATH=str(home) + os.pathsep + os.environ["PATH"],
               XDG_CONFIG_HOME=str(home / ".config"), BLOODNOTE_APP=str(app))

    def click(x, y):
        subprocess.run(["xdotool", "mousemove", str(x), str(y), "click", "1"], check=True)
        time.sleep(0.7)

    def send(marker):
        click(780, 748)
        subprocess.run(["xdotool", "type", "--delay", "35", question], check=True)
        time.sleep(0.4)
        click(1036, 748)
        for _ in range(100):
            if (home / marker).exists():
                time.sleep(1)
                return
            time.sleep(0.15)
        raise AssertionError(marker)

    with subprocess.Popen([app], env=env) as child:
        try:
            time.sleep(5)
            click(465, 40)
            send("asked")
            click(740, 90)
            send("staged")
            subprocess.run(["import", "-window", "root", root / "assistant-review.png"], check=True)
            assert all("# Tokenizer" not in p.read_text() for p in home.rglob("*.bnotes"))
            click(722, 748)
            time.sleep(2)
            assert child.poll() is None
            assert any(json.loads(p.read_text())["cells"][0]["source"] == "# Tokenizer" for p in home.rglob("*.bnotes"))
        finally:
            child.terminate()


if __name__ == "__main__":
    if Path(sys.argv[0]).name == "opencode":
        agent()
    else:
        desktop()
