# All dimensions in metres, absolute coordinates under zero-offset Body or Chassis.
from collections import defaultdict
groups=defaultdict(lambda:[[],[]])
def solid(key,rings):
 v,f=groups[key];i=len(v);m=len(rings[0])
 for k,ring in enumerate(rings):
  v.extend(ring)
  if k:
   for j in range(m):
    a=i+(k-1)*m+j;b=i+(k-1)*m+(j+1)%m
    f.append((a,b,b+m,a+m))
 f.extend([list(range(i,i+m)),list(range(len(v)-m,len(v)))])
def block(key,x,y,z,w,b,h):
 solid(key,[[(x+i*w/2,y+j*b/2,z+k*h/2) for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]] for k in (-1,1)])
def pipe(key,pts,rad=.019,N=6):
 ps=list(map(Vector,pts));ds=[(b-a).normalized() for a,b in zip(ps,ps[1:])]
 u=ds[0].orthogonal().normalized();rings=[]
 for i,p in enumerate(ps):
  a=ds[max(0,i-1)];b=ds[min(i,len(ds)-1)]
  z=(a+b).normalized();u=a.rotation_difference(z)@u;v=z.cross(u)
  rings.append([p+rad*(u*cos(j*2*pi/N)+v*sin(j*2*pi/N)) for j in range(N)])
  u=z.rotation_difference(b)@u
 solid(key,rings)
def disk(key,x,y,profile,N=16):
 solid(key,[[(x+rad*cos(j*2*pi/N),y+rad*sin(j*2*pi/N),z) for j in range(N)] for z,rad in profile])
exec(compile((P/'R21.py').read_text(),'R21.py','exec'))
# R10: opaque glazing, metal sash and inset rubber.
for t in [-1,1]:
 for s in [-1,1]:
  x=cx+s*light_pitch/2;wall=cab2 if s==1 else cab1
  for key,dep,w,b in [('Sash',.012,0,0),('Rubber',.021,.045,.042),('Glass',.026,.084,.09)]:
   for side in (True,False):
    hw=((light_pitch-.022 if side else .426)-w)/2;hh=((sash_height if side else .97)-b)/2
    shape=rounded(-hw,hw,-hh,hh,.049 if not b else .034,1)
    solid(key,[[(x+j,t*(cw+o),sash_z+k) if side else (wall+s*o,t*1.161+j,3.157+k) for j,k in shape] for o in [dep-.014,dep]])
  block('CabDoors',wall+s*.004,t*1.161,2.64,.014,.549,2.104)
  block('CabTrim',wall+s*.02,t*1.33,2.44,.031,.106,.028)
  block('CabTrim',wall+s*.036,t*1.159,3.657,.084,.509,.032)
 block('CabTrim',cx,t*1.501,2.621+sill_delta,sash_width+.097,.044,.043)
 block('CabTrim',cx,t*1.498,3.642,sash_width+.152,.043,.036)
 # Access panels with recessed dark reveals, short banks of stamped louvres.
 for start,end,count in [(-7.0,-4.77,4),(-2.7,4.96,14)]:
  pitch=(end-start)/count
  block('Reveals',(start+end)/2,t*.865,2.48,end-start,.014,1.676)
  for j in range(count):
   x=start+(j+.5)*pitch
   block('Doors',x,t*.88,2.48,pitch-.016,.023,1.646)
   if start==-2.7:continue
   block('Handles',x+.18,t*.903,2.43,.031,.034,.139)
   if j%2==0:
    for z in [1.91,3.051]:
     block('Louvers',x,t*.894,z,.343,.01,.207)
     for k in range(3):solid('Blades',[[(x+u,t*y,z+.066*(k-1)+v) for y,v in [(.895,.027),(.924,-.012),(.895,-.012)]] for u in [-.178,.178]])
# Long hood roof access covers, radiator screen, exhaust and short hood steam vent
for j in range(5):
 x=-.79+1.223*j
 block('Hatches',x,0,3.686,1.198,1.012,.056)
 for t in [-1,1]:block('Hinges',x,t*.438,3.726,.227,.038,.03)
disk('TopGrille',5.745,0,[(3.619,.702),(3.733,.702),(3.75,.659)],24)
disk('Screens',5.745,0,[(3.749,.615),(3.756,.615)],24)
for j in range(-10,11):
 y=j*.056;block('Hinges',5.745,y,3.766,2*math.sqrt(.61**2-y*y),.016,.021)
for x in (5.51,5.98):block('Hinges',x,0,3.781,.024,1.14,.021)
disk('StackBase',-1.98,0,[(3.63,.344),(3.742,.344),(3.794,.228)])
disk('Exhaust',-1.98,0,[(3.78,.196),(4.126,.179),(4.168,.212),(4.207,.212)])
disk('Screens',-1.98,0,[(4.206,.176),(4.211,.176)])
disk('StackBase',-5.88,0,[(3.63,.235),(3.766,.235),(3.78,.179),(3.939,.148),(3.969,.21)])
disk('Screens',-5.88,0,[(3.966,.162),(3.971,.162)])
disk('Hatches',-6.625,0,[(3.657,.225),(3.757,.225)])
# R11: handrails end at cab doors. Steps outboard of the frozen uncut deck.
zrail=n['side_handrail_z']
for s,a,x,wall,tip in [(1,'A',A,cab2,6.86),(-1,'B',B,cab1,-7.18)]:
 for t in [-1,1]:
  y=t*1.395
  pipe('SideRails',[(wall+s*.128,y,Z),(wall+s*.128,y,zrail-.074),(wall+s*.148,y,zrail-.021),(wall+s*.207,y,zrail),(x-s*.143,y,zrail),(x-s*.063,y,zrail-.054),(x+s*.433,y,1.397),(x+s*.433,y,.46)])
  num=7 if s==1 else 2
  for j in range(1,num+1):
   xx=wall+s*.128+(x-s*.27-wall)*j/num
   pipe('Stanchions',[(xx,y,Z-.012),(xx,y,zrail)],.022)
   block('Feet',xx,y,Z+.023,.112,.098,.058)
  for j in range(4):
   if rev<17:block('Steps',x+s*(.093+.114*j),t*1.099,Z-.273*(j+1),.19,.602,.045)
   block('Edges',x+s*(.184+.114*j),t*1.099,Z-.273*(j+1)+.012,.022,.608,.03)
  for yy in [.812,1.391]:
   solid('Steps',[[(x+s*u,t*(yy+v),z) for u,z in [(-.05,1.514),(.076,1.514),(.507,.427),(.361,.427)]] for v in [-.013,.013]])
  pipe('EndRails',[(x+s*.412,t*.815,.461),(x+s*.412,t*.815,1.365),(x-s*.033,t*.815,2.423),(x-s*.112,t*.815,zrail),(x-s*.112,t*.325,zrail),(x-s*.112,t*.267,2.446),(x-s*.112,t*.267,Z)])
  pipe('EndRails',[(x-s*.103,t*.813,Z),(x-s*.103,t*.813,zrail)],.018)
  pipe('EndRails',[(x-s*.107,t*.813,2.023),(x-s*.107,t*.267,2.023)],.015)
  for j in range(4):
   z=1.916+j*.327
   pipe('GrabIrons',[(tip-s*.115,t*.444,z),(tip+s*.047,t*.444,z),(tip+s*.047,t*.708,z),(tip-s*.16,t*.708,z)],.014,5)
  block('Boards',tip-s*.009,t*.503,3.244,.151,.447,.252)
  block('BoardGlass',tip+s*.071,t*.503,3.244,.017,.391,.198)
 for key,beg,end,rad in [('Headlights',-.063,.129,.233),('Bezel',.124,.161,.196),('Lamp'+a,.16,.174,.156)]:
  pipe(key,[(tip+s*beg,0,3.251),(tip+s*end,0,3.251)],rad,20)
 pipe('EndRails',[(x-s*.112,-.267,2.391),(x-s*.112,0,2.31),(x-s*.112,.267,2.391)],.012)
# Single air horn mounted on long hood clear of cab crown
block('Hinges',-2.276,-.401,3.788,.109,.079,.252)
solid('Horn',[[(x,-.401+rad*cos(i*pi/6),3.951+rad*sin(i*pi/6)) for i in range(12)] for x,rad in [(-2.393,.062),(-2.237,.062),(-2.166,.034),(-1.897,.069),(-1.818,.116)]])
pipe('Screens',[(-1.819,-.401,3.951),(-1.813,-.401,3.951)],.099,12)
finishes={};stages={}
for batch in range(15,min(rev,20)+1):
 exec(compile((P/f'R{batch}.py').read_text(),f'R{batch}.py','exec'))
for batch in range(22,min(rev,23)+1):
 exec(compile((P/f'R{batch}.py').read_text(),f'R{batch}.py','exec'))
lens=mat('Headlamp • lens',(.95,.812,.513),.12)
for key,(v,f) in groups.items():
 material=skin
 if key in 'Sash CabTrim Blades RadFins Hinges TopGrille StackBase Feet Steps Headlights Boards'.split():material=top
 if key in 'Rubber Reveals Handles Louvers Screens Exhaust BoardGlass'.split():material=dark
 if key in 'Horn SideRails Stanchions EndRails GrabIrons'.split():material=steel
 if key in ['Bezel','Edges']:material=rim
 if key=='Glass':material=glass
 if key.startswith('Lamp'):material=lens
 obj=mesh(key,bpy.data.objects[truck_parts[key]] if rev>=20 and key in truck_parts else bpy.data.objects[pilot_parts[key]] if rev>=19 and key in pilot_parts else ch if key in deckparts or key in 'Feet Steps Edges SideRails Stanchions EndRails'.split() else body,v,f,material,angle=35,reuse=renewed.get(key) if rev>=23 else None)
 obj['stage']='R10' if list(groups).index(key)<list(groups).index('SideRails') else 'R11'
 print('PART',key,sum(len(face)-2 for face in f))
