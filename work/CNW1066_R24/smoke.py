from playwright.sync_api import sync_playwright
import hashlib
from pathlib import Path
base='http://127.0.0.1:3000/'
with sync_playwright() as p:
 b=p.chromium.launch(executable_path='/usr/bin/chromium',args=['--enable-unsafe-swiftshader','--disable-dev-shm-usage'])
 tab=b.new_page(viewport={'width':845,'height':650},device_scale_factor=.6)
 tab.set_default_timeout(120000)
 err=[]
 tab.on('pageerror',lambda e:err.append(str(e)))
 tab.on('request',lambda r:err.append(r.url[:100]) if r.url.startswith('http') and not r.url.startswith(base) else None)
 tab.goto(base+'compare/')
 for i in range(5):
  tab.locator('button').nth(i).click()
  tab.locator('section:visible input').press('ArrowRight')
  assert tab.evaluate('getComputedStyle(document.querySelector("section:not([hidden]) figure")).getPropertyValue("--cut")==="51%"')
 assert tab.evaluate('[...document.images].every(x=>x.complete&&x.naturalWidth===1056)')
 print('PASS 5 comparisons')
 tab.goto(base+'#rs1')
 tab.wait_for_function('window.rx?.rig?.tris===167124')
 print(tab.title(),tab.evaluate('rx.config.id'),tab.locator('#selectRS').text_content())
 assert 'R24' in tab.locator('#selectRS').text_content()
 assert tab.evaluate("rx.weathering.regions.chassis===147 && rx.weathering.regions.protected===12 && rx.weathering.regions.running===170")
 print('R24 weathering',tab.evaluate('rx.weathering.regions'))
 tab.click('#openStudio')
 tab.frame_locator('#photoStudio iframe').locator('#lens').wait_for()
 frame=tab.frames[1]
 frame.wait_for_function("document.getElementById('vehicle').value==='CNW1066' && !document.getElementById('vehicle').disabled")
 frame.click('#toViewer')
 assert tab.evaluate('rx.rig.tris===167124')
 assert not err,err
 print('PASS R24 Studio return, no external requests')
 b.close()
