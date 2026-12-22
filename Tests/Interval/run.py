from http.server import BaseHTTPRequestHandler, HTTPServer
from threading import Thread
from time import monotonic
import subprocess

requests = {'/sleep': [], '/10': [], '/16': []}

class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        requests[self.path].append(monotonic())
        self.send_response(200)
        self.end_headers()
        self.wfile.write(b'{"hp1":{"temperatureWaterIn":30,"temperatureWaterOut":35}}')

with HTTPServer(('127.0.0.1', 18765), Handler) as server:
    Thread(target=server.serve_forever, daemon=True).start()
    subprocess.run(['./interval-test'], check=True, timeout=40)
    server.shutdown()
a,b,c = requests['/sleep']
assert abs(b-a-6)<0.9 and abs(c-b-5)<1.5
for path, count in [('/10', 3), ('/16', 2)]:
    times = requests[path]
    assert len(times) == count, times
    assert all(abs(b-a-int(path[1:])) < 2 for a,b in zip(times,times[1:])), times
