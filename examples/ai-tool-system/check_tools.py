"""Exercise model/tool round trips against loopback after building toolsystem.lpi."""
from http.server import BaseHTTPRequestHandler, HTTPServer
import json
from pathlib import Path
import subprocess
from threading import Thread

binary = Path(__file__).resolve().parent / "lib/toolsystem"


def call(i, name, arguments):
    return {"id": i, "type": "function", "function": {"name": name, "arguments": arguments}}


class Fixture(BaseHTTPRequestHandler):
    def do_POST(self):
        request = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        assert self.headers["Authorization"] == "Bearer fixture"
        assert request["tools"][0]["function"]["name"] == "system_info"
        messages = request["messages"]
        if self.server.scenario == "repeat":
            calls = [call("id1", "system_info", '{"query":"architecture"}')]
        elif self.server.scenario == "limit":
            calls = [call(str(len(messages)), "system_info", '{"query":"architecture"}')]
        elif len(messages) == 1:
            calls = [call("id1", "unregistered", "{}"), call("id2", "system_info", "["),
                     call("id3", "system_info", '{"query":"not-a-command"}'),
                     call("id4", "system_info", '{"query":"architecture"}')]
        else:
            assert [m["tool_call_id"] for m in messages[2:]] == ["id1", "id2", "id3", "id4"]
            assert all("error" in json.loads(m["content"]) for m in messages[2:5])
            assert messages[5]["content"] == subprocess.check_output(["/usr/bin/uname", "-m"], text=True).strip()
            calls = []
        msg = {"role": "assistant", "content": None, "tool_calls": calls} if calls else {
            "role": "assistant", "content": "Verified local architecture"}
        self.send_response(200)
        self.end_headers()
        self.wfile.write(json.dumps({"choices": [{"message": msg}]}).encode())


with HTTPServer(("127.0.0.1", 0), Fixture) as server:
    Thread(target=server.serve_forever, daemon=True).start()
    for scenario, expected in [("batch", "Verified local architecture"),
                               ("repeat", "repeated tool call ID"), ("limit", "round limit")]:
        server.scenario = scenario
        run = subprocess.run([binary, "--probe", f"http://127.0.0.1:{server.server_port}"],
                             input="fixture\n", capture_output=True, text=True, timeout=20)
        assert (run.returncode == 0) == (scenario == "batch"), run.stderr
        assert expected in run.stdout + run.stderr, (run.stdout, run.stderr)
        print(scenario, "OK")
    server.shutdown()
