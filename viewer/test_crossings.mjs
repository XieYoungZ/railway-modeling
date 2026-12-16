import {axles,crossings} from './src/rail.js';
import assert from 'node:assert/strict';
import fs from 'node:fs';
for(const name of ['gg1','vehicle']){
 const c=JSON.parse(fs.readFileSync('src/'+name+'.json')),xs=axles(c);
 assert.equal(xs.length,10);
 for(const pitch of [5,12,27.5,36,200])for(const dir of [-1,1])for(const v of [1,12,72,160,200]){
  const total=dir*pitch*10;
  const ref=crossings(xs,0,total,pitch);
  assert.equal(ref.length,100);
  const steps=Math.ceil(120/(v/3.6*.04)),all=[];
  for(let i=0;i<steps;i++)all.push(...crossings(xs,total*i/steps,total*(i+1)/steps,pitch));
  const ids=arr=>arr.map(e=>[e.i,e.n]);
  assert.deepEqual(ids(all),ids(ref));
 }
 console.log(name,xs,'PASS');
}
assert.deepEqual(crossings([0],0,0),[]);
assert.equal(crossings([0],-12,0).length,1);
assert.equal(crossings([0],0,-12).length,1);
assert.deepEqual(axles({axleOffsets:[3,-1,0]}),[-1,0,3]);
