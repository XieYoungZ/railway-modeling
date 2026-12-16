"""Check neutral mated end geometry. No assumptions about lock or hose dynamics."""
import bpy,itertools
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from pathlib import Path
P=Path(__file__).resolve().parent
def test(f):
 if f.suffix=='.blend':
  bpy.ops.wm.open_mainfile(filepath=str(f),load_ui=False,use_scripts=False)
 else:
  bpy.ops.wm.read_factory_settings(use_empty=True)
  bpy.ops.import_scene.gltf(filepath=str(f))
 bpy.context.view_layer.update()
 obs=bpy.context.scene.objects;dg=bpy.context.evaluated_depsgraph_get()
 def pack(a,side):
  origin=obs['Coupling_Point_'+a].matrix_world.translation
  sign=(1 if a=='A' else -1)*side
  trees={}
  for name in ('Pilot'+a,'Coupler_'+a):
   for o in obs[name].children_recursive:
    if o.type!='MESH':continue
    obj=o.evaluated_get(dg)
    vs=[obj.matrix_world@v.co-origin for v in obj.data.vertices]
    vs=[Vector((sign*x,sign*y,z)) for x,y,z in vs]
    trees[o.name]=(vs,BVHTree.FromPolygons(vs,[tuple(p.vertices) for p in obj.data.polygons]))
  return trees
 for a,b in itertools.product('AB',repeat=2):
  l=pack(a,1);r=pack(b,-1)
  clashes=[(k,j) for k,(_,t) in l.items() for j,(_,v) in r.items() if t.overlap(v)]
  assert not clashes,(a,b,clashes)
  def fittings(data):
   return [(pts,t) for k,(pts,t) in data.items() if k.startswith(('TrainHose_','HoseFerrules_','Gladhand_','AngleCock_','BrakePipe_'))]
  assert len(fittings(l))==len(fittings(r))==5
  gap=min(t.find_nearest(pt)[3] for pts,_ in fittings(l) for pt in pts for _,t in r.values())
  assert gap>0
  print('PAIR',f.name,a,b,len(l)*len(r),'overlaps',len(clashes),'air vertex to opposite surfaces mm',round(1000*gap,3))
for ext in ('blend','glb'):test(P/'Model'/('CNW1066_R24.'+ext))
