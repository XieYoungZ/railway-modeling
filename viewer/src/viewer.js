import {symbols,visuals} from './visuals.js';
import {setupFolds} from "./folds.js";
import {trainAudio} from './audio.js';
import {align,local,circle,studioRadius} from './path.js';
import {bindWeathering,parameters,channels} from './weathering.js';
import {times,lighting,createRenderer} from './look.js';
import {createLandscape} from './plains.js';
import {settings} from './settings.js';
import * as T from 'three';
import {OrbitControls} from 'three/addons/controls/OrbitControls.js';
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js';
import {makeRig} from './rig.js';
import {bench} from './bench.js';
import RX from './vehicle.json';
import RS from './rs.json';
import GG from './gg1.json';
let C=RX,isStatic=false,serial=0,toastTimer;
const clay=new T.MeshStandardMaterial({color:0xb3bcc2,roughness:.62,side:T.DoubleSide});
let originals=new Map();
const $=id=>document.getElementById(id);
const paths={...symbols,
 speaker:'M3 9h4l5-4v14l-5-4H3z M16 8q4 4 0 8 M19 5q7 7 0 14',
 mute:'M3 9h4l5-4v14l-5-4H3z M16 9l6 6 M22 9l-6 6',
 trumpet:'M2 10h5q5 0 10-5v14q-5-5-10-5H2z M20 9q3 3 0 6 M6 14v4h3v-4',
 mix:'M3 10v4 M7 6v12 M12 2v20 M17 7v10 M21 10v4',
 train:'M5 3h14v14H5z M5 10h14 M9 14h.1 M15 14h.1 M8 17l-4 5 M16 17l4 5 M7 20h10',
 hills:'M2 19 9 5l5 9 3-5 5 10z M6 11h6',
 sun:'M17 12a5 5 0 1 1-10 0 5 5 0 0 1 10 0 M12 1v3 M12 20v3 M1 12h3 M20 12h3 M4 4l2 2 M18 18l2 2 M4 20l2-2 M18 6l2-2',
 grid:'M3 3h18v18H3z M9 3v18 M15 3v18 M3 9h18 M3 15h18',
 import:'M12 16V3 M6 9l6-6 6 6 M4 14v6h16v-6',
 track:'M8 3 4 21 M16 3l4 18 M6 6h12 M5 11h14 M3 17h18',
 reset:'M4 5v6h6 M4 11a8.5 8.5 0 1 1 2.2 7',
 panel:'M3 4h18v16H3z M15 4v16',
 orbit:'M7 10a10 5 0 1 0 10 0 M4 8l3 2-1 4 M12 4v12',
 focus:'M3 9V3h6 M15 3h6v6 M21 15v6h-6 M9 21H3v-6 M9 12h6 M12 9v6',
 full:'M3 9V3h6 M15 3h6v6 M21 15v6h-6 M9 21H3v-6',
 cube:'M12 2 3 7v10l9 5 9-5V7z M3 7l9 5 9-5 M12 12v10',
 speed:'M3 19a10 10 0 1 1 18 0H3z M12 15l5-6 M5 13h1 M12 6v1 M18 13h1',
 steer:'M2 17a11 11 0 0 1 20 0 M2 12v5h5 M17 17h5v-5 M12 13v8 M9 18l3 3 3-3',
 panto:'M2 21h20 M7 3h10 M12 4l9 7-9 7-9-7z M12 18v3',
 inspect:'M3 6h5 M12 6h9 M3 17h10 M17 17h4 M8 3h4v6H8z M13 14h4v6h-4z',
 play:'M7 4l13 8-13 8z', pause:'M7 5v14 M16 5v14',
 lamp:'M13 5a7 7 0 0 0 0 14z M16 7l5-1 M16 12h5 M16 17l5 1',
 eye:'M2 12Q12-3 22 12 12 27 2 12z M9 12a3 3 0 1 1 6 0 3 3 0 0 1-6 0 M3 3l18 18',
 wire:'M12 2 3 7v10l9 5 9-5V7z M3 7l9 5 9-5 M12 12v10 M3 17l9-15 9 15H3'
};
const icon=k=>'<svg viewBox="0 0 24 24" aria-hidden="true"><path d="'+paths[k]+'"/></svg>';
document.querySelectorAll('[data-icon]').forEach(b=>b.insertAdjacentHTML('afterbegin',icon(b.dataset.icon)));
const stage=$('stage'),scene=new T.Scene(),camera=new T.PerspectiveCamera(29,1,.035,148);
const renderer=new T.WebGLRenderer({alpha:true,antialias:true,powerPreference:'high-performance'});
stage.prepend(renderer.domElement);
renderer.setPixelRatio(Math.min(devicePixelRatio,1.75));renderer.shadowMap.enabled=true;renderer.shadowMap.type=T.PCFSoftShadowMap;
const orbit=new OrbitControls(camera,renderer.domElement);
orbit.enableDamping=false;orbit.minDistance=1;orbit.maxDistance=75;orbit.autoRotateSpeed=1.2;
scene.fog=new T.FogExp2(0x202c38,.009);
const studioFog=scene.fog;
let landscape;
const outdoors=()=>!isStatic && prefs.env.scene!=='studio';
scene.add(new T.HemisphereLight(0xf1f7ff,0xa2b2c8,1.65));
function sun(x,y,z,color,k){
  let l=new T.DirectionalLight(color,k);l.position.set(x,y,z);scene.add(l);return l;
}
let key=sun(10,18,9,0xfff4dc,2.23);
key.castShadow=true;
Object.assign(key.shadow.camera,{left:-17,right:17,top:15,bottom:-15,near:.1,far:55});key.shadow.camera.updateProjectionMatrix();
renderer.shadowMap.autoUpdate=false;key.shadow.mapSize.set(1024,1024);key.shadow.normalBias=.017;key.shadow.bias=-.0003;
sun(-9,6,-10,0xb7d6ff,1.68);
const bed=new T.Group();scene.add(bed);const rails=bench(bed);
const applyLights=lighting(scene);
const renderView=createRenderer(renderer,scene,camera,orbit);
let weather=null,preview='off',showMasks=false;
const init=()=>({...C.default,weather:parameters(),autoLights:true,manualA:'white',manualB:'red',wire:false,clay:false,track:false,hide:false,orbit:false,m:0});
let dirty=true;
let state=init(),preset='iso',rig,prev=0,frames=0,fpsStart=0,previousSpeed=12,lastSteer;
const presets={
 endA:[[1,.6,.52],[11.99,.88,0],1.45,.99],endB:[[-1,.6,-.52],[-11.99,.88,0],1.45,.99],under:[[0,-1,.0001],[0,1,0],28,8],
 iso:[[.66,.39,1],[0,2.38,0],25,12.5],side:[[0,0,1],[0,2.7,0],28,9],
 front:[[1,0,0],[0,2.55,0],6,9],top:[[0,1,.0001],[0,1.1,0],28,7],
 wheel:[[.26,.13,1],[6,1.02,0],10,5.5],roof:[[.3,.28,1],[-C.pantograph.x,5.06,0],7.5,5]
};
function active(el,yes){el.classList.toggle('active',!!yes);el.setAttribute('aria-pressed',String(!!yes))}
let previousView='iso';
function highlight(){active($('under'),preset==='under');document.querySelectorAll('[data-cam]').forEach(b=>active(b,b.dataset.cam===preset))}
function view(k){
  if(k==='under' && preset!=='under')previousView=preset||'iso';
  preset=k;highlight();
  let [dir,target,w,h]=presets[k];
  if(outdoors() && k==='iso' && prefs.env.scene!=='plains'){
    const landscapeView=['mountain','desert'].includes(prefs.env.scene);
    const elevation=landscapeView ? .101 : .226;
    dir=[.68,elevation,1];target=[1.1,landscapeView ? 4.05 : 2.72,0];
  }
  if(isStatic){target=[0,0,0];w=h=13.8}
  let dist=Math.max(w/camera.aspect,h)/(2*Math.tan(camera.fov*Math.PI/360));
  if(k==='front'&&!isStatic)dist+=C===RS?8.5:C===GG?11.9:10.95;
  if(k==='iso')dist+=Math.max(0,4.9-camera.aspect);
  if(k==='top')dist+=3.5;
  if(!isStatic && k==='iso' && (!outdoors()||prefs.env.scene==='plains'))target=[1.1,outdoors()?2.72:2.38,0];
  const v=new T.Vector3(...dir).normalize();
  orbit.target.set(...target);camera.position.copy(v.multiplyScalar(dist).add(orbit.target));orbit.update(0);
}
function size(){
  dirty=true;let w=stage.clientWidth,h=stage.clientHeight;if(!w||!h)return;
  camera.aspect=w/h;camera.updateProjectionMatrix();renderer.setSize(w,h,false);
  $('perfSize').textContent=renderer.domElement.width+' × '+renderer.domElement.height;
  $('perfRatio').textContent=renderer.getPixelRatio().toFixed(2)+'×';
  renderer.domElement.style.width=w+'px';renderer.domElement.style.height=h+'px';
  if(preset)view(preset);
}
new ResizeObserver(size).observe(stage);
orbit.addEventListener('start',()=>{preset='';highlight()});
orbit.addEventListener('change',()=>dirty=true);
function follow(){
  if(outdoors()){
    const m=state.m, line=local(landscape.path,m);
    landscape.move(m);
    const k=line(0).k;
    const msg=Math.abs(k)<1e-8?'直线':(k>0?'左弯':'右弯')+(Math.abs(k)*landscape.radius<.99999?' · 缓和段':' · R '+landscape.radius+' m');
    if($('lineStatus').textContent!==msg)$('lineStatus').textContent=msg;
    align(rig.ends,C,line);lastSteer=undefined;
    if(landscape.side)renderer.shadowMap.needsUpdate=true;
  }else if(lastSteer!==state.steer){
    const line=local(circle(state.steer/studioRadius),0);
    align(rig.ends,C,line);rails(line);lastSteer=state.steer;
  }
}
function displayedPose(){
  if(!outdoors())return state;
  const limit=prefs.env.catenary?C.default.pantoB:1;
  return {...state,steer:0,pantoA:Math.min(limit,state.pantoA),pantoB:Math.min(limit,state.pantoB)};
}
function update(){
  dirty=true;renderer.shadowMap.needsUpdate=true;
  if(!rig)return;
  const pose=displayedPose();
  const limit=outdoors()&&prefs.env.catenary?Math.round(C.default.pantoB*100):100;
  $('pantoA').max=$('pantoB').max=limit;
  $('wireLimit').hidden=limit===100;
  $('wireLimit').textContent='接触线高度对应升弓 '+limit+'%';
  rig.pose(pose);
  active($('original'),!state.clay);
  clay.wireframe=state.wire;
  for(const [o,m] of originals){
    const paint=/^(Lettering|Pinstripe|Swept|Sill_trim|Keystone|Mark(?!er))/.test(o.name);
    if(paint)o.visible=!state.clay;
    o.material=state.clay&&!/^(Glass|Windshield|Lamp|Marker[ _]glass)/.test(o.name)?clay:m;
    o.material.wireframe=state.wire;
  }
  weather?.apply(state.weather,preview,state.wire||state.clay,showMasks);
  updateMasks();
  setupScene();
  rig.distance(state.m);
  $('digits').textContent=state.speed;
  $('sv').textContent=state.steer===0?'直线':(state.steer>0?'左 · ':'右 · ')+'R '+Math.round(studioRadius/Math.abs(state.steer))+' m';
  const running=state.speed>0;
  const motion=outdoors()?'行驶':'滚动';
  $('run').classList.toggle('active',running);
  for(let [id,val] of Object.entries({speed:state.speed,steer:-100*state.steer,pantoA:100*pose.pantoA,pantoB:100*pose.pantoB})){
    let el=$(id);el.value=val;
    let pc=(val-el.min)/(el.max-el.min)*100,mid=id==='steer'?50:0;
    el.style.setProperty('--pct',Math.max(pc,mid)+'%');el.style.setProperty('--from',Math.min(pc,mid)+'%');
  }
  $('av').textContent=Math.round(100*pose.pantoA)+'%';$('bv').textContent=Math.round(100*pose.pantoB)+'%';
  for(let id of ['wire','hide','orbit','clay'])active($(id),state[id]);
  active($('autoLights'),state.autoLights);
  active($('manualLights'),!state.autoLights);
  for(const end of rig.ends||[]){
    const button=$('light'+end.t);
    const mode=end.mode;
    state['light'+end.t]=mode==='white';
    button.textContent=end.t+' 端 · '+({white:'白灯',red:'红灯',off:'关闭'})[mode];
    button.style.setProperty('--bulb',({white:'#fff3ce',red:'#ff473d',off:'#536071'})[mode]);
    button.title='点击手动切换白灯、红灯、关闭';
  }
  active($('forward'),state.direction===1);active($('reverse'),state.direction===-1);
  orbit.autoRotate=state.orbit;
  if(ready)audio.sync();

  $('run').innerHTML=icon(running?'pause':'play')+(running?'暂停'+motion:'开始'+motion+' · '+previousSpeed+' km/h');remember()
}
for(let id of ['speed','steer','pantoA','pantoB'])$(id).oninput=e=>{
  const before=state[id],v=+e.target.value;state[id]=id==='speed'?v:(id==='steer'?-v:v)/100;
  if(id==='speed'&&v)previousSpeed=v;
  update();
  if(id!=='steer')audio.action(id,before,state[id])
};
for(let id of ['wire','hide','orbit','clay'])$(id).onclick=()=>{state[id]=!state[id];update()};
function manual(){
 if(state.autoLights)for(const end of rig.ends)state['manual'+end.t]=end.mode;
 state.autoLights=false;
}
$('autoLights').onclick=()=>{state.autoLights=true;update()};
$('manualLights').onclick=()=>{manual();update()};
for(const t of ['A','B'])$('light'+t).onclick=()=>{
 manual();
 state['manual'+t]=({white:'red',red:'off',off:'white'})[state['manual'+t]];

 update();
};
$('forward').onclick=()=>{state.direction=1;update()};$('reverse').onclick=()=>{state.direction=-1;update()};
$("run").onclick=()=>{if(isStatic)return;audio.pause();state.speed=state.speed?0:previousSpeed;update()};
$('center').onclick=()=>{state.steer=0;update()};
$('reset').onclick=()=>{audio.stopAll();preview='off';showMasks=false;state=init();previousSpeed=12;view('iso');update()};
$('panel').onclick=()=>{const closed=document.querySelector('main').classList.toggle('closed');active($('panel'),closed)};
$('fit').onclick=()=>{view('iso');remember()};
$('full').onclick=async()=>{try{if(document.fullscreenElement)await document.exitFullscreen();else await document.documentElement.requestFullscreen()}catch{$('panel').click()}};
document.querySelectorAll('[data-cam]').forEach(b=>b.onclick=()=>{view(b.dataset.cam);remember()});
window.addEventListener('keydown',e=>{if(e.code==='Space'&&e.target!==$('horn')&&!e.target.closest?.('summary')&&!e.repeat&&!e.target.matches('button:focus-visible')){e.preventDefault();$('run').click()}});
document.addEventListener('visibilitychange',()=>{prev=0;fpsStart=0;frames=0});
function draw(now){
  const dt=prev?Math.min(2,(now-prev)/1000):0;prev=now;
  if(!fpsStart)fpsStart=now;
  state.m+=state.speed*state.direction*dt/3.6;rig.distance(state.m);
  if(landscape?.root.visible && state.speed){follow();if(C===RS)applyLights(prefs.env,rig,state,true)}
  $('travel').textContent=state.m.toFixed(1)+' m';
  orbit.update(dt);
  if(landscape?.root.visible){
    // Keep panning inside the repeated scenery and above the track bed.
    for(const axis of ['x','z','y']){
      const delta=T.MathUtils.clamp(orbit.target[axis],axis==='y'?.12:-22,22)-orbit.target[axis];
      orbit.target[axis]+=delta;
      camera.position[axis]+=delta;
    }
  }
  audio.sync();
  if(dirty||state.speed){renderView(prefs.env.style);dirty=false;frames++}
  if(now-fpsStart>650){$('fps').textContent=frames?Math.round(frames*1000/(now-fpsStart)):'待机';$('perfFps').textContent=$('fps').textContent+(frames?' FPS':'');frames=0;fpsStart=now}
  requestAnimationFrame(draw);
}
function toast(message){
 clearTimeout(toastTimer);$('toast').textContent=message;$('toast').hidden=false;
 toastTimer=setTimeout(()=>$('toast').hidden=true,4300)
}
function release(old){
 weather?.dispose();
 weather=null;
 preview='off';showMasks=false;
 if(!old)return;
 scene.remove(old.model);
 for(const [obj,m] of originals)obj.material=m;
 const released=new Set();
 old.model.traverse(o=>{
  if(!o.isMesh)return;
  o.geometry.dispose();
  for(const m of [o.material].flat()){
   if(released.has(m)||m===clay)continue;
   released.add(m);for(const item of Object.values(m))if(item?.isTexture)item.dispose();
   m.dispose()
  }
 })
}
function staticRig(model){
 let tris=0;
 model.traverse(o=>{
   if(o.isLight)o.visible=false;
   if(o.isMesh){
    o.castShadow=true;
    tris+=(o.geometry.index||o.geometry.attributes.position).count/3*(o.count||1)
   }
 });
 const box=new T.Box3().setFromObject(model),center=box.getCenter(new T.Vector3()),d=box.getSize(new T.Vector3()).length();
 if(!(d>0&&Number.isFinite(d)&&tris>0))throw Error('没有可显示的网格。');
 const holder=new T.Group();holder.scale.setScalar(11/d);holder.position.copy(center).multiplyScalar(-11/d);holder.add(model);
 return {model:holder,tris,pose:()=>0,distance:()=>{}};
}
let started=false;
async function load(input){
 const ticket=++serial;clearTimeout(toastTimer);$('toast').hidden=true;
 $('notice').hidden=false;$('notice').textContent='正在本地读取模型…';
 try{
  let builtin=typeof input==='string';
  if(!builtin&&(!input||!input.name.toLowerCase().endsWith('.glb')))throw Error('请选择单文件 .glb 模型。Blender 工程需先导出为 GLB。');
  const buffer=builtin?Uint8Array.from(atob(input==='rs'?RS64:input==='gg'?GG64:GLB64),c=>c.charCodeAt(0)).buffer:await input.arrayBuffer();
  let raw=new DataView(buffer);
  if(buffer.byteLength<20||raw.getUint32(0,true)!==0x46546c67||raw.getUint32(4,true)!==2||raw.getUint32(8,true)!==buffer.byteLength)throw Error('无法读取 GLB 2.0 文件，请检查文件格式。');
  const json=JSON.parse(new TextDecoder().decode(new Uint8Array(buffer,20,raw.getUint32(12,true))));
  if([...(json.buffers||[]),...(json.images||[])].some(e=>e.uri&&!/^data:/i.test(e.uri)))throw Error('该 GLB 引用了外部资源，请先嵌入贴图与网格。');
  const manager=new T.LoadingManager();manager.setURLModifier(url=>{if(!/^(blob:|data:)/i.test(url))throw Error('仅允许本地资源');return url});
  const vehicle=(await new GLTFLoader(manager).parseAsync(buffer,'')).scene;
  if(serial!==ticket)return;
  let kind=vehicle.getObjectByName('CNW1066')?RS:vehicle.getObjectByName('PRR4935')?GG:vehicle.getObjectByName('RX00')?RX:null;
  let next;
  if(kind){
   try{next=makeRig(vehicle,kind);
       if(next.ends.some(e=>!e.lens?.emissive)||next.wheels.some(w=>!(w.userData.radius_m>0)))throw Error('layout');
   }catch{kind=null}
  }
  if(!kind)next=staticRig(vehicle);
  ready=false;release(rig);rig=next;C=kind||RX;isStatic=!kind;state=init();previousSpeed=12;lastSteer=undefined;
  originals.clear();rig.model.traverse(o=>{if(o.isMesh)originals.set(o,o.material)});
  if(kind)weather=bindWeathering(rig);
  scene.add(rig.model);
  $('tris').textContent=Math.round(rig.tris).toLocaleString('en-US');
  $('axles').textContent=isStatic?'—':rig.wheels.length;$('gauge').hidden=isStatic;
  document.querySelector('#caption h1').textContent=isStatic?input.name.slice(0,-4):(kind===RS?'RS-1 #1066':kind===GG?'GG1 #4935':'RX-00');
  document.querySelector('#caption .tag').textContent=isStatic?'LOCAL GLB':kind===RS?'CHICAGO & NORTH WESTERN   /   1953':kind===GG?'PENNSYLVANIA RR   /   PHASE 2.5.3':'MOTION TEST   /   01';
  document.querySelector('#caption p').textContent=isStatic?'本地模型 · 静态预览':kind===RS?'ALCO  ·  柴油电力  ·  B-B':kind===GG?'车身研究  ·  2-C+C-2':'Block on Wheels  ·  2-C+C-2';
  for(let o of document.querySelectorAll('#motionPanel,[data-cam=wheel],[data-cam=roof],#hide,#lightA,#lightB,#track'))o.hidden=isStatic;
  $('staticHelp').hidden=!isStatic;
  active($('ggBtn'),kind===GG);active($('rxBtn'),kind===RX);
  document.querySelector('[data-fold=bow]').hidden=kind===RS||isStatic;
  document.querySelector('[data-cam=roof]').innerHTML=kind===RS?icon('top')+'车顶':icon('panto')+'弓架';
  presets.roof[1]=kind===RS?[-1.97,3.8,0]:[-C.pantograph.x,5.06,0];
  presets.wheel[1]=kind===RS?[4.7244,.79,0]:[6,1.02,0];
  presets.side[2]=presets.top[2]=kind===RS?20:28;
  presets.endA[1][0]=kind===RS?8.302625:11.99;
  presets.endB[1][0]=kind===RS?-8.455025:-11.99;
  presets.iso[2]=kind===RS?20:kind===GG?26.5:25;
  modelReady(input,builtin,kind);
  audio.bind(kind,rig.model);
  window.bindRoofReview(rig.model,(o,k,f)=>{
    preset='';highlight();const head=k==='head',base=k==='base';
    const center=o.localToWorld(new T.Vector3(0,head?.053:base?.012:1.08,0));
    const dir=new T.Vector3(f*(head?.88:.44),head?.38:base?.53:.265,head?.52:1).normalize();
    const dist=Math.max(head?2.72:base?3.75:8.25,(head?5.55:base?5.95:8.92)/camera.aspect);
    orbit.target.copy(center);camera.position.copy(dir.multiplyScalar(dist).add(center));orbit.update(0);dirty=true
  });
  window.bindEndReview(rig.model,()=>{dirty=true},(o,detail)=>{
    preset='';highlight();const center=o.localToWorld(new T.Vector3(detail?.46:.07,detail?.02:.11,0));
    const dir=new T.Vector3(.87,.38,detail?-.72:.62).normalize().transformDirection(o.matrixWorld);
    orbit.target.copy(center);camera.position.copy(dir.multiplyScalar(Math.max(detail?1.52:4.3,(detail?2.30:7.4)/camera.aspect)).add(center));
    orbit.update(0);dirty=true
  });
  $('knuckleCams').hidden=isStatic||$('endReview').hidden;
  $('mechanism').hidden=isStatic||['knuckleCams','pantographReview','hornCams'].every(id=>$(id).hidden);
  window.rx={audio:audio.inspect,rig,config:kind,bed,line:(u,d=0)=>local(outdoors()?landscape.path:circle(state.steer/studioRadius),outdoors()?state.m:0)(u,d),weathering:weather?weatherAPI():null,snapshot:()=>({...displayedPose(),side:prefs.env.side,radius:prefs.env.radius,weather:{...state.weather},preview,showMasks,cameraPreset:preset,cameraY:camera.position.y,style:prefs.env.style,time:prefs.env.time,scene:outdoors()?prefs.env.scene:'studio',catenary:outdoors()&&prefs.env.catenary}),setPose:({distance,steer,pantoA,pantoB})=>{
    if(isStatic)return;
    if(Number.isFinite(distance))state.m=distance;
    for(let [k,x] of Object.entries({steer,pantoA,pantoB}))if(Number.isFinite(x))state[k]=T.MathUtils.clamp(x,k==='steer'?-1:0,1);
    update()
  }};
  if(!started){started=true;requestAnimationFrame(draw)}
  if(!builtin)toast(isStatic?'已导入静态模型，可旋转、缩放或查看线框。':'已导入 '+input.name+' · 机械控制已启用');
 }catch(e){
  if(ticket===serial)toast(/^[\u4e00-\u9fff]/.test(e.message)?e.message:'无法加载。请使用完整、未压缩且内嵌资源的 GLB 2.0 文件。')
 }finally{if(ticket===serial)$('notice').hidden=true}
}
$('import').onclick=()=>$('file').click();
$('file').onchange=()=>{const f=$('file').files[0];$('file').value='';if(f)load(f)};
$('selectRS').onclick=$('rsBtn').onclick=()=>load('rs');
$('rxBtn').onclick=()=>load('rx');$('ggBtn').onclick=()=>load('gg');
document.addEventListener('dragover',e=>{e.preventDefault();stage.classList.add('drop')});
document.addEventListener('dragleave',e=>{if(!e.relatedTarget)stage.classList.remove('drop')});
document.addEventListener('drop',e=>{e.preventDefault();stage.classList.remove('drop');load(e.dataTransfer.files[0])});
const storage=settings(ok=>{
 $('saved').textContent=ok?'设置已保存在本机':'浏览器未允许保存 · 仅本次有效';
 $('saved').classList.toggle('temp',!ok)
});
for(const [end,sign] of [['A',1],['B',-1]])$('horn'+end).onclick=()=>{
  const horn=rig?.body?.getObjectByName('AirHorn_'+end);
  if(!horn)return;
  preset='';highlight();state.orbit=false;update();
  horn.localToWorld(orbit.target.set(.328,-.015,-.032));
  const delta=new T.Vector3(.92*sign,.61,sign).normalize();
  camera.position.copy(orbit.target).addScaledVector(delta,Math.max(1.35,2.24/camera.aspect));
  orbit.update(0);dirty=true;
};
const prefs=storage.data;
const audio=trainAudio(camera,storage,toast,icon,()=>state,()=>outdoors()?prefs.env.scene:"studio",()=>outdoors()?landscape?.path.at(state.m).k??0:state.steer/studioRadius);
size();
const tabs=Array.from(document.querySelectorAll('nav [role=tab]'));
let current='',ready=false;
const scrollPositions=new Map();
function switchTab(i,persist=true){
 const panes=document.querySelector('.pages');
 const old=tabs.findIndex(t=>t.getAttribute('aria-selected')==='true');
 if(old!==-1)scrollPositions.set(old,panes.scrollTop);
 tabs.forEach((t,n)=>{
  t.setAttribute('aria-selected',n===i);t.tabIndex=n===i?0:-1;
  const page=$('page'+n);page.hidden=i!==n;
  page.setAttribute('role','tabpanel');page.setAttribute('aria-labelledby',t.id)
 });
 panes.scrollTop=scrollPositions.get(i)||0;
 if(persist){prefs.tab=i;storage.save()}
}
tabs.forEach((t,i)=>{
 t.onclick=()=>switchTab(i);
 t.onkeydown=e=>{
  const dest={ArrowRight:(i+1)%5,ArrowLeft:(i+4)%5,Home:0,End:4}[e.key];
  if(dest!==undefined){e.preventDefault();switchTab(dest);tabs[dest].focus()}
 }
});
switchTab(prefs.tab,false);
const backgrounds={
 slate:['#334352','#202c38','#141e29'],
 graphite:['#383b43','#1b1d24','#090a0d'],
 sand:['#f3eee5','#cabfb0','#a49a8e']
};

const swatch=id=>'radial-gradient(ellipse at 51% 42%,'+backgrounds[id].join(',')+')';
function setupScene(){
 const e=prefs.env;
 const field=outdoors();
 if(field && (landscape?.kind!==e.scene || landscape.side!==e.side || landscape.radius!==e.radius)){
   const next=createLandscape(scene,e.scene,e.side,e.radius);
   landscape?.dispose();
   landscape=next;
   prev=0;
 }
 if(landscape){
   landscape.root.visible=field;
   landscape.setWires(e.catenary,C);

 }
 bed.visible=!isStatic&&!field;
 $('lineTools').hidden=!field;
 $('lineRadii').hidden=!e.side;
 for(const b of document.querySelectorAll('[data-line]'))active(b,+b.dataset.line===e.side);
 for(const b of document.querySelectorAll('[data-radius]'))active(b,+b.dataset.radius===e.radius);
 if(!isStatic)follow();
 scene.fog=field?landscape.fog:studioFog;
 studioFog.color.set(backgrounds[e.bg][1]);
 camera.far=field?300:148;
 camera.updateProjectionMatrix();
 orbit.maxPolarAngle=Math.PI;
 stage.style.background=swatch(e.bg);
 stage.classList.toggle('light',!field&&e.bg==='sand');
 stage.classList.toggle('outdoor',field);
 $('steering').hidden=field;
 $('fieldTools').hidden=!field;
 $('studioTools').hidden=field;
 $('scenePicker').hidden=isStatic;
 for(const button of document.querySelectorAll('[data-land]'))active(button,field&&button.id===e.scene);
 active($('studio'),!field);
 active($('catenary'),e.catenary);

 document.querySelectorAll('[data-bg]').forEach(o=>active(o,o.dataset.bg===e.bg));
 const time=times[e.time];
 applyLights(e,rig,state);
 landscape?.setSky(time,e.style);
 stage.classList.toggle('dark',e.time==='night');
 if(!field && e.time!=='noon'){
   stage.style.background='linear-gradient(#'+time.sky.toString(16).padStart(6,'0')+',#'+time.horizon.toString(16).padStart(6,'0')+')';
   stage.classList.toggle('light',e.time!=='night');
 }
 document.querySelectorAll('[data-time]').forEach(b=>active(b,b.dataset.time===e.time));
 document.querySelectorAll('[data-look]').forEach(b=>active(b,b.dataset.look===e.style));
 for(const k of ['shadow','brightness','tone']){
  let node=$(k);node.value=e[k];
  node.style.setProperty('--pct',100*(e[k]-node.min)/(node.max-node.min)+'%');
  $(k+'Out').textContent=k==='tone'?(e.tone===0?'中性':(e.tone>0?'暖 ':'冷 ')+Math.abs(e.tone)):e[k]+'%'
 }
 active($('grid'),e.grid);active($('track'),e.track);
 bed.getObjectByName('Grid').visible=!e.grid;
 bed.getObjectByName('Shadows').material.opacity=e.shadow/100;
 for(const child of bed.children)if(child.isMesh&&child.name!=='Shadows')child.visible=!e.track;
 renderer.shadowMap.needsUpdate=true;dirty=true;
}
const wearKeys=['master',...channels];
for(const key of wearKeys){
  $('wear-'+key).oninput=e=>{
    if(!weather)return;
    state.weather=parameters({[key]:Number(e.target.value)/100},state.weather);
    if(key==='master')selectPreview('off');
    else if(channels.includes(preview)||(preview==='off'&&!state.weather.master))selectPreview(key);
    else update();
  };
}
$('wearExit').onclick=()=>selectPreview('off');
$('wearReset').onclick=()=>{if(weather)weatherAPI().reset()};
function updateMasks(){
 $('wearControls').hidden=!weather;
 $('weatherInspect').hidden=!weather;
 if(!weather)return;
 const blocked=state.clay||state.wire;
 $('wearExit').hidden=!blocked&&preview==='off';
 $('wearExit').disabled=blocked&&preview==='off';
 const activeLayer=document.querySelector('[data-wear="'+preview+'"]').textContent;
 const label=blocked?'做旧已暂停':activeLayer+(showMasks?'遮罩':preview==='mix'?'':'预览');
 $('wearExit').textContent=label+' · '+(blocked&&preview==='off'?'灰模或线框已开启':'退出预览');
 for(const key of wearKeys){
   const el=$('wear-'+key), percent=Math.round(state.weather[key]*100);
   el.value=percent;
   el.style.setProperty('--pct',percent+'%');
   $('value-'+key).textContent=percent+'%';
 }
 for(const button of document.querySelectorAll('[data-wear]')){
   active(button,preview===button.dataset.wear);
   button.disabled=blocked&&button.dataset.wear!=='off';
 }
 active($('wearSurface'),!showMasks);
 active($('wearMask'),showMasks);
 $('maskLegend').hidden=blocked||!showMasks||!channels.includes(preview);
 $('maskInfo').textContent=blocked?'灰模或线框下暂停显示做旧，参数仍会保存。':
   preview==='off'?(state.weather.master?'点击层名可单独预览。实际效果由总强度和分项共同决定。':'总强度为零。拖动分项可单独预览，调高总强度应用做旧。'):
   preview==='mix'?'按四项当前数值合成，忽略总强度。再点合成预览退出。':
   (showMasks?'单层遮罩':'单层预览')+' · 忽略总强度。再点层名退出，调总强度返回实际效果。';

}
$('wearSurface').onclick=()=>{showMasks=false;update()};
$('wearMask').onclick=()=>{if(showMasks){selectPreview('off');return}showMasks=true;selectPreview(channels.includes(preview)?preview:'rust')};
function selectPreview(name){
 if(!weather||!['off','mix',...channels].includes(name))return;
 if(!channels.includes(name))showMasks=false;
 preview=name;
 update();
}
for(const button of document.querySelectorAll('[data-wear]')){
 button.onclick=()=>selectPreview(preview===button.dataset.wear?'off':button.dataset.wear);
}
function weatherAPI(){
 const bound=weather;
 function check(){
   if(weather!==bound)throw Error('Vehicle changed. Use window.rx.weathering again.');
 }
 function get(){
   check();
   return {...state.weather};
 }
 function set(patch){
   check();
   state.weather=parameters(patch,state.weather);
   preview='off';showMasks=false;
   update();
   return get();
 }
 return {get,set,reset:()=>set(parameters()),regions:{...bound.counts}};
}
function remember(){
 if(!ready)return;
 if(current){
  let c=prefs[current];
  for(let k of ['steer','pantoA','pantoB','autoLights','manualA','manualB','direction','clay','hide','wire'])c[k]=state[k];
  c.weather={...state.weather};
  c.previousSpeed=previousSpeed;
  if(preset)c.camera=preset;
 }
 storage.save()
}
function modelReady(input,builtin,kind){
 current=builtin?input:'';
 if(current)prefs.car=current;
 const mem=current?prefs[current]:{};
 const {camera:cam,previousSpeed:last,...values}=mem;
 Object.assign(state,values);
 previousSpeed=last||12;
 const file=builtin?(kind===RS?'内置 · R12':kind===GG?'内置 · Phase 2.5.3':'内置 · Phase 0'):'本地 · '+input.name;
 $('sourceFile').textContent=file;
 for(let [id,model] of [['selectRS','rs'],['rsBtn','rs'],['selectRX','rx'],['selectGG','gg'],['rxBtn','rx'],['ggBtn','gg']])active($(id),current===model);
 $('noBed').hidden=!isStatic;
 $('shadow').disabled=isStatic;
 $('grid').hidden=isStatic;
 $('zoomA').hidden=$('zoomB').hidden=!rig.model.getObjectByName('Coupling_Point_A');
 const h=document.querySelector('#caption .tag');
 if(!builtin)h.textContent=isStatic?'LOCAL GLB':'LOCAL GLB  /  '+(kind===RS?'RS-1':kind===GG?'GG1':'RX-00');
 if(!builtin&&isStatic)switchTab(4,false);
 const info=$('carInfo');info.replaceChildren();
 const facts=[['当前车辆',document.querySelector('#caption h1').textContent],['查看模式',kind?'机械联动':'静态预览']];
 if(kind)facts.push(['轴式',kind.layout||'2-C+C-2'],['轨距',Math.round(kind.gauge*1000).toLocaleString('en-US')+' mm'],
   [kind===RS?'含钩外长':'车身长度',kind.bodyLength.toFixed(3)+' m'],['车身宽度',kind.width.toFixed(3)+' m']);
 for(const [k,v] of facts){
   const label=document.createElement('dt'),value=document.createElement('dd');
   label.textContent=k;value.textContent=v;info.append(label,value);
 }
 const stat=$('stats');stat.replaceChildren();
 const entries=[['三角面',$('tris').textContent],['网格',originals.size],['材质',new Set(originals.values()).size],['轮对',rig.wheels?.length||'—'],['来源',builtin?'内置':'本地 GLB']];
 for(const [key,val] of entries){const a=document.createElement('dt'),b=document.createElement('dd');a.textContent=key;b.textContent=val;stat.append(a,b)}
 update();view(cam||'iso');ready=true;remember();
}
for(const el of document.querySelectorAll('[data-bg]')){
 el.firstElementChild.style.background=swatch(el.dataset.bg);
 el.onclick=()=>{prefs.env.bg=el.dataset.bg;setupScene();storage.save()}
}
for(const k of ['tone','brightness','shadow'])$(k).oninput=e=>{prefs.env[k]=+e.target.value;setupScene();storage.save()};
for(const k of ['track','grid'])$(k).onclick=()=>{prefs.env[k]=!prefs.env[k];setupScene();storage.save()};
for(const button of document.querySelectorAll('[data-time],[data-look]')){
 button.onclick=()=>{
  if(button.dataset.time)prefs.env.time=button.dataset.time;
  else prefs.env.style=button.dataset.look;
  setupScene();
  storage.save();
 };
}
$('normalLight').onclick=()=>{Object.assign(prefs.env,{time:"noon",brightness:100,tone:0});setupScene();storage.save()};
$('selectRX').onclick=()=>$('rxBtn').click();
$('selectGG').onclick=()=>$('ggBtn').click();
$('chooseLocal').onclick=()=>$('file').click();
$('zoomA').onclick=()=>{view('endA');remember()};
$('zoomB').onclick=()=>{view('endB');remember()};
$('overview').onclick=()=>{view('iso');remember()};
function chooseScene(name){
 if(isStatic)return;
 prefs.env.scene=name;
 audio.sync();

 update();
 if(preset)view(preset);
 remember();
}
$('studio').onclick=()=>chooseScene('studio');
for(const b of document.querySelectorAll('[data-line],[data-radius]'))b.onclick=()=>{
  if(b.dataset.line!==undefined)prefs.env.side=+b.dataset.line;
  else prefs.env.radius=+b.dataset.radius;
  update()
};
$('lookAhead').onclick=()=>{
  preset='';highlight();
  const f=state.direction;
  orbit.target.set(f*11,3,0);camera.position.set(-f*19,11,5.3*f);orbit.update(0);dirty=true;
};
for(const button of document.querySelectorAll('[data-land]'))button.onclick=()=>chooseScene(button.id);
$('catenary').onclick=()=>{
 prefs.env.catenary=!prefs.env.catenary;
 update();
};
$('under').onclick=()=>{
 view(preset==='under'?previousView:'under');
 remember();
};
$('original').onclick=()=>{state.clay=false;update()};
visuals(icon);
const resetFolds=setupFolds();
$('clearAll').onclick=()=>{
 scrollPositions.clear();document.querySelector('.pages').scrollTop=0;resetFolds();audio.stopAll();ready=false;storage.clear();switchTab(1,false);load('rs')
};
window.addEventListener('pagehide',remember);

load(location.hash==='#rs1'?'rs':location.hash==='#gg1'?'gg':location.hash==='#rx'?'rx':prefs.car);

// A presentation state independent of sidebar collapse and browser fullscreen.
let inShow=false,restoreFocus,hideReturn,scrollYBefore;
const returnUI=$('returnUI');
function revealReturn(){
 if(!inShow)return;
 returnUI.classList.add('peek');clearTimeout(hideReturn);
 hideReturn=setTimeout(()=>returnUI.classList.remove('peek'),1500)
}
function present(on){
 if(on===inShow)return;
 const pane=document.querySelector('.pages');
 if(on){restoreFocus=document.activeElement;scrollYBefore=pane.scrollTop}
 inShow=on;
 document.body.classList.toggle('immersive',on);
 returnUI.hidden=!on;
 if(on){document.activeElement?.blur();revealReturn()}
 else{
   clearTimeout(hideReturn);returnUI.classList.remove('peek');
   restoreFocus?.focus?.({preventScroll:true});pane.scrollTop=scrollYBefore
 }
}
$('immerse').onclick=()=>present(true);
returnUI.onclick=()=>present(false);
stage.addEventListener('pointermove',e=>{if(e.clientX>innerWidth-70&&e.buttons===0)revealReturn()});
stage.addEventListener('pointerdown',e=>{if(e.pointerType==='touch')revealReturn()});
window.addEventListener('keydown',e=>{
 if(e.repeat||e.ctrlKey||e.altKey||e.metaKey||e.isComposing)return;
 if(inShow&&e.key==='Escape'){present(false);return}
 if(e.code==='KeyI'&&!e.target.matches('input[type=number],textarea,[contenteditable]')){
   e.preventDefault();present(!inShow)
 }
});
const envReset=patch=>()=>{Object.assign(prefs.env,patch);update()};
const localActions={
 speed:()=>{audio.pause();state.speed=0;previousSpeed=12;state.direction=1;update()},
 route:envReset({side:0,radius:320}),field:envReset({catenary:true}),
 bg:envReset({bg:'slate'}),platform:envReset({track:false,grid:false,shadow:53}),
 light:envReset({brightness:100,tone:0}),time:envReset({time:'noon'}),
 scene:()=>chooseScene('plains'),style:envReset({style:'real'}),
 bow:()=>{for(const k of ['pantoA','pantoB'])state[k]=C.default[k];update()},
 lights:()=>{Object.assign(state,{autoLights:true,manualA:'white',manualB:'red'});update()},
 inspect:()=>{state.hide=state.wire=false;update()},
 surface:()=>{state.clay=false;update()},
 mechanism:()=>{view('iso');remember()},
 audio:()=>audio.resetSection(['master']),
 engine:()=>audio.resetSection(['horn','bell','drive','brake','aux']),
 rail:()=>audio.resetSection(['roll','joint','curve']),
 space:()=>audio.resetSection(['wind','spatial']),
 advanced:()=>audio.resetSection(['mode','custom','customGap','spacing','jointed'])
};
for(const [id,action] of Object.entries(localActions)){
 const body=document.querySelector('[data-fold="'+id+'"]>.foldBody');
 const b=document.createElement('button');b.className='localReset';
 const label=id==='audio'?'还原总音量':id==='mechanism'?'返回整车视角':'还原本组';
 b.innerHTML=icon('reset')+label;b.onclick=action;
 b.setAttribute('aria-label',body.previousElementSibling.firstElementChild.textContent+' · '+label);
 if(id==='light'){$('normalLight').textContent='还原亮度与色调';$('normalLight').onclick=action;$('normalLight').dataset.tip='恢复 100% 亮度及中性色调，保留时段。';$('normalLight').prepend(b.firstElementChild)}
 else body.append(b)
}
