function illuminate(material,mode){
  const red=mode==='red';
  const off=mode==='off';
  material.color.set(off?0x252b31:red?0xa60000:0xfff8d0);
  material.emissive.set(off?0:red?0xff0501:0xffedbe);
  material.emissiveIntensity=off?0:red?2.8:2;
}
export function makeRig(model,C) {
  const pick=n=>{let o=model.getObjectByName(n);if(!o)throw Error('Missing '+n);return o};
  const body=pick('Body'), wheels=[], ends=[];
  let tris=0;
  model.traverse(o=>{
    if(o.isMesh) { o.castShadow=o.receiveShadow=true; tris+=(o.geometry.index||o.geometry.attributes.position).count/3 }
    if(o.userData.radius_m)wheels.push(o);
  });
  const bb=C.layout==='B-B';
  if(bb){
    const root=pick(C.id);
    for(const [i,k] of ['B1','B2','A2','A1'].entries()){
      const w=pick('Wheelset_'+k),f=pick('Frame'+k[0]);
      if(w.parent!==f||f.parent!==root||Math.abs(f.position.x+ w.position.x-C.axleOffsets[i])>.001||
        Math.abs(Math.abs(f.position.x)-C.mainPivot)>.001||Math.abs((w.userData.radius_m||0)-C.driverRadius)>.00001||
        pick('Pilot'+k[0]).parent!==root||pick('Coupler_'+k[0]).parent!==root)throw Error('B-B layout');
    }
  }
  if(wheels.length!==(bb?4:10))throw Error('Wheelset layout');
  for(let t of ['A','B']) {
    let arms=bb?[]:['L','R'].map((k,i)=>({sign:i*2-1,low:pick('Lower'+t+k),up:pick('Upper'+t+k)}));
    const head=pick('Lamp'+t);
    if(bb){head.geometry.computeBoundingBox();head.userData.center=head.geometry.boundingBox.getCenter(head.position.clone())}
    const markers=[],markerNodes=[];
    model.traverse(o=>{
      if(o.isMesh && /^Marker[ _]glass/i.test(o.name) && (o.position.x>0)===(t==='A')){
        o.material=markers[0]||o.material.clone();
        markers.push(o.material);
        markerNodes.push(o);
      }
    });
    ends.push({t,arms,head,markers,markerNodes,frame:pick('Frame'+t),pilot:pick('Pilot'+t),carrier:model,shoe:bb?null:pick('Shoe'+t),lens:head.material});
  }
  const p=C.pantograph;
  function distance(m) {
    for(let o of wheels)o.rotation.z=-(m/o.userData.radius_m)%(Math.PI*2);
  }
  function pose(state) {

    body.visible=!state.hide;
    model.traverse(o=>{if(o.isMesh)o.material.wireframe=state.wire});
    for(const end of ends){
      const {t,arms,frame,pilot,shoe,lens,markers}=end;
      const sign=t==='A'?1:-1;
      if(p){
      const u=state['panto'+t],theta=p.minAngle+(p.maxAngle-p.minAngle)*u;
      for(const {sign,low,up} of arms){
        low.rotation.z=sign*theta;
        up.rotation.z=-2*sign*theta;
      }
      shoe.position.y=2*p.length*Math.sin(theta);
      }
      end.mode=state.autoLights ? (state.direction===sign?'white':'red') : state['manual'+t];
      illuminate(lens,end.mode==='red' && markers.length?'off':end.mode);
      if(markers.length)illuminate(markers[0],end.mode==='red'?'red':'off');
    }

  }
  return {distance,pose,wheels,ends,body,tris,model};
}
