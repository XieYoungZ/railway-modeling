"""Stage the unchanged release models on a fresh checkout. Source ZIP already includes them."""
import hashlib
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parent
for entry in (ROOT / 'models.sha256').read_text().splitlines():
    sha, name = entry.split(maxsplit=1)
    src = ROOT.parent / name
    dest = ROOT / 'assets' / src.name
    if not dest.is_file():
        shutil.copyfile(src, dest)
    if hashlib.sha256(dest.read_bytes()).hexdigest() != sha:
        raise ValueError(f'Unexpected model hash: {dest}')
    print('OK', dest.name, sha)
