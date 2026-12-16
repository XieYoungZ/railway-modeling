from playwright.sync_api import sync_playwright
from pathlib import Path
import os
pw=sync_playwright().start()
b=pw.chromium.launch(executable_path=os.environ.get('CHROME_BIN','/usr/bin/chromium'),args=['--no-sandbox','--enable-unsafe-swiftshader','--disable-dev-shm-usage'])
p=b.new_page(viewport={'width':1220,'height':785});p.set_default_timeout(60000)
errors=[]
p.on('pageerror',lambda e:errors.append(str(e)))
p.on('console',lambda m:errors.append(m.text[:300]) if m.type=='error' else None)
ev=p.evaluate
def wait(k):
 try:p.wait_for_function('window.rx?.config?.id==="'+k+'"')
 except:
  print(errors,ev('document.body.innerText.slice(0,550)'));raise
 print(k,ev('[rx.rig.wheels.length,rx.rig.tris,rx.audio().profile,rx.rig.ends.map(e=>e.mode),rx.weathering.regions,document.querySelector("[data-fold=bow]").hidden]'),errors,flush=True)
def shot(k):
 p.wait_for_timeout(650);p.screenshot(path='qa094/'+k+'.png')
def click(k):ev("document.querySelector('"+k+"').click()")
p.goto(Path('out/RailwayViewer_v0.9.4.html').resolve().as_uri())
wait('CNW1066')
click('#tab0')
shot('rs')

assert ev("rx.rig.wheels.length===4 && rx.weathering.regions.paint>=5 && rx.rig.ends[0].head.userData.center.x>7")
click('#reverse')
assert ev("rx.rig.ends.map(e=>e.mode).join()==='red,white'")
click('#lightA')
assert ev("rx.rig.ends[0].mode==='off'")
click('#forward');click('#autoLights');click('#leftLine')
ev("rx.setPose({distance:35});rx.weathering.set({master:.88})")
click('#tab3')
shot('wear')
assert ev("rx.rig.body.getObjectByName('Cab').material.map!==null && rx.rig.ends[0].frame.rotation.y>0")
click('#tab1');click('[data-time=night]');shot('night')
click('#normalLight');click('#studio')
ev("rx.setPose({distance:-10,steer:-1})")
assert ev("rx.rig.ends[0].frame.rotation.y<0&&rx.rig.wheels.every(w=>w.rotation.z>0)")
click('#sound');click('#run')
p.wait_for_function('rx.snapshot().m>-9')
print('audio',ev('[rx.audio().context,rx.audio().rolling!==null,rx.audio().traction]'),flush=True)
click('#run');click('#sound');click('#reset')
assert ev("rx.rig.wheels.every(w=>!w.rotation.z)&&rx.rig.ends.every(e=>!e.frame.rotation.y)")
click('#ggBtn');wait('PRR4935')
ev("rx.setPose({distance:10,steer:1,pantoA:1,pantoB:0});rx.weathering.set({master:.6})")
assert ev("rx.rig.ends[0].shoe.position.y>rx.rig.ends[1].shoe.position.y&&rx.rig.wheels.length===10")
shot('gg')
click('#rxBtn');wait('RX-00')
click('#selectRS');wait('CNW1066')
click('#zoomA');shot('coupler')
click('#overview');click('#plains');click('#straight')
click('#ggBtn');wait('PRR4935')
p.set_input_files('#file','out/CNW1066_R12.glb');wait('CNW1066')
assert ev("rx.rig.wheels.length===4")
print('Errors',errors,flush=True)
assert not errors
b.close();pw.stop()
