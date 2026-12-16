"""Browser tests against preview.py, including a real Cycles proof and GLB handoff."""
import os, sys, json
from pathlib import Path
from playwright.sync_api import sync_playwright

OUT=Path(sys.argv[1]).resolve()
OUT.mkdir(parents=True,exist_ok=False)
URL=sys.argv[2] if len(sys.argv)>2 else 'http://127.0.0.1:3000/'
HERE=Path(__file__).resolve().parent
errors=[]
with sync_playwright() as pw:
    b=pw.chromium.launch(executable_path=os.getenv('CHROME_BIN','/usr/bin/chromium'),
                         args=['--enable-unsafe-swiftshader','--disable-dev-shm-usage'])
    p=b.new_page(viewport={'width':1152,'height':790},accept_downloads=True)
    p.on('pageerror',lambda e:errors.append(str(e)))
    p.on('console',lambda m:errors.append(m.text[:180]) if m.type=='error' else None)
    p.on('request',lambda r:errors.append('External resource') if r.url.startswith('http') and not r.url.startswith(URL) else None)
    p.set_default_timeout(120000)
    p.goto(URL)
    p.wait_for_function('window.rx?.config?.id==="CNW1066"')
    print('Loaded',p.title())
    p.click('#openStudio')
    p.frame_locator('iframe').locator('#lens').wait_for()
    f=p.frames[1]

    def current(key):
        f.wait_for_function('k=>document.getElementById("vehicle").value===k && !document.getElementById("vehicle").disabled',arg=key)
        assert f.evaluate("document.querySelector('#photo').width>1")
        print('Studio',key,f.title())

    def change(field,value):
        f.locator('#'+field).evaluate("(el,v)=>{el.value=v;el.dispatchEvent(new Event('input',{bubbles:true}))}",value)

    def save(name):
        with p.expect_download() as dl:
            f.click('#savePreset')
        path=OUT/name
        dl.value.save_as(path)
        return json.loads(path.read_text())

    def upload(data):
        f.set_input_files('#presetFile',{'name':'edited.json','mimeType':'application/json','buffer':json.dumps(data).encode()})

    current('CNW1066')
    p.screenshot(path=OUT/'rs1.png')
    f.click('[data-shot="4"]')
    change('lens',58)
    change('aperture',4.5)
    change('exposure',.4)
    f.click('[data-tab="1"]')
    change('power',3580)
    f.click('[data-tab="2"]')
    f.click('[data-wall="#572831"]')
    f.click('[data-tab="3"]')
    f.click('[data-finish="1"]')
    f.click('#options')
    f.click('[data-format=jpeg]')
    f.select_option('#resolution','1280')
    p.keyboard.press('Escape')
    f.click('#preset')
    data=save('custom.json')
    assert data['camera']['lens_mm']==58 and data['lights'][0]['power']==3580 and data['paint']['roughness']==.68
    bad={**data,'camera':{**data['camera'],'lens_mm':-20}}
    upload(bad)
    f.wait_for_function('document.querySelector("#proofStatus").textContent.includes("lens_mm")')
    assert save('unchanged.json')==data
    print('Invalid JSON rejected without state change')
    with p.expect_download() as dl:
        f.click('#sceneFile')
    assert dl.value.suggested_filename=='CNW1066-Studio.blend'
    dl.value.save_as(OUT/'custom.blend')
    print('Blender file', (OUT/'custom.blend').stat().st_size)
    f.click('#proof')
    f.wait_for_function('!document.querySelector("#proof").disabled')
    print('Proof',f.inner_text('#proofStatus'))
    assert f.is_visible('#proofLink')
    with p.expect_download() as dl:
        f.click('#proofLink')
    dl.value.save_as(OUT/'proof.png')
    f.click('#closeBridge')
    f.click('#resetAll')
    f.click('#preset')
    upload(data)
    f.wait_for_selector('#bridge',state='hidden')
    f.click('#preset')
    restored=save('restored.json')
    for key in ['lights','render','paint','backdrop','shot','vehicle']:
        assert restored[key]==data[key],key
    assert restored['camera']['lens_mm']==58
    print('Restored custom preset')
    f.click('#closeBridge')
    with p.expect_download() as dl:
        f.click('#export')
    assert dl.value.suggested_filename=='RS1-1066_5_1280x720.jpg'
    dl.value.save_as(OUT/'web.jpg')
    f.click('#toViewer')
    for button,key in [('ggBtn','PRR4935'),('rxBtn','RX-00'),('rsBtn','CNW1066')]:
        p.click('#'+button)
        p.wait_for_function('k=>rx.config?.id===k',arg=key)
        p.click('#openStudio')
        current(key)
        f.click('[data-tab="0"]')
        if key=='CNW1066':
            assert f.input_value('#lens')=='58'
        p.screenshot(path=OUT/(key+'.png'))
        f.click('#toViewer')
        assert p.evaluate('rx.config.id')==key
    p.set_input_files('#file',HERE.parent.parent/'viewer/out/TestLocomotive.glb')
    p.wait_for_function('rx.config?.id==="RX-00"')
    p.click('#openStudio')
    current('local')
    f.click('#preset')
    assert not f.is_visible('#proof') and f.is_disabled('#savePreset')
    f.click('#closeBridge')
    f.select_option('#vehicle','PRR4935')
    current('PRR4935')
    for w in [390,320]:
        p.set_viewport_size({'width':w,'height':825})
        assert f.evaluate("document.querySelector('header').scrollWidth<=innerWidth && document.querySelector('.topline').scrollWidth<=innerWidth"),w
        p.screenshot(path=OUT/f'mobile{w}.png')
    f.click('#toViewer')
    assert not errors,errors
    print('PASS',b.version)
    b.close()
