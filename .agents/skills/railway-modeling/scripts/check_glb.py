"""Read-only GLB 2 inventory. --gg1 checks the straight PRR4935 export contract."""
import argparse
import json
import math
import struct
from pathlib import Path

def require(ok, reason):
    if not ok:
        raise ValueError(reason)

def read(path):
    with path.open('rb') as f:
        magic, version, size, length, kind = struct.unpack('<4sIII4s', f.read(20))
        require((magic, version, kind) == (b'glTF', 2, b'JSON'), 'Expected a GLB 2 JSON header')
        require(size == path.stat().st_size and 20 + length <= size, 'Invalid file length')
        return json.loads(f.read(length))

def inspect(g, gg1=False):
    nodes = g['nodes']
    roots = g['scenes'][g.get('scene',0)]['nodes']
    names, parents, radii = {}, {}, {}
    tris = 0
    stack = [(i,None) for i in roots]
    while stack:
        i, parent = stack.pop()
        require(i not in parents and 0 <= i < len(nodes), 'Repeated or invalid scene node')
        parents[i] = parent
        n = nodes[i]
        name = n.get('name','')
        names.setdefault(name,[]).append(i)
        stack.extend((j,i) for j in n.get('children',[]))
        if 'radius_m' in n.get('extras',{}):
            r = n['extras']['radius_m']
            require(type(r) in (int,float) and math.isfinite(r) and r>0, 'Bad radius_m on '+name)
            radii[i] = r
        if 'mesh' in n:
            for p in g['meshes'][n['mesh']]['primitives']:
                count = g['accessors'][p.get('indices',p['attributes']['POSITION'])]['count']
                mode = p.get('mode',4)
                if mode==4:
                    require(count%3==0,'Incomplete triangle on '+name)
                    tris += count//3
                elif mode in (5,6):
                    tris += max(0,count-2)
    print(json.dumps(dict(roots=[nodes[i].get('name') for i in roots],nodes=len(parents),
                          triangles=tris,radius_nodes=len(radii),images=len(g.get('images',[])))))
    if not gg1:
        return
    def one(name):
        ids=names.get(name,[])
        require(len(ids)==1,'Expected exactly one '+name)
        return ids[0]
    require(roots==[one('PRR4935')], 'Unexpected GG1 scene roots')
    one('Body')
    require(len(radii)==10,'Expected 10 wheelsets')
    for end,sign in [('A',1),('B',-1)]:
        for key in ['Lamp','Shoe','Pantograph','Coupling_Point_']:
            one(key+end)
        for arm in ['Upper','Lower']:
            for side in 'LR':
                one(arm+end+side)
        frame,pilot=one('Frame'+end),one('Pilot'+end)
        require(parents[pilot]==frame,'Pilot parent '+end)
        def check_translation(i,xyz):
            n=nodes[i]
            require('matrix' not in n and math.dist(n.get('translation',[0,0,0]),xyz)<1e-5,
                    'Review local translation '+n['name'])
        check_translation(pilot,[sign*9.2964,0,0])
        for role,parent,xs,r in [('D',frame,[1.524,3.6068,5.6896],.7239),
                                 ('P',pilot,[-1.2192,1.2192],.4572)]:
            for j,x in enumerate(xs):
                name=f'Axle{end}{role}{j}'
                i=one(name)
                require(parents[i]==parent and abs(radii.get(i,0)-r)<1e-5,'Parent or radius '+name)
                check_translation(i,[sign*x,r,0])
    print('PRR4935 local node checks passed')

if __name__=='__main__':
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('file',type=Path)
    ap.add_argument('--gg1',action='store_true')
    args=ap.parse_args()
    try:
        inspect(read(args.file),args.gg1)
    except (OSError,ValueError,TypeError,IndexError,KeyError,struct.error) as exc:
        ap.error(str(exc))
