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
 p.keyboard.press('b');assert not state()['ringing']
 ev("document.getElementById('toast').hidden=true;btn('studio');driveVolume.value=0;driveVolume.dispatchEvent(new Event('input'))")
 p.click('#sound');p.click('#bell');assert state()['ringing']
 p.wait_for_timeout(620);assert max(ev('rms()'))>.0001
 p.keyboard.down('h');assert state()['held'] and state()['ringing']
 p.keyboard.up('h');ev("btn('tab2');btn('tab1')");assert state()['ringing']
 p.keyboard.press('b');assert not state()['ringing'];p.wait_for_timeout(360);quiet()
 p.keyboard.press('b');ev("bellVolume.value=0;bellVolume.dispatchEvent(new Event('input'))")
 p.wait_for_timeout(380);quiet()
 ev("bellVolume.value=65;bellVolume.dispatchEvent(new Event('input'));btn('sound')")
 assert not state()['ringing'];quiet()
 ev("btn('sound');btn('bell');btn('rxBtn')");wait("rx.config.id==='RX-00'");assert not state()['ringing']
 p.set_viewport_size({'width':390,'height':844});p.tap('#bell');assert state()['ringing']
 p.screenshot(path=str(base/'checks/BellMobile.png'))
 p.tap('#bell');assert not state()['ringing']
 ev("btn('bell');window.dispatchEvent(new Event('blur'))");assert not state()['ringing']
 assert not errors,errors
 print('Bell toggle, keyboard, touch, horn overlap, mute, volume, switch, blur PASS');b.close()
