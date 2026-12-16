from pathlib import Path
from playwright.sync_api import sync_playwright
P=Path(__file__).resolve().parent
with sync_playwright() as p:
 b=p.chromium.launch(executable_path='/usr/bin/chromium',args=['--enable-unsafe-swiftshader','--disable-dev-shm-usage'])
 ctx=b.new_context(offline=True,viewport={'width':900,'height':700},device_scale_factor=.5)
 for file in sorted(P.glob('*.html')):
  tab=ctx.new_page()
  tab.set_default_timeout(120000)
  errors=[]
  tab.on('pageerror',lambda e:errors.append(str(e)))
  tab.on('request',lambda r:errors.append(r.url[:120]) if r.url.startswith('http') and not r.url.startswith('https://offline.invalid/index.html') else None)
  tab.route('https://offline.invalid/index.html',lambda r:r.fulfill(content_type='text/html; charset=utf-8',body=file.read_bytes()))
  tab.goto('https://offline.invalid/index.html'+('#rs1' if 'Viewer' in file.name else ''))
  if 'Viewer' in file.name:
   tab.wait_for_function("window.rx?.rig?.tris===167124 && rx.config.id==='CNW1066'")
  elif 'Studio' in file.name:
   tab.wait_for_function("document.getElementById('vehicle') && !document.getElementById('vehicle').disabled")
   tab.select_option('#vehicle','CNW1066')
   tab.wait_for_function("document.getElementById('vehicle').value==='CNW1066' && !document.getElementById('vehicle').disabled")
  else:assert tab.evaluate('document.images.length===10 && Array.from(document.images).every(i=>i.naturalWidth===1056)')
  assert not errors,errors
  print('PASS intercepted HTML, offline',file.name)
  tab.close()
 b.close()
