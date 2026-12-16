# TP-600 Figs 3-2 and 6-2. X positive to long hood. Upper water envelope
# is inside the solid cab. Refine the old R07 nodes without rebasing origins.
bpy.context.view_layer.update()
renewed={o.name:o for o in ch.children if o.name.startswith(('Fuel_','Water_','Tank_','Strap_foot_'))}
assert len(renewed)==38,len(renewed)
def underbody_detail():
 before=set(groups)
 def across(k,x,z,t,profile,N=20):
  solid(k,[[(x+r*cos(2*pi*i/N),t*y,z+r*sin(2*pi*i/N)) for i in range(N)] for y,r in profile])
 def plate(k,t,y0,y1,profile):
  solid(k,[[(x,t*y,z) for x,z in profile] for y in (y0,y1)])
 def bolt(x,t,y,z,r=.013):
  pin('SillStuds',(x,t*y,z),(0,t,0),.014,r,6)
 # Transverse, round-ended lower tank. End plates and folded rim.
 a,b,z0,z1,rad=-2.084,.082,.307,1.083,.354
 def tanksection(d):
  return rounded(a-d,b+d,z0-d,z1+d,rad+d,9)
 plate('Fuel_tank',1,-1.186,1.186,tanksection(0))
 for i,y in enumerate([-1.156,-.81,.81,1.156]):
  # narrow outside straps, hollow cross section to keep the ends uncovered
  k='Fuel_band_'+str(i)
  # Separate closed rings using the tank profile as a loop.
  v,f=groups[k];m=len(tanksection(-.006))
  for j,((x,z),(u,w)) in enumerate(zip(tanksection(-.006),tanksection(.019))):
   v.extend([(x,y-.027,z),(u,y-.027,w),(u,y+.027,w),(x,y+.027,z)])
   for i0 in range(4):
    q=j*4+i0;r=j*4+(i0+1)%4
    f.append([q,r,(r+4)%(m*4),(q+4)%(m*4)])
 # The upper envelope inside Cab is an external-layout proxy, not a capacity model.
 block('Water_tank',cx,0,2.011,1.582,2.55,.847)
 for i,u in enumerate([-.65,-.265,.265,.65]):
  block('Water_band_'+str(i),cx+u,0,2.011,.039,2.576,.865)
 # Upper and lower cross members. First two support the tank, last two the battery.
 for i,x in enumerate([-1.563,-.439,.554,1.816]):
  tank=i<2
  bottom=1.071 if tank else 1.23
  block('Tank_saddle_'+str(i),x,0,(bottom+1.312)/2,.112,2.53,1.312-bottom)
  for t in (-1,1):
   k=str(i)+'_'+str(t)
   y=1.224 if tank else 1.271
   block('Tank_hanger_'+k,x,t*y,.794,.066,.034,.966)
   block('Strap_foot_'+k,x,t*(y-.157),.304,.096,.364,.055)
   block('HangerShoes',x,t*y,1.201,.164,.052,.127)
   for dx in (-.046,.046):bolt(x+dx,t,y+.021,1.215,.019)
   block('HangerShoes',x,t*y,.379,.092,.05,.104)
   bolt(x,t,y+.018,.378,.021)
   for dz in (.46,.998):bolt(x,t,y+.014,dz)
   pin('SillStuds',(x,t*y,.261),(0,0,1),.033,.03,6)
   plate('SillKnees',t,1.082,1.108,[(x-.19,1.309),(x+.19,1.309),(x+.048,1.138),(x-.048,1.138)])
 # Fig 3-2, callout 24. Two levels with a corner radius on the bottom return.
 plate('BatteryCase',1,-1.226,1.226,rounded(.361,2.009,.32,1.253,.08,6))
 for t in (-1,1):
  plate('TankWeld',t,1.181,1.199,tanksection(-.022))
  plate('TankFace',t,1.196,1.203,tanksection(-.037))
  # Lower filler and fuel gauge on the visible transverse end.
  x=-1.035
  across('Fuel_port_'+str(t)+'_0',x,.958,t,[(1.157,.078),(1.23,.078),(1.255,.062)])
  across('Fuel_port_'+str(t)+'_1',x,.958,t,[(1.248,.073),(1.276,.073),(1.282,.064)])
  block('FillLugs',x,t*1.284,.958,.109,.018,.025)
  across('GaugeBezel',-.838,.804,t,[(1.197,.085),(1.219,.088),(1.228,.078)])
  across('GaugeDial',-.838,.804,t,[(1.222,.067),(1.231,.067)])
  for j in range(9):
   theta=pi*(.08+.105*j)
   pipe('GaugeTicks',[(r*cos(theta)-.838,t*1.232,.804+r*sin(theta)) for r in (.042,.056)],.003,6)
  pipe('GaugeTicks',[(-.857,t*1.233,.787),(-.806,t*1.233,.836)],.004,6)
  for x0 in (-1.819,-.179):
   across('TankBungs',x0,.604,t,[(1.196,.046),(1.219,.046)],14)
   across('SillStuds',x0,.604,t,[(1.215,.029),(1.233,.029)],6)
  # Water filler and short sight window flanking the cab emblem. Ends meet
  # the internal proxy. Avoid adding another tank below the frame.
  wx=cx+.705
  across('Water_port_'+str(t)+'_0',wx,2.376,t,[(1.251,.054),(1.47,.054),(1.481,.079),(1.493,.079)])
  across('Water_port_'+str(t)+'_1',wx,2.376,t,[(1.49,.059),(1.505,.059),(1.511,.049)])
  block('FillLugs',wx,t*1.513,2.376,.068,.015,.017)
  block('GaugeBezel',cx-.712,t*1.377,2.187,.109,.239,.215)
  block('GaugeDial',cx-.712,t*1.498,2.187,.071,.014,.173)
  block('GaugeTicks',cx-.712,t*1.505,2.175,.012,.008,.121)
  # Battery cover, centre parting line and four paired draw catches.
  for z in (.557,1.014):
   plate('BatteryGaps',t,1.219,1.236,rounded(.393,1.977,z-.226,z+.226,.042,4))
   plate('BatteryDoors',t,1.232,1.256,rounded(.403,1.967,z-.216,z+.216,.034,4))
   for x0 in (.692,1.678):
    block('CaseClips',x0,t*1.261,z,.08,.022,.133)
    pin('CaseClips',(x0-.052,t*1.28,z+.041),(1,0,0),.104,.014,10)
    block('CaseLatches',x0,t*1.28,z-.012,.041,.025,.083)
    bolt(x0,t,1.287,z-.035,.012)
   for x0 in (.456,1.914):
    for dz in (-.153,.153):bolt(x0,t,1.252,z+dz)
  block('CaseClips',1.185,t*1.251,.785,1.612,.023,.023)
  # Short vent seats across the door return at each end of the battery.
  for u in (-1,1):
   xend=.361 if u<0 else 2.009
   for z in (.91,1.046):
    for j in range(4):
     pin('BatteryGaps',(xend-u*.004,t*(.49+j*.166),z),(u,0,0),.014,.043,14)
  # Loom entering the case and frame cleats. Hard lines turn up at sills.
  bent('BatteryLoom',[(.384,t*.868,.836),(.248,t*.868,.836),(.202,t*.868,.888),(.202,t*.868,1.315)],.024,.074)
  for z in (.975,1.173):
   block('SillKnees',.273,t*.868,z,.188,.089,.043)
   pin('PipeSleeves',(.202,t*.868,z-.027),(0,0,1),.054,.034,12)
  # Tank bottom drain and 2 inch overflow on opposite sides.
  if t<0:
   bent('LowerDrain',[(-1.326,-.895,.327),(-1.326,-.895,.228),(-1.326,-1.143,.228)],.019,.054)
   across('DrainFittings',-1.326,.228,t,[(1.014,.028),(1.039,.042),(1.08,.042),(1.094,.028)])
   pin('DrainFittings',(-1.326,-1.057,.25),(0,0,1),.054,.016,8)
   block('FillLugs',-1.286,-1.057,.287,.119,.024,.016)
   across('PipeSleeves',-1.326,.228,t,[(1.128,.024),(1.162,.024)],8)
  else:
   bent('OverflowTube',[(-1.161,1.052,1.051),(-1.161,1.052,1.16),(-.143,1.052,1.16),(.128,1.052,1.16),(.128,1.052,.288)],.0254,.071)
   for z in (.423,.935):
    block('SillKnees',.092,t*1.052,z,.117,.08,.047)
    pin('PipeSleeves',(.128,t*1.052,z-.032),(0,0,1),.064,.033,12)
  # TP-600 p.221, items 11 and 12 are both L.S. (+Y facing hood A).
  # Keep crossover pipes high over the B truck. Drop in the inter-truck gap.
  if t==1:
   for y,xend,r,zend in [(1.148,-2.397,.01905,.42),(1.039,-2.274,.0254,.59)]:
    bent('UpperService',[(-4.29,y,1.65),(-4.29,y,1.254),(xend,y,1.254),(xend,y,zend)],r,.09)
    for x0 in (-4.01,-3.42,-2.88,-2.54):
     block('PipeClamps',x0,y,1.281,.047,.069,.081)
     pin('PipeSleeves',(x0-.029,y,1.254),(1,0,0),.058,.032,12)
    pin('DrainFittings',(xend,y,zend-.012),(0,0,1),.06,.033,8)
   # Brace the drops to the tank end.
   block('PipeClamps',-2.182,1.039,.789,.242,.055,.042)
   pipe('PipeClamps',[(-2.274,1.039,.789),(-2.397,1.148,.789)],.016,10)
   for y,x0 in ((1.148,-2.397),(1.039,-2.274)):
    pin('PipeSleeves',(x0,y,.755),(0,0,1),.066,.036,12)
   pin('DrainFittings',(-2.397,1.148,.384),(0,0,1),.037,.023,6)
  # Main frame underside, equipment rails, visible fasteners along lower edge.
  block('FrameRail',-.07,t*.45,1.229,4.46,.103,.166)
  for x0 in (-2.19,.228,2.136):
   block('FrameRail',x0,t*.607,1.263,.103,1.256,.098)
  for j in range(19):
   x0=-6.56+.718*j
   block('SillPad',x0,t*1.427,1.408,.107,.017,.117)
   for h0 in (1.38,1.436):bolt(x0,t,1.433,h0,.012)
 equipment=set(groups)-before
 assert set(renewed)<=equipment
 deckparts.update(equipment)
 for key in equipment:
  finishes[key]='steel'
  stages[key]='R23'
 for nm,keys in {
  'top':'TankFace TankWeld HangerShoes SillStuds SillKnees GaugeBezel BatteryDoors CaseClips PipeClamps PipeSleeves TankBungs SillPad',
  'dark':'Fuel_tank Water_tank BatteryCase BatteryGaps GaugeDial BatteryLoom LowerDrain UpperService OverflowTube',
  'rim':'GaugeTicks CaseLatches',
  'brass':'FillLugs DrainFittings Fuel_port_-1_1 Fuel_port_1_1',
  'green':'Water_port_-1_1 Water_port_1_1'}.items():
  for key in keys.split():finishes[key]=nm
underbody_detail()
