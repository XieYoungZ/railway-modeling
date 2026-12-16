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
    constructor(){super(2,44100*24,44100);window.demo=this}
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
 for(let i=1;i<240;i++)events.push(at(i/10,()=>{
  m+=(demo.currentTime-last)*rx.snapshot().speed*rx.snapshot().direction/3.6;last=demo.currentTime;
  rx.setPose({distance:m});
  if(i===1){rail('jointed');change('speed',72)}
  if(i===80)rail('long');
  if(i===160)rail('welded');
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
print('peak',peak,'counts',[(z['spacing'],z['scheduled']) for z in log])
assert peak<1 and log[7]['scheduled'] in range(120,131)
assert 39<=log[15]['scheduled']-log[7]['scheduled']<=49
assert log[23]['scheduled']==log[16]['scheduled']
print('rms',[rms(i+.4,i+7.8) for i in (0,8,16)])
assert rms(8.4,15.8)>rms(16.4,23.8)>0
with wave.open(str(root/'GG1_Joints_085.wav'),'wb') as f:
 f.setparams((2,2,44100,0,'NONE','NONE'));f.writeframes(pcm.tobytes())
print('PASS')
