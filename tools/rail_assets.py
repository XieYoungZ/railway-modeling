"""Validate source assets without importing Godot or changing the checkout."""
import hashlib
import json
import math
from pathlib import Path
import re
import struct

ROOT = Path(__file__).resolve().parents[1]


def read_glb_nodes(path):
    with path.open('rb') as stream:
        magic, version, size, length, kind = struct.unpack('<4sIII4s', stream.read(20))
        if (magic, version, size, kind) != (b'glTF', 2, path.stat().st_size, b'JSON') or length > size - 20:
            raise ValueError(f'{path}: expected a GLB 2.0 JSON chunk')
        nodes = json.loads(stream.read(length))['nodes']
    return [node.get('name') for node in nodes]


def validate(vehicle, directory):
    if type(vehicle.get('schema_version')) is not int or vehicle['schema_version'] != 1:
        raise ValueError(f'{directory}: unsupported schema_version')
    for field in ('id', 'revision', 'name', 'label', 'model'):
        if not isinstance(vehicle.get(field), str) or not vehicle[field].strip():
            raise ValueError(f'{directory}: missing {field}')
    if not re.fullmatch('[a-z][a-z0-9_]*', vehicle['id']) or vehicle['id'] != directory.name:
        raise ValueError(f'{directory}: invalid vehicle id')
    for field in ('max_speed_kmh', 'gauge_mm', 'coupler_span_m', 'coupler_height_m'):
        value = vehicle.get(field)
        if type(value) not in (int, float) or not math.isfinite(value) or value <= 0:
            raise ValueError(f'{directory}: invalid {field}')
    wheels = vehicle.get('wheelsets')
    if (not isinstance(wheels, list) or not wheels
            or not all(isinstance(w, str) and w.strip() for w in wheels)
            or len(set(wheels)) != len(wheels)):
        raise ValueError(f'{directory}: invalid wheelsets')


def catalog(root=ROOT):
    assets = root / 'assets'
    checksums = {}
    for row in (assets / 'models.sha256').read_text(encoding='utf-8').splitlines():
        digest, path = row.split(maxsplit=1)
        if path in checksums or not re.fullmatch('[0-9a-f]{64}', digest):
            raise ValueError(f'Invalid or duplicate checksum: {path}')
        checksums[path] = digest
    result = {}
    for manifest in sorted((assets / 'rolling_stock').glob('*/*/vehicle.json')):
        vehicle = json.loads(manifest.read_text(encoding='utf-8'))
        validate(vehicle, manifest.parent)
        key, model = vehicle['id'], vehicle['model']
        if key in result:
            raise ValueError(f'Duplicate vehicle id: {key}')
        path = (root / model).resolve()
        if (root not in path.parents or path.suffix != '.glb'
                or path.relative_to(root).as_posix() != model or model not in checksums):
            raise ValueError(f'{key}: unexpected model path {model}')
        if hashlib.sha256(path.read_bytes()).hexdigest() != checksums[model]:
            raise ValueError(f'{key}: source hash mismatch')
        nodes = read_glb_nodes(path)
        for node in ['Coupling_Point_A', 'Coupling_Point_B', *vehicle['wheelsets']]:
            if nodes.count(node) != 1:
                raise ValueError(f'{key}: missing or ambiguous GLB node {node}')
        result[key] = vehicle
    if not result:
        raise ValueError('No vehicle manifests found')
    return result


if __name__ == '__main__':
    for entry in catalog().values():
        print('OK', entry['id'], entry['revision'], entry['model'])
