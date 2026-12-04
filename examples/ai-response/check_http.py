"""Run the compiled Pascal example against a one-request local model fixture."""
import base64
from http.server import BaseHTTPRequestHandler, HTTPServer
import json
from pathlib import Path
import subprocess
from threading import Thread

project = Path(__file__).resolve().parent


class Fixture(BaseHTTPRequestHandler):
    def do_POST(self):
        payload = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        parts = payload["messages"][0]["content"]
        assert self.path == "/chat/completions"
        assert self.headers["Authorization"] == "Bearer fixture-key"
        assert payload["model"] == "fixture-model" and payload["stream"] is False
        assert parts[0]["text"] == "Describe this program and image."
        assert "program AIResponse;" in parts[1]["text"]
        image = parts[2]["image_url"]["url"].split(",", 1)[1]
        assert base64.b64decode(image) == (project.parent / "media-studio/assets/frame.png").read_bytes()
        response = json.dumps({"choices": [{"message": {"content": "## 请求验证成功"}}]}).encode()
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(response)))
        self.end_headers()
        self.wfile.write(response)


with HTTPServer(("127.0.0.1", 0), Fixture) as server:
    worker = Thread(target=server.handle_request, daemon=True)
    worker.start()
    result = subprocess.run(
        [project / "lib/airesponse", f"http://127.0.0.1:{server.server_port}/chat/completions", "fixture-model"],
        input=b"fixture-key\n", capture_output=True,
        timeout=15, check=True,
    )
    assert "## 请求验证成功" in result.stdout.decode()
    print(result.stdout.decode().strip())
