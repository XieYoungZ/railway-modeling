# R16. Sash units retain opaque backing. Fill the clerestory above both hoods.
def cab_detail():
 for s in (-1,1):
  wall=cab2 if s==1 else cab1
  for t in (-1,1):
   x=cx+s*light_pitch/2
   # Sliding light, lock stile, runners and finger pull.
   for a in (-1,1):
    block('SashBead',x+(light_pitch/2-.042)*a,t*1.506,sash_z,.013,.014,sash_height-.102)
    block('SashBead',x,t*1.506,sash_z+(sash_height/2-.035)*a,light_pitch-.09,.014,.014)
    for dz in (.033-sash_height/2,sash_height/2-.033):
     pin('SashBolts',(x+a*(light_pitch/2-.041),t*1.504,sash_z+dz),(0,t,0),.012,.007)
   block('SashLock',cx+s*.030,t*1.511,2.918+sill_delta,.034,.016,.113)
   pipe('SashBolts',[(cx+s*.044,t*y,z+sill_delta) for y,z in [(1.511,2.879),(1.517,2.889),(1.517,2.947),(1.511,2.957)]],.005,8)
   # End windows above the hood, clipped beneath the roof arch.
   for key,d1,d2,inset in [('Sash',-.004,.015,0),('Rubber',.012,.023,.026),('Glass',.021,.026,.044)]:
    lo=.083+inset;hi=.786-inset
    section=[(lo,3.762+inset),(hi,3.762+inset),(hi,4.104-inset),(.432,4.187-inset),(lo,4.187-inset)]
    solid(key,[[(wall+s*d,t*y,z) for y,z in section] for d in (d1,d2)])
   # Door weatherstrip, hinge straps, static wiper and pivot.
   for y in (.892,1.43):
    block('CabSeal',wall+s*.012,t*y,2.60,.008,.011,2.018)
   for z in (1.85,2.556,3.519):
    block('CabHinge',wall+s*.019,t*.921,z,.014,.071,.038)
    pin('CabHinge',(wall+s*.023,t*.895,z-.052),(0,0,1),.104,.013,8)
   pin('WiperArm',(wall+s*.017,t*1.16,3.583),(s,0,0),.049,.022,10)
   pipe('WiperArm',[(wall+s*.059,t*1.16,3.583),(wall+s*.056,t*1.25,3.109),(wall+s*.038,t*1.25,3.102)],.009,8)
   pipe('WiperRubber',[(wall+s*.034,t*y,z) for y,z in [(1.3,3.42),(1.21,2.82)]],.009,6)
  # Curved folded fascia inside the existing crown and width envelope.
  xx=n['roof_x'][1 if s>0 else 0]
  solid('RoofFascia',[[(xx-s*u,y,arch(y)-v) for u,v in [(.003,.023),(.023,.023),(.023,.079),(.003,.079)]] for y in ys])
 for t in (-1,1):
  block('SashRail',cx,t*1.509,2.657+sill_delta,sash_width+.089,.029,.016)
  block('SashRail',cx,t*1.504,3.603,sash_width+.095,.039,.014)
  block('SashLock',cx,t*1.503,sash_z,.035,.032,sash_height-.031)
  # Return lip, underside and channel on eave.
  solid('RoofDrip',[[(x,t*y,z) for y,z in [(1.478,3.728),(1.489,3.728),(1.489,3.684),(1.513,3.684),(1.513,3.702),(1.523,3.702),(1.523,3.674),(1.478,3.674)]] for x in (-4.94,-2.53)])
  for i in range(8):
   block('RoofDrip',-4.88+i*.328,t*1.495,3.688,.031,.042,.039)
cab_detail()
finish(dict(green='RoofFascia RoofDrip SashRail SashLock',steel='SashBead WiperArm',rim='SashBolts',yellow='CabHinge',rubber='CabSeal WiperRubber'))
