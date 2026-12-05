"""Serve deliberately split SSE records and check what the Pascal window renders."""
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path
import json
import subprocess
from threading import Thread
import time


class Model(BaseHTTPRequestHandler):
    def do_POST(self):
        body = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        assert body["stream"] is True and self.headers["Accept"] == "text/event-stream"
        assert self.headers["Authorization"] == "Bearer fixture"
        self.send_response(200)
        self.send_header("Content-Type", "text/event-stream")
        self.end_headers()
        self.wfile.write(b": heartbeat\r\n\r\n")
        for token in ["## 示例\n\n", "- **流", "式输出**\n- 第二项\n- 第三项"]:
            chunk = {"choices": [{"delta": {"content": token}}]}
            data = ("data: " + json.dumps(chunk, ensure_ascii=False) + "\r\n\r\n").encode()
            for index in range(0, len(data), 2):
                self.wfile.write(data[index:index + 2])
                self.wfile.flush()
            time.sleep(.25)
        self.wfile.write(b"data: [DONE]\r\n\r\n")


with HTTPServer(("127.0.0.1", 0), Model) as server:
    Thread(target=server.handle_request, daemon=True).start()
    app = Path(__file__).parent.resolve() / "lib/streamchat"
    run = subprocess.run([app, "--probe", f"http://127.0.0.1:{server.server_port}"],
                         capture_output=True, text=True, timeout=15)
    assert run.returncode == 0, run.stderr
    assert "Rendered before completion" in run.stdout and "Updates: 3" in run.stdout
    assert "示例" in run.stdout and "流式输出" in run.stdout and "**" not in run.stdout
    items = [line.strip() for line in run.stdout.splitlines() if "•" in line]
    assert len(items) == 3 and all(text in line for text, line in
                                   zip(["流式输出", "第二项", "第三项"], items)), run.stdout
    print(run.stdout.strip())
