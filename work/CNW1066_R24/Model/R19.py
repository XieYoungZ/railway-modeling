# R19. Local u points out from the pilot, v toward the left facing that end.
# Geometry is baked into the two fixed pilot frames. No new kinematic axes.
pilot_parts={}
def pilot_detail(end,direction):
 def key(label,material):
  k=label+'_'+end
  pilot_parts[k]='Pilot'+end
  finishes[k]=material
  stages[k]='R19'
  return k
 doubler=key('PilotDoublers','top')
 flange=key('PilotWebs','steel')
 bolts=key('PilotFasteners','top')
 metal=key('PinHardware','rim')
 lever=key('CutLever','top')
 cradle=key('LeverBrackets','steel')
 air=key('BrakePipe','top')
 valve=key('AngleCock','brass')
 tubing=key('TrainHose','rubber')
 clip=key('HoseFerrules','rim')
 glad=key('Gladhand','top')
 def turn(k,p,axis,profile,N=12):
  a=Vector(axis).normalized()
  b=a.orthogonal().normalized()
  c=a.cross(b)
  solid(k,[[Vector(p)+u*a+r*(cos(i*2*pi/N)*b+sin(i*2*pi/N)*c) for i in range(N)] for u,r in profile])
 def foot(k,profile,start,stop):
  solid(k,[[(x,y,z) for y,z in profile] for x in (start,stop)])
 def fasten(x,y,z,r=.017):
  turn(bolts,(x,y,z),(1,0,0),[(-.004,r*1.33),(.004,r*1.33),(.007,r*1.12)])
  turn(metal,(x,y,z),(1,0,0),[(.005,r),(.015,r),(.018,r*.82)],6)
 # Reinforced flanks and wear strips below the coupler. Unchanged draft pocket.
 for t in (-1,1):
  foot(doubler,[(t*y,z) for y,z in [(.402,.373),(.535,.373),(.631,.479),(.631,1.118),(.568,1.205),(.402,1.205)]],-.006,.018)
  for z in (.445,.584,.965,1.125):
   fasten(.018,t*.468,z,.018)
  # Tapered gussets running back into the plate.
  for y in (.602,.994):
   solid(flange,[[(u,t*(y+a),z) for u,z in [(-.006,.342),(.072,.342),(.072,.505),(.019,.92),(-.006,.92)]] for a in (-.012,.012)])
  foot(flange,[(t*y,z) for y,z in [(.916,.328),(1.068,.405),(1.153,.539),(1.153,1.206),(.949,1.206),(.949,.55)]],-.008,.011)
  for z in (.525,.736,.947,1.145):fasten(.011,t*1.088,z,.016)
  # End-sill plate, fastener row, face-mounted cut lever hangers.
  block(doubler,.008,t*.604,1.256,.021,.395,.103)
  for y in (.455,.548,.641,.734):fasten(.0185,t*y,1.258,.014)
  for y in (.496,.782):
   block(cradle,.014,t*y,1.402,.035,.086,.138)
   block(cradle,.072,t*y,1.395,.10,.042,.039)
   turn(cradle,(.12,t*y,1.395),(0,1,0),[(-.035,.035),(.035,.035)])
   for z in (1.353,1.45):fasten(.0315,t*y,z,.009)
   for dv in (-.042,.042):
    pin(metal,(.12,t*y+dv-.005,1.395),(0,1,0),.010,.023,10)
  # Downturned end releases, outboard of the centring casting.
  bent(lever,[(.12,t*.862,1.395),(.12,t*1.005,1.395),(.145,t*1.067,1.295),
              (.145,t*1.067,1.041),(.143,t*.982,.997)],.016,.047)
  pin(cradle,(.143,t*.973,.992),(0,t*.882,.47),.098,.021,10)
 # A continuous cross shaft with a lifted centre and a static release crank.
 bent(lever,[(.12,-.882,1.395),(.12,-.296,1.395),(.147,-.217,1.442),(.147,.217,1.442),
             (.12,.296,1.395),(.12,.882,1.395)],.016,.038)
 turn(cradle,(.147,0,1.442),(0,1,0),[(-.055,.034),(-.042,.039),(.042,.039),(.055,.034)])
 bent(lever,[(.147,0,1.442),(.275,0,1.455),(.343,0,1.391),(.343,0,1.342)],.015,.033)
 pin(metal,(.343,-.033,1.349),(0,1,0),.066,.018,10)
 # Pair of short drop links and a cross pin over the drawbar. Depicted at rest.
 for t in (-1,1):
  block(cradle,.343,t*.019,1.239,.027,.011,.235)
 pin(metal,(.343,-.035,1.13),(0,1,0),.07,.015,10)
 block(lever,.343,0,1.129,.039,.029,.037)
 block(flange,.012,0,.256,.036,1.841,.063)
 for j in range(-5,6):fasten(.030,j*.169,.256,.014)
 # Single train brake connection. Hose is uncoupled. Profile is a visual study.
 p=Vector((0,-.501,.784));ax=(1,0,0)
 turn(air,p,ax,[(.01,.094),(.036,.094),(.048,.076),(.049,.041),(.142,.041)],16)
 for i in range(4):
  a=pi*.25+i*pi*.5
  fasten(.042,p.y+.066*cos(a),p.z+.066*sin(a),.011)
 turn(air,p,ax,[(.092,.048),(.105,.058),(.133,.058),(.143,.047),(.229,.047),(.236,.035),(.26,.035)],8)
 turn(valve,p,ax,[(.147,.051),(.158,.059),(.207,.059),(.22,.048)],10)
 turn(valve,p+Vector((.183,0,0)),(0,0,1),[(.036,.031),(.066,.031),(.074,.024),(.095,.024)],8)
 block(air,.182,-.547,.885,.029,.139,.018)
 pin(metal,(.182,-.501,.886),(0,0,1),.016,.014)
 block(valve,.182,-.592,.886,.036,.062,.025)
 # Curved sweep. Keep the upper hose outside the striker and pass below
 # the fixed head before turning the coupling inward.
 points=[(.232,-.501,.784),(.452,-.501,.784),(.433,-.313,.47),(.484,-.175,.373)]
 line=[bez(points,i/32) for i in range(33)]
 pipe(tubing,line,.029,14)
 for i in (1,3,5):
  turn(clip,line[i],Vector(line[i+1])-Vector(line[i-1]),[(-.006,.031),(-.004,.034),(.005,.034),(.007,.031)],12)
 tip=Vector(line[-1]);d=(tip-Vector(line[-2])).normalized()
 turn(clip,tip,d,[(-.064,.031),(-.06,.037),(-.049,.037),(-.042,.033),(-.023,.033),(-.018,.038),(-.006,.038),(.001,.033)])
 turn(glad,tip,d,[(-.008,.032),(.027,.032),(.046,.044),(.072,.044)],10)
 c=tip+.062*d
 turn(glad,c,ax,[(-.04,.044),(-.016,.055),(.019,.055),(.028,.048)],16)
 turn(tubing,c,ax,[(.027,.035),(.034,.035)],16)
 turn(clip,c,ax,[(.032,.024),(.036,.024)],14)
 turn(tubing,c,ax,[(.035,.017),(.037,.017)],12)
 # Forged retaining lug in the axial section. A straight extrusion keeps
 # the inside corner of the hook clear, without a self-folding swept tube.
 lug=[(-.009,-.026),(-.009,-.054),(.005,-.067),(.052,-.067),
      (.065,-.054),(.065,-.031),(.049,-.031),(.049,-.048),(.014,-.048),(.014,-.026)]
 solid(glad,[[c+Vector((x,y,z)) for x,y in lug] for z in (-.036,-.014)])
 # Fixed B-end orientation is a half-turn, with no negative scale.
 for name,parent in pilot_parts.items():
  if parent=='Pilot'+end:
   verts=groups[name][0]
   verts[:]=[(direction*x,direction*y,z) for x,y,z in verts]
pilot_detail('A',1)
pilot_detail('B',-1)
