"""Private preview, retaining the R24 Studio service and optional earlier A/B page."""
import gzip
import sys
from build import CAR, OUTPUT, ROOT, PROJECT

studio = CAR / 'preview/studio/rs04'
sys.path.insert(0, str(studio))
from preview import Preview, ThreadingHTTPServer

def add(page, routes):
    raw = page.read_bytes()
    pair = raw, gzip.compress(raw, compresslevel=3)
    for route in routes + ['/' + page.name]:
        Preview.pages[route] = pair

if __name__ == '__main__':
    Preview.pages = {}
    add(OUTPUT, ['/', '/viewer/', '/index.html'])
    add(studio / 'RailwayStudio_v0.4.0.html', ['/studio/', '/RailwayStudio_v0.4.0_CNW1066_R24.html'])
    comparison = ROOT / PROJECT / 'CNW1066_R23_R24.html'
    if comparison.is_file():
        add(comparison, ['/compare/'])
    ThreadingHTTPServer(('0.0.0.0', 3000), Preview).serve_forever()
