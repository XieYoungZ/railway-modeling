import {circle,route,local,align} from './src/path.js'
import {makeRig} from './src/rig.js'
import {GLTFLoader} from 'three/examples/jsm/loaders/GLTFLoader.js'
import {Vector3} from 'three'
import fs from 'node:fs'
import assert from 'node:assert/strict'
global.self=globalThis;global.createImageBitmap=async()=>({width:4096,height:2048});
const C=JSON.parse(fs.readFileSync('src/rs.json'))
const buf=fs.readFileSync('out/CNW1066_R12.glb')
const model=(await new GLTFLoader().parseAsync(buf.buffer.slice(buf.byteOffset,buf.byteOffset+buf.byteLength),'')).scene
const r=makeRig(model,C),get=n=>model.getObjectByName(n),pos=n=>get(n).getWorldPosition(new Vector3())
const start=pos('Coupling_Point_A').distanceTo(pos('Coupling_Point_B'))
let err=0,zErr=0,total=0,angle=0,span=0
const routes=[circle(0)]
for(const side of [-1,1])routes.push(circle(side/180),...[320,500,800].map(rad=>route(rad,side)))
for(const path of routes)for(let i=-960;i<=960;i++){
 const m=i/2,l=local(path,m)
 align(r.ends,C,l);r.distance(m);model.updateMatrixWorld(true)
 for(const e of r.ends)angle=Math.max(angle,Math.abs(e.frame.rotation.y))
 span=Math.max(span,Math.abs(start-pos('Coupling_Point_A').distanceTo(pos('Coupling_Point_B'))))
 for(const w of r.wheels){
  const v=pos(w.name)
  let u=v.x
  for(let j=0;j<3;j++){const q=l(u);u+=(v.x-q.x)*Math.cos(q.a)-(v.z-q.z)*Math.sin(q.a)}
  const q=l(u);err=Math.max(err,Math.hypot(v.x-q.x,v.z-q.z));zErr=Math.max(zErr,Math.abs(v.y-.508))
  assert(Math.abs(Math.sin(w.rotation.z+m/.508))<1e-8)
  total++
 }
}
align(r.ends,C,local(circle(0),0));r.distance(0)
assert(r.wheels.every(w=>w.rotation.z===0)&&r.ends.every(e=>Math.abs(e.frame.rotation.y)<1e-10))
console.log({total,mm:err*1000,heightMM:zErr*1000,deg:angle*180/Math.PI,spanDeltaMM:span*1000,start})
assert(err<.0001&&zErr<.00001&&angle>.02&&span<1e-7&&Math.abs(start-16.75765)<.00001)
