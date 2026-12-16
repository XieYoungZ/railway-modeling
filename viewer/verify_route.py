from pathlib import Path
import os
from playwright.sync_api import sync_playwright
base=Path(__file__).resolve().parent
with sync_playwright() as pw:
 b=pw.chromium.launch(executable_path=os.getenv('CHROME','/tmp/chromium'),args=['--no-sandbox','--enable-unsafe-swiftshader','--use-gl=angle','--use-angle=swiftshader'])
 p=b.new_page(viewport={'width':1360,'height':840});p.context.set_offline(True)
 errs=[]
 def error(e):print(str(e)[:340],flush=True);errs.append(str(e))
 p.on('pageerror',error);p.on('console',lambda m:error(m.text) if m.type=='error' else None)
 p.goto((base/'out/RailwayViewer_v0.8.5.html').as_uri())
 p.wait_for_function('window.rx?.rig.tris===164342',timeout=60000)
 ev=p.evaluate
 def click(k):ev("k=>document.getElementById(k).click()",k)
 def shot(name):
    p.wait_for_timeout(420);p.screenshot(path=str(base/'checks'/(name+'.png')),timeout=60000)
    print(name,ev("()=>[rx.snapshot().scene,rx.snapshot().m,rx.snapshot().side,document.getElementById('lineStatus').textContent]"),flush=True)
 click('tab1');click('leftLine');click('lookAhead');shot('Left')
 click('studio');ev('rx.setPose({steer:1})');ev('document.querySelector("[data-cam=top]").click()');click('hide');shot('Studio')
 click('hide');click('plains');click('lookAhead');ev('rx.setPose({distance:120})');shot('Tangent')
 ev('rx.setPose({distance:240})');shot('Right')
 for land in ['forest','desert','mountain']:
    click(land);click('lookAhead');shot(land)
 assert not errs
 b.close()
