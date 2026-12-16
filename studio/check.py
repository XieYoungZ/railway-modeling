import bpy as b,json
from pathlib import Path
D=b.data; s=b.context.scene;c=json.loads(Path(__file__).with_name('Studio.json').read_text())
assert c==json.loads(D.texts['Studio.json'].as_string())
assert s.render.engine=='CYCLES' and (s.render.resolution_x,s.render.resolution_y,s.render.resolution_percentage)==(1920,1080,100)
assert s.camera.data.lens==c['camera']['lens_mm'] and s.camera.data.dof.use_dof
assert len([o for o in s.objects if o.type=='LIGHT'])==len(c['lights'])
assert all(D.objects[k].data.energy==v[2] for k,v in c['lights'].items())
assert D.images['GG1_Gold_4096.png'].packed_file
assert all(o.hide_render for o in D.objects['TestRails'].children_recursive)
r=D.objects['PRR4935']
print("Camera",s.camera.name,s.camera.data.lens,"mm, samples",s.cycles.samples,"lights",len(c['lights']))
print("Train",len(r.children_recursive)+1,"objects, ShoeB",D.objects['ShoeB'].location.z)
assert len(r.children_recursive)==670 and D.objects['ShoeB'].location.z>1.9
print('PASS camera, render, train rig, atlas, lights and JSON')
