import json,struct,pathlib
d=(pathlib.Path(__file__).resolve().parent.parent/'out/TestLocomotive.glb').read_bytes()
g=json.loads(d[20:20+struct.unpack_from('<I',d,12)[0]])
print(len(g['nodes']),'nodes')
print(sum(g['accessors'][p['indices']]['count']//3 for n in g['nodes'] if 'mesh' in n for p in g['meshes'][n['mesh']]['primitives']),'triangles')
for n in g['nodes']:
 if n.get('name') in ['FrameA','AxleAD0','LowerBL','UpperBL','ShoeA','LampA','Body']:print(n)
