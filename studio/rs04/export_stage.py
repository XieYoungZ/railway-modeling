"""Export the rail and cove of a temporary Studio v0.1 copy for RS04."""
import bpy
import json
import sys
from pathlib import Path

out = Path(sys.argv[sys.argv.index('--') + 1]).resolve()
scene = bpy.context.scene
cfg = json.loads(bpy.data.texts['Studio.json'].as_string())
assert cfg == json.loads(Path(bpy.data.filepath).with_name('Studio.json').read_text())

bpy.ops.object.select_all(action='DESELECT')
for obj in bpy.data.collections['Railway Studio 0.1'].objects:
    if obj.type in {'MESH', 'EMPTY'} and obj.name != 'Focus':
        obj.select_set(True)

result = bpy.ops.export_scene.gltf(filepath=str(out), export_format='GLB',
    export_extras=True, export_animations=False, export_apply=True, use_selection=True)
assert 'FINISHED' in result
