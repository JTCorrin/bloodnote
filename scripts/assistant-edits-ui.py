#!/usr/bin/env python3
"""Exercise the packaged Ask → Plan → Build transition with an isolated ACP stand-in."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import time

question = "Create a notebook teaching me to build a tokenizer in Blood"


def exercise_agent(server, home):
    with subprocess.Popen([server["command"], *server["args"]], text=True,
                          stdin=subprocess.PIPE, stdout=subprocess.PIPE) as tools:
        def rpc(method, **params):
            data = dict(jsonrpc="2.0", method=method, params=params)
            if not method.startswith("notifications/"):
                data["id"] = 1
            print(json.dumps(data), file=tools.stdin, flush=True)
            if "id" in data:
                return json.loads(tools.stdout.readline())["result"]

        def call(name, **args):
            result = rpc("tools/call", name=name, arguments=args)
            assert not result.get("isError"), result
            return result["content"][0]["text"]

        rpc("initialize", protocolVersion="2025-11-25", capabilities={}, clientInfo=dict(name="fixture", version="1"))
        rpc("notifications/initialized")
        call("update_cell", id=3, source="missing_name(22)")
        (home / "requested").touch()
        first = json.loads(call("check_cell", id=3))[0]
        assert not first["ok"] and "missing_name" in first["text"]
        for number in (52, 53):
            permission = dict(sessionId="example", toolCall=dict(title="bloodnote.update_cell", toolCallId=str(number)),
                              options=[dict(kind="allow_once", name="Allow once", optionId="once")])
            print(json.dumps(dict(jsonrpc="2.0", id=number, method="session/request_permission", params=permission)), flush=True)
            assert json.loads(input())["result"]["outcome"] == dict(outcome="selected", optionId="once")
        call("update_cell", id=3, source="double(22)")
        (home / "drafted").touch()
        for _ in range(150):
            if (home / "continue").exists():
                break
            time.sleep(0.1)
        assert (home / "continue").exists()
        result = json.loads(call("run_cell", id=3))[0]
        assert result["ok"] and result["text"].strip() == "44"
        tools.stdin.close()
        assert tools.wait(timeout=10) == 0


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
    elif (home / "staged").exists():
        assert "AGENT mode" in text and "run_cell" in text and len(servers) == 1
        assert "I am a read-only tutor in chat." in text and "Proposed a Markdown heading." in text
        assert servers[0]["args"][0] == "--notebook-agent"
        assert Path(servers[0]["command"]).samefile(os.environ["BLOODNOTE_APP"])
        exercise_agent(servers[0], home)
        answer = "Corrected cell 3. It now returns 44."
        marker = home / "tested"
    else:
        # Plan has its own instructions and still sees the Ask exchange before it.
        assert len(servers) == 1 and "Bloodnote's read-only tutor" not in text
        assert "User in Ask mode:" in text and "I am a read-only tutor in chat." in text
        assert all(word in text for word in ("insert_cell", "byte_ids", "Map.new()", "struct Point"))
        server = servers[0]
        assert Path(server["command"]).samefile(os.environ["BLOODNOTE_APP"])
        assert server["args"][0] == "--notebook-mcp"
        permission = dict(sessionId="example", toolCall=dict(title="bloodnote.insert_cell", toolCallId="insert",
                          rawInput=dict(kind="markdown", source="# Tokenizer", after_id=0)),
                          options=[dict(kind="allow_once", name="Allow once", optionId="once")])
        print(json.dumps(dict(jsonrpc="2.0", id=51, method="session/request_permission", params=permission)), flush=True)
        (home / "prompt").touch()
        assert json.loads(input())["result"]["outcome"] == dict(outcome="selected", optionId="once")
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
    # The worker may terminate this process as soon as it receives end_turn.
    # Record the successful assertions before handing control back to it.
    marker.touch()
    print(json.dumps(dict(jsonrpc="2.0", id=prompt["id"], result=dict(stopReason="end_turn"))), flush=True)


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
               XDG_CONFIG_HOME=str(home / ".config"), XDG_STATE_HOME=str(home / ".state"), BLOODNOTE_APP=str(app))

    def click(x, y):
        subprocess.run(["xdotool", "mousemove", str(x), str(y), "click", "1"], check=True)
        time.sleep(0.7)

    def send(marker):
        click(780, 635)
        subprocess.run(["xdotool", "type", "--delay", "35", question], check=True)
        time.sleep(0.4)
        click(1036, 748)
        wait_for(marker, 100)

    def wait_for(marker, tries):
        for _ in range(tries):
            if (home / marker).exists():
                time.sleep(1)
                return
            time.sleep(0.15)
        subprocess.run(["import", "-window", "root", root / f"assistant-timeout-{marker}.png"], check=True)
        raise AssertionError(marker)

    with subprocess.Popen([app], env=env) as child:
        try:
            time.sleep(5)
            click(465, 40)
            send("asked")
            click(700, 98)
            click(724, 193)
            send("prompt")
            assert not (home / "staged").exists()
            subprocess.run(["import", "-window", "root", root / "assistant-tool.png"], check=True)
            click(155, 703)
            wait_for("staged", 100)
            subprocess.run(["import", "-window", "root", root / "assistant-review.png"], check=True)
            assert all("# Tokenizer" not in p.read_text() for p in home.rglob("*.bnotes"))
            click(722, 748)
            time.sleep(2)
            assert child.poll() is None
            assert any(json.loads(p.read_text())["cells"][0]["source"] == "# Tokenizer" for p in home.rglob("*.bnotes"))
            click(700, 98)
            click(724, 250)
            send("requested")
            subprocess.run(["import", "-window", "root", root / "assistant-permission.png"], check=True)
            assert not (home / "tested").exists()
            click(754, 87)
            click(755, 198)
            wait_for("drafted", 200)
            subprocess.run(["import", "-window", "root", root / "assistant-live.png"], check=True)
            assert all("double(22)" not in p.read_text() for p in home.rglob("*.bnotes"))
            (home / "continue").touch()
            wait_for("tested", 700)
            subprocess.run(["import", "-window", "root", root / "assistant-agent.png"], check=True)
            click(722, 748)
            time.sleep(2)
            cells = [c for path in home.rglob("*.bnotes") for c in json.loads(path.read_text())["cells"]]
            journal = (home / ".state" / "bloodnote" / "bloodnote.log").read_text()
            for word in ("Plan prompt sent", "insert_cell · staged", "Build prompt sent", "reply received", "edits applied"):
                assert word in journal, word
            assert journal.count("update_cell · allowed automatically") == 2
            assert question not in journal and "double(22)" not in journal and "Corrected cell" not in journal
            assert any(c["source"] == "double(22)" and c["output"]["text"].strip() == "44" for c in cells)
        finally:
            child.terminate()


if __name__ == "__main__":
    if Path(sys.argv[0]).name == "opencode":
        agent()
    else:
        desktop()
