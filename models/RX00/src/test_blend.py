import bpy as b
r=b.data.objects['RX00']
for v in (0.,.5,1.):
    r['distance_m']=v;r['steer']=v;r['pantoA']=v;r['pantoB']=1-v;r.update_tag();b.context.scene.frame_set(2);b.context.view_layer.update()
    for n in ['LowerAL','ShoeA','FrameA','AxleAD0','PilotB']:
        a=b.data.objects[n];print(n,tuple(a.location),tuple(a.rotation_euler))
    for o in b.data.objects:
        if o.animation_data:assert all(d.driver.is_valid for d in o.animation_data.drivers)
    assert abs(b.data.objects['AxleAD0'].rotation_euler.y-v/.724)<1e-5
print('BLEND OK')
