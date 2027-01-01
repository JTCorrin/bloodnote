"""Drive the packaged Linux notebook drawer against a local test endpoint."""
import json
import os
from pathlib import Path
import subprocess
import threading
import time
from http.server import BaseHTTPRequestHandler, HTTPServer

root = Path(os.environ["RUNNER_TEMP"])
home = root / "assistant-home"
home.mkdir(exist_ok=True)
received = threading.Event()
inline = threading.Event()
shortcut = threading.Event()
discovered = threading.Event()


class LocalModel(BaseHTTPRequestHandler):
    def do_GET(self):
        assert self.path == "/api/tags"
        assert not self.headers.get("Authorization")
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.end_headers()
        self.wfile.write(b'{"models":[{"name":"demo"},{"name":"test:7b"}]}')
        discovered.set()

    def do_POST(self):
        data = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        assert data["model"] == "test:7b"
        prompt = data["messages"][-1]["content"]
        assert "Local references for this question" in prompt
        assert "[1] Blood · language.md" in prompt
        if "Explain this code" in prompt:
            done = shortcut
            assert "pub fn double" in prompt and "Functions and values" not in prompt
            assert "[2] Bloodnote Reference · Functions" in prompt
            assert "double(21)" not in prompt
        elif "Explain this cell" in prompt:
            done = inline
            assert "Functions and values" in prompt
            assert "double(21)" not in prompt and "Explain this example" not in prompt
        else:
            done = received
            assert "Functions and values" in prompt
            assert "[2] Bloodnote Reference · Ownership and mut" in prompt
            assert "A parameter is a read borrow" in prompt
            assert "Explain this example\nand ownership" in prompt and "double(21)" in prompt
        self.send_response(200)
        self.send_header("Content-Type", "application/x-ndjson")
        self.end_headers()
        for part in ["The first cell defines a function. ", "Calling double(21) returns 42.", ""]:
            row = dict(model="test", message=dict(role="assistant", content=part), done=not part)
            self.wfile.write(json.dumps(row).encode() + b"\n")
        done.set()


def xdo(*args):
    subprocess.run(["xdotool", *args], check=True)


def capture(name):
    subprocess.run(["import", "-window", "root", root / f"assistant-{name}.png"], check=True)


with HTTPServer(("127.0.0.1", 11434), LocalModel) as server:
    threading.Thread(target=server.serve_forever, daemon=True).start()
    app = next(root.glob("Bloodnote-*-linux-x86_64/bloodnote"))
    with subprocess.Popen([app], env=dict(os.environ, HOME=str(home))) as child:
        try:
            time.sleep(5)
            window = subprocess.check_output(["xdotool", "search", "--name", "Bloodnote"]).splitlines()[0]
            xdo("windowfocus", window)
            capture("start")
            xdo("mousemove", "465", "40", "click", "1")
            time.sleep(1)
            capture("open")
            xdo("mousemove", "914", "26", "click", "1")
            time.sleep(0.6)
            capture("settings")
            xdo("mousemove", "340", "387", "click", "1")
            assert discovered.wait(10)
            time.sleep(1)
            capture("models")
            xdo("mousemove", "365", "365", "click", "1")
            time.sleep(0.5)
            capture("selected")
            xdo("mousemove", "330", "597", "click", "1")
            time.sleep(0.6)
            xdo("mousemove", "775", "635", "click", "1")
            xdo("type", "--delay", "65", "Explain this example")
            xdo("key", "Return")
            time.sleep(0.3)
            assert not received.is_set()
            xdo("type", "--delay", "65", "and ownership")
            time.sleep(0.5)
            capture("draft")
            xdo("key", "ctrl+Return")
            success = received.wait(10)
            time.sleep(1)
            capture("reply")
            assert success and child.poll() is None
            xdo("mousemove", "905", "182", "click", "1")
            time.sleep(0.6)
            capture("sources")
            xdo("key", "Escape")
            time.sleep(0.6)
            xdo("mousemove", "1040", "27", "click", "1")
            time.sleep(0.6)
            xdo("mousemove", "725", "165", "click", "1")
            time.sleep(0.8)
            capture("inline")
            xdo("mousemove", "620", "276", "click", "1")
            xdo("type", "--delay", "70", "Explain this cell")
            time.sleep(0.5)
            xdo("key", "Return")
            success = inline.wait(8)
            time.sleep(0.8)
            capture("cell")
            assert success and child.poll() is None
            # Collapse the conversation to one row, then ask from the next cell.
            xdo("mousemove", "270", "207", "click", "1")
            time.sleep(0.6)
            capture("collapsed")
            xdo("mousemove", "680", "256", "click", "1")
            time.sleep(0.8)
            capture("explain")
            assert not shortcut.is_set()
            xdo("key", "Return")
            success = shortcut.wait(8)
            time.sleep(0.8)
            capture("explained")
            assert success and child.poll() is None
            for path in home.rglob("*.bnotes"):
                assert b"Explain this example" not in path.read_bytes()
        finally:
            child.terminate()
