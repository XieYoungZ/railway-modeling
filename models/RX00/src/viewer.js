import * as T from 'three';
import {OrbitControls} from 'three/addons/controls/OrbitControls.js';
import {GLTFLoader} from 'three/addons/loaders/GLTFLoader.js';
import {makeRig} from './rig.js';
import {bench} from './bench.js';
import C from './vehicle.json';
const $=id=>document.getElementById(id);
const paths={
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
scene.add(new T.HemisphereLight(0xf1f7ff,0xa2b2c8,1.65));
function sun(x,y,z,color,k){
  let l=new T.DirectionalLight(color,k);l.position.set(x,y,z);scene.add(l);return l;
}
let key=sun(10,18,9,0xfff4dc,2.23);
key.castShadow=true;
Object.assign(key.shadow.camera,{left:-17,right:17,top:15,bottom:-15,near:.1,far:55});key.shadow.camera.updateProjectionMatrix();
renderer.shadowMap.autoUpdate=false;key.shadow.mapSize.set(1024,1024);key.shadow.normalBias=.017;key.shadow.bias=-.0003;
sun(-9,6,-10,0xb7d6ff,1.68);
const rails=bench(scene);
const init=()=>({...C.default,wire:false,hide:false,orbit:false,m:0});
let dirty=true;
let state=init(),preset='iso',rig,prev=0,frames=0,fpsStart=0,previousSpeed=12,lastSteer;
const presets={
 iso:[[.66,.39,1],[0,2.38,0],25,12.5],side:[[0,0,1],[0,2.7,0],28,9],
 front:[[1,0,0],[0,2.55,0],6,9],top:[[0,1,.0001],[0,1.1,0],28,7],
 wheel:[[.26,.13,1],[6,1.02,0],10,5.5],roof:[[.3,.28,1],[-C.pantograph.x,5.06,0],7.5,5]
};
function active(el,yes){el.classList.toggle('active',!!yes);el.setAttribute('aria-pressed',String(!!yes))}
function highlight(){document.querySelectorAll('[data-cam]').forEach(b=>active(b,b.dataset.cam===preset))}
function view(k,stop=true){
  if(stop){state.orbit=orbit.autoRotate=false;active($('orbit'),false)}
  preset=k;highlight();
  let [dir,target,w,h]=presets[k],v=new T.Vector3(...dir).normalize();
  let dist=Math.max(w/camera.aspect,h)/(2*Math.tan(camera.fov*Math.PI/360));
  if(k==='front')dist+=10.95;
  if(k==='iso')dist+=Math.max(0,4.9-camera.aspect);
  if(k==='top')dist+=3.5;
  if(k==="iso")target=[1.1,2.38,0];
  orbit.target.set(...target);camera.position.copy(v.multiplyScalar(dist).add(orbit.target));orbit.update(0);
}
function size(){
  dirty=true;let w=stage.clientWidth,h=stage.clientHeight;if(!w||!h)return;
  camera.aspect=w/h;camera.updateProjectionMatrix();renderer.setSize(w,h,false);
  renderer.domElement.style.width=w+'px';renderer.domElement.style.height=h+'px';
  if(preset)view(preset,false);
}
new ResizeObserver(size).observe(stage);size();
orbit.addEventListener('start',()=>{preset='';highlight();state.orbit=orbit.autoRotate=false;active($('orbit'),false)});
orbit.addEventListener('change',()=>dirty=true);
function update(){
  dirty=true;renderer.shadowMap.needsUpdate=true;
  if(!rig)return;
  let angle=rig.pose(state);if(angle!==lastSteer){rails(angle);lastSteer=angle}
  rig.distance(state.m);
  $('digits').textContent=state.speed;
  $('sv').textContent=state.steer===0?'0.0°':(state.steer>0?'左 ':'右 ')+Math.abs(state.steer*C.maxFrameAngleDeg).toFixed(2)+'°';
  const running=state.speed>0;
  $('run').innerHTML=icon(running?'pause':'play')+(running?'暂停滚动':'开始滚动');
  $('run').classList.toggle('active',running);
  for(let [id,val] of Object.entries({speed:state.speed,steer:-100*state.steer,pantoA:100*state.pantoA,pantoB:100*state.pantoB})){
    let el=$(id);el.value=val;
    let pc=(val-el.min)/(el.max-el.min)*100,mid=id==='steer'?50:0;
    el.style.setProperty('--pct',Math.max(pc,mid)+'%');el.style.setProperty('--from',Math.min(pc,mid)+'%');
  }
  $('av').textContent=Math.round(100*state.pantoA)+'%';$('bv').textContent=Math.round(100*state.pantoB)+'%';
  for(let id of ['wire','hide','orbit','lightA','lightB'])active($(id),state[id]);
  active($('forward'),state.direction===1);active($('reverse'),state.direction===-1);
  orbit.autoRotate=state.orbit;
  if(state.orbit){preset='';highlight()}
}
for(let id of ['speed','steer','pantoA','pantoB'])$(id).oninput=e=>{
  const v=+e.target.value;state[id]=id==='speed'?v:(id==='steer'?-v:v)/100;
  if(id==='speed'&&v)previousSpeed=v;
  if(id.startsWith('panto'))state.hide=false;update()
};
for(let id of ['wire','hide','orbit','lightA','lightB'])$(id).onclick=()=>{state[id]=!state[id];if(id.startsWith('light'))state.hide=false;update()};
$('forward').onclick=()=>{state.direction=1;update()};$('reverse').onclick=()=>{state.direction=-1;update()};
$('run').onclick=()=>{state.speed=state.speed?0:previousSpeed;update()};
$('center').onclick=()=>{state.steer=0;update()};
$('reset').onclick=()=>{state=init();previousSpeed=12;update();view('iso')};
$('panel').onclick=()=>{const closed=document.querySelector('main').classList.toggle('closed');active($('panel'),closed)};
$('fit').onclick=()=>view('iso');
$('full').onclick=async()=>{try{if(document.fullscreenElement)await document.exitFullscreen();else await document.documentElement.requestFullscreen()}catch{$('panel').click()}};
document.querySelectorAll('[data-cam]').forEach(b=>b.onclick=()=>{if(b.dataset.cam==='roof'){state.hide=false;update()}view(b.dataset.cam)});
window.addEventListener('keydown',e=>{if(e.code==='Space'&&!e.repeat&&(!e.target.matches('button:focus-visible')||e.target.id==='run')){e.preventDefault();$('run').click()}});
document.addEventListener('visibilitychange',()=>{prev=0;fpsStart=0;frames=0});
function draw(now){
  const dt=prev?Math.min(2,(now-prev)/1000):0;prev=now;
  if(!fpsStart)fpsStart=now;
  state.m+=state.speed*state.direction*dt/3.6;rig.distance(state.m);
  $('travel').textContent=state.m.toFixed(1)+' m';
  orbit.update(dt);if(dirty||state.speed){renderer.render(scene,camera);dirty=false;frames++}
  if(now-fpsStart>650){$('fps').textContent=frames?Math.round(frames*1000/(now-fpsStart)):'待机';frames=0;fpsStart=now}
  requestAnimationFrame(draw);
}
async function load(){
  const buffer=Uint8Array.from(atob(GLB64),c=>c.charCodeAt(0)).buffer;
  let vehicle=(await new GLTFLoader().parseAsync(buffer,'')).scene;
  rig=makeRig(vehicle);scene.add(vehicle);$('tris').textContent=rig.tris.toLocaleString('en-US');
  update();$('notice').hidden=true;requestAnimationFrame(draw);
  window.rx={rig,config:C,snapshot:()=>({...state}),setPose:({distance,steer,pantoA,pantoB})=>{
    if(Number.isFinite(distance))state.m=distance;
    for(let [k,x] of Object.entries({steer,pantoA,pantoB}))if(Number.isFinite(x))state[k]=T.MathUtils.clamp(x,k==='steer'?-1:0,1);
    update()
  }};
}
load().catch(e=>{window.onerror(e.message);console.error(e)});
