# Replace only the ladder/landing system. GrabIrons, posts at intermediate
# stations, cab, pilots, running gear and the original mechanical datums stay put.
def side_entry():
 for k in ('Steps Edges StepBolts StepGrate SideRails EndRails Stanchions Feet '
           'RailCuffs RailBolts StairClamps LandingShoes').split():
  groups[k]=[[],[]]
 # u increases into the locomotive from each pilot. v increases outboard.
 front=.235
 rear=recess-.01
 thick=.024
 width=rear-front
 for s,x,wall,num in [(1,A,cab2,7),(-1,B,cab1,2)]:
  def X(u):return x-s*u
  for t in (-1,1):
   def plate(name,lo,hi,yz):
    solid(name,[[(X(u),t*v,z) for v,z in yz] for u in (lo,hi)])
   def strip(name,u0,u1,v,z,b,h):
    block(name,X((u0+u1)/2),t*v,z,u1-u0,b,h)
   # Full end cheek with inclined outer shoulder. Upper flange bridges to
   # the back of the original 216 mm buffer beam. Clear centre landing.
   profile=[(.805,1.316),(.842,1.49),(1.138,1.49),(1.387,1.172),
            (1.45,.524),(1.45,.413),(1.395,.378),(.955,.378),(.805,.533)]
   plate('StairCheeks',front-thick/2,front+thick/2,profile)
   plate('StairCheeks',rear-thick/2,rear+thick/2,
         [(.805,1.318),(.852,1.511),(1.416,1.511),(1.45,.524),
          (1.45,.413),(1.395,.378),(1.177,.378),(.805,1.215)])
   strip('StairCheeks',.203,.242,1.007,1.269,.384,.057)
   strip('StepBack',front,rear,.835,.921,.028,.806)
   strip('StepBack',front,rear,.85,.546,.058,.066)
   strip('StepLip',front,rear,.852,Z-.019,.018,.038)
   # Four yellow nosings parallel to X. Top to bottom shifts ONLY in |Y|.
   for j in range(4):
    z=Z-.273*(j+1)
    v=.950+.13*j
    strip('Edges',front+.009,rear-.009,v+.098,z+.006,.021,.035)
    for off in (-.083,0,.083):
     strip('Steps',front+.008,rear-.008,v+off,z-.014,.026,.026)
    for i in range(-8,9):
     block('StepGrate',X((front+rear)/2+.033*i),t*v,z+.011,.014,.192,.023)
    for u,sign in ((front,1),(rear,-1)):
     strip('TreadSeats',min(u,u+sign*.049),max(u,u+sign*.049),v,z-.035,.192,.019)
     for off in (-.054,.054):
      pin('StepBolts',(X(u-sign*.009),t*(v+off),z-.013),(s*sign,0,0),.016,.014)
   # Side rail ends at the rear jamb; tube bends down into its own shoe.
   y=t*1.395
   x0=wall+s*.128
   bent('SideRails',[(x0,y,Z),(x0,y,zrail),(X(.917),y,zrail),
                     (X(.917),y,Z+.011)],cut=.112)
   for j in range(num+1):
    xx=x0+(x-s*.27-wall)*j/num if j<num else X(.917)
    block('Feet',xx,y,Z+.023,.112,.098,.058)
    if 0<j<num:
     pin('Stanchions',(xx,y,Z-.012),(0,0,1),zrail-Z+.012,.022,10)
     disk('RailCuffs',xx,y,[(zrail-.079,.022),(zrail-.063,.033),(zrail-.015,.033),(zrail+.012,.027)],10)
     pin('RailBolts',(xx,y+t*.028,zrail-.047),(0,t,0),.012,.011)
    disk('RailCuffs',xx,y,[(Z+.048,.043),(Z+.062,.043),(Z+.076,.031),(Z+.14,.029),(Z+.148,.023)],10)
    for a in (-.04,.04):
     for b in (-.032,.032):
      disk('RailBolts',xx+a,y+b,[(Z+.047,.009),(Z+.065,.009)],6)
   # End rail sweeps to the outer cheek; lower drop grips flank the opening.
   xx=X(.112)
   bent('EndRails',[(xx,t*.267,Z),(xx,t*.267,zrail),(xx,t*.923,zrail),
                    (xx,t*1.316,1.574),(xx,t*1.346,1.105),(X(.23),t*1.346,1.105)],cut=.084)
   pin('EndRails',(xx,t*.779,Z),(0,0,1),zrail-Z,.018,10)
   pin('EndRails',(xx,t*.267,2.023),(0,t,0),.512,.015,10)
   for yy in (.267,.779):
    disk('LandingShoes',xx,t*yy,[(Z-.004,.052),(Z+.018,.052),(Z+.03,.032),(Z+.086,.028)],10)
    disk('LandingShoes',xx,t*yy,[(1.987,.025),(2.057,.025)],10)
   bent('SideRails',[(X(.917),y,1.787),(X(.917),t*1.486,1.787),
                     (X(.917),t*1.486,1.021),(X(.917),t*1.37,1.021),
                     (X(rear),t*1.37,1.021)],.016,.045)
   for u,sign,v,z in [(front,1,1.346,1.105),(rear,-1,1.37,1.021)]:
    pin('StairClamps',(X(u),t*v,z),(s*sign,0,0),.027,.038,10)
    pin('StairClamps',(X(u),t*v,z),(s*sign,0,0),.052,.025,10)
   # Riveted return straps and visible edge of the folded front shield.
   strip('CheekFlange',.209,.231,1.122,.422,.54,.033)
   for v,z in [(.9,1.387),(1.065,1.387),(1.235,1.23),(1.364,.873),(1.39,.593),(1.051,.447)]:
    pin('StepBolts',(X(.226),t*v,z),(s,0,0),.014,.011)
  bent('EndRails',[(X(.112),-.267,2.391),(X(.112),0,2.31),(X(.112),.267,2.391)],.012)
side_entry()
deckparts.update('StairCheeks StepBack StepLip TreadSeats CheekFlange'.split())
finish(dict(steel='StairCheeks TreadSeats StepGrate',dark='StepBack',yellow='Edges StepLip EndRails LandingShoes',
            top='StairClamps CheekFlange Steps',rim='StepBolts RailBolts',green='Stanchions Feet SideRails RailCuffs'))
