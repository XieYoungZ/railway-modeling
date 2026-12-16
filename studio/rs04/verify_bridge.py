"""Run with blender -b --factory-startup --disable-autoexec --python-exit-code 1 -P verify_bridge.py."""
from pathlib import Path
import math
import sys
import tempfile
import bpy
from bpy_extras.object_utils import world_to_camera_view
from mathutils import Vector

HERE=Path(__file__).resolve().parent
sys.path.insert(0,str(HERE))
import runpy
build=runpy.run_path(str(HERE/"cycles.py"))["build"]
from schema import read,validate
from blend_export import back


def compare(a,b):
    if type(a) is dict:
        return max(compare(v,b[k]) for k,v in a.items())
    if type(a) is list:
        return max(compare(x,y) for x,y in zip(a,b,strict=True))
    if type(a) in (float,int):
        return abs(a-b)
    assert a==b,(a,b)
    return 0


def project(scene,p):
    # Independent 36 mm perspective projection, Blender Z-up, horizontal gate.
    c=p['camera']
    pos=Vector(c['position'])
    front=(Vector(c['target'])-pos).normalized()
    right=front.cross(Vector((0,0,1))).normalized()
    up=right.cross(front).normalized()
    w,h=p['render']['width'],p['render']['height']
    errors=[]
    for x in (-7,-3,0,3,7):
        for y in (-1,1):
            for z in (0,2,4):
                pt=Vector((x,y,z))
                d=pt-pos
                k=c['lens_mm']*w/(36*front.dot(d))
                actual=world_to_camera_view(scene,scene.camera,pt)
                errors.append(math.hypot(w*(actual.x-.5)-k*right.dot(d),h*(actual.y-.5)-k*up.dot(d)))
    return max(errors)


if bpy.data.filepath or not bpy.app.background:
    raise RuntimeError('Run only in a fresh background session')
with tempfile.TemporaryDirectory(prefix='studio-qa-') as folder:
    for file in sorted((HERE/'presets').glob('*.json')):
        preset=read(file)
        scene=build(preset)
        path=Path(folder)/(file.stem+'.blend')
        bpy.ops.wm.save_as_mainfile(filepath=str(path),compress=True)
        bpy.ops.wm.open_mainfile(filepath=str(path),load_ui=False,use_scripts=False)
        scene=bpy.context.scene
        assert all(im.packed_file for im in bpy.data.images if im.source=='FILE' and im.users)
        assert 'Export Studio JSON.py' in bpy.data.texts
        error=compare(preset,validate(back(scene)))
        pixels=project(scene,preset)
        print('CHECK',file.name,'parameter error',error,'pixel error',pixels,flush=True)
        assert error<.0001 and pixels<.02
        bpy.ops.wm.read_factory_settings(use_empty=True)
print('PASS Studio calibration')
