# Static outboard hardware on sprung frames. Local X measured from bolster,
# Y from track centre, Z from rail until the final transform. Dimensions in m.
truck_parts={}
def truck_detail(end):
 def part(name,mat):
  k=name+'_'+end
  truck_parts[k]='Frame'+end
  finishes[k]=mat
  stages[k]='R20'
  return k
 cyl=part('CylinderCastings','steel')
 bands=part('CylinderHeads','top')
 rods=part('PistonRods','rim')
 links=part('BrakeCranks','top')
 fix=part('FramePins','top')
 feed=part('CylinderFeed','dark')
 lid=part('OilBox','steel')
 cap=part('OilCover','top')
 seam=part('OilGasket','dark')
 seat=part('SpringSockets','steel')
 strap=part('LeafShackles','steel')
 for s in [-1,1]:
  for t in [-1,1]:
   def xyz(u,y,z):return (t*u,s*y,z)
   def boss(k,u,y,z,length,r,N=10):
    pin(k,xyz(u,y,z),(0,s,0),length,r,N)
   def section(k,outline,y0,y1):
    solid(k,[[xyz(u,y,z) for u,z in outline] for y in (y0,y1)])
   # Pair of cylinders per side with heads facing the bolster.
   def lathe(k,profile,N=20):
    solid(k,[[xyz(u,1.204+r*cos(i*2*pi/N),1.003+r*sin(i*2*pi/N))
              for i in range(N)] for u,r in profile])
   lathe(cyl,[(1.084,.072),(1.13,.127),(1.165,.146),(1.49,.146),(1.536,.131),(1.575,.092),(1.59,.045)])
   for u in (1.164,1.479):
    lathe(bands,[(u-.019,.14),(u-.012,.158),(u+.013,.158),(u+.019,.14)])
    block(cyl,*xyz(u,1.12,.902),.105,.211,.119)
    for j in range(8):
     a=2*pi*j/8
     pin(fix,xyz(u-.03,1.204+.143*cos(a),1.003+.143*sin(a)),(t,0,0),.022,.012)
   lathe(bands,[(1.032,.05),(1.04,.069),(1.092,.069),(1.108,.082)])
   lathe(rods,[(.828,.026),(1.047,.026)],12)
   # Fork pin and angled hanger to the existing shoe hanger pivot.
   block(links,*xyz(.839,1.204,1.003),.103,.099,.078)
   for y in (1.148,1.243):
    section(links,[(.633,.858),(.67,.814),(.883,.991),(.845,1.044),(.795,1.034)],y,y+.024)
   for u,z,y in [(.686,.865,.925),(.834,1.003,1.138)]:
    boss(cyl,u,y,z,1.277-y,.035)
    boss(fix,u,1.266,z,.02,.046,14)
    boss(cyl,u,1.281,z,.018,.025,6)
   pipe(feed,[xyz(u,y,z) for u,y,z in [(1.51,1.21,1.097),(1.51,1.21,1.174),(1.494,1.21,1.192),(1.456,1.21,1.2),(.86,1.21,1.2),(.804,1.199,1.19),(.751,1.14,1.141),(.682,1.067,1.066),(.619,1.04,.957)]],.012,8)
   pin(bands,xyz(1.51,1.21,1.108),(0,0,1),.05,.027)
   # Sloping pedestal oil cellar, with a separate rim, hinge and retaining clip.
   x=1.4224
   def border(k,w,h,depths):
    # chamfered rectangle in the tilted lid plane
    c=.026
    path=[(-w+c,-h),(w-c,-h),(w,-h+c),(w,h-c),(w-c,h),(-w+c,h),(-w,h-c),(-w,-h+c)]
    solid(k,[[xyz(x+dx,1.319-.43*dz+d,.519+dz) for dx,dz in path] for d in depths])
   border(lid,.181,.15,(-.137,0))
   border(seam,.148,.125,(-.004,.01))
   border(cap,.135,.116,(.007,.024))
   border(lid,.092,.078,(.023,.032))
   for d in (-.098,0,.098):
    pin(cap,xyz(x+d-.043,1.283,.655),(t,0,0),.086,.031,12)
   pin(seam,xyz(x-.16,1.283,.655),(t,0,0),.32,.015,10)
   pipe(cap,[xyz(x,y,z) for y,z in [(1.284,.655),(1.323,.649),(1.371,.53),(1.369,.494),(1.341,.477)]],.021,10)
   boss(fix,x,1.351,.534,.048,.027,6)
   for u in (1.132,1.702):
    boss(lid,u,1.104,.497,.055,.05,14)
    boss(fix,u,1.151,.497,.027,.033,6)
    pin(fix,xyz(u,1.06,.381),(0,0,1),.026,.038)
   # Paired coil registers, leaf pack hangers and pins on the lower equalizer.
   for u in (.695,.879):
    for z in (.394,.758):
     disk(seat,t*u,s*1.054,[(z-.014,.086),(z-.008,.089),(z+.008,.089),(z+.014,.086)],16)
   section(strap,[(.341,.744),(.445,.744),(.429,.612),(.39,.578),(.336,.616)],1.097,1.221)
   boss(fix,.393,1.205,.697,.036,.041,16)
   boss(lid,.393,1.232,.697,.023,.022,6)
   boss(seat,.794,1.166,.347,.059,.047,14)
   boss(fix,.794,1.218,.347,.026,.03,6)
for end in 'AB':truck_detail(end)
for k in truck_parts:
 groups[k][0]=[(x,y,z-1.15) for x,y,z in groups[k][0]]
