import {Vector3} from 'three';

// Original mono sounds, generated once per context. Timing is illustrative.
const durations={rise:1.45,fall:1.12,brake:1.05,stop:1.58,pump:3.8,up:.79,down:.64};
const tau=Math.PI*2,clamp=x=>Math.max(0,Math.min(1,x));
function make(ctx,key){
 const rate=24000,end=durations[key],buf=ctx.createBuffer(1,Math.ceil(end*rate),rate),d=buf.getChannelData(0);
 let seed=483,low=0,mid=0,bass=0,phase=0,peak=0,power=0;
 const sin=Math.sin,exp=Math.exp;
 for(let i=0;i<d.length;i++){
  const t=i/rate,u=t/end;
  seed=(Math.imul(seed,1664525)+1013904223)>>>0;
  const white=seed/2147483648-1;
  bass+=.048*(white-bass);low+=.18*(white-low);mid+=.62*(white-mid);
  const air=mid-low,rumble=low-bass;
  const env=(a,b,attack,decay)=>clamp((t-a)/attack)*clamp((b-t)/decay);
  const strike=(start,hz,decay)=>{
   const s=t-start;
   return s<0?0:exp(-s/decay)*(.65*sin(tau*hz*s)+.27*sin(tau*hz*2.31*s)+air*1.4);
  };
  let y=0;
  if(key==='up'||key==='down'){
   const up=key==='up',hit=up?.55:.42;
   y=env(.01,hit+.07,.032,.21)*(air*.8+rumble*.73)*(1+.1*sin(t*73))
     +.35*strike(.012,320,.036)+strike(hit,up?510:248,.048)+.42*strike(hit+.034,up?882:416,.033);
  }else if(key==='pump'){
   phase+=tau*(12.4-6*exp(-t*8)-4*clamp((t-3.2)/.4))/rate;
   const pulse=(.5+.5*sin(phase))**5;
   y=env(0,3.58,.25,.42)*(.27*sin(phase*6)+.16*sin(phase*12)+.12*sin(phase*17)+(.48+pulse*2)*rumble+.56*pulse*air)
     +.55*strike(.02,175,.06)+.7*strike(3.49,135,.08)+air*env(3.46,3.8,.02,.29);
  }else if(key==='rise'||key==='fall'){
   const rise=key==='rise';
   phase+=tau*(rise?62+136*(1-exp(-2*u)):174-102*u)/rate;
   y=env(0,end,.11,rise?.86:.76)*(.28*sin(phase)+.21*sin(2*phase)+.17*sin(phase*3)+.1*sin(phase*5)+1.36*rumble+.27*air)
      +.18*strike(.018,240,.055);
  }else{
   const stop=key==='stop',r=t/(stop?1.03:.94);
   phase+=tau*(1140-225*r+11*sin(29*t)+4*sin(83*t))/rate;
   const rub=env(0,stop?1.04:.97,.095,.32);
   y=rub*(1.1*rumble+.52*air+(.075+.09*sin(22*t)**2)*(sin(phase)+.42*sin(2.07*phase)))
     +env(.01,.43,.026,.34)*air*.9;
   if(stop)y+=.45*strike(.92,148,.069)+env(.94,end,.024,.48)*(1.24*air+.66*rumble);
  }
  d[i]=y*env(0,end,.005,.022);peak=Math.max(peak,Math.abs(d[i]));power+=d[i]*d[i];
 }
 const g=Math.min(.9/peak,.16/Math.sqrt(power/d.length));
 for(let i=0;i<d.length;i++)d[i]*=g;
 return buf;
}

export function actions(bus,body,camera,vehicle,profile,attenuate){
 const {ctx}=bus,bank=bus.actionBank??={},voices=new Map(),pending=new Map(),counts={};
 const point=new Vector3(),inv=camera.quaternion.clone();
 let nextPump=ctx.currentTime+32,powered=false,lastPump=-100;
 function fade(id){
  const v=voices.get(id);if(!v)return;
  const t=ctx.currentTime;
  v.g.gain.cancelScheduledValues(t);v.g.gain.setTargetAtTime(0,t,.009);v.src.stop(t+.06);voices.delete(id);
 }
 function play(id,key,group,volume,x=0,height=1){
  fade(id);
  const src=ctx.createBufferSource(),g=ctx.createGain(),pan=ctx.createStereoPanner();
  src.buffer=bank[key]??=make(ctx,key);g.gain.value=0;
  src.connect(g).connect(pan).connect(bus.master);pan.connect(bus.room.drive);
  const v={key,group,src,g,pan,volume,x,height};
  voices.set(id,v);counts[key]=(counts[key]||0)+1;
  src.onended=()=>{pan.disconnect();if(voices.get(id)===v)voices.delete(id)};
  src.start();
 }
 function input(id,from,to){
  if(from===to)return;
  const t=ctx.currentTime,prior=pending.get(id);
  pending.set(id,{from:prior?.from??from,to,due:Math.min(t+.085,prior?.limit??Infinity),limit:prior?.limit??t+.32});
 }
 function resetMotion(){
  pending.delete('speed');fade('motor');fade('brake');
 }
 function update(s,a){
  const t=ctx.currentTime,live=profile.traction==='electric'&&Math.max(s.pantoA,s.pantoB)>.01;
  if(!live){if(powered){fade('motor');fade('pump')}nextPump=t+32}
  powered=live;
  if(a.mode==='coast')fade('motor');
  for(const [id,e] of pending){
   if(t<e.due)continue;
   pending.delete(id);
   const diff=e.to-e.from;
   if(!diff)continue;
   if(id!=='speed'){
    if(profile.traction==='electric'&&vehicle.pantograph&&Math.abs(diff)>=.025)
     play(id,diff>0?'up':'down','aux',.33,(id==='pantoA'?1:-1)*vehicle.pantograph.x,4.1);
    continue;
   }
   const strength=Math.min(1,Math.abs(diff)/55);
   if(diff>0){fade('brake');if(live&&a.mode!=='coast'&&diff>=3)play('motor','rise','drive',.16+.26*strength)}
   else{
    fade('motor');
    if(live&&e.to>0&&a.mode!=='coast')play('motor','fall','drive',.1+.17*strength);
    if(e.to===0){
     play('brake','stop','brake',.32+.18*strength);
     if(live)nextPump=t+1.9;
    }else if(diff<=-12)play('brake','brake','brake',.16+.2*strength);
   }
  }
  if(live&&t>=nextPump&&t-lastPump>10){
   play('pump','pump','aux',.16,1.2,1.55);lastPump=t;nextPump=t+38;
  }
  for(const v of voices.values()){
   body.localToWorld(point.set(v.x,v.height,0));point.sub(camera.position).applyQuaternion(inv.copy(camera.quaternion).invert());
   const d=point.length(),lr=a.spatial?.85*point.x/Math.max(1,d):0;
   const gain=v.volume*a[v.group]/100*(a.spatial?attenuate(d):1);
   if(v.gain===undefined||Math.abs(v.gain-gain)>.0001||Math.abs(v.lr-lr)>.001){
    v.g.gain.setTargetAtTime(gain,t,v.gain===undefined?.002:.018);
    v.pan.pan.setTargetAtTime(lr,t,.012);v.gain=gain;v.lr=lr;
   }
  }
 }
 return {input,update,resetMotion,dispose(){pending.clear();for(const id of voices.keys())fade(id)},
  inspect:()=>({counts:{...counts},active:[...voices.values()].map(v=>v.key)})};
}
