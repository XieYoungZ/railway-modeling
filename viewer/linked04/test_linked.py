"""Playwright round trips with no network access. Run from viewer/."""
import os
from pathlib import Path
from playwright.sync_api import sync_playwright

ROOT = Path(__file__).resolve().parents[1]
HTML = ROOT / 'out/RailwayViewer_v0.9.6.html'
URL = 'http://localhost:3791/'
errors = []


def offline(route):
    if route.request.url == URL:
        route.fulfill(path=HTML, content_type='text/html; charset=utf-8')
    elif route.request.url == URL + 'favicon.ico':
        route.fulfill(status=204)
    else:
        errors.append(route.request.url[:80])
        route.abort()


with sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path=os.getenv('CHROME_BIN','/usr/bin/chromium'),
                                 args=['--enable-unsafe-swiftshader','--disable-dev-shm-usage'])
    page = browser.new_page(viewport={'width':840,'height':640},device_scale_factor=.6, accept_downloads=True)
    page.set_default_timeout(120000)
    page.on('pageerror', lambda exc: errors.append(str(exc)))
    page.on('console', lambda msg: errors.append(msg.text[:200]) if msg.type=='error' else None)
    page.route('**/*', offline)
    page.goto(URL)
    wait, ev = page.wait_for_function, page.evaluate
    wait('window.rx?.config?.id==="CNW1066"')
    assert not page.locator('iframe').count()
    page.click('[data-cam=side]')
    ev("rx.weathering.set({master:.45});window.initialRig=rx.rig")
    page.click('#sound')
    page.click('#run')
    wait('rx.snapshot().m>0 && rx.audio().context==="running"')
    page.click('#openStudio')
    wait('rx.audio().context==="suspended"')
    before = ev('rx.snapshot()')
    print('Viewer suspended', before['m'], before['speed'], before['cameraPreset'])
    studio = page.frame_locator('#photoStudio iframe')
    studio.locator('#lens').wait_for()
    frame = page.frames[1]
    frame.evaluate("window.firstPhoto=document.querySelector('#photo')")
    frame.click('[data-shot="2"]')
    frame.locator('#lens').evaluate("el=>{el.value=85;el.dispatchEvent(new Event('input',{bubbles:true}))}")
    frame.click('#options')
    frame.click('[data-format=pdf]')
    frame.select_option('#resolution','1280')
    page.keyboard.press('Escape')
    assert not frame.is_visible('#settings') and ev('document.querySelector("#photoStudio").open')
    with page.expect_download() as dl:
        frame.click('#export')
    data = dl.value.path().read_bytes()
    assert dl.value.suggested_filename.endswith('_1280x720.pdf')
    assert data.startswith(b'%PDF-') and b'/Width 1280 /Height 720' in data
    print('Embedded PDF',len(data))
    assert before == ev('rx.snapshot()') and ev('rx.audio().context==="suspended"')
    frame.click('#toViewer')
    wait('rx.audio().context==="running" && rx.snapshot().m>'+str(before['m']))
    assert ev('rx.rig===initialRig && rx.snapshot().weather.master===.45')
    assert ev('rx.snapshot().cameraPreset') == before['cameraPreset']
    page.click('#run')
    page.click('#sound')
    print('Motion resumed, camera and weather preserved')
    page.click('#openStudio')
    assert frame.evaluate("firstPhoto===document.querySelector('#photo')")
    assert frame.input_value('#lens') == '85' and frame.inner_text('#outputText') == '720p · PDF'
    assert frame.get_attribute('[data-shot="2"]','aria-pressed')=='true'
    frame.click('#toViewer')
    assert not ev('rx.snapshot().speed') and not ev('rx.audio().enabled')
    print('Same Studio, lens, shot and output retained. Paused Viewer remained paused.')
    for button,vehicle in [('ggBtn','PRR4935'),('rxBtn','RX-00'),('file','CNW1066')]:
        if button=='file':
            page.set_input_files('#file',ROOT / 'out/CNW1066_R12.glb')
        else:
            page.click('#'+button)
        wait('rx.config?.id==="'+vehicle+'"')
        ev("window.previousRig=rx.rig")
        pose=ev('rx.snapshot()')
        page.click('#openStudio')
        frame.wait_for_function('id=>!document.getElementById("vehicle").disabled && document.getElementById("vehicle").value===id',
                                arg='local' if button=='file' else vehicle)
        frame.click('#toViewer')
        assert ev('rx.rig===previousRig') and ev('rx.snapshot()')==pose
        print('Round trip',button,vehicle)
    for w in [431,401,390,371,360,320]:
        page.set_viewport_size({'width':w,'height':820})
        assert ev("document.querySelector('header').scrollWidth<=innerWidth"),w
        page.click('#openStudio')
        assert frame.evaluate("document.querySelector('header').scrollWidth<=innerWidth"),w
        frame.click('#toViewer')
        assert len(page.frames)==2
    assert not errors, errors
    print('PASS Chromium',browser.version,'mobile widths, no network requests or console errors')
    browser.close()
