"""Exercise the actual offline HTML. Tap the stereo signal AFTER the mix limiter."""
from pathlib import Path
import os,json
from playwright.sync_api import sync_playwright
base=Path(__file__).resolve().parent
url=(base/'out/RailwayViewer_v0.8.5.html').as_uri()
with sync_playwright() as pw:
 b=pw.chromium.launch(executable_path=os.getenv('CHROME','/tmp/chromium'),args=['--no-sandbox','--enable-unsafe-swiftshader','--use-gl=angle','--use-angle=swiftshader','--autoplay-policy=user-gesture-required'])
 p=b.new_page(viewport={'width':1360,'height':840},has_touch=True)
 p.context.set_offline(True)
 errors=[]
 p.on('pageerror',lambda e: (print(e,flush=True),errors.append(str(e))))
 p.on('console',lambda m:errors.append(m.text) if m.type=='error' else None)
 p.add_init_script("""const connect=AudioNode.prototype.connect;
 AudioNode.prototype.connect=function(dst,...rest){
   if(dst instanceof AudioDestinationNode){
     const ctx=this.context,s=ctx.createChannelSplitter(2);connect.call(this,s);
     window.taps=[0,1].map(i=>{const a=ctx.createAnalyser();a.fftSize=2048;s.connect(a,i);return a});
   }
   return connect.call(this,dst,...rest);
 };
 window.rms=()=>taps.map(a=>{const d=new Float32Array(a.fftSize);a.getFloatTimeDomainData(d);return Math.sqrt(d.reduce((s,x)=>s+x*x,0)/d.length)});
 window.btn=id=>document.getElementById(id).click();
 """)
 ev=p.evaluate
 def wait(q):p.wait_for_function(q,timeout=30000,polling=75)
 def state():return ev("rx.audio()")
 def read(label):
    p.wait_for_timeout(330)
    r=ev("rms()"); print(label,r,state()['voices'],flush=True);return r
 def quiet():
    wait('rx.audio().voices.length===0');p.wait_for_timeout(2200 if state().get("room") not in (None,"studio") else 125);assert max(ev('rms()'))<.0001
 p.goto(url);wait("window.rx?.config.id==='PRR4935'")
 assert state()['context']=='idle' and not state()['enabled']
 p.keyboard.press('h');assert not state()['held']
 ev("document.getElementById('toast').hidden=true")
 p.click('#sound');p.click('#mix summary')
 ev("driveVolume.value=0;driveVolume.dispatchEvent(new Event('input'))")
 ev("btn('studio');document.querySelector('[data-cam=side]').click()")
 p.keyboard.down('h');wait("rx.audio().held&&rx.audio().context==='running'")
 a=read('A');assert a[1]>a[0]>.001
 ev('document.activeElement.blur()');p.screenshot(path=str(base/'checks/Audio.png'))
 p.keyboard.up('h');quiet()
 ev("btn('reverse')");p.keyboard.down('h');z=read('B');assert z[0]>z[1]>.001
 ev("document.querySelector('[data-cam=roof]').click()")
 wait('rx.audio().voices.at(-1)?.distance < 30')
 near=read('roof');assert sum(near)>sum(z)*1.2
 ev("btn('spatial')");mono=read('center');assert abs(mono[0]-mono[1])<.001
 ev("btn('tab2');btn('forest');btn('tab3');btn('tab1')");assert state()['held']
 ev("window.dispatchEvent(new Event('blur'))");p.keyboard.up('h');quiet()
 ev("btn('spatial');btn('forward');btn('sound')");assert not state()['enabled']
 p.click('#sound')
 p.click('#horn');wait('rx.audio().voices.length>0');assert not state()['held'];quiet()
 ev("""()=>{for(let i=0;i<12;i++)btn('horn')}""");assert len(state()['voices'])<=6;quiet()
 p.keyboard.down('h');ev("btn('run')");p.wait_for_timeout(180);ev("btn('run')");assert state()['held']
 ev("document.getElementById('hornVolume').value=0;document.getElementById('hornVolume').dispatchEvent(new Event('input'))")
 p.wait_for_timeout(1200) # Allow already emitted forest reflections to decay.
 assert max(read('zero'))<.0001
 ev("document.getElementById('hornVolume').value=80;document.getElementById('hornVolume').dispatchEvent(new Event('input'))")
 assert max(read('restored'))>.001
 p.keyboard.up('h');quiet()
 rect=p.locator('#horn').bounding_box();p.mouse.move(rect['x']+10,rect['y']+10);p.mouse.down()
 wait('rx.audio().held');p.mouse.move(50,360);p.mouse.up();quiet()
 p.keyboard.down('h');ev("btn('sound')");p.keyboard.up('h');quiet()
 ev("""()=>{btn('sound');for(const [id,x] of [['masterVolume',41],['hornVolume',55]]){let a=document.getElementById(id);a.value=x;a.dispatchEvent(new Event('input'))}}""")
 p.keyboard.down('h');ev("btn('rxBtn')");wait("rx.config.id==='RX-00'");p.keyboard.up('h');quiet()
 assert 'RX-00' in state()['profile']
 p.keyboard.down('h');assert max(read('RX'))>.001;p.keyboard.up('h');quiet()
 p.reload();wait("window.rx?.config.id==='RX-00'");a=state()
 assert a['master']==41 and a['horn']==55 and a['enabled'] and a['context']=='idle'
 p.set_viewport_size({'width':390,'height':844})
 p.tap('#horn');wait('rx.audio().context==="running"');quiet()
 assert ev("document.getElementById('audioDock').getBoundingClientRect().right<=innerWidth")
 p.screenshot(path=str(base/'checks/AudioMobile.png'))
 ev('btn("clearAll")');wait("rx.config.id==='PRR4935'");assert not state()['enabled'] and state()['master']==60
 assert not errors,errors
 print('PASS',flush=True)
 b.close()
