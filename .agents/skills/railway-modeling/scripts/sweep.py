"""Blender background sweep. Read trusted rig and a JSON plan. Never save the scene."""
import itertools
import json
import math
from pathlib import Path
import sys

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree


def check(condition, message):
    if not condition:
        raise ValueError(message)


def main():
    plan = json.loads(Path(sys.argv[sys.argv.index('--')+1]).read_text())
    scene = bpy.context.scene
    root = scene.objects[plan['root']]
    nodes = {o.name:o for o in [root,*root.children_recursive]}
    names = list(plan['controls'])
    sequences = list(plan['controls'].values())
    pairs = plan.get('pairs', [])
    joints = plan.get('joints', [])
    check(names and (pairs or joints), 'need controls and at least one assertion')
    for name, values in zip(names, sequences):
        check(name in root and isinstance(root[name], (int,float)), 'missing control '+name)
        check(isinstance(values,list) and len(set(values))>=2 and all(math.isfinite(v) for v in values),
              'supply at least two distinct values per control')
        if isinstance(root[name],int):
            check(all(v==int(v) for v in values),'non-integral control '+name)
    for a,b in pairs:
        check(a!=b and nodes[a].type==nodes[b].type=='MESH','pair must name two distinct mesh objects')
    for j in joints:
        check(j['left'][0]!=j['right'][0] and j['limit']>=0 and math.isfinite(j['limit']),'invalid joint')
    mode = plan.get('mode','product')
    check(mode in ('product','zip'),'expected product or zip')
    if mode=='zip':
        check(len(set(map(len,sequences)))==1,'zip lengths differ')
    samples=zip(*sequences) if mode=='zip' else itertools.product(*sequences)
    peaks = [0.]*len(joints)
    starts = {}
    travel = {}
    issues = []
    count = 0
    for count, values in enumerate(samples,1):
        pose = dict(zip(names,values))
        for name,value in pose.items():
            root[name] = type(root[name])(value)
        root.update_tag()
        scene.frame_set(scene.frame_current)
        bpy.context.view_layer.update()
        dg=bpy.context.evaluated_depsgraph_get()
        evaluated={}
        trees={}

        def obj(name):
            if name not in evaluated:
                source=nodes[name]
                if source.animation_data:
                    check(all(fc.driver.is_valid for fc in source.animation_data.drivers),'invalid driver '+name)
                evaluated[name]=source.evaluated_get(dg)
            return evaluated[name]

        def point(spec):
            name,xyz=spec
            p=obj(name).matrix_world @ Vector(xyz)
            check(len(p)==3 and all(map(math.isfinite,p)),'invalid joint coordinate')
            return p

        def tree(name):
            if name not in trees:
                o=obj(name)
                mesh=o.data
                check(len(mesh.polygons)>0, 'empty mesh '+name)
                trees[name]=BVHTree.FromPolygons([o.matrix_world@v.co for v in mesh.vertices],
                            [tuple(f.vertices) for f in mesh.loop_triangles],all_triangles=True)
            return trees[name]

        for i,j in enumerate(joints):
            error=(point(j['left'])-point(j['right'])).length
            peaks[i]=max(peaks[i],error)
            if error>j['limit']:
                issues.append([pose,'closure',i,error])
        for a,b in pairs:
            hits=tree(a).overlap(tree(b))
            if hits:
                issues.append([pose,'overlap',a,b,len(hits)])
        for key,spec in plan.get('travel',{}).items():
            p=point(spec['point'])
            travel[key]=max(travel.get(key,0.),(p-starts.setdefault(key,p)).length)
    for key,d in travel.items():
        minimum=plan['travel'][key]['minimum']
        check(minimum>0 and math.isfinite(minimum),'invalid minimum')
        if d<minimum:
            issues.append(['insufficient travel',key,d])
    print('SWEEP',json.dumps(dict(samples=count,max_errors=peaks,travel=travel,
           pairs=len(pairs),issues=len(issues),examples=issues[:5])))
    check(not issues, 'motion QA failed')


if __name__=='__main__':
    main()
