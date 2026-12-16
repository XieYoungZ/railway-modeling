# R18. Pilot and buffer beam are unchanged. Notch the two horizontal layers
# in local coordinates, retaining R12 origins and one continuous centre tongue.
recess=.84
landing=.853
def deck18(key,z,height,width,lip,bev):
 plan=[(-span/2,-lip),(-span/2+recess,-lip),(-span/2+recess,-width),
       (span/2-recess,-width),(span/2-recess,-lip),(span/2,-lip)]
 plan+=[(x,-y) for x,y in plan[::-1]]
 loft(key,ch,[[(u,v,w) for u,v in plan] for w in (-height/2,height/2)],steel,(mid,0,z),bev)
deck18('Walkway',Z-.0275,.055,W,landing,.008)
deck18('Underframe',(D+Z-.055)/2,Z-.055-D,W-.023,landing-.016,.009)
for sign in (-1,1):
 box('Sill_'+str(sign),ch,(mid,sign*(W-.01),D+.016),(span-2*recess-.012,.026,.032),top,.004)
