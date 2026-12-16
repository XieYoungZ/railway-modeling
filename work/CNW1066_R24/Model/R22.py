# External all-weather cab windows. Keep the original cab, end glazing,
# and R21 sash dimensions. No change to the cab or roof cross sections.
bay_shift=.173
wall=cw
def weather_window():
 for k in 'Glass Sash Rubber CabTrim SashBead SashBolts SashRail SashLock'.split():
  v=groups[k][0]
  v[:]=[(x,y+math.copysign(bay_shift,y) if abs(y)>1.46 else y,z) for x,y,z in v]
 for t in (-1,1):
  def boxpart(k,u,y,z,w,d,h):
   block(k,cx+u,t*y,z,w,d,h)
  # mounting flange, folded canopy and rain stop. Local X fore/aft.
  boxpart('SashHood',0,1.489,3.632,1.332,.033,.062)
  boxpart('SashHood',0,1.489,2.827,1.299,.033,.067)
  for z in (2.827,3.623):
   boxpart('SashHood',0,1.585,z,1.272,.221,.036)
  boxpart('SashLip',0,1.695,3.615,1.304,.018,.032)
  boxpart('SashLip',0,1.695,2.821,1.304,.018,.025)
  for s in (-1,1):
   boxpart('SashHood',s*.613,1.566,sash_z,.038,.187,.788)
   boxpart('SashHood',s*.648,1.49,sash_z,.046,.029,.767)
   boxpart('SashLip',s*.606,1.665,sash_z,.046,.036,.780)
   boxpart('SashHood',s*.604,1.681,sash_z,.040,.019,.766)
   # Narrow lookouts point along X, with rounded glazing and two stepped reveals.
   for key,start,stop,w,h,r in [('SashLip',.629,.641,.160,.687,.071),
                               ('Rubber',.638,.646,.143,.665,.064),
                               ('Glass',.643,.650,.116,.634,.054)]:
    outline=rounded(-w/2,w/2,-h/2,h/2,r,6)
    solid(key,[[(cx+s*u,t*(1.569+y),sash_z+z) for y,z in outline] for u in (start,stop)])
   for z in (2.89,3.091,3.359,3.551):
    pin('SashBolts',(cx+s*.659,t*1.499,z),(0,t,0),.012,.009)
   for z in (2.854,3.593):
    for y in (1.517,1.625):
     pin('SashBolts',(cx+s*.629,t*y,z),(s,0,0),.011,.008)
   # Small triangular brackets support the sill.
   solid('SashHood',[[(cx+s*u,t*y,z) for y,z in [(1.476,2.691),(1.476,2.818),(1.664,2.818),(1.664,2.794),(1.50,2.691)]] for u in (.496,.523)])
weather_window()
finish(dict(green='SashHood',steel='SashLip'))
