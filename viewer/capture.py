from playwright.sync_api import sync_playwright
from pathlib import Path
import base64,os,sys
with sync_playwright() as p:
 b=p.chromium.launch(executable_path=os.getenv('CHROME_BIN','/tmp/chromium'),args=['--no-sandbox','--enable-unsafe-swiftshader'])
 t=b.new_page(viewport={'width':480,'height':270})
 t.goto(Path(sys.argv[1]).resolve().as_uri()+'#gg1')
 t.wait_for_function('window.rx?.config?.id==="PRR4935"')
 t.add_style_tag(content='body,main,#stage{display:block!important;width:100vw!important;height:100vh!important}header,footer,aside,#stage>div,#stage>button{display:none!important}#stage:after{display:none!important}')
 c=t.context.new_cdp_session(t)
 def click(q):t.eval_on_selector(q,'e=>e.click()')
 def shot(name):
  t.wait_for_timeout(480)
  t.evaluate('new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(()=>r(true))))')
  Path('src/thumbs/'+name+'.webp').write_bytes(base64.b64decode(c.send('Page.captureScreenshot',{'format':'webp','quality':86})['data']))
  print(name,flush=True)
 click('#studio');click('#fit');shot('gg');click('#rxBtn');t.wait_for_function('rx.config.id==="RX-00"');shot('rx')
 click('#ggBtn');t.wait_for_function('rx.config.id==="PRR4935"');shot('studio')
 click('#mountain');click('#fit')
 for k in ['dawn','noon','dusk','night']:
  click('[data-time='+k+']');shot(k)
 click('[data-time=noon]');click('#studio');click('#fit')
 t.mouse.move(240,135);t.mouse.wheel(0,-370);t.wait_for_timeout(400)
 for k in ['real','scale','toy']:
  click('[data-look='+k+']');shot(k)
 click('[data-look=real]');click('#clay');shot('clay');click('#original')
 for k in ['rust','dust','oil','fade']:
  t.eval_on_selector('#wear-'+k,"e=>{e.value=100;e.dispatchEvent(new Event('input'))}")
  shot(k)
