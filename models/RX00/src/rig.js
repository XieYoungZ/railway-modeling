import C from './vehicle.json';
export function makeRig(model) {
  const pick=n=>{let o=model.getObjectByName(n);if(!o)throw Error('Missing '+n);return o};
  const body=pick('Body'), wheels=[], ends=[];
  let tris=0;
  model.traverse(o=>{
    if(o.isMesh) { o.castShadow=o.receiveShadow=true; tris+=(o.geometry.index||o.geometry.attributes.position).count/3 }
    if(o.userData.radius_m)wheels.push(o);
  });
  if(wheels.length!==10)throw Error('Wheelset layout');
  for(let t of ['A','B']) {
    let arms=['L','R'].map((k,i)=>({sign:i*2-1,low:pick('Lower'+t+k),up:pick('Upper'+t+k)}));
    ends.push({t,arms,frame:pick('Frame'+t),pilot:pick('Pilot'+t),shoe:pick('Shoe'+t),lens:pick('Lamp'+t).material});
  }
  const p=C.pantograph;
  function distance(m) {
    for(let o of wheels)o.rotation.z=-(m/o.userData.radius_m)%(Math.PI*2);
  }
  function pose(state) {
    const a=state.steer*C.maxFrameAngleDeg*Math.PI/180;
    body.visible=!state.hide;
    model.traverse(o=>{if(o.isMesh)o.material.wireframe=state.wire});
    for(const {t,arms,frame,pilot,shoe,lens} of ends){
      const sign=t==='A'?1:-1;
      frame.rotation.y=sign*a;
      frame.position.z=C.mainPivot*Math.sin(a);
      pilot.rotation.y=sign*a*(C.pilotPivot/C.mainPivot-1);
      const u=state['panto'+t],theta=p.minAngle+(p.maxAngle-p.minAngle)*u;
      for(const {sign,low,up} of arms){
        low.rotation.z=sign*theta;
        up.rotation.z=-2*sign*theta;
      }
      shoe.position.y=2*p.length*Math.sin(theta);
      const on=state['light'+t];
      lens.color.set(on?0xfff8d0:0x202c38);
      lens.emissive.set(on?0xffe2aa:0);lens.emissiveIntensity=on?2:0;
    }
    return a;
  }
  return {distance,pose,wheels,ends,body,tris,model};
}
