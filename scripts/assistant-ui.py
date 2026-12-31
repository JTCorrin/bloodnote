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


class LocalModel(BaseHTTPRequestHandler):
    def do_POST(self):
        data = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        prompt = data["messages"][-1]["content"]
        assert "Functions and values" in prompt and "double(21)" in prompt
        assert "Explain this example" in prompt
        self.send_response(200)
        self.send_header("Content-Type", "application/x-ndjson")
        self.end_headers()
        for part in ["The first cell defines a function. ", "Calling double(21) returns 42.", ""]:
            row = dict(model="test", message=dict(role="assistant", content=part), done=not part)
            self.wfile.write(json.dumps(row).encode() + b"\n")
        received.set()


def xdo(*args):
    subprocess.run(["xdotool", *args], check=True)


def capture(name):
    subprocess.run(["import", "-window", "root", root / f"assistant-{name}.png"], check=True)


with HTTPServer(("127.0.0.1", 11434), LocalModel) as server:
    threading.Thread(target=server.handle_request, daemon=True).start()
    app = next(root.glob("Bloodnote-*-linux-x86_64/bloodnote"))
    with subprocess.Popen([app], env=dict(os.environ, HOME=str(home))) as child:
        try:
            time.sleep(5)
            window = subprocess.check_output(["xdotool", "search", "--name", "Bloodnote"]).splitlines()[0]
            xdo("windowfocus", window)
            capture("start")
            xdo("mousemove", "448", "40", "click", "1")
            time.sleep(1)
            capture("open")
            xdo("mousemove", "775", "748", "click", "1")
            xdo("type", "--delay", "65", "Explain this example")
            time.sleep(0.5)
            capture("draft")
            xdo("mousemove", "1030", "748", "click", "1")
            success = received.wait(10)
            time.sleep(1)
            capture("reply")
            assert success and child.poll() is None
            for path in home.rglob("*.bnotes"):
                assert b"Explain this example" not in path.read_bytes()
        finally:
            child.terminate()
