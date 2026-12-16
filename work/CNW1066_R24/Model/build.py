"""Blender 4.3.2. Run via blender -b --factory-startup --python-exit-code 1 -P build.py"""
import bpy,bmesh,json,os,math
from math import sin,cos,pi
from pathlib import Path
from mathutils import Vector,Quaternion
P=Path(__file__).resolve().parent
d=json.loads((P/'CNW1066_dimensions.json').read_text())
r=d['r03b']; h=r['height_chain']; n=r['nominal']; coord=d['coordinates']['x']
dx=float(os.getenv('CAB_DX','0')); assert dx==0
rev=int(os.getenv('REV','24'))
assert rev in (15,16,17,18,19,20,21,22,23,24)
tag=f'CNW1066_R{rev}'
bpy.ops.wm.open_mainfile(filepath=str(P/d['r04']['asset']),load_ui=False,use_scripts=False)
sc=bpy.context.scene;sc.unit_settings.system='METRIC';sc.unit_settings.scale_length=1
sc.name=tag
bpy.context.preferences.filepaths.save_version=0
def mat(name,rgb,metal=0):
 m=bpy.data.materials.new(name);m.diffuse_color=(*rgb,1);m.use_nodes=True
 b=m.node_tree.nodes.get('Principled BSDF')
 b.inputs['Base Color'].default_value=m.diffuse_color;b.inputs['Metallic'].default_value=metal;b.inputs['Roughness'].default_value=.48
 return m
skin=mat('Clay • body',(.55,.598,.62));top=mat('Clay • roof',(.305,.355,.385))
steel=mat('Clay • frame',(.17,.212,.24),.2);dark=mat('Clay • running',(.083,.105,.13),.2)
rim=mat('Clay • rim',(.36,.405,.435),.57);glass=mat('Glass • smoked',(.043,.078,.099))
made=[]
def node(name,parent=None,pos=(0,0,0),data=None):
 o=bpy.data.objects.new(name,data);sc.collection.objects.link(o);o.parent=parent;o.location=pos
 if data is None:o.empty_display_size=.18
 else:made.append(o)
 return o
root=node('CNW1066');root['revision']=f'R{rev}';root['cab_dx']=dx;root['gauge_m']=d['project_gauge_m']
root['note']='Fixed cab_dx=0. Phase 2 • provisional fittings and opaque glazing.'
body=node('Body',root);ch=node('Chassis',root)
for a in 'AB':
 o=bpy.data.objects['Coupler_'+a];M=o.matrix_world.copy();o.parent=root;o.matrix_world=M
# Preserve R04 positions and topology. Correct grazing/backward imported loop normals.
for o in sc.objects:
 if o.type!='MESH':continue
 me=o.data;me.calc_loop_triangles()
 normals=[c.vector.copy() for c in me.corner_normals]
 indices={i for tri in me.loop_triangles for i in tri.loops if tri.normal.dot(normals[i])<=.005}
 if indices:
  print('normal patch',o.name,len(indices))
  for tri in me.loop_triangles:
   for i in tri.loops:
    if i in indices:normals[i]=tri.normal
  me.normals_split_custom_set(normals);me.update()
def mesh(name,parent,V,F,m,pos=(0,0,0),bev=0,angle=45,reuse=None):
 if reuse is not None:
  # Rebuild detail surfaces in the old local basis, retaining editable node origins.
  inv=reuse.matrix_basis.inverted()
  V=[inv@Vector(v) for v in V]
 me=bpy.data.meshes.new(name);me.from_pydata(V,[],F);me.update();me.materials.append(m)
 bm=bmesh.new();bm.from_mesh(me);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
 if bm.calc_volume(signed=True)<0:bmesh.ops.reverse_faces(bm,faces=list(bm.faces))
 assert all(e.is_manifold for e in bm.edges),name
 for f in bm.faces:f.smooth=True
 for e in bm.edges:e.smooth=e.calc_face_angle()<math.radians(angle)
 bm.to_mesh(me);bm.free();me.update()
 if reuse is not None:
  assert reuse.parent==parent
  reuse.modifiers.clear()
  reuse.data=me
  return reuse
 o=node(name,parent,pos,me)
 if bev:
  b=o.modifiers.new('Edge radius','BEVEL');b.width=bev;b.segments=2;b.limit_method='ANGLE';b.angle_limit=math.radians(angle);b.harden_normals=True
  w=o.modifiers.new('Face normals','WEIGHTED_NORMAL');w.keep_sharp=True
 return o
def loft(name,p,sections,m,pos=(0,0,0),bev=0,loop=False,angle=45):
 N=len(sections[0]);L=len(sections);V=sum(sections,[])
 F=[] if loop else [list(range(N)),list(range(len(V)-N,len(V)))]
 for j in range(L if loop else L-1):
  a=j*N;b=((j+1)%L)*N
  F.extend((a+i,a+(i+1)%N,b+(i+1)%N,b+i) for i in range(N))
 return mesh(name,p,V,F,m,pos,bev,angle)
def box(name,p,cen,dims,m,bev=.006):
 x,y,z=[u*.5 for u in dims]
 return loft(name,p,[[(i,j,k) for i,j in [(-x,-y),(x,-y),(x,y),(-x,y)]] for k in [-z,z]],m,cen,bev)
def xprof(name,p,x1,x2,yz,m,bev=0):
 return loft(name,p,[[(x,y,z) for y,z in yz] for x in [x1,x2]],m,bev=bev)
def zprof(name,p,z1,z2,xy,m,bev=0):
 return loft(name,p,[[(x,y,z) for x,y in xy] for z in [z1,z2]],m,bev=bev)
def rounded(a,b,c,e,rr,N=3):
 return [(x+rr*cos(i*pi/2+j*pi/2/N),y+rr*sin(i*pi/2+j*pi/2/N)) for i,(x,y) in enumerate([(b-rr,e-rr),(a+rr,e-rr),(a+rr,c+rr),(b-rr,c+rr)]) for j in range(N+1)]
Z=h['deck_z'];D=Z-n['deck_edge_depth'];W=n['deck_half_width'];B,A=coord['pilots']
mid=(A+B)/2;span=A-B
if rev>=18:
 exec((P/'deck18.py').read_text())
else:
 box('Walkway',ch,(mid,0,Z-.0275),(span,2*W,.055),steel,.008)
 box('Underframe',ch,(mid,0,(D+Z-.055)/2),(span,2*W-.046,Z-.055-D),steel,.009)
 for s in [-1,1]:box('Sill_'+str(s),ch,(mid,s*(W-.01),D+.016),(span-.04,.026,.032),top,.004)
# A slot narrower than the complete striker's projected box. Pilot plane is outer face.
for i,a in enumerate('BA'):
 s=2*i-1;x=coord['pilots'][i]
 p=node('Pilot'+a,root,(x,0,0));p['scope']='R08 slot gauge only'
 inner=[(-.35,1.233),(.35,1.233),(.35,.635),(.307,.635),(.307,.556),(-.307,.556),(-.307,.635),(-.35,.635)]
 outer=[(-1.185,D),(1.185,D),(1.185,.50),(1.12,.35),(.95,.225),(-.95,.225),(-1.12,.35),(-1.185,.50)]
 o=xprof('Pilot_plate_'+a,p,0,-s*.076,outer,steel)
 cutter=xprof('Tool',p,-.2,.2,inner,steel)
 bpy.context.view_layer.objects.active=o
 cut=o.modifiers.new('Bore','BOOLEAN');cut.operation='DIFFERENCE';cut.object=cutter
 bpy.ops.object.modifier_apply(modifier=cut.name)
 made.remove(cutter);bpy.data.objects.remove(cutter,do_unlink=True)
 for f in o.data.polygons:f.use_smooth=False
# Parameterise cap and shoulder independently and invert to common y.
def bez(ctrl,t):
 u=1-t;return [sum(v*w for v,w in zip(c,[u**3,3*u*u*t,3*u*t*t,t**3])) for c in zip(*ctrl)]
def drop(ctrl,y):
 lo=0;hi=1
 for k in range(42):
  t=(hi+lo)/2
  if bez(ctrl,t)[0]<y:lo=t
  else:hi=t
 return bez(ctrl,t)[1]
cab1,cab2=[x+dx for x in n['cab_wall_x']];cx=(cab1+cab2)/2
for i,a in enumerate('BA'):
 s=2*i-1;end=n['hood_tip_x'][i];wall=[cab1,cab2][i];sections=[]
 for j in range(-20,21):
  y,loss=bez(r['hood']['abs_y_drop_controls'],abs(j)/20)
  tip=end-s*drop(r['hood']['abs_y_setback_controls'],y)
  z=h['hood_crown_z']-loss;y=math.copysign(y,j)
  rr=.046
  row=[(wall,y,Z),(tip,y,Z)]+[(tip+s*rr*(cos(k*pi/12)-1),y,z+rr*(sin(k*pi/12)-1)) for k in range(7)]+[(wall,y,z)]
  sections.append(row)
 hood=loft('Hood_'+a,body,sections,skin)
 hood['end_x']=end
 # split normal at vertical boundaries only on planar side cap at the top/face fillet if necessary
rw=n['roof_half_width'];cw=n['cab_wall_half_width']
def arch(y):
 q=y/rw;k=r['roof']['k'];return h['roof_crown_z']-r['roof']['sag']*((1+k)*q*q-k*q**4)
ys=[rw*i/24 for i in range(-24,25)]
# Closed roof shell and matching gable profile.
th=.045
roof=xprof('Roof_Cab',body,*[x+dx for x in n['roof_x']],[(y,arch(y)) for y in ys]+[(y,arch(y)-th) for y in ys[::-1]],top,0)
cy=[-cw]+[y for y in ys if abs(y)<cw]+[cw]
cab=xprof('Cab',body,cab1,cab2,[(-cw,Z),(cw,Z)]+[(y,arch(y)-th) for y in cy[::-1]],skin,.009)
# Rolling components are generated once and instanced. Profile y is positive outboard.
cache={}
def spin(name,key,p,profile,m,N,loop=False,side=1,loc=(0,0,0)):
 key=(key,side)
 if key in cache:return node(name,p,loc,cache[key])
 sections=[[(rr*cos(2*pi*i/N),side*y,rr*sin(2*pi*i/N)) for i in range(N)] for y,rr in profile]
 o=loft(name,p,sections,m,loc,loop=loop,angle=31);cache[key]=o.data;return o
# R07. Tank envelopes are approximate. TP-600 pp.202,220-221, heating configuration.
def sideprof(name,p,y0,y1,xz,m,b=0):
 return loft(name,p,[[(x,y,z) for x,z in xz] for y in (y0,y1)],m,bev=b)
def beam(name,p,v,w,a,b,m):
 delta=Vector(w)-Vector(v)
 obj=box(name,p,(Vector(v)+Vector(w))/2,(a,b,delta.length),m,0)
 obj.rotation_euler=delta.to_track_quat('Z','Y').to_euler()
 return obj
for idx,(name,z0,z1,wid,rad) in enumerate([('Fuel',.294,.756,.946,.152),('Water',.774,1.217,.946,.065)]):
 xprof(name+'_tank',ch,-2.04,2.04,rounded(-wid,wid,z0,z1,rad,4),steel if idx else dark)
 for i,x in enumerate([-1.66,-.72,.72,1.66]):
  ring=rounded(-wid-.018,wid+.018,z0-.009,z1+.009,rad+.012,3)
  xprof(name+'_band_'+str(i),ch,x-.036,x+.036,ring,top if idx else steel)
 for side in (-1,1):
  x=(1.32 if idx else -1.32)*side
  z=(z0+z1)/2
  for j,(y1,y2,rr) in enumerate([(.944,1.055,.074),(1.055,1.093,.091)]):
   spin(name+'_port_'+str(side)+'_'+str(j),'port'+str(j),ch,[(y1,rr),(y2,rr)],rim if j else dark,16,False,side,(x,0,z))
for k,x in enumerate([-1.66,-.72,.72,1.66]):
 box('Tank_saddle_'+str(k),ch,(x,0,(D+1.225)/2),(.132,2.067,D-1.225),dark,.005)
 for s in [-1,1]:
  box('Tank_hanger_'+str(k)+'_'+str(s),ch,(x,s*.98,.85),(.083,.043,.84),steel,0)
  beam('Strap_foot_'+str(k)+'_'+str(s),ch,(x,s*.97,.44),(x,s*.811,.304),.081,.047,steel)
for s in [-1,1]:
 a='A' if s>0 else 'B'
 p=bpy.data.objects['Pilot'+a];p['scope']='R07 pilot plate and stepped carrier'
 x=coord['pilots'][int(s>0)]
 box('Pilot_toe_'+a,p,(-s*.056,0,.239),(.112,1.88,.066),dark,.009)
 box('Buffer_beam_'+a,p,(-s*.108,0,1.267),(.216,2.41,.064),steel,.006)
 for t in [-1,1]:
  f=a+('L' if t>0 else 'R')
  # keeper ledge below the outer yoke feet
  box('Seat_'+f,p,(-s*.02,t*.326,.645),(.032,.043,.020),rim,0)
  sideprof('Knee_'+f,p,t*.49,t*.554,[(-s*.076,.31),(-s*.076,D),(-s*.638,D),(-s*.638,1.115)],steel,.007)
  box('End_sill_'+f,p,(-s*.48,t*.523,1.194),(.66,.144,.21),dark,.006)
  box('Plate_rib_'+f,p,(-s*.019,t*.838,.783),(.062,.078,1.002),top,.006)
  for j in range(4):
   stud=box('Stud_'+f+str(j),p,(s*.019,t*.838,.415+.233*j),(.024,.045,.045),rim,0)
   stud.rotation_euler.x=pi/4
  box('Spine_'+f,ch,(s*3.6,t*.46,(D+1.154)/2),(2.96,.183,D-1.154),steel,.006)
  box('Longitudinal_'+f,ch,(s*6.016,t*.46,(D+1.154)/2),(1.88,.183,D-1.154),steel,.004)
G=d['project_gauge_m']/2
for i,a in enumerate('BA'):
 piv=coord['truck_pivots'][i];fr=node('Frame'+a,root,(piv,0,1.15));fr['scope']='R08 sprung truck study'
 box('Bolster_'+a,fr,(0,0,-.23),(.62,2.12,.32),steel,.035)
 box('Pivot_seat_'+a,fr,(0,0,(1.08+D)/2-1.15),(.55,.65,D-1.08),dark,.02)
 for side in [-1,1]:
  suf=a+('L' if side>0 else 'R')
  # Cast side frames with pedestal jaws, spring seats and equalizer bars
  def plate(tag,profile,m,y1,y2,b=0):
   return sideprof(tag+'_'+suf,fr,y1*side,y2*side,[(x,z-1.15) for x,z in profile],m,b)
  half=[(0,1.076),(.495,1.076),(.691,.977),(1.18,.933),(1.35,.963),(1.643,.942),(1.775,.833),(1.775,.46),(1.626,.46),(1.626,.722),(1.207,.722),(1.207,.452),(1.08,.452),(1.033,.776),(.633,.795),(.458,.678),(.458,.54),(0,.54)]
  plate('Cast',half+[(-x,z) for x,z in half[-2:0:-1]],steel,.945,1.119,.014)
  plate('Equalizer',[(-1.51,.731),(-1.30,.731),(-.895,.39),(.895,.39),(1.30,.731),(1.51,.731),(1.51,.646),(1.36,.609),(.954,.277),(-.954,.277),(-1.36,.609),(-1.51,.646)],dark,1.121,1.174,.009)
  plate('Spring_pan',[(-.973,.395),(.973,.395),(.905,.329),(-.905,.329)],steel,.91,1.216,.009)
  plate('Plank',[(-.483,.49),(.483,.49),(.396,.394),(-.396,.394)],dark,.943,1.14)
  for k in range(4):
   w=.46-.068*k
   plate('Leaf'+str(k),[(-w,.69),(-w,.731),(-.09,.655),(.09,.655),(w,.731),(w,.69),(.09,.614),(-.09,.614)],top,1.116,1.199)
   for v in bpy.data.objects['Leaf'+str(k)+'_'+suf].data.vertices:v.co.z-=k*.049
  box('Spring_clip_'+suf,fr,(0,1.166*side,.58-1.15),(.147,.116,.265),steel,.007)
  for t in [-1,1]:
   key=suf+('F' if t>0 else 'R')
   box('Pedestal_tie_'+key,fr,(t*1.424,side*1.049,.425-1.15),(.683,.167,.054),steel,.004)
   box('Spring_cap_'+key,fr,(t*.787,side*1.052,.791-1.15),(.402,.283,.062),steel,.004)
   # Twin compression springs with a formed helical wire
   for u in [-1,1]:
    rings=[]
    for j in range(33):
     theta=j*pi/4
     rings.append([(t*.787+u*.092+(.065+.019*cos(k*pi/2))*cos(theta),side*1.054+(.065+.019*cos(k*pi/2))*sin(theta),.412+.33*j/32+.019*sin(k*pi/2)-1.15) for k in range(4)])
    loft('Coil_'+key+str(u),fr,rings,top,angle=100)
   # brake block follows wheel arc on the inboard end of each axle
   arc=[(t*(1.4224-radius*cos(j*.105)),.508+radius*sin(j*.105)) for radius,seq in [(.534,range(-3,4)),(.606,range(3,-4,-1))] for j in seq]
   plate('Brake_'+str(t),arc,dark,.717,.824)
   beam('Brake_link_'+key,fr,(t*.844,side*.773,.506-1.15),(t*.69,side*.94,.866-1.15),.055,.055,steel)
 for t in [-1,1]:
  box('End_tie_'+a+str(t),fr,(t*1.715,0,1.055-1.15),(.095,2.159,.13),steel,.008)
  for sy in [-1,1]:box("Tie_mount_"+a+str(t)+str(sy),fr,(t*1.71,sy*1.017,.917-1.15),(.121,.126,.17),steel,0)
  box('Motor_mass_'+a+str(t),fr,(t*1.18,0,.625-1.15),(.894,1.123,.547),dark,.064)
 for w in d['r05']['wheelsets']:
  if w['parent']!=fr.name:continue
  u=w['x']-piv;wh=node(w['name'],fr,(u,0,w['z']-1.15));wh['radius_m']=w['radius_m'];ix=wh.name[-2:]
  spin('Axle_'+ix,'ax',wh,[(-.984,.098),(.984,.098)],dark,24)
  for s in [-1,1]:
   suf=ix+('L' if s>0 else 'R')
   spin('Tyre_'+suf,'tyre',wh,[(G+y,rr) for y,rr in [(-.04,.425),(-.04,.522),(-.034,.535),(-.021,.535),(-.012,.526),(-.007,.511),(0,.508),(.103,.508),(.109,.5),(.109,.425)] ],rim,40,True,s)
   spin('Web_'+suf,'web',wh,[(G+y,rr) for y,rr in [(-.035,.099),(-.035,.421),(.072,.425),(.072,.387),(.046,.351),(.046,.22),(.087,.168),(.087,.099)]],dark,20,True,s)
   box('Journal_'+suf,fr,(u,s*1.033,.508-1.15),(.375,.306,.307),dark,.025)
   spin('Bearing_'+suf,'bear',fr,[(1.186,.131),(1.213,.131),(1.23,.118) ],steel,16,False,s,(u,0,.508-1.15))
   box('Journal_lid_'+suf,fr,(u,s*1.219,.508-1.15),(.191,.036,.169),top,.012)
   box('Lid_latch_'+suf,fr,(u,s*1.247,.508-1.15),(.049,.023,.166),steel,0)
exec(compile((P/'details.py').read_text(),'details.py','exec'))
# Base UVs, one local smart layout per unique mesh. Preserve Janney source materials.
bpy.ops.object.select_all(action='DESELECT')
seen=set()
for o in made:
 if o.data in seen:continue
 seen.add(o.data);o.select_set(True);bpy.context.view_layer.objects.active=o
 o.data.uv_layers.new(name='UV0')
bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.smart_project(angle_limit=.92,island_margin=.003)
bpy.ops.object.mode_set(mode='OBJECT');bpy.ops.object.select_all(action='DESELECT')
bpy.context.view_layer.objects.active=root
for area in bpy.context.screen.areas:
 if area.type=='VIEW_3D':
  sp=area.spaces.active;sp.overlay.show_overlays=False;sp.shading.color_type='MATERIAL';sp.shading.show_cavity=True
  sp.region_3d.view_location=(-.08,0,2.03);sp.region_3d.view_distance=16
  sp.region_3d.view_rotation=Vector((-6,10,-4)).to_track_quat('-Z','Y');sp.region_3d.view_perspective='ORTHO'
bpy.context.view_layer.update()
exec(compile((P/"paint.py").read_text(),"paint.py","exec"))
for part,nm in finishes.items():
 o=bpy.data.objects[part]
 o.data.materials[0]=globals()[nm]
 o['stage']=stages[part]
if rev>=16:
 exec((P/'glazing.py').read_text())
if rev>=24:exec(compile((P/'R24.py').read_text(),'R24.py','exec'))
bpy.ops.wm.save_as_mainfile(filepath=str(P/(tag+'.blend')),compress=True)
bpy.ops.export_scene.gltf(filepath=str(P/(tag+'.glb')),export_format='GLB',export_extras=True,export_apply=True,export_yup=True,export_cameras=False,export_lights=False)
