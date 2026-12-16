import bpy as b
from mathutils import Vector
from pathlib import Path
s=b.context.scene
s.render.engine='CYCLES';s.cycles.samples=28;s.cycles.use_denoising=False
s.world=b.data.worlds.new('sky');s.world.color=(.8,.8,.8)
b.ops.object.light_add(type='SUN',location=(0,0,10));b.context.object.rotation_euler=(.6,-.3,.3);b.context.object.data.energy=3
b.ops.object.camera_add(location=(6.85,-1,4.9));c=b.context.object;s.camera=c;c.data.type='ORTHO';c.data.ortho_scale=1.16;c.rotation_euler=(Vector((5.93,0,4.28))-c.location).to_track_quat('-Z','Y').to_euler()
s.render.resolution_x=1080;s.render.resolution_y=620;s.render.resolution_percentage=100;s.render.filepath=str(Path(__file__).resolve().parent/'GG1_P253_Horn.png');s.render.image_settings.file_format='PNG'
s.view_settings.exposure=1
b.ops.render.render(write_still=True)
