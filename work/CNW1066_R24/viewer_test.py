"""Run the project browser regression against the delivery HTML on loopback."""
from http.server import ThreadingHTTPServer,BaseHTTPRequestHandler
from threading import Thread
from pathlib import Path
import os
P=Path(__file__).resolve().parent
data=(P/'RailwayViewer_v0.9.6_CNW1066_R24.html').read_bytes()
class Page(BaseHTTPRequestHandler):
 def do_GET(self):
  if self.path!='/':
   self.send_response(204);self.end_headers();return
  self.send_response(200);self.send_header('Content-Type','text/html; charset=utf-8')
  self.send_header('Content-Length',str(len(data)));self.end_headers();self.wfile.write(data)
server=ThreadingHTTPServer(('127.0.0.1',0),Page)
Thread(target=server.serve_forever,daemon=True).start()
os.chdir(P/'preview/viewer')
try:exec(Path('test094.py').read_text().replace('127.0.0.1:3000',f'127.0.0.1:{server.server_port}'))
finally:server.shutdown()
