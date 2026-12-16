"""Run on P252, save a P253 derivative. Local x=0 at the diaphragm back."""
import bpy as b, bmesh, math
from pathlib import Path
from mathutils import Vector
O=b.data.objects
assert 'AirHorn_A' not in O and 'PRR4935' in O
def obj(name,data,parent,at):
 o=b.data.objects.new(name,data);b.context.scene.collection.objects.link(o)
 o.parent=parent;o.location=at
 return o
class Part:
 def __init__(self,name,parent):
  self.m=b.data.meshes.new(name);self.o=obj(name,self.m,parent,(0,0,0))
  self.bm=bmesh.new()
  for key in ['Enamel trim','Oil black iron','Edge steel','Aged copper','Cast steel','Recess']:
   self.m.materials.append(b.data.materials[key])
 def face(self,vs,mat,k=False):
  f=self.bm.faces.new(vs);f.material_index=mat;f.smooth=k
 def ring(self,profile,n,mat=0,origin=(0,0,0),axis=(1,0,0),closed=False):
  mat=[mat]*len(profile) if isinstance(mat,int) else mat
  u=Vector(axis).normalized();v=u.orthogonal().normalized();w=u.cross(v)
  rings=[[self.bm.verts.new(Vector(origin)+u*x+r*(v*math.cos(j*math.tau/n)+w*math.sin(j*math.tau/n))) for j in range(n)] for x,r in profile]
  for i in range(len(rings) if closed else len(rings)-1):
   a,c=rings[i],rings[(i+1)%len(rings)]
   smooth=abs(profile[(i+1)%len(profile)][0]-profile[i][0])>0.0001 and n>6
   for j in range(n):self.face((a[j-1],a[j],c[j],c[j-1]),mat[i],smooth)
  if not closed:
   self.face(rings[0][::-1],mat[0]);self.face(rings[-1],mat[-1])
 def rod(self,a,z,r,m=1,n=8):
  d=Vector(z)-Vector(a);self.ring([(0,r),(d.length,r)],n,m,a,d)
 def box(self,c,d,m):
  vs=[self.bm.verts.new(Vector(c)+Vector((x*d[0]/2,y*d[1]/2,z*d[2]/2))) for z in [-1,1] for x,y in [(-1,-1),(1,-1),(1,1),(-1,1)]]
  for ids in [(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)]:self.face([vs[i] for i in ids],m)
 def finish(self):
  self.bm.to_mesh(self.m);self.bm.free();self.m.update()
for i,t in [(1,'A'),(-1,'B')]:
 root=obj('AirHorn_'+t,None,O['Body'],(i*5.595,0,4.315))
 root.rotation_euler.z=0 if i>0 else math.pi;root.empty_display_size=.045
 root['reference']='Leslie Tyfon A-200-156 family, approximate placement'
 root['mount']='centerline, mirrored study';root['nominal_hz']=156
 bell=Part('AirHornBell_'+t,root)
 # Outer wall, rounded rim and recessed dark return taper with a separate throat.
 bell.ring([(.101,.041),(.16,.034),(.26,.037),(.36,.044),(.445,.055),(.516,.069),(.566,.085),(.601,.102),(.622,.117),(.627,.12065),(.632,.12065),(.635,.118),(.635,.113),(.626,.111),(.601,.095),(.566,.078),(.516,.062),(.445,.048),(.36,.037),(.26,.030),(.16,.027),(.101,.032)],24,[0]*8+[0,0,2,0,0]+[1]*6+[5]*3,closed=True)
 bell.finish()
 h=Part('AirHornHead_'+t,root)
 h.ring([(0,.045),(.009,.068),(.021,.084),(.036,.088),(.038,.096),(.05,.096),(.054,.087),(.079,.082),(.096,.061),(.105,.045),(.12,.045),(.126,.041)],20,[0,0,0,4,0,4,0,0,0,4,0,5])
 for j in range(8):
  a=(j+.5)*math.pi/4
  h.ring([(.032,.006),(.056,.006)],6,2,(0,.088*math.cos(a),.088*math.sin(a)))
 h.finish()
 m=Part('AirHornMount_'+t,root)
 m.box((.059,0,-.177),(.151,.166,.018),1)
 m.box((.06,0,-.161),(.132,.141,.014),4)
 m.box((.059,0,-.111),(.064,.072,.094),0)
 for y in (-.054,.054):
  for x in (.014,.105):m.rod((x,y,-.155),(x,y,-.144),.009,2,6)
 pts=[(.06,-.033,-.113),(.06,-.09,-.113),(.045,-.111,-.113),(-.043,-.111,-.113),(-.063,-.111,-.13),(-.063,-.111,-.179)]
 for a,c in zip(pts,pts[1:]):
  d=(Vector(c)-Vector(a)).normalized()*.003;m.rod(Vector(a)-d,Vector(c)+d,.008,3)
 m.rod((.06,-.036,-.113),(.06,-.063,-.113),.015,4,6)
 m.rod((-.063,-.111,-.19),(-.063,-.111,-.16),.018,1,10)
 m.finish()
 p=obj('HornEmitter_'+t,None,root,(.635,0,0));p.empty_display_size=.025;p['audio_role']='horn'
O['PRR4935']['variant']='P253'
b.context.view_layer.update()
b.ops.wm.save_as_mainfile(filepath=str(Path(__file__).resolve().parent/'PRR_GG1_4935_P253.blend'),check_existing=False)
