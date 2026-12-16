"""Offline Chromium smoke test for RS02. Writes capture evidence only to a new folder."""
import os
import sys
import struct
from pathlib import Path
from playwright.sync_api import sync_playwright

HERE = Path(__file__).resolve().parent
OUT = Path(sys.argv[1]).resolve()
OUT.mkdir(parents=True, exist_ok=False)
html = HERE / 'RailwayStudio_v0.2.2.html'
errors = []

def offline(route):
    if route.request.url == 'http://localhost:9841/':
        route.fulfill(path=html, content_type='text/html; charset=utf-8')
    elif route.request.url.endswith('/favicon.ico'):
        route.fulfill(status=204)
    else:
        errors.append(route.request.url[:100])
        route.abort()

with sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path=os.getenv('CHROME_BIN','/usr/bin/chromium'),
        args=['--enable-unsafe-swiftshader','--disable-dev-shm-usage'])
    page = browser.new_page(viewport={'width':1440,'height':900}, accept_downloads=True)
    page.set_default_timeout(120000)
    page.on('pageerror',lambda e:errors.append(str(e)))
    page.on('console',lambda m:errors.append(m.text[:300]) if m.type=='error' else None)
    page.route('**/*', offline)
    page.goto('http://localhost:9841/')
    page.wait_for_selector('#lens')
    click=page.click
    ev=page.evaluate
    def change(key,value):
        ev("""([key,value])=>{const el=document.getElementById(key);
            el.value=value;el.dispatchEvent(new Event('input',{bubbles:true}))}""",[key,value])
    def frame():
        # Read a small colour signature from the actual WebGL preview after repaint.
        return ev("""async()=>{
          await new Promise(ok=>requestAnimationFrame(()=>requestAnimationFrame(ok)));
          const c=document.createElement('canvas');c.width=128;c.height=72;
          const ctx=c.getContext('2d');ctx.drawImage(document.getElementById('photo'),0,0,128,72);
          const p=ctx.getImageData(0,0,128,72).data;
          let min=255,max=0,hash=0;
          for(let i=0;i<p.length;i+=4){
            min=Math.min(min,p[i]);max=Math.max(max,p[i]);hash=(hash*31+p[i])|0;
          }
          if(max-min<25)throw Error('Blank image');
          return hash;
        }""")
    def settings(w,fmt,quality=92):
        click('#options')
        click(f'[data-format="{fmt}"]')
        page.select_option('#resolution',str(w))
        assert page.is_visible('#quality')==(fmt=='jpeg')
        if fmt=='jpeg':
            change('quality',quality)
            assert page.inner_text('#percent')==f'{quality}%'
        assert page.inner_text('#renderTitle')=='导出 '+fmt.upper()
    def export(w,fmt='png',quality=92):
        settings(w,fmt,quality)
        if w==3840 and fmt=='jpeg':
            page.screenshot(path=OUT/'settings.png')
        with page.expect_download(timeout=600000) as dl:
            click('#export')
        ext='jpg' if fmt=='jpeg' else fmt
        assert dl.value.suggested_filename.endswith(f'_{w}x{w*9//16}.{ext}')
        path=OUT/f'{w}.{ext}'
        dl.value.save_as(path)
        data=path.read_bytes()
        if fmt=='png':
            assert data[:8]==b'\x89PNG\r\n\x1a\n' and struct.unpack_from('>II',data,16)==(w,w*9//16)
        elif fmt=='jpeg':
            assert data.startswith(b'\xff\xd8') and data.endswith(b'\xff\xd9')
        else:
            assert data.startswith(b'%PDF-1.4') and data.endswith(b'%%EOF\n')
            assert f'/Width {w} /Height {w*9//16}'.encode() in data
        print(fmt.upper(),w,w*9//16,len(data))
    initial=frame()
    page.screenshot(path=OUT/'desktop.png')
    click('#grid')
    assert page.input_value('#resolution')=='3840'
    export(3840,'jpeg',95)
    export(3840,'pdf')
    export(7680,'pdf')
    if '--full' in sys.argv:
        export(3840)
        export(7680)
        export(7680,'jpeg')
    assert initial==frame(), 'Preview changed after UHD export'
    settings(7680,'jpeg')
    click('#export')
    click('#cancel')
    page.wait_for_selector('#rendering',state='hidden')
    assert initial==frame(), 'Preview changed on cancel'
    print('UHD capture, cancellation and preview restore OK')
    export(1920)
    click('#grid')
    page.set_viewport_size({'width':390,'height':844})
    page.screenshot(path=OUT/'mobile.png')
    assert ev('document.body.scrollWidth<=innerWidth')
    settings(2560,'jpeg',78)
    page.screenshot(path=OUT/'mobile-settings.png')
    assert ev('document.querySelector("#settings").getBoundingClientRect().left>=0')
    page.keyboard.press('Escape')
    assert not page.is_visible('#settings')
    samples=[frame()]
    for i in range(1,5):
        click(f'[data-shot="{i}"]')
        samples.append(frame())
    assert len(set(samples))==5
    click('[data-shot="0"]')
    assert frame()==samples[0]
    # Orbit roughly half a turn. The cove must not occlude the far side.
    box=page.locator('#photo').bounding_box()
    x=box['x']+box['width']*.34
    y=box['y']+box['height']*.5
    page.mouse.move(x,y)
    page.mouse.down()
    page.mouse.move(x+box['height']*.5,y)
    page.mouse.up()
    assert frame()!=samples[0]
    page.screenshot(path=OUT/'reverse.png')
    click('#home')
    assert frame()==samples[0]
    print('Five shots and camera orbit OK')
    change('lens',85)
    assert frame()!=samples[0]
    click('#pick')
    click('#photo')
    assert page.get_attribute('#pick','aria-pressed')=='false'
    change('focus',6)
    change('aperture',1)
    blurred=frame()
    click('#dof')
    assert frame()!=blurred
    click('#resetAll')
    assert frame()==samples[0]
    click('[data-tab="1"]')
    for i in range(6):
        click(f'[data-light="{i}"]')
        click('#on')
        assert frame()!=samples[0],i
        click('#on')
    change('power',6000)
    change('x',-5)
    change('color','#ffbb55')
    assert frame()!=samples[0]
    click('[data-reset="rig"]')
    assert frame()==samples[0]
    print('Focus and six lights OK')
    click('[data-tab="2"]')
    click('#track')
    assert frame()!=samples[0]
    page.screenshot(path=OUT/'track-off.png')
    click('#track')
    click('[data-wall="#572831"]')
    assert frame()!=samples[0]
    click('#resetAll')
    click('[data-tab="3"]')
    click('[data-finish="1"]')
    assert frame()!=samples[0]
    click('#resetAll')
    assert frame()==samples[0]
    click('#expand')
    page.keyboard.press('Escape')
    assert not ev("document.body.classList.contains('immersive')")
    print('Materials, backdrop and reset OK')
    click('[data-shot="2"]')
    export(1280)
    click('[data-shot="1"]')
    export(2560)
    assert not errors,errors
    print('PASS Chromium',browser.version)
    browser.close()
