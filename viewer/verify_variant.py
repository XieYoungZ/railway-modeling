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
 ev("btn('studio');btn('hornA')")
 def check():
    return ev("""()=>{
     const list=[];
     rx.rig.body.traverse(o=>{if(o.isMesh&&o.name.startsWith('AirHorn'))list.push([o.uuid,o.material.uuid])});
     return list
    }""")
 clean=check();assert len(clean)>=6
 ev('rx.weathering.set({master:1})');assert all(a[1]!=b[1] for a,b in zip(clean,check()))
 p.screenshot(path=str(base/'checks/HornWeather.png'),timeout=60000)
 ev("btn('clay');btn('clay');btn('wire');btn('wire');rx.weathering.reset()");assert clean==check()
 ev("btn('endA');btn('jawClose');btn('roofB');btn('springView');btn('hornB');btn('sound')")
 p.set_input_files('#file',str(base/'out/PRR_GG1_4935_P253.glb'))
 wait("document.querySelector('#sourceFile').textContent.endsWith('P253.glb')")
 assert ev("rx.rig.tris===164342&&rx.audio().profile.includes('GG1')&&!hornCams.hidden")
 p.keyboard.down('h');wait("rx.audio().held");assert state()['voices'][-1]['node']=='HornEmitter_A'
 p.keyboard.up('h')
 # Same mesh data, but root name unrecognised to exercise static fallback.
 raw=(base/'out/TestLocomotive.glb').read_bytes().replace(b'RX00',b'UNK0')
 p.set_input_files('#file',{'name':'static.glb','mimeType':'model/gltf-binary','buffer':raw})
 wait("rx.config===null")
 assert ev("audioDock.hidden && rx.audio().traction===null")
 quiet();assert not errors,errors
 print('P253 import, weathering, inspection, static fallback PASS');b.close()
