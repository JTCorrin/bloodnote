"""Drive a real Bloodnote window over MCP. Run on a desktop or under Xvfb."""
import json
import os
from pathlib import Path
import select
import subprocess
import sys
import tempfile


def serve(binary, env, *args):
    return subprocess.Popen(
        [binary, "--director", *args], env=env, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
        text=True, bufsize=1,
    )


def send(proc, method, params, request_id=None):
    msg = dict(jsonrpc="2.0", method=method, params=params)
    if request_id is not None:
        msg["id"] = request_id
    print(json.dumps(msg), file=proc.stdin, flush=True)


def rpc(proc, method, **params):
    send(proc, method, params, 1)
    assert select.select([proc.stdout], [], [], 40)[0], method
    line = proc.stdout.readline()
    assert line, (method, proc.poll())
    msg = json.loads(line)
    assert msg["id"] == 1 and "result" in msg, msg
    return msg["result"]


def start(proc):
    rpc(proc, "initialize", protocolVersion="2025-11-25", capabilities={},
        clientInfo=dict(name="director-test", version="1"))
    send(proc, "notifications/initialized", {})
    tools = rpc(proc, "tools/list")["tools"]
    assert {t["name"] for t in tools} == {
        "observe", "open_lesson", "click", "type_code", "type_title", "scroll_to", "run_cell", "run_all", "pause"
    }


def call(proc, name, error=False, **args):
    print(name, args, flush=True)
    result = rpc(proc, "tools/call", name=name, arguments=args)
    assert result.get("isError", False) == error, result
    text = result["content"][0]["text"]
    return text if error else json.loads(text)


def stop(proc):
    proc.stdin.close()
    assert proc.wait(timeout=10) == 0


def exercise(binary, home):
    env = dict(os.environ, HOME=str(home), XDG_CONFIG_HOME=str(home / "config"),
               XDG_STATE_HOME=str(home / "state"))
    take = home / "demo.json"
    proc = serve(binary, env)
    try:
        start(proc)
        assert not call(proc, "observe")["allow_runs"]
        assert "--allow-runs" in call(proc, "run_cell", id=3, error=True)
        call(proc, "run_all", error=True)
        call(proc, "click", target="confirm", error=True)
        call(proc, "scroll_to", id=9999, error=True)
        call(proc, "pause", ms=30001, error=True)
        send(proc, "tools/call", dict(name="pause", arguments=dict(ms=30000)), 2)
        send(proc, "notifications/cancelled", dict(requestId=2))
        assert call(proc, "observe")["cells"][2]["source"] == "double(21)"
        stop(proc)
    finally:
        if proc.poll() is None:
            proc.kill()
            proc.wait()

    proc = serve(binary, env, "--allow-runs", "--record", take)
    try:
        start(proc)
        assert call(proc, "run_cell", id=3)["cells"][2]["output"].strip() == "42"
        call(proc, "type_code", id=2, find="absent", text="3", error=True)
        edited = call(proc, "type_code", id=2, find="2", text="3")
        assert "x * 3" in edited["cells"][1]["source"] and edited["cells"][2]["stale"], edited
        assert call(proc, "run_cell", id=3)["cells"][2]["output"].strip() == "63"
        call(proc, "pause", ms=100)
        fresh = call(proc, "click", target="new")
        assert len(fresh["cells"]) == 1 and fresh["cells"][0]["source"] == "", fresh
        assert call(proc, "type_title", text="Double a number", ms=25)["title"] == "Double a number"
        code = 'let n = 21\nn * 2'
        book = call(proc, "type_code", id=1, text=code, ms=25)
        assert book["cells"][0]["source"] == code, book
        failed = call(proc, "run_all")["cells"][0]
        assert not failed["ok"] and "untyped_literal" in failed["output"], failed
        call(proc, "type_code", id=1, find="21", text="21u64", ms=25)
        ran = call(proc, "run_all")
        assert ran["cells"][0]["output"].strip() == "42", ran
        md = call(proc, "click", target="markdown")
        assert md["selected"] == 2 and md["cells"][1]["kind"] == "Markdown", md
        title = "# Café 🩸"
        call(proc, "type_code", id=2, text=title, ms=20)
        rendered = call(proc, "click", target="render", id=2)
        assert rendered["cells"][1]["source"] == title, rendered
        observed = call(proc, "observe")
        lesson = call(proc, "open_lesson", id=len(observed["lessons"]))
        assert lesson["tab"] == 3, lesson
        call(proc, "scroll_to", id=lesson["cells"][-1]["id"])
        call(proc, "scroll_to", id=lesson["cells"][0]["id"])
        assert call(proc, "click", target="tab", id=1)["tab"] == 1
        stop(proc)
    finally:
        if proc.poll() is None:
            proc.kill()
            proc.wait()
    data = json.loads(take.read_text())
    assert all(c["action"] != "observe" and c.get("find") != "absent" for c in data)
    existing = subprocess.run([binary, "--director", "--record", take], env=env, input=b"", timeout=5)
    assert existing.returncode == 1 and json.loads(take.read_text()) == data
    assert not (home / "Bloodnote").exists()
    assert not (home / "config/bloodnote").exists()
    assert not (home / "state/bloodnote").exists()
    replay = [binary, "--director", "--replay", take]
    assert subprocess.run(replay, env=env, timeout=5).returncode == 1
    subprocess.run([*replay, "--allow-runs"], env=env, timeout=90, check=True)
    print("Director MCP and replay passed")


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as tmp:
        exercise(Path(sys.argv[1]).resolve(), Path(tmp))
