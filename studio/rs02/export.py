"""Export the pose, rail and cove of a temporary Studio v0.1 copy for RS02."""
import bpy
import json
import sys
from pathlib import Path

out = Path(sys.argv[sys.argv.index('--') + 1]).resolve()
scene = bpy.context.scene
train = bpy.data.objects['PRR4935']
cfg = json.loads(bpy.data.texts['Studio.json'].as_string())
assert cfg == json.loads(Path(bpy.data.filepath).with_name('Studio.json').read_text())
train.update_tag()
scene.frame_set(2)
bpy.context.view_layer.update()
assert len(train.children_recursive) == 670 and abs(train['pantoB'] - .83) < 1e-5
assert abs(bpy.data.objects['ShoeB'].location.z - 2.0427954) < 1e-4

bpy.ops.object.select_all(action='DESELECT')
for obj in [train, *train.children_recursive, *bpy.data.collections['Railway Studio 0.1'].objects]:
    if obj.type in {'MESH', 'EMPTY'} and obj.name != 'Focus':
        obj.select_set(True)

result = bpy.ops.export_scene.gltf(filepath=str(out), export_format='GLB',
    export_extras=True, export_animations=False, export_apply=True, use_selection=True)
assert 'FINISHED' in result
