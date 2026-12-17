"""Bundle a Godot 4.7.2 single-thread Web export for file://, with no web server."""
import base64
import gzip
import json
import sys
from pathlib import Path

root = Path(sys.argv[1])
dst = Path(sys.argv[2])
assets = Path(__file__).parent / 'assets'
html = (root/'index.html').read_text()
engine = (root/'index.js').read_text()
assert 'const GODOT_THREADS_ENABLED = false;' in html
assert engine.count("return fetch(file).then(") == 1 and '</script' not in engine.lower()

def encode(data):
    return base64.b64encode(data).decode('ascii')

data = {key: encode(gzip.compress((root/key).read_bytes(), compresslevel=6, mtime=0))
        for key in ('index.wasm','index.pck')}
loader = 'const compressed = ' + json.dumps(data) + ';\n' + """
async function embeddedFile(name) {
    const bytes = Uint8Array.from(atob(compressed[name]), c => c.charCodeAt(0));
    const body = new Blob([bytes]).stream().pipeThrough(new DecompressionStream("gzip"));
    const type = name.endsWith(".wasm") ? "application/wasm" : "application/octet-stream";
    return new Response(body, {headers: {"Content-Type": type}});
}
"""
engine = engine.replace('return fetch(file).then(', 'return embeddedFile(file).then(')
# The single-file player uses the same IndexedDB mount as Godot. Serialize
# our explicit post-save flush with frame-driven engine syncs. No parallel
# FS.syncfs calls, and the game can distinguish a completed write from a
# successful write to the in-memory filesystem.
hook = 'Module["initFS"]=GodotFS.init;'
assert engine.count(hook) == 1
engine = engine.replace(hook, hook + """
const syncDisk = GodotFS.sync;
let diskQueue = Promise.resolve();
GodotFS.sync = () => (diskQueue = diskQueue.then(syncDisk, syncDisk));
globalThis.railwayStorage = {
    pending: false,
    failed: false,
    flush() {
        const write = GodotFS.sync();
        this.latest = write;
        this.pending = true;
        const done = error => {
            if (this.latest !== write) return;
            this.failed = !!error;
            this.pending = false;
        };
        write.then(done, done);
    }
};
""")
for suffix in ['.audio.worklet.js', '.audio.position.worklet.js']:
    token = '`' + '${loadPath}' + suffix + '`'
    assert token in engine
    engine = engine.replace(token, json.dumps('data:text/javascript;base64,'+encode((root/('index'+suffix)).read_bytes())))
for image in ['index.png','index.icon.png','index.apple-touch-icon.png']:
    html = html.replace('"'+image+'"', '"data:image/png;base64,'+encode((root/image).read_bytes())+'"')
html = html.replace('lang="en"', 'lang="zh-CN"').replace('<progress id="status-progress">',
    '<div style="font:600 22px system-ui;color:#242829">Railway Simulator　·　微缩铁路沙盘</div><progress style="accent-color:#f4b458" id="status-progress">')
html = html.replace('<script src="index.js"></script>', '<script>'+loader+engine+'\n</script>')
licenses = '\n'.join((assets/name).read_text() for name in ('Godot-LICENSE.txt','OFL.txt','Barlow-OFL.txt'))
html = html.replace('</head>','<script type="text/plain" id="licenses">'+licenses+'</script></head>')
dst.write_text(html)
print(dst, dst.stat().st_size)
