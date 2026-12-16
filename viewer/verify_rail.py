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
 ev("""()=>{
 window.setv=(k,n)=>{const a=document.getElementById(k);a.value=n;a.dispatchEvent(new Event('input'))};
 window.rail=k=>document.querySelector('[data-rail='+k+']').click();
 btn('sound');setv('driveVolume',0);btn('leftLine');setv('speed',36)
 }""")
 wait('rx.audio().rolling?.bend>0 && rx.audio().rolling.scheduled>0')
 print('GG1 outdoor',state()['rolling'],flush=True)
 assert state()['rolling']['spacing']==36
 ev("rail('jointed')");assert state()['rolling']['spacing']==12
 ev("rail('long')");assert state()['rolling']['spacing']==36
 ev("rail('custom');setv('gapRange',17.5)")
 assert state()['rolling']['spacing']==17.5 and ev("gapHint.textContent.includes('1.75')")
 ev("gapNumber.value=250;gapNumber.dispatchEvent(new Event('change'))")
 assert state()['spacing']==200
 ev("gapNumber.value=32.5;gapNumber.dispatchEvent(new Event('change'))")
 assert state()['spacing']==32.5
 ev("btn('straight');rail('welded');setv('windVolume',23)")
 assert ev("rx.audio().rolling.bend===0 && rx.audio().rolling.velocity===0 && jointVolume.disabled")
 ev("btn('reverse');rail('jointed')");assert state()['rolling']['velocity']==-10
 ev("btn('sound')");assert not state()['rolling']
 ev("btn('rxBtn')");wait("rx.config.id==='RX-00'")
 ev("btn('sound');setv('speed',72);btn('studio')")
 wait('rx.audio().rolling?.scheduled>0')
 assert max(read('RX moving'))>.0001 and state()['traction']==None
 ev("setv('speed',0);rail('welded')");p.wait_for_timeout(2200);quiet()
 p.reload();wait("window.rx?.config.id==='RX-00'")
 assert not state()['jointed'] and state()['wind']==23 and ev('jointVolume.disabled')
 ev("document.querySelector('[data-rail=custom]').click()")
 assert state()['spacing']==32.5
 p.reload();wait("window.rx?.config.id==='RX-00'")
 assert state()['custom'] and state()['spacing']==32.5
 ev("btn('tab1');document.querySelector('#mix').open=true")
 p.set_viewport_size({'width':390,'height':844})
 p.locator('#gapNumber').fill('27.5');p.locator('#gapNumber').press('Enter')
 assert state()['spacing']==27.5
 assert ev('railModes.scrollWidth<=railModes.clientWidth+1 && gapEdit.scrollWidth<=gapEdit.clientWidth+1')
 p.locator('#mix').screenshot(path=str(base/'checks/CustomMix.png'))
 assert not errors,errors
 print('RAIL PASS')
 b.close()
