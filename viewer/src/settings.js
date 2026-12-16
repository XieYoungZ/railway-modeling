import {defaultsAudio} from './audioProfiles.js';
import {parameters} from './weathering.js';
// Persist a strict subset of view preferences. External file data stays in memory.
const KEY='railway.viewer.settings.060';
const defaults=()=>({car:'rs',audio:defaultsAudio(),tab:1,env:{style:'real',time:'noon',scene:'plains',side:0,radius:320,catenary:true,bg:'slate',grid:false,track:false,shadow:53,brightness:100,tone:0},gg:{},rx:{},rs:{}});
const num=(v,l,h,f)=>Number.isFinite(v)?Math.min(h,Math.max(l,v)):f;
function clean(raw){
 const o=defaults();
 if(['gg','rx','rs'].includes(raw?.car))o.car=raw.car;
 if(Number.isInteger(raw?.tab))o.tab=num(raw.tab,0,4,1);
 const a=raw?.audio||{};
 o.audio.enabled=a.enabled===true;o.audio.spatial=a.spatial!==false;
 o.audio.jointed=a.jointed!==false;
 o.audio.customGap=Math.round(num(a.customGap,5,200,30)*2)/2;
 o.audio.custom=a.custom===true;
 o.audio.spacing=o.audio.custom?o.audio.customGap:(a.spacing===12?12:36);
 if(['auto','power','coast'].includes(a.mode))o.audio.mode=a.mode;
 for(const k of ['master','horn','bell','drive','roll','joint','curve','wind','brake','aux'])o.audio[k]=num(a[k],0,100,o.audio[k]);
 const env=raw?.env||{};
 if(['real','scale','toy'].includes(env.style))o.env.style=env.style;
 if(['dawn','noon','dusk','night'].includes(env.time))o.env.time=env.time;
 if(env.scene==='studio'||(env.bg && !env.scene))o.env.scene='studio';
 if(['mountain','forest','desert'].includes(env.scene))o.env.scene=env.scene;
 if([1,-1].includes(env.side))o.env.side=env.side;
 if([320,500,800].includes(env.radius))o.env.radius=env.radius;
 if(env.catenary===false)o.env.catenary=false;
 if(['slate','graphite','sand'].includes(env.bg))o.env.bg=env.bg;
 for(let k of ['grid','track'])o.env[k]=env[k]===true;
 for(let [k,l,h] of [['brightness',40,190],['tone',-100,100],['shadow',0,100]])o.env[k]=num(env[k],l,h,o.env[k]);
 for(let i of ['gg','rx','rs']){
  const c=raw?.[i]||{};
  o[i].weather=parameters(c.weather);
  o[i].autoLights=c.autoLights!==false;
  for(const t of ['A','B']){
   const mode=c['manual'+t];
   if(['white','off','red'].includes(mode))o[i]['manual'+t]=mode;
   else if(typeof c['light'+t]==='boolean'){
    o[i]['manual'+t]=c['light'+t]?'white':'off';
    if(c.autoLights===undefined && (c.lightA===false||c.lightB===true))o[i].autoLights=false;
   }
  }
  for(let k of ['clay','wire','hide'])if(typeof c[k]==='boolean')o[i][k]=c[k];
  for(let [k,l,h] of [['steer',-1,1],['pantoA',0,1],['pantoB',0,1],['previousSpeed',1,160]])if(Number.isFinite(c[k]))o[i][k]=num(c[k],l,h,l);
  o[i].direction=c.direction===-1?-1:1;
  if(['iso','front','side','top','roof','wheel','endA','endB','under'].includes(c.camera))o[i].camera=c.camera;
 }
 return o;
}
export function settings(notify){
 let data=defaults(),ok=true;
 try{data=clean(JSON.parse(localStorage.getItem(KEY)||localStorage.getItem('railway.viewer.settings.050')||localStorage.getItem('railway.viewer.settings.041')||localStorage.getItem('railway.viewer.settings.030')||localStorage.getItem('railway.viewer.settings.022')||'{}'))}catch{ok=false}
 function save(){
  try{localStorage.setItem(KEY,JSON.stringify(data));ok=true}catch{ok=false}
  notify(ok);
 }
 return {data,save,clear(){Object.assign(data,defaults());save()}};
}
