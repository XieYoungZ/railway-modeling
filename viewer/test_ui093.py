from playwright.sync_api import sync_playwright
from pathlib import Path
with sync_playwright() as p:
 b=p.chromium.launch(executable_path=__import__('os').getenv('CHROME_BIN','/tmp/chromium'),args=['--no-sandbox','--enable-unsafe-swiftshader'])
 t=b.new_page(viewport={'width':1280,'height':1030});t.set_default_timeout(70000)
 errors=[];t.on('pageerror',lambda e:errors.append(str(e)))
 t.goto(Path('out/RailwayViewer_v0.9.3.html').resolve().as_uri()+'#gg1');t.wait_for_timeout(900)
 print(errors,t.locator('.fold').count(),t.locator('#tris').inner_text(),flush=True)
 t.click('#tab1')
 def shot(name):
  t.mouse.move(1,1);t.wait_for_timeout(950);t.locator('aside').screenshot(path='qa093/'+name+'.png')
 shot('motion')
 t.click('#mix > summary');shot('audio');t.click('#mix > summary')
 t.focus('[data-fold=speed] summary');t.keyboard.press('Space');t.wait_for_timeout(280)
 assert not t.evaluate('document.querySelector("[data-fold=speed]").open')
 t.keyboard.press('Enter');t.wait_for_timeout(260)
 assert t.evaluate('document.querySelector("[data-fold=speed]").open')
 assert t.locator('.fold').count()==30
 for i in [0,2,3,4,1]:
  t.evaluate('i=>document.querySelector("#tab"+i).click()',i)
  t.evaluate('''i=>{let a=document.querySelector("#page"+i);for(let j of [0,1]){a.querySelectorAll(".foldTools button")[j].click();for(let d of a.querySelectorAll("details.fold"))if(d.getClientRects().length&&d.open===!!j)throw Error(d.dataset.fold)}}''',i)
 t.click('[data-fold=bow] summary');t.click('#mix > summary')
 t.wait_for_timeout(320)
 t.reload();t.wait_for_timeout(900)
 assert t.evaluate('document.querySelector("#mix").open&&document.querySelector("[data-fold=bow]").open')
 t.click('#mix > summary');t.click('#tab3');shot('look')
 t.click('#tab0');t.click('[data-fold=prefs] summary');t.click('#clearAll');t.wait_for_timeout(500)
 assert not t.evaluate('document.querySelector("[data-fold=bow]").open')
 t.set_viewport_size({'width':390,'height':844});shot('mobile')
 print(errors);assert not errors
