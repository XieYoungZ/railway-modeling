"""Blender 4.3+   blender -b -t 4 -P src/model.py"""
import bpy as b, math, json
from pathlib import Path
from mathutils import Vector
from math import pi, sin, cos
src=Path(__file__).resolve().parent
out=src.parent/'out'
out.mkdir(exist_ok=True)
C=json.loads((src/'vehicle.json').read_text())
b.ops.wm.read_factory_settings(use_empty=True)
sc=b.context.scene
sc.unit_settings.system='METRIC'
sc.render.fps=30
D=b.data
def mat(name,h,metal=.12,rough=.46):
    rgb=tuple(((k/255+.055)/1.055)**2.4 for k in bytes.fromhex(h))+(1,)
    m=D.materials.new(name);m.diffuse_color=rgb;m.use_nodes=True
    s=m.node_tree.nodes['Principled BSDF']
    s.inputs['Base Color'].default_value=rgb;s.inputs['Metallic'].default_value=metal;s.inputs['Roughness'].default_value=rough
    return m
iv=mat('Ceramic','E1E5E3'); navy=mat('Ink','172638');steel=mat('Anodized','516278',.36)
rim=mat('Machined','BBC8CF',.48);orange=mat('Signal','FF6022');gold=mat('Contact','FFB939')
teal=mat('Pivot','25988F');black=mat('Rubber','0C1522')
def node(n,parent=None,pos=(0,0,0),data=None):
    a=D.objects.new(n,data);sc.collection.objects.link(a);a.parent=parent;a.location=pos
    if not data:a.empty_display_type='PLAIN_AXES';a.empty_display_size=.18
    return a
cache={}
def mesh(n,p,loc,vs,fs,m,key):
    if key not in cache:
        me=D.meshes.new(n);me.from_pydata(vs,[],fs);me.materials.append(m);me.update();cache[key]=me
    return node(n,p,loc,cache[key])
def box(n,p,loc,size,m,bev=0):
    x,y,z=[k/2 for k in size]
    vs=[(a*x,b*y,c*z) for c in [-1,1] for a,b in [(-1,-1),(1,-1),(1,1),(-1,1)]]
    a=mesh(n,p,loc,vs,[(3,2,1,0),(4,5,6,7)]+[(i,(i+1)%4,4+(i+1)%4,4+i) for i in range(4)],m,(size,m))
    if bev:
        mod=a.modifiers.new('Chamfer','BEVEL');mod.width=bev;mod.segments=1;mod.harden_normals=True
    return a
def cyl(n,p,loc,r,d,m,N=12,axis='y'):
    vs=[(r*cos(i*2*pi/N),r*sin(i*2*pi/N),s*d/2) for s in [-1,1] for i in range(N)]
    fs=[tuple(reversed(range(N))),tuple(range(N,2*N))]+[(i,(i+1)%N,N+(i+1)%N,N+i) for i in range(N)]
    a=mesh(n,p,loc,vs,fs,m,(r,d,m,N))
    a.rotation_euler={'x':(0,pi/2,0),'y':(-pi/2,0,0),'z':(0,0,0)}[axis]
    return a
rig=node('RX00')
def prop(k,v,lo=0,hi=1):
    rig[k]=float(v);rig.id_properties_ui(k).update(min=float(lo),max=float(hi),default=float(v))
prop('distance_m',0,-1e6,1e6);prop('steer',0,-1,1)
def drive(a,path,i,k,ex):
    fc=a.driver_add(path,i);d=fc.driver;v=d.variables.new();v.name='u';v.type='SINGLE_PROP';v.targets[0].id=rig;v.targets[0].data_path='["'+k+'"]';d.expression=ex
body=node('Body',rig)
L=C['bodyLength'];W=C['width']
box('Sill',body,(0,0,1.96),(L,W,.28),navy)
box('Datum',body,(0,0,2.17),(L-.08,W-.06,.17),orange)
box('Block',body,(0,0,3.07),(L-.12,W-.1,1.64),iv,.105)
box('Roof',body,(0,0,3.91),(L-.36,W-.29,.15),steel)
box('RoofPanel',body,(0,0,4),(6.9,2.02,.14),navy)
for i in range(-5,6):box('Rib',body,(i*.55,0,4.09),(.13,1.87,.05),steel)
# Solid stencil plates. Only exterior test markings, no cab.
def label(txt,x,z,s,h):
    cu=D.curves.new('Stencil','FONT');cu.body=txt;cu.align_x='CENTER';cu.align_y='CENTER';cu.size=h;cu.resolution_u=2
    ob=node('Label',body,(x,s*(W/2-.046),z),cu);cu.materials.append(navy);ob.rotation_euler=(pi/2,0,pi if s==1 else 0)
    b.context.view_layer.update()
    me=D.meshes.new_from_object(ob.evaluated_get(b.context.evaluated_depsgraph_get()))
    ob2=node('Mark',body,ob.location,me);ob2.rotation_euler=ob.rotation_euler;D.objects.remove(ob,do_unlink=True)
for side in (-1,1):
    label('RX-00',-side*5.65,3.09,side,1.05)
    label('2-C+C-2',side*6.6,3.08,side,.54)
    for j in range(3):
        box('Slash',body,(side*(8.85-j*.45),side*1.48,3.07),(.26,.014,1.31),orange).rotation_euler.y=-side*.35
    for x in [-3.7,3.7]:
        box('Seam',body,(x,side*1.477,3.08),(.028,.012,1.49),steel)
    for j in range(-4,5):
        box('Slot',body,(j*.49,side*1.48,3.09),(.28,.03,.85),navy).rotation_euler.y=-side*.28
    box('TestStripe',body,(-side*9.98,side*1.48,3.07),(.7,.012,1.46),orange)
aMax=math.radians(C['maxFrameAngleDeg'])
P=C['pantograph'];lp=P['length']
rig['info']='Adjust distance_m, steer, pantoA/B and lightA/B in Object Properties > Custom Properties.'
for s,t in [(1,'A'),(-1,'B')]:
    box('LampBox',body,(s*10.78,0,3.03),(.2,1.68,.83),navy)
    cyl('Rim',body,(s*10.89,0,3.03),.333,.075,steel,16,'x')
    lamp=mat('Lens'+t,'FFF6CF' if t=='A' else '394656')
    cyl('Lamp'+t,body,(s*10.94,0,3.03),.254,.06,lamp,16,'x')
    prop('light'+t,s==1)
    bs=lamp.node_tree.nodes['Principled BSDF'];bs.inputs['Emission Color'].default_value=(1,.74,.4,1)
    bs.inputs['Base Color'].default_value=(.03,.04,.06,1)
    drive(bs.inputs['Emission Strength'],'default_value',-1,'light'+t,'u*3')
    frame=node('Frame'+t,rig)
    drive(frame,'rotation_euler',2,'steer',f'{s*aMax}*u')
    drive(frame,'location',1,'steer',f"-{C['mainPivot']}*sin({aMax}*u)")
    box('Main',frame,(s*3.86,0,1.55),(7.53,2.28,.4),teal)
    for j in [-1,1]:
        box('SideBeam',frame,(s*3.85,j*1.06,1.24),(7.35,.16,.24),steel)
    box('Extension',frame,(s*9.43,0,1.51),(3.8,1.26,.37),steel)
    box('Buffer',frame,(s*11.22,0,1.17),(.34,2.42,1.05),navy)
    box('Hitch',frame,(s*11.64,0,.95),(.78,.48,.35),steel)
    for j in [-1,1]:box('EndMark',frame,(s*11.404,j*.87,1.27),(.025,.37,.22),orange)
    pilot=node('Pilot'+t,frame,(s*C['pilotPivot'],0,0))
    drive(pilot,'rotation_euler',2,'steer',f"{s*aMax*(C['pilotPivot']/C['mainPivot']-1)}*u")
    box('PilotBeam',pilot,(0,0,1.07),(3.04,1.94,.33),orange)
    for role,par,xs,r in [('D',frame,C['drivers'],C['driverRadius']),('P',pilot,C['pilots'],C['pilotRadius'])]:
        for i,x in enumerate(xs):
            wheel=node('Axle'+t+role+str(i),par,(s*x,0,r));wheel['radius_m']=r
            drive(wheel,'rotation_euler',1,'distance_m',f'u/{r}')
            cyl('Axle',wheel,(0,0,0),.115,1.53,steel,6)
            for j in [-1,1]:
                y=j*(C['gauge']/2+.034)
                cyl('Tread',wheel,(0,y,0),r,.205,rim,16)
                cyl('Disc',wheel,(0,y+j*.111,0),r*.87,.04,navy,12)
                cyl('Hub',wheel,(0,y+j*.153,0),r*.28,.084,steel,6)
                box('Index',wheel,(0,y+j*.14,r*.54),(r*.137,.016,r*.55),gold)
    p=node('Pantograph'+t,body,(s*P['x'],0,P['z']))
    prop('panto'+t,C['default']['panto'+t])
    for j in [-1,1]:
        cyl('Post',p,(0,j*.54,-.203),.125,.26,black,8,'z')
    box('Base',p,(0,0,-.055),(.47,1.69,.11),steel)
    expr=f"({P['minAngle']}+{P['maxAngle']-P['minAngle']}*u)"
    for f,a in [(-1,'L'),(1,'R')]:
        low=node('Lower'+t+a,p);up=node('Upper'+t+a,low,(f*lp,0,0))
        drive(low,'rotation_euler',1,'panto'+t,f'{-f}*{expr}')
        drive(up,'rotation_euler',1,'panto'+t,f'{2*f}*{expr}')
        for j in [-1,1]:
            box('Rod',low,(f*lp/2,j*.51,0),(lp,.078,.085),orange)
            box('Rod',up,(-f*lp/2,j*.43,0),(lp,.067,.072),gold)
        cyl('Joint',up,(0,0,0),.092,1.16,steel,8)
    head=node('Shoe'+t,p,(0,0,0))
    drive(head,'location',2,'panto'+t,f'{2*lp}*sin({expr})')
    box('Collector',head,(0,0,.035),(.19,2.21,.112),steel)
    box('Carbon',head,(0,0,.111),(.15,2.11,.044),black)
b.context.view_layer.update()
rig.update_tag();sc.frame_set(1);b.context.view_layer.update()
# Rebuild dependencies once all control channels have been registered.
for key in ('pantoA','pantoB','lightA','lightB'):
    rig[key]=float(C['default'][key])
rig.update_tag();sc.frame_set(2);b.context.view_layer.update()
# Static bench rails are separate from vehicle export.
track=node('TestRails')
for s in (-1,1):box('Rail',track,(0,s*(C['gauge']/2+.034),-.086),(27,.072,.172),steel)
for i in range(-16,17):box('Tie',track,(i*.8,0,-.247),(.28,2.68,.15),navy)
b.context.view_layer.objects.active=rig;rig.select_set(True)
for area in b.context.screen.areas:
    if area.type=='VIEW_3D':
        sp=area.spaces.active;sp.overlay.show_overlays=False;sp.shading.color_type='MATERIAL'
        rv=sp.region_3d;rv.view_distance=29;rv.view_location=(0,0,2.5);rv.view_rotation=Vector((-14,24,-9)).to_track_quat('-Z','Y')
    if area.type=='PROPERTIES':area.spaces.active.context='OBJECT'
b.context.preferences.filepaths.save_version=0
b.ops.wm.save_as_mainfile(filepath=str(out/'TestLocomotive.blend'))
