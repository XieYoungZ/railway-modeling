import sys,json,struct,hashlib,collections
from pathlib import Path
import numpy as np
def load(file):
 f=open(file,'rb');f.seek(12);n=struct.unpack('<II',f.read(8))[0];g=json.loads(f.read(n));f.read(8);b=f.read()
 def raw(i):
  v=g['bufferViews'][i];p=v.get('byteOffset',0);return b[p:p+v['byteLength']]
 def read(i):
  a=g['accessors'][i];return np.frombuffer(raw(a['bufferView']),{5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}[a['componentType']],offset=a.get('byteOffset',0)).reshape(a['count'],-1)
 tri={};uvs={}
 for node in g['nodes']:
  if 'mesh' not in node:continue
  key=node['name'];xyz=[]
  for p in g['meshes'][node['mesh']]['primitives']:
   attrs=p['attributes'];pts=read(attrs['POSITION']);idx=read(p['indices']).flatten()
   xyz.extend(tuple(t.flatten()) for t in pts[idx].reshape(-1,3,3))
   if 'baseColorTexture' in g['materials'][p['material']]['pbrMetallicRoughness']:
    uv=read(attrs['TEXCOORD_0']);assert np.all(np.isfinite(uv)) and uv.min()>=0 and uv.max()<=1
    uvs[key]=[float(uv.min()),float(uv.max())]
  tri[key]=sorted(xyz)
 print(file,len(g['nodes']),len(g['materials']),sum(map(len,tri.values())),uvs)
 if uvs:
  assert len(g['images'])==1 and set(uvs)=={'BoardGlass','Hood_A','Hood_B','Cab','Doors'}
  data=raw(g['images'][0]['bufferView']);assert data==Path('CNW1066_Atlas.png').read_bytes()
  print('PNG identical',hashlib.sha256(data).hexdigest())
 return tri,{x['name']:{k:x.get(k) for k in ('translation','rotation','scale','matrix')} for x in g['nodes']}
a,t=load(sys.argv[1]);b,u=load('CNW1066_R12.glb')
assert t==u
assert a==b,[k for k in a if a[k]!=b[k]]
print('All node transforms and triangle positions match R11')
