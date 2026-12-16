"""Read-only verification of the first local extraction. Python 3.8+, no installs."""
from pathlib import Path
import base64, hashlib, json, struct, sys

ROOT = Path(__file__).resolve().parents[1]
def check():
    errors = []
    count = 0
    for line in (ROOT / 'MIGRATION.sha256').read_text(encoding='utf-8').splitlines():
        key, rel = line.split('  ', 1)
        f = (ROOT / rel).resolve()
        if ROOT not in f.parents or not f.is_file():
            errors.append('Missing or outside project: ' + rel)
            continue
        digest = hashlib.sha256()
        with f.open('rb') as handle:
            for chunk in iter(lambda: handle.read(1024*1024), b''):
                digest.update(chunk)
        if key != digest.hexdigest():
            errors.append('Changed: ' + rel)
        count += 1
    print('Snapshot files read:',count)
    for msg in errors:
        print(msg)
    if errors or not count:
        print('Snapshot differs. After development, intentional changes are expected.')
        return 1
    out = ROOT / 'viewer/out'
    page = (out / 'RailwayViewer_v0.9.4.html').read_bytes()
    for rel in ['CNW1066_P1/Model/CNW1066_R12.glb','GG1_P253/release/PRR_GG1_4935_P253.glb','RX00/out/TestLocomotive.glb']:
        source = ROOT / 'models' / rel
        raw = source.read_bytes()
        magic,v,n,js,typ = struct.unpack_from('<4sIII4s',raw)
        if (magic,v,n,typ) != (b'glTF',2,len(raw),b'JSON') or raw != (out / source.name).read_bytes() or base64.b64encode(raw) not in page:
            print('Model mismatch:',rel)
            return 1
        meta = json.loads(raw[20:20+js].decode('utf-8'))
        print(source.name, 'nodes',len(meta['nodes']),'materials',len(meta.get('materials',[])),'embedded OK')
    print('PASS: migration snapshot and three Viewer models match.')
    return 0

if __name__ == '__main__':
    sys.exit(check())
