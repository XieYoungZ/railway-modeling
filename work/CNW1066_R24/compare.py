"""R24 material/atlas regression against the unmodified R23 candidate."""
import hashlib,json,struct
from pathlib import Path
import numpy as np
P=Path(__file__).resolve().parent/'Model'
def inspect(rev):
 path=P/f'CNW1066_R{rev}.glb'
 raw=path.read_bytes()
 n,=struct.unpack_from('<I',raw,12)
 g=json.loads(raw[20:20+n]);data=memoryview(raw)[28+n:]
 def view(i):
  d=g['bufferViews'][i];off=d.get('byteOffset',0)
  return data[off:off+d['byteLength']]
 def read(i):
  d=g['accessors'][i]
  a=np.frombuffer(view(d['bufferView']),{5121:'u1',5123:'<u2',5125:'<u4',5126:'<f4'}[d['componentType']],offset=d.get('byteOffset',0))
  return a.reshape(d['count'],-1)
 assert len(g['images'])==1
 png=bytes(view(g['images'][0]['bufferView']))
 assert png==(P/('CNW1066_R24_Atlas.png' if rev==24 else 'CNW1066_Atlas.png')).read_bytes()
 assert struct.unpack_from('>II',png,16)==(4096,2048)
 nodes=g['nodes'];mats=g['materials']
 assert len(nodes)==len(set(o['name'] for o in nodes))==423 and len(mats)==22
 parents={nodes[i]['name']:q['name'] for q in nodes for i in q.get('children',[])}
 state={};geo={};paint={};uvset={};count=0
 for o in nodes:
  key=o['name']
  if key=='CNW1066':
   assert o['extras']['revision']==f'R{rev}' and o['extras']['cab_dx']==0
  state[key]={k:o.get(k) for k in ['matrix','rotation','translation','scale']}
  if 'mesh' not in o:continue
  polys=[]
  for p in g['meshes'][o['mesh']]['primitives']:
   idx=read(p['indices']).ravel();attr=p['attributes']
   pos=read(attr['POSITION'])[idx].reshape(-1,9);count+=len(pos)
   polys.extend(tuple(t) for t in pos)
   m=mats[p['material']];pbr=m['pbrMetallicRoughness']
   if 'baseColorTexture' in pbr:
    uv=read(attr['TEXCOORD_0'])[idx]
    assert np.all(np.isfinite(uv)) and uv.min()>=0 and uv.max()<=1
    uvset[key]=hashlib.sha256(np.hstack([pos.reshape(-1,3),uv]).tobytes()).hexdigest()
    if key=='Cab':
     pts=pos.reshape(-1,3)
     for sign in (1,-1):
      take=(pts[:,2]*sign>1.46)&(np.abs(pts[:,0]+3.735)<.94)
      # Signs in GLB Z are opposite Blender Y. Only wall faces use full UV projection.
      du=4096*uv[take,0]-1638-sign*219*pts[take,0]
      assert np.count_nonzero(abs(du)<.01)>=4
   paint[key]=m['name']
  geo[key]=sorted(polys)
 assert count==167124
 expected={'Cab','Hood_A','Hood_B','Doors','BoardGlass'}
 if rev==24:
  expected.add('SillPad')
  assert all(paint[k]=='Paint • Candy Apple Green' for k in ['CabDoors','Sash','EndRails'])
  for m in mats:
   if m['name'].startswith(('Paint •','Glass •','Gasket •','Roof •')):
    assert m['pbrMetallicRoughness']['metallicFactor']==0
 assert set(uvset)==expected
 print(rev,len(nodes),count,len(mats),'embedded 4096x2048',hashlib.sha256(png).hexdigest(),sorted(uvset))
 return state,parents,geo,uvset
a,b,c,d=inspect(23)
e,f,g,h=inspect(24)
assert (a,b)==(e,f)
assert c==g,[k for k in c if c[k]!=g[k]]
assert all(h[k]==v for k,v in d.items())
print('PASS original 423 transforms, parents, 167124 triangles, five UV sets and both side projections')
