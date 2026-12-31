"""Exercise the real packaged assistant worker against a loopback Ollama fixture."""
import json
import selectors
import subprocess
import sys
import threading
from http.server import BaseHTTPRequestHandler, HTTPServer

first = threading.Event()


class Ollama(BaseHTTPRequestHandler):
    def do_GET(self):
        assert self.path == "/api/tags"
        assert not self.headers.get("Authorization")
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.end_headers()
        self.wfile.write(b'{"models":[{"name":"test:7b"},{"name":"demo"}]}')

    def do_POST(self):
        assert self.path == "/api/chat"
        assert not self.headers.get("Authorization")
        data = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        assert data["stream"] and data["model"] == "test"
        prompt = data["messages"][-1]["content"]
        assert prompt.endswith("What changed?")
        assert "[1] Blood · errors.md · type_mismatch" in prompt
        assert "two types in one place disagree" in prompt
        assert any(m["content"] == "Previous reply" for m in data["messages"])
        self.send_response(200)
        self.send_header("Content-Type", "application/x-ndjson")
        self.end_headers()
        for content, done in [("First", False), (" second", False), ("", True)]:
            payload = dict(model="test", message=dict(role="assistant", content=content), done=done)
            self.wfile.write(json.dumps(payload).encode() + b"\n")
            self.wfile.flush()
            if content == "First":
                assert first.wait(15), "provider buffered the first token"


worker = [sys.argv[1], "--assistant"]
request = dict(provider="Ollama", model="test", context="Code cell [1]\n42",
               history=[dict(question="Question", answer="Previous reply")],
               sources=[dict(title="Blood · errors.md · type_mismatch",
                             text="two types in one place disagree")],
               question="What changed?")
with HTTPServer(("127.0.0.1", 11434), Ollama) as server:
    threading.Thread(target=server.handle_request, daemon=True).start()
    with subprocess.Popen(worker + ["--local"], stdin=subprocess.PIPE, stdout=subprocess.PIPE) as child:
        try:
            child.stdin.write(json.dumps(request).encode())
            child.stdin.close()
            with selectors.DefaultSelector() as selector:
                selector.register(child.stdout, selectors.EVENT_READ)
                assert selector.select(15), "worker did not stream"
                assert child.stdout.read(5) == b"First"
            first.set()
            assert child.wait(timeout=15) == 0
            assert child.stdout.read() == b" second"
        finally:
            first.set()
            if child.poll() is None:
                child.kill()

settings = [sys.argv[1], "--assistant-settings"]
with HTTPServer(("127.0.0.1", 11434), Ollama) as server:
    threading.Thread(target=server.handle_request, daemon=True).start()
    result = subprocess.run(settings + ["test", "Ollama"], capture_output=True, timeout=15, check=True)
    assert json.loads(result.stdout)["models"] == ["demo", "test:7b"]
result = subprocess.run(settings + ["save", "OpenAI"], input=b"bad token\n", capture_output=True, timeout=10)
assert result.returncode == 8 and not result.stdout
