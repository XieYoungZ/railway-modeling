"""Optional listening example. Render the same HTML audio graph in an offline audio context."""
from pathlib import Path
from playwright.sync_api import sync_playwright
import base64,os,wave
root=Path(__file__).resolve().parent
with sync_playwright() as pw:
 b=pw.chromium.launch(executable_path=os.getenv('CHROME','/tmp/chromium'),args=['--no-sandbox','--enable-unsafe-swiftshader','--use-gl=angle','--use-angle=swiftshader'])
 with wave.open(str(root/'RailwayViewer_v0.8.5_Horns.wav'),'wb') as out:
  out.setparams((2,2,44100,0,'NONE','NONE'))
  for car in ['gg1','rx']:
   p=b.new_page(viewport={'width':860,'height':600})
   p.context.set_offline(True)
   p.add_init_script("""window.AudioContext=class extends OfflineAudioContext{
     constructor(){super(2,44100*3,44100);window.demo=this}
     resume(){return Promise.resolve()}
   };window.requestAnimationFrame=()=>1;""")
   p.goto((root/'out/RailwayViewer_v0.8.5.html').as_uri()+'#'+car)
   p.wait_for_function("window.rx?.audio().profile",polling=100)
   data=p.evaluate("""async()=>{
     const click=id=>document.getElementById(id).click();
     driveVolume.value=0;driveVolume.dispatchEvent(new Event('input'));click('sound');click('spatial');
     const at=async(t,f)=>{await demo.suspend(t);f();await OfflineAudioContext.prototype.resume.call(demo)};
     const events=[at(.14,()=>click('horn')),at(.85,()=>window.dispatchEvent(new KeyboardEvent('keydown',{code:'KeyH'}))),at(2.3,()=>window.dispatchEvent(new KeyboardEvent('keyup',{code:'KeyH'})))];
     const buf=await demo.startRendering();await Promise.all(events);
     const pcm=new Int16Array(buf.length*2);
     for(let c=0;c<2;c++){const a=buf.getChannelData(c);for(let i=0;i<a.length;i++)pcm[2*i+c]=Math.round(a[i]*32767)}
     const u=new Uint8Array(pcm.buffer);let str='';for(let i=0;i<u.length;i+=8192)str+=String.fromCharCode(...u.subarray(i,i+8192));
     return btoa(str);
   }""")
   out.writeframes(base64.b64decode(data));p.close()
 b.close()
