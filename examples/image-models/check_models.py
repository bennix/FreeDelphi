"""Exercise all three image protocols with an isolated local key and real PNG."""
import base64
from http.server import BaseHTTPRequestHandler, HTTPServer
import json
from pathlib import Path
import subprocess
from threading import Thread

project = Path(__file__).resolve().parent
png = base64.b64encode((project.parent / 'media-studio/assets/frame.png').read_bytes()).decode()


class Fixture(BaseHTTPRequestHandler):
    def do_POST(self):
        request = json.loads(self.rfile.read(int(self.headers['Content-Length'])))
        assert self.headers['Authorization'] == 'Bearer image-fixture'
        if self.path == '/v1/images/generations':
            assert request['model'] == 'openai/gpt-image-2.6-flare' and request['prompt']
            response = {'data': [{'b64_json': png}]}
        elif self.path == '/vertex-ai/v1/publishers/google/models/gemini-nano-banana-2.1:generateContent':
            assert request['contents'][0]['parts'][0]['text']
            response = {'candidates': [{'content': {'parts': [{'inlineData': {'data': png, 'mimeType': 'image/png'}}]}}]}
        elif self.path == '/vertex-ai/v1/publishers/bytedance/models/doubao-seedream-5.0-flash:predict':
            assert request['instances'][0]['prompt']
            response = {'predictions': [{'mimeType': 'image/png', 'bytesBase64Encoded': png}]}
        else:
            raise AssertionError(self.path)
        data = json.dumps(response).encode()
        self.send_response(200)
        self.end_headers()
        self.wfile.write(data)


with HTTPServer(('127.0.0.1', 0), Fixture) as server:
    Thread(target=server.serve_forever, daemon=True).start()
    for index in range(3):
        cmd = [project / 'lib/imagemodels', '--probe', str(index), f'http://127.0.0.1:{server.server_port}/v1']
        result = subprocess.run(cmd, input='image-fixture\n', capture_output=True, text=True, timeout=15)
        assert result.returncode == 0 and '320x180' in result.stdout, result.stderr
        print(result.stdout.strip())
    server.shutdown()
