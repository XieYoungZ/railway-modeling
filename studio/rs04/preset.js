import {Color, Vector3} from 'three';
import config from '../Studio.json';
import limits from './limits.json';
import profiles from './profiles.json';

const rgb = hex => new Color(hex).toArray();
const hex = v => '#'+new Color(...v).getHexString();
const blender = ({x,y,z}) => [x,-z,y];
const web = ([x,y,z]) => new Vector3(x,z,-y);
const names = Object.keys(config.lights);
export function snapshot(api, selected, output){
  const {state:s,rig,control:c,id}=api;
  return {
    schema:'railway.studio/1',vehicle:id,revision:profiles[id].version,shot:selected,
    camera:{position:blender(c.object.position),target:blender(c.target),sensor_mm:36,lens_mm:s.lens,
      fstop:s.aperture,focus_m:s.focus,dof:s.dof},
    lights:rig.map(l=>({name:l.label,position:[l.x,l.y,l.z],target:[...l.aim],power:l.power,
      width:l.w,height:l.h,color:rgb(l.color),on:l.on})),
    backdrop:{color:rgb(s.wall),roughness:s.wallRough,track:s.track},
    paint:{roughness:s.roughness,metallic:s.metallic,coat:s.coat,coat_roughness:s.coat_roughness,accent:s.gold},
    render:{...output,height:output.width*9/16,ambient:s.ambient,exposure:s.exposure,world:[...s.world]}
  };
}

export function validate(p){
  const check=(v,key)=>{if(!v)throw Error('无效预设 · '+key)};
  const num=(v,a,b)=>Number.isFinite(v)&&v>=a&&v<=b;
  const vector=(v,a=-1000,b=1000)=>Array.isArray(v)&&v.length===3&&v.every(n=>num(n,a,b));
  const flag=v=>typeof v==='boolean';
  const fields=(obj,ranges)=>Object.entries(ranges).forEach(([k,[a,b]])=>check(num(obj?.[k],a,b),k));
  check(p?.schema==='railway.studio/1','版本');
  check(typeof p.vehicle==='string'&&Object.hasOwn(profiles,p.vehicle)&&p.revision===profiles[p.vehicle].version,'车型版本');
  check(Number.isInteger(p.shot)&&num(p.shot,0,4),'机位');
  for(const key of ['camera','render','paint','backdrop'])fields(p[key],limits[key]);
  const {camera:c,render:r,backdrop:b}=p;
  check(c.sensor_mm===36&&flag(c.dof)&&vector(c.position)&&vector(c.target)&&c.position[2]>=.05999,'相机');
  const v=web(c.position).sub(web(c.target));
  const polar=Math.acos(v.y/v.length());
  check(num(v.length(),1.19999,93.00001)&&num(polar,.09999,Math.PI/2+.08001),'拍摄角度或距离');
  check(vector(b.color,0,1)&&flag(b.track)&&vector(r.world,0,1),'背景');
  check([1280,1920,2560,3840,7680].includes(r.width)&&r.height===r.width*9/16&&
    ['png','jpeg','pdf'].includes(r.format)&&Number.isInteger(r.quality)&&num(r.quality,50,100),'导出设置');
  check(Array.isArray(p.lights)&&p.lights.length===6,'灯具数量');
  p.lights.forEach((l,i)=>{
    fields(l,limits.light);
    check(l.name===names[i]&&flag(l.on)&&vector(l.color,0,1)&&vector(l.position)&&vector(l.target)&&
      num(l.position[0],-35,35)&&num(l.position[1],-30,30)&&num(l.position[2],.1,30)&&
      web(l.position).distanceTo(web(l.target))>.00001,names[i]);
  });
  return p;
}

export function restore(api,p){
  const {camera:c,backdrop:b,render:r,paint:m}=p;
  Object.assign(api.state,{lens:c.lens_mm,aperture:c.fstop,dof:c.dof,focus:c.focus_m,exposure:r.exposure,
    wall:hex(b.color),wallRough:b.roughness,ambient:r.ambient,world:r.world,track:b.track,
    roughness:m.roughness,metallic:m.metallic,coat:m.coat,coat_roughness:m.coat_roughness,gold:m.accent});
  p.lights.forEach((l,i)=>Object.assign(api.rig[i],{on:l.on,color:hex(l.color),power:l.power,
    x:l.position[0],y:l.position[1],z:l.position[2],aim:l.target,w:l.width,h:l.height}));
  api.control.target.copy(web(c.target));
  api.control.object.position.copy(web(c.position));
  api.control.update();
  api.apply();
}
