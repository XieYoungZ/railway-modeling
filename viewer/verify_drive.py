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
    wait('rx.audio().voices.length===0');p.wait_for_timeout(125);assert max(ev('rms()'))<.0001
 p.goto(url);wait("window.rx?.config.id==='PRR4935'")
 assert ev('rx.rig.tris')==164342
 ev("btn('studio');btn('tab1');document.querySelector('#mix').open=true;btn('hornA')")
 p.click('#sound');wait("rx.audio().traction?.live")
 p.wait_for_timeout(800)
 idle=read('idle');assert max(idle)>.0009
 p.keyboard.down('h');wait("rx.audio().held")
 assert state()['voices'][-1]['node']=='HornEmitter_A'
 p.screenshot(path=str(base/'checks/HornA.png'));p.keyboard.up('h')
 ev("btn('hornB');btn('reverse')");p.keyboard.down('h');wait("rx.audio().held")
 assert state()['voices'][-1]['node']=='HornEmitter_B'
 p.screenshot(path=str(base/'checks/HornB.png'));p.keyboard.up('h')
 ev("""()=>{
 window.change=(id,x)=>{const a=document.getElementById(id);a.value=x;a.dispatchEvent(new Event('input'))};
 window.driveMode=id=>document.querySelector('[data-drive='+id+']').click();
 btn('spatial');btn('forward');document.querySelector('[data-cam=iso]').click();
 driveMode('power');change('speed',72)
 }""")
 wait("rx.audio().traction?.speed===72")
 p.wait_for_timeout(700)
 power=read('power');t=state()['traction'];print(t);assert 338<t['meshHz']<340 and t['mode']=='power'
 ev("driveMode('coast')");wait("rx.audio().traction.mode==='coast'");p.wait_for_timeout(900)
 coast=read('coast');assert sum(coast)<sum(power)*.85
 ev("driveMode('auto');change('speed',144)");wait("rx.audio().traction.speed===144")
 assert abs(state()['traction']['meshHz']-2*t['meshHz'])<.001
 wait("rx.audio().traction.mode==='cruise'")
 ev("change('pantoB',0);change('pantoA',0)")
 wait("!rx.audio().traction.live");assert state()['traction']['mode']=='coast'
 ev("change('speed',0)");wait("!rx.audio().traction.speed");p.wait_for_timeout(2300)
 assert max(read('off'))<.0001
 ev("change('pantoB',80);change('driveVolume',48);driveMode('power');btn('spatial')")
 wait('rx.audio().traction.live');assert max(read('active'))>.0001
 ev("btn('sound')");quiet()
 ev("btn('sound');btn('rxBtn')");wait("rx.config.id==='RX-00'");quiet()
 assert state()['traction']==None and ev('electricMix.hidden && hornCams.hidden')
 ev("btn('ggBtn')");wait("rx.config.id==='PRR4935'");assert max(read('rebound'))>.0001
 p.reload();wait("window.rx?.config.id==='PRR4935'")
 assert state()['drive']==48 and state()['mode']=='power' and state()['context']=='idle'
 p.click('#run');wait("rx.audio().traction?.speed>0");assert max(read('new gesture'))>.0001
 assert not errors,errors
 print('DRIVE PASS');b.close()
