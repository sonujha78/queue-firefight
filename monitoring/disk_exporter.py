import os
from http.server import BaseHTTPRequestHandler, HTTPServer

def used_bytes(path):
    total = 0
    for root, _, files in os.walk(path):
        for name in files:
            try:  # st_blocks = real usage; Kafka index files are sparse
                total += os.stat(os.path.join(root, name)).st_blocks * 512
            except FileNotFoundError:
                pass
    return total

class Metrics(BaseHTTPRequestHandler):
    def do_GET(self):
        body = "".join(f'kafka_log_dir_bytes{{broker="kafka{i}"}} {used_bytes(f"/data/kafka{i}")}\n'
                       for i in (1, 2, 3)).encode()
        self.send_response(200)
        self.send_header("Content-Type", "text/plain; version=0.0.4")
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *args):
        pass

HTTPServer(("", 9400), Metrics).serve_forever()
