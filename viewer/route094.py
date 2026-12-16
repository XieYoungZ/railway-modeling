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
click('#rightLine');click('#catenary');click('#tab1')
ev("rx.weathering.set({master:.45});rx.setPose({distance:0})")
click('#sound');click('#run')
p.wait_for_function('rx.snapshot().m>2')
assert ev("rx.rig.ends[0].frame.rotation.y<0 && rx.audio().rolling.axles.length===4")
click('#reverse')
p.wait_for_function("rx.snapshot().m<0")
click('#run');click('#sound')
m=ev("rx.snapshot().m")
shot('reverse')
assert ev('rx.snapshot().m')==m
print('paused',m,flush=True)
click('#tab2');click('#forest');click('#tab0')
assert ev("rx.snapshot().weather.master===.45")
click('#ggBtn');wait('PRR4935')
click('#selectRS');wait('CNW1066')
assert ev("rx.snapshot().weather.master===.45 && rx.snapshot().direction===-1")
p.reload();wait('CNW1066')
assert ev("rx.snapshot().weather.master===.45 && rx.snapshot().speed===0")
click('#studio');click('#reset');click('#tab4');click('#zoomB');shot('endB')
print('PASS',errors);assert not errors
b.close();pw.stop()
