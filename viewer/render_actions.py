from pathlib import Path
from playwright.sync_api import sync_playwright
import os,base64,wave,numpy as np
root=Path(__file__).resolve().parent
with sync_playwright() as pw:
 b=pw.chromium.launch(executable_path=os.getenv('CHROME','/tmp/chromium'),args=['--no-sandbox','--enable-unsafe-swiftshader','--use-gl=angle','--use-angle=swiftshader'])
 p=b.new_page(viewport={'width':960,'height':640})
 p.context.set_offline(True)
 errors=[]
 p.on('pageerror',lambda e:errors.append(str(e)))
 p.add_init_script("""window.AudioContext=class extends OfflineAudioContext{
    constructor(){super(2,44100*33,44100);window.demo=this}
    resume(){return Promise.resolve()}
 };window.requestAnimationFrame=()=>1;""")
 p.goto((root/'out/RailwayViewer_v0.8.5.html').as_uri()+'#gg1')
 p.wait_for_function('window.rx?.audio().profile',polling=100)
 result=p.evaluate("""async()=>{
 const click=id=>document.getElementById(id).click(),events=[],log=[];
 const change=(id,v)=>{const a=document.getElementById(id);a.value=v;a.dispatchEvent(new Event('input'))};
 const rail=id=>document.querySelector('[data-rail='+id+']').click();
 click('studio');click('sound');click('spatial');rail('welded');
 const at=async(t,f)=>{await demo.suspend(t);f();await OfflineAudioContext.prototype.resume.call(demo)};
 let m=0,last=0;
 for(let i=1;i<330;i++)events.push(at(i/10,()=>{
  m+=(demo.currentTime-last)*rx.snapshot().speed*rx.snapshot().direction/3.6;last=demo.currentTime;
  rx.setPose({distance:m});
  if(i===4)change('pantoB',0);
  if(i===19)change('pantoA',86);
  if(i===36)change('speed',36);
  if(i===62)change('speed',88);
  if(i===90)change('speed',80);
  if(i===113)change('speed',28);
  if(i===140)change('speed',0);
  if(i===205)change('pantoA',0);
  if(i===220)change('speed',60);
  if(i===240)click('run');
  if(i===248)click('run');
  if(i===258){change('driveVolume',0);change('rollVolume',0);change('windVolume',0)}
  if(i===263){for(let i=59;i>=0;i--)change('speed',i)}
  if(i===282)change('pantoB',86);
  if(i===295)change('auxVolume',0);
  if(i===300)change('pantoB',0);
  if(i===310)click('sound');
  if(i%5===0)log.push(rx.audio().actions?.counts);
 }));
 const buf=await demo.startRendering();await Promise.all(events);
 const pcm=new Int16Array(buf.length*2);let peak=0;
 for(let c=0;c<2;c++){const a=buf.getChannelData(c);for(let i=0;i<a.length;i++){peak=Math.max(peak,Math.abs(a[i]));pcm[2*i+c]=Math.round(a[i]*32767)}}
 const u=new Uint8Array(pcm.buffer);let str='';for(let i=0;i<u.length;i+=8192)str+=String.fromCharCode(...u.subarray(i,i+8192));
 return [log,peak,btoa(str)];
 }""")
 b.close()
assert not errors,errors
log,peak,data=result
pcm=np.frombuffer(base64.b64decode(data),'<i2').reshape(-1,2)
x=pcm.astype(float)/32768
def rms(a,b):return np.mean(x[int(44100*a):int(44100*b)]**2)**.5
parts=[(.55,1),(2.1,2.6),(3.9,4.5),(6.5,7.1),(9.2,9.9),(11.5,12.1),(14.3,15),(15.2,15.65),(16.5,19),(20.7,21.1),(26.5,27.6),(28.5,28.95)]
print('peak',peak,'rms',[(a,round(float(rms(a,b)),5)) for a,b in parts])
print('actions',log[46],log[50],log[56],log[60])
assert 0<peak<1 and min(rms(a,b) for a,b in parts)>.001
assert log[46]==log[50]==dict(down=2,up=1,rise=2,fall=2,brake=1,stop=1,pump=1)
assert log[56]['stop']==2 and log[60]['up']==2 and log[60]['down']==3
assert rms(30.4,32.9)<.0001 and rms(1.45,1.85)<.0001 and rms(21.6,21.95)<.0001
with wave.open(str(root/'GG1_Actions_084.wav'),'wb') as f:
 f.setparams((2,2,44100,0,'NONE','NONE'));f.writeframes(pcm[:22*44100].tobytes())
print('PASS')
