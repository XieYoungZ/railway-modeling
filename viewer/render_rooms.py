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
    constructor(){super(2,44100*36,44100);window.demo=this}
    resume(){return Promise.resolve()}
 };window.requestAnimationFrame=()=>1;""")
 p.goto((root/'out/RailwayViewer_v0.8.5.html').as_uri()+'#gg1')
 p.wait_for_function('window.rx?.audio().profile',polling=100)
 result=p.evaluate("""async()=>{
 const click=id=>document.getElementById(id).click(),events=[],log=[];
 const at=async(t,f)=>{await demo.suspend(t);f();await OfflineAudioContext.prototype.resume.call(demo)};
 driveVolume.value=0;driveVolume.dispatchEvent(new Event('input'));click('sound');
 const key=type=>window.dispatchEvent(new KeyboardEvent(type,{code:'KeyH'}));
 ['studio','plains','forest','desert','mountain','mountain'].forEach((scene,i)=>{
 const t=i*6;
 events.push(at(t+.01,()=>{click(scene);document.querySelector('[data-cam=side]').click();if(i===5)click('spatial');log.push(rx.audio().room)}),
 at(t+.14,()=>click('horn')),at(t+.52,()=>click('horn')),at(t+1.65,()=>key('keydown')),at(t+3.65,()=>key('keyup')));
 });
 const buf=await demo.startRendering();await Promise.all(events);
 const pcm=new Int16Array(buf.length*2);let peak=0;
 for(let c=0;c<2;c++){const a=buf.getChannelData(c);for(let i=0;i<a.length;i++){peak=Math.max(peak,Math.abs(a[i]));pcm[2*i+c]=Math.round(a[i]*32767)}}
 const u=new Uint8Array(pcm.buffer);let str='';for(let i=0;i<u.length;i+=8192)str+=String.fromCharCode(...u.subarray(i,i+8192));
 return [log,peak,btoa(str)];
 }""")
 b.close()
assert not errors,errors
rooms,peak,data=result
print(rooms,peak)
assert rooms==['studio','plains','forest','desert','mountain',None] and 0<peak<1
pcm=np.frombuffer(base64.b64decode(data),'<i2').reshape(6,6*44100,2)
x=pcm.astype(float)/32768
def rms(a,b):return np.mean(x[:,int(44100*a):int(44100*b)]**2,axis=(1,2))**.5
r=rms(4.02,4.7)
print('body',rms(2,3),'tail',r,'end',rms(5.8,6))
assert min(rms(2,3))>.01 and max(rms(5.8,6))<.0001
assert r[0]==r[5]==0 and min(r[1:5])>0 and r[4]>max(r[1:4])
with wave.open(str(root/'GG1_Environments_082.wav'),'wb') as f:
 f.setparams((2,2,44100,0,'NONE','NONE'));f.writeframes(pcm[:5].tobytes())
