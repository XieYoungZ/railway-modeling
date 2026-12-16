"""Export from freshly opened file so all driver dependency relations are active."""
import bpy as b
from pathlib import Path
out=Path(__file__).resolve().parent.parent/'out'
obj=b.data.objects
r=obj['PRR4935']
print('Before',r['pantoB'],obj['ShoeB'].location.z)
r.update_tag();b.context.scene.frame_set(1);b.context.view_layer.update()
print('After',r['pantoB'],obj['ShoeB'].location.z)
assert obj['ShoeB'].location.z>1.9
b.ops.object.select_all(action='DESELECT')
for n in [r,*r.children_recursive]:n.select_set(True)
b.ops.export_scene.gltf(filepath=str(out/'PRR_GG1_4935_P253.glb'),export_format='GLB',export_animations=False,export_extras=True,export_apply=True,use_selection=True)
