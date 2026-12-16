from playwright.sync_api import sync_playwright
from pathlib import Path
import os
with sync_playwright() as p:
 b=p.chromium.launch(executable_path=os.getenv('CHROME_BIN','/tmp/chromium'),args=['--no-sandbox','--enable-unsafe-swiftshader'])
 t=b.new_page(viewport={'width':1350,'height':1120},reduced_motion="reduce")
 t.set_default_timeout(80000)
 errors=[];t.on('pageerror',lambda e:errors.append(str(e)))
 t.goto(next(Path('out').glob('*.html')).resolve().as_uri())
 t.wait_for_function('window.rx?.config?.id==="PRR4935"')
 t.evaluate('''async()=>{for(let el of document.querySelectorAll('.hours button,.looks button,.wearRow button,#original,#clay,#studio,.mini')){
 let css=getComputedStyle(el,el.matches('.mini')?null:'::before'),url=css.backgroundImage;if(!url.includes('data:image/webp')||css.backgroundSize==='auto')throw Error(el.outerHTML);
 let im=new Image();im.src=url.slice(5,-2);await im.decode();if(im.width!==480)throw Error(el.outerHTML)
 }}''')
 for i,name in [(2,'scene'),(3,'finish'),(1,'drive')]:
  t.evaluate("i=>document.getElementById('tab'+i).click()",i)
  if i==3:t.evaluate("""()=>{document.querySelector('[data-fold=layers]').open=true;document.getElementById('wear-master').value=55;document.getElementById('wear-master').dispatchEvent(new Event('input'))}""")
  if i==1:t.evaluate("document.getElementById('mix').open=true")
  t.wait_for_timeout(600)
  t.locator('aside').screenshot(path='qa'+t.title().split('v')[-1].replace('.','')+'/'+name+'.png')
 print(t.title(),errors);assert not errors
