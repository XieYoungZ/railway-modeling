import bpy
from pathlib import Path
P=Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(P/'CNW1066_R12.glb'))
for key in ['LampA','LampB','Hood_A','Hood_B','Doors','Cab','BoardGlass']:
 o=bpy.data.objects[key]; print(key,o.active_material.name)
assert bpy.data.objects['LampA'].active_material!=bpy.data.objects['LampB'].active_material
exec((P/'views.py').read_text().split("view('side'")[0])
view('glb_side',(0,-1,0),17.6,1920,540)
