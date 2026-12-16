"""Run on freshly reopened model. BVH tests at real, evaluated Blender transforms."""
import bpy as b, math,itertools
from mathutils.bvhtree import BVHTree
from mathutils import Vector
O=b.data.objects;r=O['PRR4935']
import json
from pathlib import Path
poses=json.loads((Path(__file__).parent/'checks/poses.json').read_text())
for ob in O:
 if ob.name.startswith(('FrameA','FrameB','PilotA','PilotB')):ob.animation_data_clear()
def pose(data):
 for key,(a,z,p,x,w) in zip('AB',data):
    obj=O['Frame'+key];obj.rotation_euler.z=a;obj.location.y=-z
    obj=O['Pilot'+key];obj.rotation_euler.z=p;obj.location.x=x;obj.location.y=-w
 b.context.view_layer.update()
def meshgroup(group):
    vs=[];fs=[]
    for ob in group:
        if ob.type!='MESH':continue
        obj=ob.evaluated_get(dg);me=obj.data;start=len(vs)
        vs.extend(obj.matrix_world@v.co for v in me.vertices)
        fs.extend(tuple(start+i for i in p.vertices) for p in me.polygons)
    return BVHTree.FromPolygons(vs,fs,epsilon=0)
def groups():
    g={}
    for t in 'AB':
        f=O['Frame'+t];p=O['Pilot'+t]
        g[t+'frame']=[o for o in f.children if not o.name.startswith(('Bolster_','Pilot seat','Joint eye','Pin head','Hinge kingpin','Articulation lug'))]+list(O['Coupler_'+t].children_recursive)+list(O['PilotDeck_'+t].children_recursive)
        g[t+'truck']=list(p.children)
        g[t+'running']=[o for z in [f,p] for w in z.children if 'radius_m' in w for o in w.children]
        g[t+'bracket']=[o for o in f.children if o.name.startswith(('Bolster_','Pilot seat','Joint eye','Pin head','Hinge kingpin','Articulation lug'))]
    g['shell']=[o for o in O['Body'].children_recursive if o.type=='MESH' and min((o.matrix_world@Vector(v)).z for v in o.bound_box)<1.53]
    return g
issues=set()
for a,d,data in poses[:11]:
    pose(data);dg=b.context.evaluated_depsgraph_get()
    g=groups();trees={k:meshgroup(v) for k,v in g.items()}
    for i,j in itertools.combinations(g,2):
        if i[0]==j[0] and 'bracket' in j and 'running' not in i:continue
        if 'bracket' in i and 'bracket' in j:continue
        if 'bracket' in i and j=='shell':continue
        if trees[i].overlap(trees[j]):
            for x in g[i]:
                if x.type!='MESH':continue
                bvh=meshgroup([x])
                if not bvh.overlap(trees[j]):continue
                for y in g[j]:
                    if y.type=='MESH' and bvh.overlap(meshgroup([y])):
                        issues.add((a,x.name,y.name))
    print('pose',a,d,'cumulative hits',len(issues))
print('intersections',sorted(issues)[:37])
assert not issues
print('PASS sampled surface checks (excludes seating, hinge and same-rigid-group contacts)')
