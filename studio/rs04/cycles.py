"""Blender background bridge for Railway Studio 0.4. No source project is overwritten."""
import argparse
import json
import sys
from pathlib import Path
import bpy
from mathutils import Vector

HERE=Path(__file__).resolve().parent
sys.path.insert(0,str(HERE))
from schema import read, validate, PROFILES

from blend_export import PAINT, TRACK, shader, back


def point(obj,pos,target):
    obj.location=pos
    delta=Vector(target)-Vector(pos)
    obj.rotation_euler=delta.to_track_quat('-Z','Y').to_euler()
    obj['aim_distance']=delta.length


def add(scene,name,data,settings):
    o=bpy.data.objects.new(name,data)
    scene.collection.objects.link(o)
    point(o,settings['position'],settings['target'])
    return o


def build(p):
    if bpy.data.filepath or not bpy.app.background:
        raise ValueError('Use a fresh Blender background process')
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s=bpy.context.scene
    spec=PROFILES[p['vehicle']]
    assets=HERE/'models' if (HERE/'models').is_dir() else HERE.parent.parent/'viewer/out'
    for path in [HERE/'stage.glb',assets/spec['file']]:
        if 'FINISHED' not in bpy.ops.import_scene.gltf(filepath=str(path),import_pack_images=True):
            raise RuntimeError(path.name)
    c=p['camera']
    cam=bpy.data.cameras.new('Studio 36 mm')
    s.camera=add(s,'Product camera',cam,c)
    cam.lens=c['lens_mm']
    cam.sensor_fit='HORIZONTAL'
    cam.sensor_width=36
    cam.clip_start=.12
    cam.clip_end=300
    cam.dof.use_dof=c['dof']
    cam.dof.focus_distance=c['focus_m']
    cam.dof.aperture_fstop=c['fstop']
    for l in p['lights']:
        data=bpy.data.lights.new(l['name'],'AREA')
        data.shape='RECTANGLE'
        data.energy=l['power']
        data.size=l['width']
        data.size_y=l['height']
        data.color=l['color']
        obj=add(s,l['name'],data,l)
        obj.hide_render=obj.hide_viewport=not l['on']
    b=p['backdrop']
    for name in TRACK:
        obj=bpy.data.objects[name]
        obj.hide_render=obj.hide_viewport=not b['track']
    bpy.data.objects['Infinity cove'].scale.y=-1 if c['position'][1]>0 else 1
    floor=shader('RS Graphite')
    floor['Base Color'].default_value=(*b['color'],1)
    floor['Roughness'].default_value=b['roughness']
    for name in spec['paint']:
        inputs=shader(name)
        for key,socket in PAINT.items():
            inputs[socket].default_value=p['paint'][key]
    shader(spec['accent'])['Metallic'].default_value=p['paint']['accent']
    r=p['render']
    s.world=bpy.data.worlds.new('Studio')
    s.world.use_nodes=True
    bg=s.world.node_tree.nodes['Background']
    bg.inputs[0].default_value=(*r['world'],1)
    bg.inputs[1].default_value=r['ambient']
    s.view_settings.view_transform='AgX'
    s.view_settings.look='None'
    s.view_settings.exposure=r['exposure']
    s.render.engine='CYCLES'
    s.cycles.samples=128
    s.cycles.use_denoising=False
    s.cycles.max_bounces=5
    s.cycles.seed=4935
    s.render.resolution_percentage=100
    s.render.resolution_x=int(r['width'])
    s.render.resolution_y=int(r['height'])
    s.render.image_settings.file_format='PNG'
    s.render.image_settings.color_mode='RGB'
    s.render.filepath='//'+p['vehicle']+'-Cycles.png'
    s['studio_preset']=json.dumps(p,ensure_ascii=False)
    s['studio_profile']=json.dumps(spec,ensure_ascii=False)
    text=bpy.data.texts.new('Export Studio JSON.py')
    text.write((HERE/'blend_export.py').read_text(encoding='utf-8'))
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type=='TEXT_EDITOR':
                area.spaces.active.text=text
            if area.type=='VIEW_3D':
                space=area.spaces.active
                space.overlay.show_overlays=False
                space.region_3d.view_perspective='CAMERA'
                space.region_3d.view_camera_zoom=8
    bpy.context.view_layer.update()
    bpy.ops.file.pack_all()
    return s


def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('action',choices=['proof','scene','render','export'])
    parser.add_argument('input',type=Path)
    parser.add_argument('output',type=Path)
    args=parser.parse_args(sys.argv[sys.argv.index('--')+1:])
    dest=args.output.resolve()
    if dest.exists():
        raise FileExistsError('Choose a new output path: '+str(dest))
    if args.action=='export':
        bpy.ops.wm.open_mainfile(filepath=str(args.input.resolve()),load_ui=False,use_scripts=False)
        data=validate(back(bpy.context.scene))
        dest.write_text(json.dumps(data,indent=2,ensure_ascii=False),encoding='utf-8')
        return
    s=build(read(args.input))
    if args.action=='scene':
        bpy.ops.wm.save_as_mainfile(filepath=str(dest),compress=True)
        return
    if args.action=='proof':
        s.render.resolution_x=960
        s.render.resolution_y=540
        s.cycles.samples=24
    s.render.filepath=str(dest)
    bpy.ops.render.render(write_still=True)


if __name__=='__main__':
    main()
