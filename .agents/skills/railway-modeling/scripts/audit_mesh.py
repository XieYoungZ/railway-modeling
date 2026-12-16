"""Read-only GLB triangle inventory and targeted mesh checks. Python 3 + NumPy."""
import argparse
from collections import Counter
import json
from pathlib import Path
import struct

import numpy as np
from check_glb import read, require


def inventory(g, depth, targets):
    nodes = g['nodes']
    roots = g['scenes'][g.get('scene', 0)]['nodes']
    stack = [(i, ()) for i in roots]
    used, unique, selected, groups = set(), {}, [], Counter()
    matches = Counter()
    while stack:
        i, path = stack.pop()
        require(0 <= i < len(nodes) and i not in used, 'invalid scene hierarchy')
        used.add(i)
        n = nodes[i]
        name = n.get('name') or '#' + str(i)
        path += (name,)
        matches[name] += 1
        stack.extend((j, path) for j in n.get('children', []))
        if 'mesh' not in n:
            continue
        require('EXT_mesh_gpu_instancing' not in n.get('extensions', {}), 'GPU instances unsupported')
        key = n['mesh']
        primitives = g['meshes'][key]['primitives']
        count = 0
        for p in primitives:
            require(p.get('mode', 4) == 4, 'expected TRIANGLES at ' + name)
            amount = g['accessors'][p.get('indices', p['attributes']['POSITION'])]['count']
            require(amount > 0 and amount % 3 == 0, 'invalid triangle count')
            count += amount // 3
        groups['/'.join(path[:depth])] += count
        unique[key] = count
        if not targets or targets.intersection(path):
            selected.append((name, primitives))
    for name in targets:
        require(matches[name] == 1, 'missing or ambiguous target ' + name)
    require(selected, 'no selected meshes')
    return dict(nodes=len(used), materials=len(g.get('materials', [])),
                triangles=sum(groups.values()), unique_mesh_triangles=sum(unique.values()),
                groups=dict(groups.most_common())), selected


def accessor(g, data, index, indices=False):
    a = g['accessors'][index]
    require('sparse' not in a and not a.get('normalized'), 'sparse/normalized accessor unsupported')
    view = g['bufferViews'][a['bufferView']]
    require(view['buffer'] == 0 and 'EXT_meshopt_compression' not in view.get('extensions', {}),
            'requires an uncompressed embedded buffer')
    kind = a['componentType']
    require((kind in (5121, 5123, 5125) and a['type'] == 'SCALAR') if indices
            else (kind == 5126 and a['type'] == 'VEC3'), 'unsupported accessor format')
    dtype = np.dtype({5121:'u1', 5123:'<u2', 5125:'<u4', 5126:'<f4'}[kind])
    width = 1 if indices else 3
    size = width * dtype.itemsize
    stride = view.get('byteStride', size)
    offset, start, n = a.get('byteOffset', 0), view.get('byteOffset', 0), a['count']
    require(n > 0 and stride >= size and min(start, offset) >= 0 and
            offset + (n-1)*stride + size <= view['byteLength'] and
            start + view['byteLength'] <= len(data), 'invalid accessor bounds')
    return np.ndarray((n, width), dtype=dtype, buffer=data, offset=start+offset,
                      strides=(stride, dtype.itemsize))


def audit(g, data, name, parts, args):
    stats = Counter()
    edges = Counter()
    examples = []
    for part, p in enumerate(parts):
        attrs = p['attributes']
        require('KHR_draco_mesh_compression' not in p.get('extensions', {}), 'Draco unsupported')
        v = accessor(g, data, attrs['POSITION']).astype(float)
        idx = (accessor(g, data, p['indices'], True) if 'indices' in p
               else np.arange(len(v))).reshape(-1, 3)
        require(np.isfinite(v).all() and idx.max() < len(v), 'bad positions or indices')
        t = v[idx]
        c = np.cross(t[:,1]-t[:,0], t[:,2]-t[:,0])
        area2 = np.linalg.norm(c, axis=1)
        stats['triangles'] += len(t)
        valid = area2 > 2*args.min_area
        stats['degenerate'] += int((~valid).sum())
        stats['zero_area'] += int((area2 == 0).sum())
        if 'NORMAL' in attrs:
            n = accessor(g, data, attrs['NORMAL'])
            require(n.shape == v.shape and np.isfinite(n).all(), 'bad normals')
            dots = (n[idx]*c[:,None,:]).sum(2)
            stats['normal_conflicts'] += int((valid & (dots<=0).any(1)).sum())
            stats['all_opposed'] += int((valid & (dots<0).all(1)).sum())
        else:
            stats['without_normals'] += len(t)
        if args.plane:
            axis, value = args.plane
            i = 'XYZ'.index(axis[1])
            mask = (abs(t[:,:,i]-float(value)) <= args.tol).all(1)
            wrong = mask & (c[:,i]*(1 if axis[0]=='+' else -1) <= 0)
            stats['plane_faces'] += int(mask.sum())
            stats['reversed'] += int(wrong.sum())
            examples.extend([part,int(k)] for k in np.flatnonzero(wrong)[:5])
        if args.closed:
            for tri in t:
                a,b,d = map(tuple,tri)
                edges.update(((a,b),(b,d),(d,a)))
    if args.closed:
        stats['unpaired_or_multiple'] = sum(k!=1 or edges[b,a]!=1 for (a,b),k in edges.items())
    bad = any(stats[k] for k in ('degenerate','all_opposed','unpaired_or_multiple','reversed'))
    bad |= bool(args.strict_normals and (stats['normal_conflicts'] or stats['without_normals']))
    bad |= bool(args.plane and not stats['plane_faces'])
    if args.expect is not None:
        bad |= stats['plane_faces'] != args.expect
    return dict(node=name, **stats, reversed_examples=examples[:5], failed=bad)


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('file',type=Path)
    ap.add_argument('--depth',type=int,default=2)
    ap.add_argument('--node',action='append',default=[])
    ap.add_argument('--geometry',action='store_true')
    ap.add_argument('--strict-normals',action='store_true')
    ap.add_argument('--closed',action='store_true')
    ap.add_argument('--plane',nargs=2,metavar=('SIGNED_AXIS','COORD'))
    ap.add_argument('--expect',type=int)
    ap.add_argument('--tol',type=float,default=1e-6)
    ap.add_argument('--min-area',type=float,default=1e-12)
    args = ap.parse_args()
    try:
        require(args.depth>0 and args.tol>=0 and args.min_area>=0,'invalid depth or tolerance')
        require(args.expect is None or (args.plane and args.expect>0),'--expect needs --plane and positive count')
        if args.plane:
            axis = args.plane[0].upper()
            if len(axis)==2 and axis[1] in "+-": axis=axis[::-1]
            require(axis in ('+X','-X','+Y','-Y','+Z','-Z') and args.node,'specify --node and signed axis')
            args.plane[0]=axis
        g=read(args.file)
        info,meshes=inventory(g,args.depth,set(args.node))
        report={'inventory': info}
        if args.geometry or args.strict_normals or args.closed or args.plane or args.node:
            require('uri' not in g['buffers'][0],'external data unsupported')
            with args.file.open('rb') as f:
                f.seek(12)
                f.seek(20+struct.unpack('<I',f.read(4))[0])
                length,kind=struct.unpack('<I4s',f.read(8))
                require(kind==b'BIN\0' and f.tell()+length<=args.file.stat().st_size,'missing BIN')
                data=f.read(length)
            report['meshes']=[audit(g,data,n,p,args) for n,p in meshes]
        print(json.dumps(report,ensure_ascii=False))
        return int(any(m['failed'] for m in report.get('meshes',[])))
    except (OSError,ValueError,IndexError,KeyError,TypeError,struct.error) as exc:
        ap.error(str(exc))


if __name__=='__main__':
    raise SystemExit(main())
