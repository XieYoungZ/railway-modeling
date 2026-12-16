"""Conservative continuous separation certificate for revised equipment only.
All Frame-local points have |Δx| <= (1-cos 9°)|x|+sin 9°|y|, and similarly
in y. Enclose rolling parts in full disks before applying the yaw bound.
"""
import bpy,math,json,numpy as np
from pathlib import Path
P=Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(P/'Model/CNW1066_R24.glb'))
obs=bpy.context.scene.objects
bpy.context.view_layer.update()
def vertices(o):
 return np.array([o.matrix_world@v.co for v in o.data.vertices])
def sweep(o,fr):
 pts=vertices(o)
 if o.parent!=fr:
  assert o.parent.parent==fr and 'radius_m' in o.parent
  cx,cy,cz=o.parent.matrix_world.translation
  radius=np.max(np.hypot(pts[:,0]-cx,pts[:,2]-cz))
  pts=np.array([[cx+a*radius,y,cz+b*radius] for a in (-1,1) for b in (-1,1) for y in [min(pts[:,1]),max(pts[:,1])]])
 x,y,z=np.abs(pts-fr.matrix_world.translation[:]).T
 u=math.sin(math.radians(9))
 v=1-math.cos(math.radians(9))
 delta=np.stack((x*v+y*u,y*v+x*u,np.zeros_like(x)),axis=1)
 return (pts-delta).min(axis=0),(pts+delta).max(axis=0)
# Each member of the restored lower equipment carries its stage metadata.
xs=[q for q in obs['Chassis'].children if q.get('stage')=='R23']
assert len(xs)==62
for end in 'AB':
 fr=obs['Frame'+end]
 moving=[(o,sweep(o,fr)) for o in fr.children_recursive if o.type=='MESH']
 report=[]
 for q in xs:
  pts=vertices(q)
  tris=pts[np.array([tuple(f.vertices) for f in q.data.polygons])]
  lo=tris.min(axis=1);hi=tris.max(axis=1)
  for o,(a,b) in moving:
   sep=np.maximum(a-hi,lo-b).max(axis=1).min()
   report.append((float(sep*1000),q.name,o.name))
 print('BOUND',end,'pairs',len(report),'minimum lower bound in mm',min(report),'unresolved',sum(v[0]<=0 for v in report))
 print('SMALLEST',sorted(report)[:7])
 assert min(report)[0]>0
