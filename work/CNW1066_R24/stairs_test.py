"""Check the actual exported solid geometry at all four entrances."""
from pathlib import Path
import bpy,json
from mathutils import Vector
P=Path(__file__).resolve().parent
def inspect(file):
 if file.suffix=='.glb':
  bpy.ops.wm.read_factory_settings(use_empty=True)
  bpy.ops.import_scene.gltf(filepath=str(file))
 else:bpy.ops.wm.open_mainfile(filepath=str(file),load_ui=False,use_scripts=False)
 bpy.context.view_layer.update()
 sc=bpy.context.scene
 dg=bpy.context.evaluated_depsgraph_get()
 def cast(origin,direction,length):
  hit,pt,norm,face,obj,mat=sc.ray_cast(dg,Vector(origin),Vector(direction),distance=length)
  return (obj.name,pt.z) if hit else (None,None)
 results=[]
 for s,origin in ((1,7.6962),(-1,-7.8486)):
  for t in (-1,1):
   for j in range(4):
    y=.95+j*.13;z=1.5494-.273*(j+1)
    for i in range(-7,8):
     x=origin-s*(.5325+i*.033)
     # From above, the entry must be open to a tread and a separate nosing.
     for dy,part,offset in ((.043,'StepGrate',.0225),(.098,'Edges',.0235)):
      obj,level=cast((x,t*(y+dy),3),(0,0,-1),3)
      assert obj==part and abs(level-z-offset)<1e-5,(x,y,j,obj,level)
     # At 0.11 m above each level, approach from the vehicle side.
     hit,_=cast((x,t*1.72,z+.11),(0,-t,0),1.72-y)
     assert hit is None,(s,t,i,j,hit)
     results.append((s,t,i,j))
   # Ensure a deck landing just inboard of the uppermost step.
   name,h=cast((origin-s*.5325,t*.795,2.1),(0,0,-1),.7)
   assert name=='Walkway' and abs(h-1.5494)<1e-5,(s,t,name,h)
 print('PASS',file.name,len(results),'stations',len(results)*3+4,'rays')
for ext in ('.blend','.glb'):inspect(P/'Model'/('CNW1066_R24'+ext))
