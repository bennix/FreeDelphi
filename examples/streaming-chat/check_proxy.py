"""Exercise proxy fallback on an unreachable host without using external credentials."""
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import json
import os
from pathlib import Path
import subprocess
from threading import Thread

examples = Path(__file__).resolve().parents[1]


class Proxy(BaseHTTPRequestHandler):
    def do_POST(self):
        assert self.path == self.server.expected_path
        body = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        self.server.hits += 1
        if self.server.reject:
            self.send_error(403)
            return
        self.send_response(200)
        if body["stream"]:
            self.send_header("Content-Type", "text/event-stream")
            data = b'data: {"choices":[{"delta":{"content":"Proxy stream"}}]}\n\ndata: [DONE]\n\n'
        else:
            data = b'{"choices":[{"message":{"content":"Proxy reply"}}]}'
            self.send_header("Content-Type", "application/json")
        self.end_headers()
        self.wfile.write(data)


class SocksProxy(Proxy):
    """Accept only the fixture hostname and serve its HTTP endpoint in this tunnel."""
    def handle(self):
        version, count = self.rfile.read(2)
        assert version == 5 and 0 in self.rfile.read(count)
        self.wfile.write(bytes([5, 0]))
        assert self.rfile.read(4) == bytes([5, 1, 0, 3])
        size = self.rfile.read(1)[0]
        assert self.rfile.read(size) == b"freedelphi-fixture.invalid"
        assert int.from_bytes(self.rfile.read(2), "big") == 80
        self.wfile.write(bytes([5, 0, 0, 1, 127, 0, 0, 1, 0, 80]))
        super().handle()


def verify(handler, scheme, expected_path):
    with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        server.expected_path = expected_path
        server.hits = 0
        server.reject = False
        Thread(target=server.serve_forever, daemon=True).start()
        target = "http://freedelphi-fixture.invalid"
        env = {k: v for k, v in os.environ.items() if not k.lower().endswith("_proxy")}
        env["http_proxy"] = f"{scheme}://127.0.0.1:{server.server_port}"
        commands = [
            ([examples / "ai-response/lib/airesponse", target + "/chat/completions"], "Proxy reply"),
            ([examples / "streaming-chat/lib/streamchat", "--probe", target], "Proxy stream"),
        ]
        for cmd, expected in commands:
            result = subprocess.run(cmd, env=env, input="fixture\n", capture_output=True, text=True, timeout=30)
            assert result.returncode == 0 and expected in result.stdout, (result.stderr, result.stdout)
        assert server.hits == 2
        server.reject = True
        for cmd, _ in commands:
            hits = server.hits
            result = subprocess.run(cmd, env=env, input="fixture\n", capture_output=True, text=True, timeout=30)
            assert result.returncode != 0 and "403" in result.stderr and server.hits == hits + 1
        env["no_proxy"] = ".invalid"
        for cmd, _ in commands:
            hits = server.hits
            result = subprocess.run(cmd, env=env, input="fixture\n", capture_output=True, text=True, timeout=30)
            assert result.returncode != 0 and server.hits == hits
        server.shutdown()
        print(scheme, "Ordinary response and SSE received through proxy; bypass respected.")


verify(Proxy, "http", "http://freedelphi-fixture.invalid/chat/completions")
verify(SocksProxy, "socks5h", "/chat/completions")
