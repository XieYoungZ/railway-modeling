"""Run manually from Blender's Text Editor to save a new preset beside the .blend."""
import bpy
import json
from pathlib import Path
from mathutils import Vector

PAINT={'roughness':'Roughness','metallic':'Metallic','coat':'Coat Weight','coat_roughness':'Coat Roughness'}
TRACK=['Rail head','Rail profile','Sleepers','Tie plates','Clips']


def shader(name):
    mat=bpy.data.materials[name]
    return next(n for n in mat.node_tree.nodes if n.type=='BSDF_PRINCIPLED').inputs


def direction(obj):
    return obj.matrix_world.to_quaternion() @ Vector((0,0,-1))


def aim(obj):
    return {'position':list(obj.matrix_world.translation),
            'target':list(obj.matrix_world.translation+direction(obj)*obj['aim_distance'])}


def back(s):
    """Read edited scene values, including target direction and the optical-axis focus distance."""
    p=json.loads(s['studio_preset'])
    spec=json.loads(s['studio_profile'])
    cam=s.camera.data
    if cam.type!='PERSP' or cam.shift_x or cam.shift_y or abs(cam.sensor_width-36)>.001:
        raise ValueError('Use the original 36 mm perspective camera without lens shift')
    d=cam.dof
    focus=d.focus_distance
    if d.focus_object:
        focus=(d.focus_object.matrix_world.translation-s.camera.matrix_world.translation).dot(direction(s.camera))
    p['camera'].update(aim(s.camera),lens_mm=cam.lens,fstop=d.aperture_fstop,dof=d.use_dof,focus_m=focus)
    for l in p['lights']:
        obj=bpy.data.objects[l['name']]
        lamp=obj.data
        l.update(aim(obj),width=lamp.size,height=lamp.size_y,power=lamp.energy,on=not obj.hide_render,color=list(lamp.color))
    f=shader('RS Graphite')
    p['backdrop'].update(color=list(f['Base Color'].default_value[:3]),roughness=f['Roughness'].default_value,
                         track=not bpy.data.objects[TRACK[0]].hide_render)
    paint=shader(spec['paint'][0])
    for key,socket in PAINT.items():
        p['paint'][key]=paint[socket].default_value
    p['paint']['accent']=shader(spec['accent'])['Metallic'].default_value
    bg=s.world.node_tree.nodes['Background']
    p['render'].update(ambient=bg.inputs[1].default_value,world=list(bg.inputs[0].default_value[:3]),
                       exposure=s.view_settings.exposure,width=s.render.resolution_x,height=s.render.resolution_y)
    # Avoid reimporting 32-bit float noise at UI slider limits.
    for item in [p['camera'],p['paint'],p['backdrop'],p['render'],*p['lights']]:
        for key,value in item.items():
            if isinstance(value,float):
                item[key]=round(value,6)
    return p



if __name__=='__main__':
    if not bpy.data.filepath:
        raise ValueError('Save the .blend first')
    data=back(bpy.context.scene)
    path=Path(bpy.data.filepath)
    out=path.with_suffix('.json')
    index=1
    while out.exists():
        out=path.with_name(f'{path.stem}-{index:02}.json')
        index+=1
    with out.open('x',encoding='utf-8') as file:
        json.dump(data,file,indent=2,ensure_ascii=False)
    print('Saved Studio preset',out)
    if not bpy.app.background:
        def draw(self,context):
            self.layout.label(text=out.name)
        bpy.context.window_manager.popup_menu(draw,title='Saved next to the .blend',icon='CHECKMARK')
