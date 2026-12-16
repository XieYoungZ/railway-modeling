import {Vector3} from 'three';
import {bank} from './railBank.js';

const wind=[[0,0],[20,0],[40,.05],[60,.12],[80,.22],[100,.35],[120,.5],[160,.75],[200,1]];
const curve=[[0,0],[.001,.04],[1/600,.1],[1/400,.2],[1/300,.35],[1/200,.55],[.01,.8]];
function lookup(table,x){
 for(let i=1;i<table.length;i++){
  const [l,a]=table[i-1],[r,b]=table[i];
  if(x<=r)return a+(b-a)*(x-l)/(r-l);
 }
 return table.at(-1)[1];
}
export function axles(c){
 if(c.axleOffsets)return c.axleOffsets.slice().sort((a,b)=>a-b);
 const end=[...c.drivers,...c.pilots.map(x=>c.pilotPivot+x)];
 return [...end,...end.map(x=>-x)].sort((a,b)=>a-b);
}
// Signed travel interval (start, end]. One event per wheelset, never per wheel.
export function crossings(xs,start,end,pitch=12){
 if(start===end)return [];
 const dir=Math.sign(end-start),out=[];
 xs.forEach((x,i)=>{
  const a=(start+x)*dir,b=(end+x)*dir;
  for(let n=Math.floor(a/pitch+1e-9)+1;n*pitch<=b+1e-8;n++)
    out.push({i,n:n*dir,f:(n*pitch-a)/(b-a)});
 });
 return out.sort((a,b)=>a.f-b.f);
}
function decode(ctx){
 const unpack=s=>{
  const pcm=new Int16Array(Uint8Array.from(atob(s),c=>c.charCodeAt(0)).buffer);
  const b=ctx.createBuffer(1,pcm.length,24000),y=b.getChannelData(0);
  for(let i=0;i<pcm.length;i++)y[i]=pcm[i]/32768;
  return b;
 };
 return {roll:unpack(bank.roll),wind:unpack(bank.wind),curve:unpack(bank.curve),hits:bank.hits.map(unpack)};
}
export function railSounds(bus,body,camera,c,attenuate,opts={}){
 const {ctx}=bus,b=bus.railBank??=decode(ctx),xs=axles(c);
 const mix=ctx.createGain(),pan=ctx.createStereoPanner(),joints=ctx.createGain(),playing=new Map();
 mix.gain.value=0;pan.connect(mix);joints.connect(mix);mix.connect(bus.master);mix.connect(bus.room.drive);
 const p=new Vector3(),inv=camera.quaternion.clone();
 function spatial(node,point,enabled,t){
  body.localToWorld(p.set(point,.5,0));p.sub(camera.position).applyQuaternion(inv.copy(camera.quaternion).invert());
  const d=p.length(),g=enabled?attenuate(d):1;
  const lr=enabled?.86*p.x/Math.max(1,d):0;
  if(node===pan)target(node.pan,lr,.03);else node.pan.setValueAtTime(lr,t);
  return g;
 }
 function target(param,v,tc=.05){
  if(Math.abs((prev.get(param)??-99)-v)<.0001)return;
  param.setTargetAtTime(v,ctx.currentTime,tc);prev.set(param,v);
 }
 const prev=new Map(),layers={};
 for(const name of ['roll','wind','curve']){
  const source=ctx.createBufferSource(),gain=ctx.createGain();
  gain.gain.value=0;source.buffer=b[name];source.loop=true;source.connect(gain).connect(pan);source.start();
  layers[name]={source,gain};
 }
 function set(name,amp,rate){
  const {source,gain}=layers[name];
  target(gain.gain,amp,amp?.085:.027);target(source.playbackRate,rate,.08);
 }
 // Relative accents are a listening preset, not a physical axle load model.
 const weights=opts.accents??(xs.length===10?[.12,.19,.28,1.28,.72,.78,1.23,.25,.18,.11]:xs.map((_,i)=>i%3===0?1.15:i%3===1?.51:.18));
 const stats={axles:xs,scheduled:0};
 let spacing=36,velocity=0,anchor=0,origin=0,until=0,volume=0,space=false,timer=null;
 function cancel(){
  clearInterval(timer);timer=null;
  for(const [src,start] of playing)if(start>ctx.currentTime)src.stop();
 }
 function plan(){
  if(!velocity)return;
  const t=ctx.currentTime,from=Math.max(until,t),to=t+.16;
  if(from>=to)return;
  const at=time=>origin+(time-anchor)*velocity;
  for(const {i,n,f} of crossings(xs,at(from),at(to),spacing)){
   const when=from+f*(to-from),src=ctx.createBufferSource(),amp=ctx.createGain(),lr=ctx.createStereoPanner();
   const seed=Math.abs(Math.imul(n,1664525)^Math.imul(i+1,1013904223));
   src.buffer=b.hits[seed%b.hits.length];src.playbackRate.value=1.035+(seed%10)*.01;
   amp.gain.value=spatial(lr,xs[i],space,when)*(weights[i]??1)*(.87+(seed%27)*.01);
   src.connect(amp).connect(lr).connect(joints);playing.set(src,when);
   src.onended=()=>{lr.disconnect();playing.delete(src)};
   src.start(when);stats.scheduled++;
  }
  until=to;
 }
 function update(s,a,k){
  const t=ctx.currentTime,v=s.speed,m=s.m,d=spatial(pan,0,a.spatial,t);
  const speed=Math.min(1,v/160),w=lookup(wind,v),bend=lookup(curve,Math.abs(k))*Math.min(1,v/24);
  const swell=.46+.54*Math.pow(.5+.5*Math.sin(m*.111+1.1*Math.sin(m*.039)),4);
  const roll=Math.sqrt(speed);
  set('roll',d*roll*a.roll/100* .16*(opts.roll??1),.56+speed*.85);
  set('wind',d*w*a.wind/100* .18*(opts.wind??1),.77+speed*.45);
  set('curve',d*bend*swell*a.curve/100* .32*(opts.curve??1),.91+speed*.15+.018*Math.sin(m*.28));
  volume=a.jointed&&v?a.joint/100*(opts.joint??1)*(1+Math.max(0,Math.min(1,(a.spacing-12)/24)))*(.113+.072*speed)/Math.sqrt(1+v/50):0;
  target(joints.gain,volume,.015);target(mix.gain,v?1:0,.018);
  const next=volume?v*s.direction/3.6:0;
  if(spacing!==a.spacing||next!==velocity||space!==a.spatial||Math.abs(m-origin-(t-anchor)*velocity)>Math.max(.25,Math.abs(velocity)*.12)){
   cancel();spacing=a.spacing;velocity=next;space=a.spatial;origin=m;anchor=until=t;
   if(velocity)timer=setInterval(plan,40);
  }
  plan();
  return Object.assign(stats,{spacing,speed:v,roll,wind:w,bend,volume,velocity});
 }
 return {update,dispose(){
  cancel();velocity=0;target(mix.gain,0,.006);
  layers.roll.source.onended=()=>mix.disconnect();
  for(const {source} of Object.values(layers))source.stop(ctx.currentTime+.045);
 }};
}
