import bpy,math,os
from mathutils import Vector
from pathlib import Path
P=Path(__file__).resolve().parent
sc=bpy.context.scene;sc.render.engine='CYCLES';sc.cycles.samples=6;sc.cycles.use_denoising=False;sc.cycles.max_bounces=4
sc.render.film_transparent=True;sc.render.image_settings.file_format='PNG';sc.render.image_settings.color_mode='RGBA'
sc.view_settings.view_transform='AgX';sc.view_settings.look='AgX - Medium High Contrast'
sc.world=bpy.data.worlds.new('Studio');sc.world.use_nodes=True
bg=sc.world.node_tree.nodes['Background'];bg.inputs[0].default_value=(.65,.73,.83,1);bg.inputs[1].default_value=.64
def place(obj,v,at):
 o=bpy.data.objects.new(obj.name,obj);sc.collection.objects.link(o);o.location=Vector(v)+Vector(at)
 o.rotation_euler=(-Vector(v)).to_track_quat('-Z','Y').to_euler();return o
for v,pow,size in [((3,-7,10),1750,7),((-6,-3,6),700,5),((-3,5,7),1900,5),((7,3,-4),480,5)]:
 l=bpy.data.lights.new('soft','AREA');l.shape='DISK';l.energy=pow;l.size=size;place(l,v,(0,0,1.7))
sc.render.resolution_percentage=100
sc.render.use_persistent_data=False
def view(name,v,span,w,h,at=(-.076,0,2.1),samples=5):
 cam=bpy.data.cameras.new('View');cam.type='ORTHO';cam.ortho_scale=span
 sc.camera=place(cam,Vector(v).normalized()*38,at)
 if v[0]==v[1]==0:sc.camera.rotation_euler=(0 if v[2]>0 else math.pi,0,0)
 sc.render.resolution_x=w;sc.render.resolution_y=h;sc.cycles.samples=max(12,samples*2)
 sc.render.filepath=str(P/(name+'.png'));bpy.ops.render.render(write_still=True)
view('side',(0,-1,0),17.6,1920,540)
view('other',(0,1,0),17.6,1920,540)
view('hero',(8,-10,4.45),16.15,2560,1300,(-.076,0,1.84),14)
view('reverse',(-8,10,4.45),16.15,2048,1040,(-.076,0,1.84),8)
view('top',(0,0,1),17.6,1920,388)
view('end',(1,0,0),5.12,520,700)
view('short',(-1,0,0),5.12,520,700)
view('cab',(4,-9,3),5.35,1240,840,(-3.42,0,2.988),10)
view('nose',(8,-6,3),4.95,1080,1000,(6.96,0,2.005),10)
view('rad',(4,-7,7),4.22,1100,750,(5.386,0,2.86),10)
