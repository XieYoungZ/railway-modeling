"""Verify shared stock, then stage the specific vehicles supported by GD04."""
import json
from pathlib import Path
import shutil
import sys

ROOT = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT.parent / 'tools'))
from rail_assets import catalog

# Preserve the prototype's keyboard shortcuts and motion rig indices.
GD04 = ('cnw_1066', 'prr_4935')


def prepare(root=ROOT):
    stock = catalog(root.parent)
    local = root / 'assets'
    copies = {}
    entries = []
    for key in GD04:
        vehicle = stock[key]
        source = root.parent / vehicle['model']
        dest = local / source.name
        if dest.name.lower() in copies:
            raise ValueError(f'Conflicting asset name: {dest.name}')
        if dest.exists() and dest.read_bytes() != source.read_bytes():
            raise ValueError(f'Unrecognized local model, refusing to overwrite: {dest}')
        copies[dest.name.lower()] = (source, dest)
        entries.append(dict(vehicle, model='res://assets/' + dest.name))

    for source, dest in copies.values():
        if not dest.exists():
            shutil.copyfile(source, dest)
        print('OK', dest.name)
    shutil.copyfile(root.parent / "assets/tracks/kato_unitrack.json", local / "tracks.json")
    (local / 'stock.json').write_text(json.dumps(entries, indent=2) + '\n', encoding='utf-8')


if __name__ == '__main__':
    prepare()
