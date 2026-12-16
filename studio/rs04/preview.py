"""Serve only the two HTML builds and a bounded, single-job Cycles proof endpoint."""
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from tempfile import TemporaryDirectory
from threading import Lock
import argparse
import gzip
import json
import subprocess
from schema import validate

ROOT=Path(__file__).resolve().parent
LOCK=Lock()


class Preview(BaseHTTPRequestHandler):
    def respond(self, data, content_type, compressed=False):
        self.send_response(200)
        self.send_header('Content-Type',content_type)
        self.send_header('Content-Length',str(len(data)))
        self.send_header('Cache-Control','no-store, private')
        self.send_header('X-Content-Type-Options','nosniff')
        self.send_header('Vary','Accept-Encoding')
        if compressed:
            self.send_header('Content-Encoding','gzip')
        self.end_headers()
        if self.command!='HEAD':
            self.wfile.write(data)

    def do_GET(self):
        route=self.path.split('?')[0]
        if route=='/favicon.ico':
            self.send_response(204)
            self.end_headers()
        elif route in self.pages:
            zipped='gzip' in self.headers.get('Accept-Encoding','')
            self.respond(self.pages[route][zipped],'text/html; charset=utf-8', zipped)
        else:
            self.send_error(404)

    do_HEAD=do_GET

    def do_POST(self):
        if self.path not in ('/cycles','/scene') or self.headers.get('X-Railway-Studio')!='1' or self.headers.get_content_type()!='application/json':
            return self.send_error(400)
        try:
            length=int(self.headers.get('Content-Length','0'))
            if not 0<length<=65536:
                return self.send_error(413)
            self.connection.settimeout(15)
            preset=validate(json.loads(self.rfile.read(length)))
        except (ValueError,TypeError,KeyError,OverflowError,RecursionError,TimeoutError):
            return self.send_error(400)
        if not LOCK.acquire(blocking=False):
            return self.send_error(429)
        try:
            with TemporaryDirectory(prefix='rail-proof-') as tmp:
                path=Path(tmp)/'preset.json'
                path.write_text(json.dumps(preset),encoding='utf-8')
                scene=self.path=='/scene'
                image=Path(tmp)/('studio.blend' if scene else 'proof.png')
                subprocess.run(['blender','-b','--factory-startup','--disable-autoexec','-t','4',
                    '--python-exit-code','1','-P',str(ROOT/'cycles.py'),'--','scene' if scene else 'proof',str(path),str(image)],
                    cwd=tmp,check=True,timeout=100,stdout=subprocess.DEVNULL)
                self.respond(image.read_bytes(),'application/octet-stream' if scene else 'image/png')
        except (OSError,subprocess.SubprocessError):
            self.send_error(503)
        finally:
            LOCK.release()


if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('--host', default='127.0.0.1')
    parser.add_argument('--port', type=int, default=3000)
    args=parser.parse_args()
    Preview.pages={}
    for page,paths in [(ROOT.parent.parent/'viewer/out/RailwayViewer_v0.9.6.html',['/','/viewer/','/index.html']),
                       (ROOT/'RailwayStudio_v0.4.0.html',['/studio/'])]:
        raw=page.read_bytes()
        pair=(raw,gzip.compress(raw,compresslevel=4))
        for route in paths+['/'+page.name]:
            Preview.pages[route]=pair
    ThreadingHTTPServer((args.host,args.port),Preview).serve_forever()
