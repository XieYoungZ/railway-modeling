"""Blender 4.3 background turn-by-turn component review from explicit poses.
Call with -- plan.json NEW_OUTPUT_DIR. No project writes. Use trusted assets.
"""
import json
import math
from pathlib import Path
import sys
import bpy
from mathutils import Vector


def main():
    source, target = sys.argv[sys.argv.index('--')+1:]
    plan = json.loads(Path(source).read_text())
    out = Path(target).resolve()
    sc = bpy.context.scene
    root = sc.objects[plan['root']]
    eye, focus = Vector(plan['eye']), Vector(plan['target'])
    poses = plan['poses']
    if not poses or eye == focus or not plan['span'] > 0:
        raise ValueError('need nonempty poses and a valid orthographic view')
    for pose in poses:
        if pose.keys()!=poses[0].keys() or any(k not in root or not math.isfinite(v) for k,v in pose.items()):
            raise ValueError('use the same valid rig controls in every pose')
    out.mkdir(parents=True, exist_ok=False)
    sc.render.engine='CYCLES'
    sc.cycles.samples=int(plan.get('samples',8))
    sc.cycles.use_denoising=False
    sc.render.resolution_x,sc.render.resolution_y=plan.get('size',[960,640])
    sc.render.resolution_percentage=100
    sc.render.image_settings.file_format='PNG'
    sc.render.film_transparent=False
    sc.render.use_compositing=False
    sc.render.use_sequencer=False
    sc.render.use_border=False
    sc.render.pixel_aspect_x=sc.render.pixel_aspect_y=1
    sc.view_settings.view_transform='AgX'
    sc.view_settings.look='AgX - Medium High Contrast'
    sc.view_settings.exposure=0
    sc.view_settings.gamma=1
    sc.world=bpy.data.worlds.new('Review')
    sc.world.use_nodes=True
    bg=sc.world.node_tree.nodes.get('Background')
    bg.inputs[0].default_value=(.44,.51,.58,1)
    bg.inputs[1].default_value=.72
    for o in sc.objects:
        if o.type=='LIGHT':
            o.hide_render=True
    def place(data,pos):
        obj=bpy.data.objects.new('Review',data)
        sc.collection.objects.link(obj)
        obj.location=pos
        obj.rotation_euler=(focus-pos).to_track_quat('-Z','Y').to_euler()
        return obj
    cam=bpy.data.cameras.new('Review')
    cam.type='ORTHO'
    cam.ortho_scale=plan['span']
    sc.camera=place(cam,eye)
    for delta,power in [((3,-6,8),1400),((-5,3,6),950)]:
        light=bpy.data.lights.new('Review','AREA')
        light.energy=power
        light.size=5
        place(light,focus+Vector(delta))
    sc.render.use_persistent_data=True
    for i,pose in enumerate(poses):
        for k,v in pose.items():
            root[k]=type(root[k])(v)
        root.update_tag()
        sc.frame_set(sc.frame_current)
        bpy.context.view_layer.update()
        sc.render.filepath=str(out/f'{i:04d}.png')
        bpy.ops.render.render(write_still=True)
    (out/'poses.json').write_text(json.dumps(plan,ensure_ascii=False,indent=2))


if __name__=='__main__':
    main()
