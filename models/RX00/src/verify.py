from playwright.sync_api import sync_playwright
import pathlib,sys,os
path=pathlib.Path(__file__).resolve().parent.parent/'out/RailwayViewer_v0.1.html'
with sync_playwright() as pw:
 b=pw.chromium.launch(executable_path=os.getenv('CHROME'),args=['--no-sandbox','--enable-unsafe-swiftshader','--use-gl=angle','--use-angle=swiftshader'])
 p=b.new_page(viewport={'width':1366,'height':820})
 p.on('pageerror',lambda e:print('ERROR',e));p.on('console',lambda m:print(m.type,m.text[:180]))
 req=[];p.on('request',lambda r:req.append(r.url))
 p.context.set_offline(True);p.goto(path.as_uri());p.wait_for_function('window.rx!==undefined',timeout=40000)
 def snap(s):
    if '--fast' in sys.argv and s!='top':return
    p.wait_for_timeout(300);p.screenshot(path=s+'.png',timeout=50000)
 def click(selector):p.locator(selector).evaluate('e=>e.click()')
 def slide(id,v):p.eval_on_selector('#'+id,'(e,v)=>{e.value=v;e.dispatchEvent(new Event("input"))}',v)
 snap('initial')
 print(p.evaluate('rx.snapshot()'),p.evaluate('rx.rig.tris'),req)
 assert len(req)==1 and req[0].startswith('file:')
 if '--quick' in sys.argv:sys.exit()
 click('#run');p.wait_for_function('rx.snapshot().m>0')
 click('#run');x=p.evaluate('rx.snapshot().m');click('#reverse');slide('speed',160)
 p.wait_for_function('rx.snapshot().m<'+str(x));click('#run')
 click('#hide');slide('steer',-100);click('[data-cam=top]');snap('top')
 assert p.evaluate('rx.rig.ends[0].pilot.rotation.y>0 && rx.rig.ends[1].pilot.rotation.y<0')
 assert p.evaluate('rx.rig.wheels.every(w=>Math.abs(w.rotation.z+rx.snapshot().m/w.userData.radius_m%(Math.PI*2))<1e-6)')
 assert p.evaluate('!rx.rig.body.visible && rx.rig.ends[0].frame.rotation.y>0.06')
 for v in [0,50,100]:
    slide('pantoA',v);slide('pantoB',100-v)
    assert max(p.evaluate("""()=>{const r=rx.rig;r.model.updateMatrixWorld(true);return r.ends.map((e,i)=>{const a=e.arms[0],end=a.up.localToWorld(e.shoe.position.clone().set(rx.config.pantograph.length,0,0));return end.distanceTo(e.shoe.getWorldPosition(end.clone()))})}""")) < 1e-5
    assert p.evaluate('rx.rig.ends.every(e=>e.arms[0].up.rotation.z===-2*e.arms[0].low.rotation.z)')
 click('[data-cam=wheel]');snap('wheel')
 click('#lightA');click('#lightB');click('#wire');click('#orbit')
 assert p.evaluate('rx.snapshot().orbit && rx.rig.ends[0].lens.emissiveIntensity===0 && rx.rig.ends[1].lens.emissiveIntensity===2 && rx.rig.ends[1].lens.wireframe')
 click('#reset');click('[data-cam=roof]');snap('roof')
 click('#reset');p.set_viewport_size({'width':390,'height':844});snap('phone')
 click('#panel');snap('phone_full')
 assert p.evaluate("!rx.snapshot().wire && !rx.snapshot().hide && rx.snapshot().m===0 && rx.snapshot().direction===1")
 print('Offline Chromium OK')
 b.close()
