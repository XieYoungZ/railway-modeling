"""Rebuild and check the frozen Viewer v0.9.4 in a disposable copy."""
import argparse
import base64
import hashlib
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
from threading import Thread

VIEWER = Path(__file__).resolve().parents[1] / "viewer"
PAGE = "RailwayViewer_v0.9.4.html"
MODELS = ("CNW1066_R12.glb", "PRR_GG1_4935_P253.glb", "TestLocomotive.glb")


def verify_build(work):
    # The expected HTML must not exist in the build directory before packing.
    shutil.copytree(VIEWER, work, ignore=shutil.ignore_patterns(PAGE))
    subprocess.run(["node", "src/pack.cjs"], cwd=work, check=True)
    html = (work / "out" / PAGE).read_bytes()
    if html != (VIEWER / "out" / PAGE).read_bytes():
        raise SystemExit(f"Rebuilt {PAGE} differs from the release")
    for model in MODELS:
        if base64.b64encode((work / "out" / model).read_bytes()) not in html:
            raise SystemExit(f"Missing embedded model: {model}")
    entries = (VIEWER / "MANIFEST.sha256").read_text(encoding="utf-8").splitlines()
    for line in entries:
        expected, name = line.split("  ", 1)
        if hashlib.sha256((work / name).read_bytes()).hexdigest() != expected:
            raise SystemExit(f"Manifest mismatch: {name}")
    print(f"{PAGE} SHA-256 {hashlib.sha256(html).hexdigest()}", flush=True)
    print(f"Verified {len(entries)} checksums and three embedded GLBs", flush=True)
    subprocess.run(["node", "sweep094.mjs"], cwd=work, check=True)
    return html


def browser_tests(work, html):
    # Cloud Chromium restricts file://. Serve only the rebuilt HTML on loopback.
    class PageHandler(BaseHTTPRequestHandler):
        def do_GET(self):
            if self.path == "/favicon.ico":
                self.send_response(204)
                self.end_headers()
            elif self.path == "/" + PAGE:
                self.send_response(200)
                self.send_header("Content-Type", "text/html; charset=utf-8")
                self.send_header("Content-Length", str(len(html)))
                self.end_headers()
                self.wfile.write(html)
            else:
                self.send_error(404)

    with ThreadingHTTPServer(("127.0.0.1", 0), PageHandler) as server:
        url = f"http://127.0.0.1:{server.server_port}/{PAGE}"
        thread = Thread(target=server.serve_forever, daemon=True)
        thread.start()
        try:
            for name in ("test094.py", "route094.py"):
                # Change only the navigation target in the disposable test copy.
                script = work / name
                code = script.read_text(encoding="utf-8")
                target = f"Path('out/{PAGE}').resolve().as_uri()"
                if code.count(target) != 1:
                    raise SystemExit(f"Review the navigation target in {name}")
                script.write_text(code.replace(target, repr(url)), encoding="utf-8")
                subprocess.run([sys.executable, "-Bu", name], cwd=work, check=True, timeout=300)
        finally:
            server.shutdown()
            thread.join()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--browser", action="store_true", help="also run Chromium via Playwright")
    args = parser.parse_args()
    if not (VIEWER / "node_modules").is_dir():
        parser.error("Run npm ci in viewer/ first")
    with tempfile.TemporaryDirectory(prefix="railway-viewer-") as tmp:
        folder = Path(tmp) / "viewer"
        page = verify_build(folder)
        if args.browser:
            browser_tests(folder, page)
    print("PASS: Viewer v0.9.4" + (" with browser tests" if args.browser else " build and sweep"))
