"""G06 sampled clearance in the evaluated .blend. Units metres."""
import bpy as b,math,os
from mathutils.bvhtree import BVHTree
from mathutils import Vector
from itertools import combinations
from collections import Counter
O=b.data.objects;r=O['PRR4935'];sc=b.context.scene
def tree(o):
    ob=o.evaluated_get(dg);m=ob.data
    return BVHTree.FromPolygons([ob.matrix_world@v.co for v in m.vertices],[tuple(f.vertices) for f in m.loop_triangles],all_triangles=True)
def move(v):
    r['pantoA']=float(v);r['pantoB']=1.-v;r.update_tag();sc.frame_set(2);b.context.view_layer.update()
move(0);dg=b.context.evaluated_depsgraph_get()
fixed={o.name:tree(o) for o in O if o.type=='MESH' and o.name.startswith(('Roof ','AirHorn','Insulator','Conduit','GG1 • welded','Spring_bank','Panto_cradle'))}
hits=Counter();excluded=Counter()
N=int(os.getenv('STEPS','100'))
def test(a,at,bn,bt,v):
    pairs=at.overlap(bt)
    if not pairs:return
    # Axis seats: only allow contacts on the rotating link's end bosses.
    seat=None
    if a.startswith('Lower_tubes_') and bn.startswith('Panto_cradle_'):seat=0
    if a.startswith('Lower_tubes_') and bn.startswith('Elbow_') and a[-2:]==bn[-2:]:seat=1.46
    if a.startswith('Upper_tubes_') and bn.startswith('Collector_bridge_'):seat=1.46
    if a.startswith('Upper_tubes_') and bn.startswith('Elbow_') and a[-2:]==bn[-2:]:seat=0
    if seat is not None:
        m=O[a].data
        if all(min(abs(abs(m.vertices[k].co.x)-seat) for k in m.loop_triangles[i].vertices)<.041 for i,j in pairs):
            excluded[a,bn]+=1;return
    hits[a,bn]+=1
    if hits[a,bn]==1:print('collision',v,a,bn,len(pairs),pairs[:2])
peak=0
for i in range(N+1):
    move(i/N)
    for t in 'AB':
        p=O['Pantograph'+t];shoe=O['Shoe'+t]
        v=r['panto'+t];ang=.066+.854*v
        dz=2*1.46*math.sin(ang)
        assert abs(shoe.location.z-dz)<1e-6
        assert (shoe.matrix_world.to_3x3()@Vector((0,0,1))-Vector((0,0,1))).length<1e-6
        for f,tag in [(-1,'L'),(1,'R')]:
            lower=O['Lower'+t+tag];upper=O['Upper'+t+tag]
            for j in (-1,1):
                expected=shoe.matrix_world@Vector((f*.108,j*.436,0))
                actual=upper.matrix_world@Vector((-f*1.46,j*.436,0))
                peak=max(peak,(expected-actual).length)
                assert (expected-actual).length<4e-6
            assert (lower.matrix_world@Vector((f*1.46,0,0))-upper.matrix_world.translation).length<4e-6
        moving={o.name:tree(o) for o in p.children_recursive if o.type=='MESH' and o.parent!=p}
        assert len(moving)==8
        for a,at in moving.items():
            for bn,bt in fixed.items():test(a,at,bn,bt,v)
        for a,bn in combinations(sorted(moving),2):
            if O[a].parent==O[bn].parent:continue
            if a.startswith(('Elbow','Collector')):a,bn=bn,a
            test(a,moving[a],bn,moving[bn],v)
print('Non-seat hits',hits,'joint categories',len(excluded))
print('poses per end',N+1,'max closure error m',peak)
assert not hits
print('G06 PASS')
horns=[k for k in fixed if k.startswith('AirHorn')]
assert len(horns)==6
for k in horns:
 for j in fixed:
  if j.startswith(('Roof ','Insulator','Conduit','Spring_bank','Panto_cradle')):
   assert not fixed[k].overlap(fixed[j]),(k,j)
 shell=[j for j in fixed if j.startswith('GG1 • welded')]
 assert bool(any(fixed[k].overlap(fixed[j]) for j in shell))==k.startswith('AirHornMount'),k
for t in 'AB':
 assert fixed['AirHornMount_'+t].overlap(fixed['AirHornHead_'+t])
 assert fixed['AirHornBell_'+t].overlap(fixed['AirHornHead_'+t])
 marker=O['HornEmitter_'+t].matrix_world.translation
 print('G14',t,tuple(marker))
 assert abs(abs(marker.x)-6.23)<.00001
print('G14 clearance PASS')
