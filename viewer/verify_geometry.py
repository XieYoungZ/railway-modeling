from pathlib import Path
import os,json
from playwright.sync_api import sync_playwright
base=Path(__file__).resolve().parent
with sync_playwright() as pw:
 b=pw.chromium.launch(executable_path=os.getenv('CHROME','/tmp/chromium'),args=['--no-sandbox','--enable-unsafe-swiftshader','--use-gl=angle','--use-angle=swiftshader'])
 p=b.new_page(viewport={'width':840,'height':580});p.context.set_offline(True)
 errors=[]
 p.on('pageerror',lambda e:errors.append(str(e)));p.on('console',lambda m:errors.append(m.text) if m.type=='error' else None)
 p.add_init_script('window.requestAnimationFrame=f=>{window.frame=f;return 1};window.btn=id=>document.getElementById(id).click()')
 p.goto((base/'out/RailwayViewer_v0.8.5.html').as_uri())
 ev=p.evaluate
 p.wait_for_function('window.rx?.rig.tris===164342',polling=100,timeout=60000)
 ev((base/'measure.js').read_text())
 for car in ['GG','RX']:
    if car=='RX':
        ev("btn('rxBtn')");p.wait_for_function('rx.rig.tris===4768',polling=100,timeout=60000)
    print(car,flush=True)
    poses=[]
    for mode in ['studio','leftLine','rightLine','straight']:
        res=ev('k=>measure(k)',mode)
        poses+=res.pop('poses')
        print(mode,res,flush=True)
        assert res['railMM']<.01 and res['wireMM']<.01 and res['tie']<1e-6 and res['back']<1e-7 and res['errMM']<8
        if car=='GG': assert res['flangeMM']>15
    for radius in [500,800]:
        ev('r=>document.querySelectorAll(\'button[data-radius]\')[r].click()',1 if radius==500 else 2)
        a=ev("measure('leftLine')");a.pop('poses')
        assert a['railMM']<.01 and a['wireMM']<.01 and a['tie']<1e-6 and a['errMM']<8
        print(radius,a,flush=True)
    ev("document.querySelector('[data-radius=\"320\"]').click()")
    if car=='GG':(base/'checks/poses.json').write_text(json.dumps(poses))
    ev("btn('leftLine');rx.setPose({distance:0});btn('reverse');btn('run');frame(100);frame(1100);btn('run')")
    a=ev('rx.snapshot().m')
    ev('frame(1300)');assert ev('rx.snapshot().m')==a
    ev("btn('forward');btn('run');frame(2300);btn('run')")
    assert abs(ev('rx.snapshot().m')-a-12/3.6)<.00001
    print('pause and signed movement PASS',flush=True)
 assert not errors,errors
 b.close()
