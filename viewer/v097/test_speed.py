"""Exercise the exact offline artifact with pre-v0.9.7 speed memories."""
import os
from playwright.sync_api import sync_playwright
from build import OUTPUT, ROOT

URL = 'https://viewer.invalid/'
errors = []
def intercept(route):
    if route.request.url == URL:
        route.fulfill(path=OUTPUT, content_type='text/html; charset=utf-8')
    elif route.request.url == URL + 'favicon.ico':
        route.fulfill(status=204)
    else:
        errors.append(route.request.url[:100])
        route.abort()

with sync_playwright() as pw:
    browser = pw.chromium.launch(executable_path=os.getenv('CHROME_BIN','/usr/bin/chromium'),
        args=['--enable-unsafe-swiftshader','--disable-dev-shm-usage'])
    page = browser.new_page(offline=True, viewport={'width':1024,'height':768},device_scale_factor=.6)
    page.set_default_timeout(120000)
    page.route('**/*', intercept)
    page.on('pageerror', lambda e: errors.append(str(e)))
    page.add_init_script("""if(!localStorage.getItem('railway.viewer.settings.060'))
      localStorage.setItem('railway.viewer.settings.060',JSON.stringify({
        car:'rs',rs:{previousSpeed:160},gg:{previousSpeed:999},rx:{previousSpeed:72},
        env:{scene:'studio'}}))""")
    page.goto(URL)
    ev, wait = page.evaluate, page.wait_for_function
    def ready(name):
        wait('name=>window.rx?.config?.id===name',arg=name)
    def click(name):
        ev('id=>document.getElementById(id).click()',name)
    def drive(speed):
        ev('''v=>{const s=document.getElementById("speed");s.value=v;
            s.dispatchEvent(new Event("input",{bubbles:true}))}''',speed)
    def check(speed):
        values=ev("""[rx.snapshot().speed, +document.getElementById('speed').value,
                      +document.getElementById('digits').textContent]""")
        assert values == [speed]*3, values
    def check_limit(limit):
        assert ev("""v=>rx.config.maxSpeedKmh===v && +document.getElementById('speed').max===v
            && +document.querySelector('#speedTicks span:last-child').textContent===v
            && document.getElementById('carInfo').textContent.includes(v+' km/h')""",limit)
    for key, name, limit, previous in [('rs','CNW1066',96.5,96.5),('gg','PRR4935',160.9,160.9),('rx','RX-00',160,72)]:
        if key != 'rs': click(key+'Btn')
        ready(name)
        check(0)
        check_limit(limit)
        click('run')
        check(previous)
        drive(999)
        check(limit)
        click('reverse')
        check(limit)
        assert ev('rx.snapshot().direction') == -1
        click('run')
        check(0)
        click('run')
        check(limit)
        drive(-1)
        check(0)
        if key=='rs':
            page.locator('#speed').press('End')
            page.locator('#speed').press('ArrowRight')
            check(limit)
            drive(58.4)
        if key=='gg':
            drive(limit)
            for width in (1024,375,320):
                page.set_viewport_size({'width':width,'height':740})
                widths = ev("""()=>{const row=document.querySelector('.speedline');
                  return [row.clientWidth,row.scrollWidth]}""")
                assert widths[0]>0 and widths[1]<=widths[0]+1, (width,widths)
            page.set_viewport_size({'width':1024,'height':768})
        print('PASS', name, 'cap', limit, 'memory', previous, 'reverse + resume')
    click('rsBtn')
    ready('CNW1066')
    click('run')
    check(58.4)
    click('reset')
    click('run')
    check(12)
    drive(999)
    check(96.5)
    click('ggBtn')
    ready('PRR4935')
    page.set_input_files('#file', ROOT/'work/CNW1066_R24/Model/CNW1066_R24.glb')
    ready('CNW1066')
    check_limit(96.5)
    drive(999)
    check(96.5)
    assert not errors, errors
    print('PASS offline, keyboard, narrow layouts, switch, reset, imported R24 GLB')
    browser.close()
