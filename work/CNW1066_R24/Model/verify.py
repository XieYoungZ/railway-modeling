import os
rev=os.environ.get("REV","24")
import bpy,json,math,hashlib,itertools
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from pathlib import Path
P=Path(__file__).resolve().parent
d=json.loads((P/'CNW1066_dimensions.json').read_text())
out={}
def verify(file,dx):
 path=P/file
 if file.endswith('blend'):bpy.ops.wm.open_mainfile(filepath=str(path),load_ui=False,use_scripts=False)
 else:
  bpy.ops.wm.read_factory_settings(use_empty=True)
  bpy.ops.import_scene.gltf(filepath=str(path))
 sc=bpy.context.scene;obs=sc.objects;bpy.context.view_layer.update()
 dg=bpy.context.evaluated_depsgraph_get()
 def verts(o):
  v=o.evaluated_get(dg)
  return [v.matrix_world@pt.co for pt in v.data.vertices]
 def tree(o):
  v=o.evaluated_get(dg)
  return BVHTree.FromPolygons(verts(o),[tuple(p.vertices) for p in v.data.polygons])
 def group(name):return [o for o in obs[name].children_recursive if o.type=='MESH']
 def bounds(name):
  vs=verts(obs[name])
  return [[min(c),max(c)] for c in zip(*vs)]
 def check(name,v,target,tol=.00001):
  diff=max(abs(a-b) for a,b in zip(v,target));assert diff<=tol,(name,v,target)
  return diff
 result={'sha256':hashlib.sha256(path.read_bytes()).hexdigest()}
 expect={w['name']:(w['x'],0,w['z']) for w in d['r05']['wheelsets']}
 for i,a in enumerate('BA'):
  expect['Frame'+a]=(d['coordinates']['x']['truck_pivots'][i],0,1.15)
  expect['Coupling_Point_'+a]=d['r04']['ends'][a]['mate_xyz']
  expect['Pilot'+a]=(d['coordinates']['x']['pilots'][i],0,0)
  assert obs['Coupler_'+a].parent==obs['CNW1066']
 errors={name:check(name,obs[name].matrix_world.translation,val,.001)*1000 for name,val in expect.items()}
 result['max_origin_error_mm']=max(errors.values());result['origins_mm_errors']=errors
 assert len([o for o in obs if 'radius_m' in o])==4
 coords=[v for o in obs if o.type=='MESH' for v in verts(o)]
 bb=[[min(c),max(c)] for c in zip(*coords)];result['bbox']=bb
 # Check the factory body width separately from the projecting weather shields.
 base=[v for o in obs if o.type=='MESH' and o.name not in ('Glass','CabTrim','Rubber') and not o.name.startswith('Sash') for v in verts(o)]
 check('body width',[min(v.y for v in base),max(v.y for v in base)],[-1.524,1.524])
 check('length width height',[bb[0][1]-bb[0][0],bb[1][1]-bb[1][0],bb[2][1]],[17.02965,3.408 if int(rev)>=22 else 3.048,4.3942])
 if int(rev)>=22:
  for v in coords:
   if abs(v.y)>1.52401:assert -4.42<v.x<-3.05 and 2.68<v.z<3.67
  check('window lips',bb[1],[-1.704,1.704])
  for s in (-1,1):
   for t in (-1,1):
    panel=[v for v in verts(obs['Glass']) if (v.x+3.735)*s>.64 and v.y*t>1.50]
    check('four return panes',[max(v.y for v in panel)-min(v.y for v in panel),max(v.z for v in panel)-min(v.z for v in panel)],[.116,.634])
  result['return_lights']=4
 n=d['r03b']['nominal']
 for name,key in [('Cab','cab_wall_x'),('Roof_Cab','roof_x')]:
  check(name,bounds(name)[0],[x+dx for x in n[key]],.0001)
 for i,a in enumerate('BA'):
  hood=bounds('Hood_'+a);check(a,[hood[0][i],hood[0][1-i],hood[1][1],hood[2][1]],[n['hood_tip_x'][i],n['cab_wall_x'][i]+dx,.86,3.6957])
  check(a,bounds('Pilot_plate_'+a)[0][i:i+1],[d['coordinates']['x']['pilots'][i]])
 check('deck',bounds('Walkway')[2][1:],[1.5494])
 result['hood_lengths']=[abs(bounds('Hood_'+a)[0][1]-bounds('Hood_'+a)[0][0]) for a in 'BA']
 # Compare evaluated mesh samples with the R03b curves in Blender coordinates.
 def bez(c,t):
  v=1-t
  return [sum(a*b for a,b in zip(axis,[v**3,3*v*v*t,3*v*t*t,t**3])) for axis in zip(*c)]
 def setback(y):
  lo=0;hi=1
  for i in range(36):
   t=(lo+hi)/2
   yy,value=bez(d['r03b']['hood']['abs_y_setback_controls'],t)
   if yy<y:lo=t
   else:hi=t
  return value
 samples={}
 for name in ['Hood_A','Hood_B','Roof_Cab']:
  vs=verts(obs[name]);errs=[]
  if name=='Roof_Cab':
   for i in range(-24,25):
    q=i/24; z=max(p.z for p in vs if abs(p.y-q*1.524)<.00001)
    errs.append(abs(z-(4.3942-.66*(1.32*q*q-.32*q**4))))
  else:
   s=1 if name=='Hood_A' else -1
   for j in range(-20,21):
    y,loss=bez(d['r03b']['hood']['abs_y_drop_controls'],abs(j)/20)
    row=[v for v in vs if abs(v.y-math.copysign(y,j))<.00001]
    errs.extend([abs(max(v.z for v in row)-(3.6957-loss)),abs(max(v.x*s for v in row)-((6.86 if s==1 else 7.18)-setback(y)))])
  assert max(errs)<.00001
  samples[name]={'max_error_mm':max(errs)*1000,'samples':len(errs)}
 result['R03b']=samples
 # clearance along Z and triangle overlap with all fixed deck/slot parts
 for a in 'AB':
  peers=group('Chassis')+group('Pilot'+a);coupler=group('Coupler_'+a)
  tb={o:tree(o) for o in peers+coupler}
  pairs=list(itertools.product(coupler,peers))
  hits=[(l.name,r.name) for l,r in pairs if tb[l].overlap(tb[r])]
  print("HITS",hits)
  for side in 'LR':
   o=obs['Seat_'+a+side];q=obs['Draft_yoke_'+a]
   gap=bounds(q.name)[2][0]-bounds(o.name)[2][1]
   assert abs(gap)<.000001 and tb[o].overlap(tb[q])
   result[o.name+'_contact_mm']=gap*1000
   hits.remove((q.name,o.name))
  assert not hits and len(pairs)>0,hits
  top=max(v.z for o in coupler for v in verts(o));gap=bounds('Underframe')[2][0]-top
  check(a,[gap],[.0154])
  # bidirectional vertex-to-triangle samples. Never a continuous minimum.
  def near(l,r):return min(tb[r].find_nearest(v)[3] for v in verts(l))
  for part in ('Pilot_plate_'+a,'Underframe'):
   q=obs[part];sample=min((min(near(o,q),near(q,o)),o.name) for o in coupler)
   result[part+'_'+a]=[sample[0]*1000,sample[1]]
  result[a]={'pairs':len(pairs),'intersections':hits,'vertical_envelope_gap_mm':gap*1000}
 # round tread sample and flange inside 1435 gauge
 wheels=[obs[w['name']] for w in d['r05']['wheelsets']]
 for o in wheels:
  assert o.parent==obs['Frame'+o.name[-2]]
  check('radius',[o['radius_m']],[.508])
  for t in [m for m in o.children if m.name.startswith('Tyre')]:
   v=verts(t);check('rail',[min(p.z for p in v if .71749<abs(p.y)<.82051)],[0])
   assert max(abs(p.y) for p in v if p.z<-.0001)<.7175
 # Test signed roll in the Blender coordinate system on reimport too.
 for o in wheels:
  rest=o.matrix_world.copy()
  for dist in [math.pi*.254,0,-math.pi*.254,0]:
   o.rotation_mode='XYZ';o.rotation_euler.y=dist/o['radius_m'];bpy.context.view_layer.update()
   v=o.matrix_world@Vector((0,0,.508))-rest.translation
   check('roll',v,(.508*math.sin(dist/.508),0,.508*math.cos(dist/.508)))
 result['roll_checked']=len(wheels)
 for a in 'AB':
  fr=obs['Frame'+a];fr.rotation_mode='XYZ'
  for deg in [i/2 for i in range(-18,19)]+[0]:
   fr.rotation_euler.z=math.radians(deg);bpy.context.view_layer.update()
   for w in wheels:
    if w.parent!=fr:continue
    offset=expect[w.name][0]-expect[fr.name][0];p=w.matrix_world.translation-fr.matrix_world.translation
    check('yaw',p[:2],[offset*math.cos(math.radians(deg)),offset*math.sin(math.radians(deg))])
   check('fixed',obs['Coupling_Point_'+a].matrix_world.translation,expect['Coupling_Point_'+a])
   moving=group(fr.name);fixed=group('Chassis')+group('Pilot'+a)+group('Coupler_'+a)
   trees={o:tree(o) for o in moving+fixed}
   tests=[(l,r) for l in moving if not l.name.startswith('Pivot_seat') for r in fixed]
   tests.extend((l,r) for l in moving if l.name.startswith(('Tyre','Web_')) for r in moving if r.parent==fr)
   clash=[(l.name,r.name) for l,r in tests if trees[l].overlap(trees[r])]
   print('YAW',a,deg,len(tests),clash[:8])
   assert not clash
   result['yaw_pairs']=result.get('yaw_pairs',0)+len(tests)
 result['UV_absent']=[o.name for o in obs if o.type=='MESH' and not o.data.uv_layers]
 assert all(name in [q.name for a in 'AB' for q in group('Coupler_'+a)] for name in result['UV_absent'])
 out[file]=result;print('DONE',file,result['max_origin_error_mm'],result['A'],result['Underframe_A'],result['Pilot_plate_A_A'])
for file in (f'CNW1066_R{rev}.blend',f'CNW1066_R{rev}.glb'):verify(file,.36 if 'alt' in file else 0)
(P/f'../QA/R{rev}_verify.json').write_text(json.dumps(out,indent=2))
