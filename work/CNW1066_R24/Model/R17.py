# R17: retain deck, stair stringers and nosings; reform tubular rails at original endpoints.
for k in ('SideRails','EndRails','Stanchions','GrabIrons'):
 groups[k]=[[],[]]
def bent(key,points,r=.019,cut=.076):
 pts=list(map(Vector,points))
 line=[pts[0]]
 for p,q,v in zip(pts,pts[1:],pts[2:]):
  a=p-q;b=v-q
  dmin=min(cut,a.length*.42,b.length*.42)
  a.normalize();b.normalize()
  for j in range(6):
   u=j/5
   line.append(q+dmin*((1-u)**2*a+u*u*b))
 pipe(key,line+[pts[-1]],r,10)
def safety():
 for s,x,wall,tip in [(1,A,cab2,6.86),(-1,B,cab1,-7.18)]:
  for t in (-1,1):
   y=t*1.395
   xx0=wall+s*.128
   bent('SideRails',[(xx0,y,Z),(xx0,y,zrail),(x-s*.086,y,zrail),(x+s*.433,y,1.397),(x+s*.433,y,.46)],cut=.113)
   num=7 if s==1 else 2
   block('Feet',xx0,y,Z+.022,.112,.098,.056)
   for j in range(num+1):
    xx=xx0+(x-s*.27-wall)*j/num
    if j:
     pin('Stanchions',(xx,y,Z-.012),(0,0,1),zrail-Z+.012,.022,10)
     disk('RailCuffs',xx,y,[(zrail-.079,.022),(zrail-.063,.033),(zrail-.015,.033),(zrail+.012,.027)],10)
     pin('RailBolts',(xx,y+t*.028,zrail-.047),(0,t,0),.012,.011)
    disk('RailCuffs',xx,y,[(Z+.048,.043),(Z+.062,.043),(Z+.076,.031),(Z+.14,.029),(Z+.148,.023)],10)
    for u in (-.04,.04):
     for v in (-.032,.032):
      disk('RailBolts',xx+u,y+v,[(Z+.047,.009),(Z+.065,.009)],6)
   # Landing posts and sockets; the lower two sockets clamp onto the stringers.
   xx=x-s*.112
   bent('EndRails',[(x+s*.412,t*.815,.461),(x+s*.412,t*.815,1.365),(xx,t*.815,zrail),(xx,t*.267,zrail),(xx,t*.267,Z)],cut=.099)
   pin('EndRails',(xx,t*.815,Z),(0,0,1),zrail-Z,.018,10)
   pin('EndRails',(xx,t*.813,2.023),(0,-t,0),.546,.015,10)
   for yy in (.267,.815):
    disk('LandingShoes',xx,t*yy,[(Z-.004,.052),(Z+.018,.052),(Z+.03,.032),(Z+.086,.028)],10)
    disk('LandingShoes',xx,t*yy,[(1.987,.025),(2.057,.025)],10)
   for u,v in ((.412,.815),(.433,1.395)):
    disk('StairClamps',x+s*u,t*v,[(.445,.035),(.51,.035),(.527,.024)],10)
   # Open slatted steel treads with three load bars on each level.
   for j in range(4):
    xx=x+s*(.093+.114*j)
    z=Z-.273*(j+1)
    for i in range(-8,9):
     block('StepGrate',xx,t*(1.1+i*.032),z+.012,.183,.014,.021)
    for u in (-.081,0,.081):
     block('Steps',xx+u,t*1.10,z-.012,.025,.581,.027)
    for yy,v in ((1.391,1),(.812,-1)):
     for u in (-.027,.027):
      pin('StepBolts',(xx+s*u,t*(yy+v*.01),z),(0,t*v,0),.016,.014)
   # Find foot locations on the actual R03b curved hood, independently per leg.
   for j in range(4):
    z=1.916+j*.327
    ends=[]
    for yy in (.444,.708):
     xx=tip-s*drop(r['hood']['abs_y_setback_controls'],yy)
     ends.append((xx,t*yy,z))
     pin('GrabShoes',(xx-s*.021,t*yy,z),(s,0,0),.043,.04,10)
     pin('GrabCollars',(xx+s*.019,t*yy,z),(s,0,0),.014,.022,8)
    bent('GrabIrons',[ends[0],(tip+s*.047,t*.444,z),(tip+s*.047,t*.708,z),ends[1]],.014,.033)
  bent('EndRails',[(x-s*.112,-.267,2.391),(x-s*.112,0,2.31),(x-s*.112,.267,2.391)],.012)
safety()
deckparts.update('RailCuffs RailBolts LandingShoes StairClamps StepGrate StepBolts'.split())
finish(dict(green='RailCuffs',top='StairClamps',yellow='LandingShoes GrabShoes',rim='RailBolts StepBolts',steel='StepGrate GrabCollars'))
