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
 click('studio');click('sound');click('spatial');change('driveVolume',0);change('brakeVolume',0);change('auxVolume',0);
 const at=async(t,f)=>{await demo.suspend(t);f();await OfflineAudioContext.prototype.resume.call(demo)};
 let m=0,last=0;
 for(let i=1;i<330;i++)events.push(at(i/10,()=>{
  m+=(demo.currentTime-last)*rx.snapshot().speed*rx.snapshot().direction/3.6;last=demo.currentTime;
  rx.setPose({distance:m});
  if(i===2)change('speed',18);
  if(i===50)change('speed',72);
  if(i===100)rail('welded');
  if(i===140)change('steer',-65);
  if(i===180){change('steer',0);change('speed',144)}
  if(i===220){rail('long');change('driveVolume',65);change('speed',72)}
  if(i===233)click('horn');
  if(i===245)window.dispatchEvent(new KeyboardEvent('keydown',{code:'KeyH'}));
  if(i===258)window.dispatchEvent(new KeyboardEvent('keyup',{code:'KeyH'}));
  if(i===274)change('speed',0);
  if(i===280){change('driveVolume',0);change('rollVolume',0);change('curveVolume',0);rail('welded');change('speed',20)}
  if(i===290)change('speed',144);
  if(i===300){change('windVolume',0);click('reverse');rail('long')}
  if(i===310)rail('welded');
  if(i===320)click('sound');
  if(i%10===5)log.push(rx.audio().rolling);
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
print('peak',peak,'segments',[(a,round(rms(a,b),6)) for a,b in [(1,5),(6,10),(11,14),(15,18),(19,22),(22.5,23.2),(25,25.7),(28.5,29),(29.5,30),(30.4,31),(31.4,32),(32.4,33)]])
print('scheduled', [z and z['scheduled'] for z in log])
assert 0<peak<1 and rms(25,25.7)>4*rms(22.5,23.2)>0
assert log[15]['bend']>0 and log[13]['bend']==0 and log[18]['wind']>0
assert log[30]['velocity']<0 and log[31]['velocity']==0 and not log[32]
assert rms(28.5,29)==0 and rms(29.5,30)>.001 and rms(30.4,31)>.001 and rms(31.4,33)==0
assert rms(6,10)>rms(11,14)>0 and rms(15,18)>rms(11,14)
with wave.open(str(root/'GG1_Running_083.wav'),'wb') as f:
 f.setparams((2,2,44100,0,'NONE','NONE'));f.writeframes(pcm[:28*44100].tobytes())
print('PASS')
