# Shared panel datums and material assignments. All dimensions are metres.
deckparts=set()
def finish(mapping):
 for nm,keys in mapping.items():
  for part in keys.split():
   finishes[part]=nm
   stages[part]=f'R{batch}'
def pin(key,p,direction,length,radius,sides=6):
 pipe(key,[p,Vector(p)+Vector(direction)*length],radius,sides)
def hood_detail():
 for t in (-1,1):
  pitch=7.66/14
  for j in range(14):
   x=-2.7+(j+.5)*pitch
   # Piano knuckles, hinge leaves and return handles.
   for z in (1.811,2.481,3.142):
    block('DoorLeaves',x-.224,t*.895,z,.078,.009,.046)
    pin('DoorLeaves',(x-.251,t*.903,z-.044),(0,0,1),.088,.013,8)
    for dz in (-.014,.014):
     pin('DoorPins',(x-.206,t*.898,z+dz),(0,t,0),.006,.008)
   block('HandlePockets',x+.203,t*.894,2.374,.057,.008,.173)
   pipe('Handles',[(x+.203,t*y,z) for y,z in [(.893,2.31),(.923,2.31),(.935,2.322),(.935,2.426),(.923,2.438),(.893,2.438)]],.009,8)
   for z in (1.686,3.189):
    for dxp in (-.159,.159):
     pin('DoorPins',(x+dxp,t*.89,z),(0,t,0),.007,.008)
   if j in (1,3):continue
   for z in (1.91,3.051):
    block('Louvers',x,t*.894,z,.344,.009,.243)
    if j==13 and z<2:
     for i in range(-10,11):
      block('IntakeMesh',x+i*.016,t*.900,z,.004,.005,.241)
     for i in range(-7,8):
      block('IntakeMesh',x,t*.903,z+.016*i,.344,.003,.004)
     continue
    # Eight folded lips over an inset shadow plate. Rolled edge and tapered ends.
    for i in range(8):
     midz=z+(i-3.5)*.03
     shape=[(.897,.014),(.908,.011),(.922,-.005),(.922,-.012),(.917,-.012),(.904,.006),(.897,.007)]
     solid('Blades',[[(x+u,t*(.897+(y-.897)*scale),midz+v) for y,v in shape]
                      for u,scale in [(-.174,.16),(-.156,1),(.156,1),(.174,.16)]])
  # Framed core, recessed runners, deep vertical vanes, surround and retaining straps.
  x=5.824
  block('RadFrame',x,t*.873,2.656,1.56,.058,1.29)
  block('Reveals',x,t*.907,2.656,1.47,.022,1.2)
  for i in range(-14,15):
   block('CoreTubes',x,t*.921,2.656+i*.039,1.476,.009,.008)
  for i in range(20):
   xx=5.14+i*.072
   solid('RadFins',[[(xx+u,t*y,z) for u,y in [(-.013,.914),(.012,.914),(.009,.967),(.006,.971),(-.006,.971),(-.009,.967)]] for z in [2.06,3.25]])
  for x1 in (5.076,6.572):
   block('RadRim',x1,t*.935,2.656,.056,.082,1.258)
   for i in range(8):
    pin('RadStuds',(x1,t*.974,2.107+.157*i),(0,t,0),.012,.012)
  for z in (2.044,3.268):
   block('RadRim',x,t*.936,z,1.45,.084,.054)
   for i in range(11):pin('RadStuds',(5.135+i*.1378,t*.976,z),(0,t,0),.01,.011)
  for z in (2.116,3.19):
   block('RadFrame',x,t*.976,z,1.49,.018,.022)
  for j in range(5):
   xx=-.79+1.223*j
   for u in (-.47,.47):
    disk('HatchDogs',xx+u,t*.434,[(3.712,.017),(3.725,.017),(3.732,.012)],6)
 # Cross wires under existing screen bars and bolt circle.
 for i in range(-14,15):
  u=i*.04
  block('FanWire',5.745+u,0,3.757,.008,2*math.sqrt(.609**2-u*u),.006)
 for i in range(24):
  a=i*pi/12
  disk('HatchDogs',5.745+.636*cos(a),.636*sin(a),[(3.748,.012),(3.762,.012)],6)
hood_detail()
finish(dict(yellow='DoorLeaves DoorPins RadRim RadStuds',green='HatchDogs',steel='RadFins IntakeMesh FanWire',top='CoreTubes',louver='HandlePockets'))
