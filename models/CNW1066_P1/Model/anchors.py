import bpy,bmesh
from mathutils.bvhtree import BVHTree
from mathutils import Vector
dg=bpy.context.evaluated_depsgraph_get()
items=[]
for obj in bpy.context.scene.objects:
 if obj.type!='MESH':continue
 o=obj.evaluated_get(dg);bm=bmesh.new();bm.from_mesh(o.data);bm.transform(o.matrix_world)
 left=set(bm.faces)
 while left:
  stack=[left.pop()];chunk=[]
  while stack:
   f=stack.pop();chunk.append(f)
   for e in f.edges:
    for q in e.link_faces:
     if q in left:stack.append(q);left.remove(q)
  vs=list({v for f in chunk for v in f.verts});idx={v:i for i,v in enumerate(vs)}
  tr=BVHTree.FromPolygons([v.co for v in vs],[[idx[v] for v in f.verts] for f in chunk])
  items.append((obj.name,tr,sum([v.co for v in vs],Vector())/len(vs),bool(obj.get('stage'))))
 bm.free()
attached=[tr for name,tr,pos,new in items if not new];todo=[q for q in items if q[-1]]
while True:
 rem=[]
 for item in todo:
  if any(item[1].overlap(t) for t in attached):attached.append(item[1])
  else:rem.append(item)
 if len(rem)==len(todo):break
 todo=rem
print('UNATTACHED',len(rem),[(x[0],tuple(round(y,3) for y in x[2])) for x in rem[:12]])
