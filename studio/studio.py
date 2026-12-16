import bpy as b,sys,json,math
from pathlib import Path
from mathutils import Vector
args=sys.argv[sys.argv.index('--')+1:]
cfg=Path(args[0]).resolve()
c=json.loads(cfg.read_text())
D=b.data;s=b.context.scene
root=D.objects['PRR4935']
for k,v in c['pose'].items():root[k]=float(v)
root.update_tag();s.frame_set(2)
for o in D.objects['TestRails'].children_recursive:o.hide_render=o.hide_viewport=True
group='Railway Studio 0.1'
if group in D.collections:
 old=D.collections[group]
 for o in list(old.objects):D.objects.remove(o,do_unlink=True)
 D.collections.remove(old)
col=D.collections.new(group);s.collection.children.link(col)
def obj(n,data,p):
 o=D.objects.new(n,data);col.objects.link(o);o.location=p;return o
def aim(o,t):o.rotation_euler=(Vector(t)-o.location).to_track_quat('-Z','Y').to_euler()
def shader(m):return m.node_tree.nodes.get('Principled BSDF')
def mat(name,color,rough,metal=0):
 m=D.materials.get(name) or D.materials.new(name);m.use_nodes=True
 m.diffuse_color=(*color,1)
 for k,v in [('Base Color',(*color,1)),('Metallic',metal),('Roughness',rough)]:shader(m).inputs[k].default_value=v
 return m
for name,(metal,r) in c['metals'].items():
 bs=shader(D.materials[name]);bs.inputs['Roughness'].default_value=r;bs.inputs['Metallic'].default_value=metal
for name in ['Brunswick green • study','Enamel trim']:
 bs=shader(D.materials[name])
 for k,a in [('Roughness','roughness'),('Metallic','metallic'),('Coat Weight','coat'),('Coat Roughness','coat_roughness')]:bs.inputs[k].default_value=c['paint'][a]
def mesh(n,v,f,m):
 me=D.meshes.new(n);me.from_pydata(v,[],f);me.materials.append(m);return obj(n,me,(0,0,0))
floor=mat('RS Graphite',**{'color':c['backdrop']['color'],'rough':c['backdrop']['roughness']})
path=[(-60,-.36)]+[(9+6*math.sin(i*math.pi/80),5.64-6*math.cos(i*math.pi/80)) for i in range(41)]+[(15,40)]
wall=mesh('Infinity cove',[(x,y,z) for y,z in path for x in [-85,85]],[(i,i+1,i+3,i+2) for i in range(0,len(path)*2-2,2)],floor)
for p in wall.data.polygons:p.use_smooth=True
def boxes(n,items,m,w):
 vs=[];fs=[]
 for x,y,z,l,d,h in items:
  i=len(vs);vs.extend((x+u*l/2,y+v*d/2,z+t*h/2) for t in [-1,1] for u,v in [(-1,-1),(1,-1),(1,1),(-1,1)])
  fs.extend(tuple(i+k for k in f) for f in [(3,2,1,0),(4,5,6,7)]+[(j,(j+1)%4,4+(j+1)%4,4+j) for j in range(4)])
 o=mesh(n,vs,fs,m);mod=o.modifiers.new('Rolled edges','BEVEL');mod.width=w;mod.segments=3;mod.harden_normals=True
rail=mat('RS polished steel',[.28,.29,.30],.25,.85)
iron=mat('RS rail web',[.085,.068,.058],.49,.55)
wood=mat('RS dark sleepers',[.049,.032,.023],.68)
feet=mat('RS chairs',[.056,.061,.065],.41,.63)
Y=[-.7515,.7515];X=[.64*i for i in range(-48,49)]
boxes('Rail head',[(0,y,-.023,66,.068,.046) for y in Y],rail,.008)
boxes('Rail profile',[(0,y,z,66,d,h) for y in Y for z,d,h in [(-.10,.022,.108),(-.162,.15,.018)]],iron,.004)
boxes('Sleepers',[(x,0,-.275,.245,2.69,.17) for x in X],wood,.012)
boxes('Tie plates',[(x,y,-.18,.204,.35,.02) for x in X for y in Y],feet,.004)
boxes('Clips',[(x,y+t,-.155,.082,.058,.034) for x in X for y in Y for t in [-.106,.106]],iron,.007)
a=c['camera'];cam=obj('Product camera',D.cameras.new('Camera'),a['position']);s.camera=cam;aim(cam,a['target'])
cam.data.lens=a['lens_mm'];cam.data.sensor_width=a['sensor_mm'];cam.data.clip_end=300
d=cam.data.dof;d.use_dof=True;d.focus_object=obj('Focus',None,a['focus']);d.aperture_fstop=a['fstop']
for name,(p,t,power,w,h,rgb) in c['lights'].items():
 l=D.lights.new(name,'AREA');l.shape='RECTANGLE';l.energy=power;l.size=w;l.size_y=h;l.color=rgb;aim(obj(name,l,p),t)
r=c['render'];s.world=D.worlds.new('Studio');s.world.use_nodes=True
bg=s.world.node_tree.nodes['Background'];bg.inputs[0].default_value=(*r['world'],1);bg.inputs[1].default_value=r['ambient']
s.render.engine='CYCLES';s.cycles.samples=r['samples'];s.cycles.use_denoising=r['denoise'];s.cycles.max_bounces=5;s.cycles.seed=4935;s.cycles.adaptive_threshold=.012;s.cycles.adaptive_min_samples=32
s.view_settings.view_transform='AgX';s.view_settings.look='AgX - Medium High Contrast';s.view_settings.exposure=r['exposure']
s.render.resolution_x=r['width'];s.render.resolution_y=r['height'];s.render.resolution_percentage=100
s.render.image_settings.file_format='PNG';s.render.image_settings.color_mode='RGB';s.render.filepath='//GG1_Studio.png'
for area in b.context.screen.areas:
 if area.type=='VIEW_3D':
  sp=area.spaces.active;sp.overlay.show_overlays=False;sp.region_3d.view_perspective='CAMERA';sp.region_3d.view_camera_zoom=9
if 'Studio.json' in D.texts:D.texts.remove(D.texts['Studio.json'])
D.texts.new('Studio.json').write(cfg.read_text())
if 'proof' in args:
 s.cycles.samples=4;s.render.resolution_percentage=45;s.render.filepath=str(cfg.parent/'proof.png')
else:
 dest=cfg.parent/'Railway_Studio_v0_1.blend'
 b.ops.wm.save_as_mainfile(filepath=str(dest))
 s.render.filepath=str(cfg.parent/'GG1_Studio.png')
b.ops.render.render(write_still=True)
