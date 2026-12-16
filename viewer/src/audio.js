import {actions} from './actions.js';
import {railSounds} from './rail.js';
import {acoustics,roomName} from './acoustics.js';
import {tyfon} from './tyfon.js';
import {ring} from './bell.js';
import {gg1Drive} from './gg1Audio.js';
import {Vector3} from 'three';
import {defaultsAudio,profiles} from './audioProfiles.js';
const $=id=>document.getElementById(id);
const ease=(param,value,now,t=.025)=>param.setTargetAtTime(value,now,t);
const curve=[[5,1],[10,.8],[20,.6],[40,.35],[80,.15],[120,.07],[220,0]];
function attenuation(d){
 if(d<=5)return 1;
 for(let i=1;i<curve.length;i++){
   const [x,a]=curve[i-1],[y,b]=curve[i];
   if(d<=y)return a+(b-a)*(d-x)/(y-x);
 }
 return 0;
}
// Shared mix graph, created on a gesture only. No worklet, external URLs or fetch.
function mixer(){
 const ctx=new AudioContext({latencyHint:'interactive'});
 const master=ctx.createGain(),horn=ctx.createGain(),limit=ctx.createDynamicsCompressor();
 limit.threshold.value=-9;limit.knee.value=6;limit.ratio.value=8;limit.attack.value=.004;limit.release.value=.18;
 horn.connect(master).connect(limit).connect(ctx.destination);
 const air=ctx.createBuffer(1,ctx.sampleRate*2,ctx.sampleRate),samples=air.getChannelData(0);
 let n=4935;
 for(let i=0;i<samples.length;i++){n=(1664525*n+1013904223)>>>0;samples[i]=n/2147483648-1}
 return {ctx,master,horn,air,room:acoustics(ctx,master)};
}
function hornVoice(bus,spec,body,direction,camera,spatial,remove){
 const {ctx}=bus,start=ctx.currentTime;
 const env=ctx.createGain(),distance=ctx.createGain(),pan=ctx.createStereoPanner(),tone=ctx.createBiquadFilter();
 tone.type='lowpass';tone.Q.value=-3;
 env.connect(tone).connect(distance).connect(pan).connect(bus.horn);
 const send=ctx.createGain();
 tone.connect(send).connect(bus.room.horn);
 const sources=[];
 const tail=spec.tyfon?tyfon(bus,spec,env,sources):null;
 if(!spec.tyfon){
   const wave=ctx.createPeriodicWave(new Float32Array(spec.harmonics.length+1),Float32Array.of(0,...spec.harmonics));
   for(const hz of spec.notes){
     const osc=ctx.createOscillator();osc.setPeriodicWave(wave);osc.frequency.value=hz;
     osc.connect(env);sources.push(osc);
   }
 }
 const air=ctx.createBufferSource(),filter=ctx.createBiquadFilter(),hiss=ctx.createGain();
 air.buffer=bus.air;air.loop=true;filter.type='bandpass';filter.frequency.value=spec.tyfon?1390:1680;filter.Q.value=.65;
 hiss.gain.setValueAtTime(spec.tyfon ? .85 : .26,start);hiss.gain.exponentialRampToValueAtTime(spec.breath,start+.09);
 air.connect(filter).connect(hiss).connect(env);sources.push(air);
 const level=spec.tyfon ? .69 : .78/Math.sqrt(spec.notes.length);
 env.gain.setValueAtTime(0,start);env.gain.linearRampToValueAtTime(spec.tyfon?1.24*level:level,start+(spec.tyfon ? .023 : .022));
 env.gain.linearRampToValueAtTime(.91*level,start+.1);
 const inv=camera.quaternion.clone(),v=new Vector3(),pos=new Vector3(),offset=new Vector3(...spec.offset);
 if(!spec.fixed)offset.x*=direction;
 const emitter=body.getObjectByName('HornEmitter_'+(direction>0?'A':'B'));
 let prevD=-1,prevPan=-2,prevMode,ended=false;
 const voice={
   direction,stats:{},
   update(mode){
     if(emitter)emitter.getWorldPosition(pos);else body.localToWorld(pos.copy(offset));
     v.copy(pos).sub(camera.position).applyQuaternion(inv.copy(camera.quaternion).invert());
     const d=v.length(),p=mode ? Math.max(-1,Math.min(1,v.x/Math.max(1,d))) : 0;
     if(Math.abs(prevD-d)<.002&&Math.abs(prevPan-p)<.001&&mode===prevMode)return;
     const gain=mode?attenuation(d*.63):1,cut=mode?Math.max(2200,13500/(1+Math.max(0,d-5)/45)):13500;
     const now=ctx.currentTime;
     for(const [param,val] of [[send.gain,gain**.72],[pan.pan,p],[distance.gain,gain],[tone.frequency,cut]]){
       if(prevD<0)param.setValueAtTime(val,now);else ease(param,val,now,.032);
     }
     prevD=d;prevPan=p;prevMode=mode;
     voice.stats={node:emitter?.name||null,end:direction>0?'A':'B',distance:d,pan:p,gain,send:gain**.72};
   },
   release(force=false){
     if(ended&&!force)return;
     ended=true;
     const now=ctx.currentTime,t=force ? now : Math.max(now,start+.145);
     if(force){
       if(env.gain.cancelAndHoldAtTime)env.gain.cancelAndHoldAtTime(now);else env.gain.cancelScheduledValues(now);
       env.gain.setTargetAtTime(0,now,.004);
     }else{
       env.gain.setTargetAtTime(0,t,spec.tyfon ? (t-start<.28 ? .034 : .063) : .046);
       if(tail)tail(t,t-start<.28);

     }
     for(const o of sources)o.stop(t+(force ? .026 : .31));
   }
 };
 voice.update(spatial);
 air.onended=()=>{send.disconnect();pan.disconnect();remove(voice)};
 sources.forEach(o=>o.start(start));
 return voice;
}
export function trainAudio(camera,storage,toast,icon,getState,getScene,getCurve){
 const prefs=()=>storage.data.audio,button=$('horn'),sound=$('sound'),spatial=$('spatial');
 let bell=null;
 let profile,body,bus,held,owner,drive,driveStats;
 let rail,railStats,vehicle,fx;
 function runActions(){
   if(!bus||!profile||!prefs().enabled||document.hidden)return;
   fx??=actions(bus,body,camera,vehicle,profile,attenuation);
   fx.update(getState(),prefs());
 }
 function dropRail(){rail?.dispose();rail=null;railStats=null}
 function runRail(){
   if(!bus||!profile||!prefs().enabled||document.hidden||!getState().speed){if(rail)dropRail();return}
   rail??=railSounds(bus,body,camera,vehicle,attenuation,profile.rail);
   railStats=rail.update(getState(),prefs(),getCurve());
 }
 function dropDrive(){drive?.dispose();drive=null;driveStats=null}
 function runDrive(){
   if(!bus||!profile?.drive||!prefs().enabled||document.hidden){if(drive)dropDrive();return}
   drive??=gg1Drive(bus,body,camera,profile.drive,attenuation);
   driveStats=drive.update(getState(),prefs());
   const note=!driveStats.live?(driveStats.speed?'双弓降下 · 惰行':'双弓降下 · 断电'):({idle:'待机',power:'牵引',cruise:'巡航',coast:'滑行'})[driveStats.mode];
   if($('driveState').textContent!==note)$('driveState').textContent=note;
 }
 const voices=new Set();
 function paint(){
   const a=prefs();
   for(const [el,on] of [[button,!!held],[$('bell'),!!bell],[sound,a.enabled],[spatial,a.spatial]]){
     el.classList.toggle('active',on);el.setAttribute('aria-pressed',String(on));
   }
   $('jointVolume').disabled=!a.jointed;
   $('gapEdit').hidden=!a.jointed||!a.custom;
   $('gapRange').value=a.customGap;
   $('gapRange').style.setProperty('--pct',100*(a.customGap-5)/195+'%');
   if(document.activeElement!==$('gapNumber'))$('gapNumber').value=a.customGap;
   gapHint();
   for(const el of document.querySelectorAll('[data-rail]')){
     const yes=el.dataset.rail===(!a.jointed?'welded':a.custom?'custom':a.spacing===12?'jointed':'long');
     el.classList.toggle('active',yes);el.setAttribute('aria-pressed',String(yes));
   }
   for(const el of document.querySelectorAll('[data-drive]')){
     const yes=el.dataset.drive===a.mode;el.classList.toggle('active',yes);el.setAttribute('aria-pressed',String(yes))
   }
   if(!a.enabled||!bus)$('driveState').textContent=a.enabled?'操作后启用':'静音';
   $('bell').title=bell?'停止响铃 (B)':'连续响铃 (B)';
   sound.innerHTML=icon(a.enabled?'speaker':'mute');
   sound.title=a.enabled?'关闭声音':'开启声音';
   button.title=a.enabled?'短按鸣笛 · 长按持续鸣笛 (H)':'请先开启旁边的声音开关';
   spatial.textContent=a.spatial?'空间音效 · 开':'空间音效 · 关';
   $('mixState').textContent=a.enabled?'音量 '+a.master+'%':'静音';
   for(const k of ['master','horn','bell','drive','roll','joint','curve','wind','brake','aux']){
     const el=$(k+'Volume');el.value=a[k];el.style.setProperty('--pct',a[k]+'%');$(k+'Percent').textContent=a[k]+'%';
   }
 }
 let lastLabel;
 function environment(){
   const a=prefs(),id=a.spatial?getScene():null;
   if(id!==lastLabel){lastLabel=id;$('acousticLabel').textContent='环境 · '+roomName(id)}
   bus?.room.select(a.enabled&&!document.hidden?id:null);
 }
 function levels(){
   environment();
   if(!bus)return;
   const a=prefs(),t=bus.ctx.currentTime;
   ease(bus.master.gain,a.enabled?a.master/100:0,t,.009);
   ease(bus.room.horn.gain,a.horn/100,t,.012);
   ease(bus.horn.gain,a.horn/100,t,.012);
 }
 function stopAll(){
   fx?.dispose();fx=null;
   bus?.room.select(null);
   bell?.stop();bell=null;
   held=null;owner=null;
   for(const v of voices)v.release(true);
   paint();
 }
 function fail(){
   stopAll();prefs().enabled=false;paint();levels();storage.save();
   toast('音频启动失败，请在支持 Web Audio 的浏览器中重新开启声音。');
 }
 function unlock(){
   try{
     if(!bus){
       bus=mixer();bus.master.gain.value=0;bus.horn.gain.value=prefs().horn/100;
     }
     if(bus.ctx.state!=='running')bus.ctx.resume().catch(fail);
     levels();runDrive();runRail();runActions();return true;
   }catch{fail();return false}
 }
 function begin(id){
   if(!profile||owner!=null||document.hidden)return;
   if(!prefs().enabled){toast('声音已关闭，请先点右上角的扬声器。');return}
   if(!unlock())return;
   if(voices.size>=6){const oldest=voices.values().next().value;oldest.release(true);voices.delete(oldest)}
   held=hornVoice(bus,profile.horn,body,getState().direction,camera,prefs().spatial,v=>voices.delete(v));
   voices.add(held);owner=id;paint();
 }
 function finish(id){
   if(!held||owner!==id)return;
   held.release();held=null;owner=null;paint();
 }
 function sync(){gapHint();environment();runDrive();runRail();runActions();bell?.update(prefs());for(const v of voices)v.update(prefs().spatial)}
 for(const el of document.querySelectorAll('[data-drive]'))el.onclick=()=>{prefs().mode=el.dataset.drive;commit()};
 function gapHint(){
   const a=prefs(),v=getState().speed;
   const text=!a.jointed?'关闭规律撞击，保留滚动声':v?v+' km/h · 同一车轴每 '+(a.spacing*3.6/v).toFixed(2)+' 秒过缝':a.spacing+' m · 行驶时显示过缝间隔';
   if($('gapHint').textContent!==text)$('gapHint').textContent=text;
 }
 for(const el of document.querySelectorAll('[data-rail]'))el.onclick=()=>{
   const a=prefs(),mode=el.dataset.rail;
   a.jointed=mode!=='welded';a.custom=mode==='custom';
   a.spacing=a.custom?a.customGap:mode==='jointed'?12:36;commit()
 };
 function setGap(el){
   const a=prefs(),v=el.valueAsNumber;
   if(Number.isFinite(v))a.spacing=a.customGap=Math.round(Math.min(200,Math.max(5,v))*2)/2;
   el.value=a.customGap;commit()
 }
 $('gapRange').oninput=e=>setGap(e.target);
 $('gapNumber').onchange=e=>setGap(e.target);
 $('gapNumber').onkeydown=e=>{e.stopPropagation();if(e.key==='Enter')e.target.blur()};
 function commit(){levels();sync();paint();storage.save()}
 $('bell').onclick=()=>{
   if(!profile||document.hidden)return;
   if(bell){bell.stop();bell=null}
   else{
     if(!prefs().enabled){toast('请先开启右上角的扬声器。');return}
     if(!unlock())return;
     bell=ring(bus,body,camera,attenuation);bell.update(prefs());bell.start();
   }
   paint();
 };
 sound.onclick=()=>{
   const a=prefs();a.enabled=!a.enabled;
   if(!a.enabled)stopAll();else if(!unlock())return;
   commit();
 };
 spatial.onclick=()=>{prefs().spatial=!prefs().spatial;commit()};
 for(const k of ['master','horn','bell','drive','roll','joint','curve','wind','brake','aux'])$(k+'Volume').oninput=e=>{prefs()[k]=+e.target.value;commit()};
 button.onpointerdown=e=>{
   if(e.button!==0||!e.isPrimary)return;
   button.setPointerCapture(e.pointerId);begin(e.pointerId);
 };
 button.onpointerup=button.onpointercancel=button.onlostpointercapture=e=>finish(e.pointerId);
 button.oncontextmenu=e=>e.preventDefault();
 button.onclick=e=>{if(e.detail===0&&!e.pointerType){begin('assist');finish('assist')}};
 window.addEventListener('keydown',e=>{
   if(e.ctrlKey||e.metaKey||e.altKey||e.isComposing||!profile)return;
   if(e.target.isContentEditable||e.target.matches?.('textarea,select,input:not([type=range])'))return;
   if(e.code==='KeyB'){e.preventDefault();if(!e.repeat)$('bell').click();return}
   if(e.code!=='KeyH'&&!(e.target===button&&['Space','Enter'].includes(e.code)))return;
   e.preventDefault();if(!e.repeat)begin(e.code);
 });
 window.addEventListener('keyup',e=>finish(e.code));
 for(const event of ['blur','pagehide'])window.addEventListener(event,stopAll);
 document.addEventListener('visibilitychange',()=>{if(document.hidden){stopAll();dropDrive();dropRail()}else sync()});
 window.addEventListener('pagehide',()=>{dropDrive();dropRail()});
 function resumeOnAction(e){
   if(e.isTrusted&&e.target!==$('sound')&&!e.target.closest?.('#sound')&&profile&&prefs().enabled&&(!bus||bus.ctx.state!=='running'))unlock();
 }
 window.addEventListener('pointerdown',resumeOnAction,true);
 window.addEventListener('keydown',resumeOnAction,true);
 return {
   bind(kind,model){
     stopAll();dropDrive();dropRail();vehicle=kind;levels();profile=profiles[kind?.id];body=profile?model.getObjectByName('Body'):null;
     $('driveGain').hidden=$('electricMix').hidden=!profile?.drive;
     $('hornCams').hidden=!body?.getObjectByName('HornEmitter_A');
     runDrive();
     $('audioDock').hidden=!profile;$('profileLabel').textContent=profile?.label||'';
   },
   stopAll,sync,
   resetSection(keys){const d=defaultsAudio();for(const k of keys)prefs()[k]=d[k];commit()},
   action:(id,from,to)=>fx?.input(id,from,to),
   pause:()=>fx?.resetMotion(),
   inspect:()=>({...prefs(),room:bus?.room.id??null,actions:fx?.inspect()??null,rolling:railStats?{...railStats}:null,ringing:!!bell,traction:driveStats?{...driveStats}:null,profile:profile?.label??null,context:bus?.ctx.state||'idle',held:!!held,voices:[...voices].map(v=>v.stats)})
 };
}
