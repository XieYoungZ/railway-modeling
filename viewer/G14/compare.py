"""Compare pre-existing GLB nodes and actual primitive data, using P252 GLB as argument."""
from pathlib import Path
import struct,json,hashlib,sys,base64
def parse(path):
 b=path.read_bytes();end=20+struct.unpack_from('<I',b,12)[0];g=json.loads(b[20:end]);buf=b[end+8:]
 def payload(i):
  v=g['bufferViews'][i];a=v.get('byteOffset',0);return buf[a:a+v['byteLength']]
 def prim(a):
  v=g['accessors'][a];assert v.get('byteOffset',0)==0
  return (v['count'],v['componentType'],hashlib.sha256(payload(v['bufferView'])).hexdigest())
 data={}
 for n in g['nodes']:
  meshes=[]
  if 'mesh' in n:
   for p in g['meshes'][n['mesh']]['primitives']:
    meshes.append((g['materials'][p['material']]['name'],prim(p['indices']),{k:prim(v) for k,v in p['attributes'].items()}))
  data[n['name']]=(meshes,[n.get(k) for k in ['translation','scale','rotation','matrix']])
 return data,[hashlib.sha256(payload(i['bufferView'])).hexdigest() for i in g['images']]
d=Path(__file__).resolve().parent.parent/'out'
a,x=parse(Path(sys.argv[1]));b,y=parse(d/'PRR_GG1_4935_P253.glb')
changes=[k for k in a if a[k]!=b.get(k)]
print('Existing nodes with mesh or transform delta:',changes[:10],len(changes),'textures identical:',x==y)
print('New:',sorted(set(b)-set(a)))
assert not changes and x==y and len(b)-len(a)==10
html=(d/'RailwayViewer_v0.8.5.html').read_bytes()
for f in d.glob('*.glb'):assert base64.b64encode(f.read_bytes()) in html
print('PASS')
