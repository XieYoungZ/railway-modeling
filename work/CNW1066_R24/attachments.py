"""Touch graph for individual solid islands, in the exported candidate."""
import bpy,collections,os
from pathlib import Path
from mathutils.bvhtree import BVHTree
P=Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(P/('Model/CNW1066_'+os.getenv('CHECK_REV','R24')+'.glb')))
obs=bpy.context.scene.objects
V=[]; F=[];owner=[];names=[];centers=[]
anchors=set()
for obj in [*obs['Body'].children,*obs['Chassis'].children,*obs['PilotA'].children,*obs['PilotB'].children,*obs['FrameA'].children,*obs['FrameB'].children]:
 if obj.type!='MESH':continue
 m=obj.data
 vs=[obj.matrix_world@v.co for v in m.vertices]
 parent=list(range(len(vs)))
 def find(i):
  while i!=parent[i]:
   parent[i]=parent[parent[i]];i=parent[i]
  return i
 same={}
 for i,v in enumerate(vs):parent[i]=same.setdefault(tuple(v),i)
 for e in m.edges:
  a,b=e.vertices;parent[find(a)]=find(b)
 island={}
 for face in m.polygons:
  k=find(face.vertices[0])
  if k not in island:
   island[k]=len(names);names.append(obj.name);centers.append(tuple(round(a,4) for a in vs[k]))
   if obj.name in ('Pilot_plate_A','Pilot_plate_B','Walkway','Underframe','Cab','Hood_A','Hood_B','Roof_Cab','Cast_AL','Cast_AR','Cast_BL','Cast_BR','Bolster_A','Bolster_B'):anchors.add(island[k])
  owner.append(island[k]);F.append(tuple(len(V)+i for i in face.vertices))
 V.extend(vs)
tree=BVHTree.FromPolygons(V,F,all_triangles=True,epsilon=1e-6)
link=collections.defaultdict(set)
for a,b in tree.overlap(tree):
 i,j=owner[a],owner[b]
 if i!=j:link[i].add(j);link[j].add(i)
seen=set(anchors);q=list(seen)
for a in q:
 for b in link[a]-seen:
  q.append(b);seen.add(b)
missing=set(range(len(names)))-seen
print("ISLANDS",len(names),"unconnected",collections.Counter(names[a] for a in missing))
for a in sorted(missing)[:24]:print("CHECK",names[a],centers[a])
