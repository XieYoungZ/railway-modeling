window.measure=mode=>{
 const studio=mode==='studio',scene=rx.rig.model.parent;
 if(!studio)btn('plains');btn(mode);
 let err=0,flange=Infinity,rail=0,wire=0,tie=0,back=0,poses=[],heading=0;
 const ds=studio?Array.from({length:41},(_,i)=>i/20-1):[0,24,60,68,76,80,87,99,100,110,120,140,151,160,172,180,220,239.999,240,240.001,264,360,479.999,480,480.001,-.001,-24,-99,-240,-480,240000.125,-240000.125];
 for(const d of ds){
  rx.setPose(studio?{steer:d,distance:0}:{distance:d});
  scene.updateMatrixWorld(true);
  const root=studio?rx.bed:scene.getObjectByName('Plains');
  const tiles=studio?[root]:root.children.filter(t=>/^(Track|Wire)/.test(t.name)&&Math.abs(t.userData.chainage??t.position.x)<39);
  const V=rx.rig.model.position.clone(),M=root.matrix.clone();
  const lines=[[],[]];
  for(const tile of tiles){
   const u=studio?0:tile.userData.chainage??tile.position.x;
   for(const o of tile.children){
    if(['RailHead','ContactWire'].includes(o.name)){
      const g=o.geometry,n=g.parameters.widthSegments,w=g.parameters.width;
      const offset=o.name==='ContactWire'?0:Math.sign(o.localToWorld(V.fromBufferAttribute(g.attributes.position,Math.floor((n+1)/2)+8)).z-rx.line(u).z)*.7525;
      // For box geometry, vertices 8..8+n and 9+n..9+2n bound the +Y face.
      let prev=null,prevAng=null,side=0;
      for(let i=0;i<=n;i++){
       const x=u+(i/n-.5)*w,pt=rx.line(x);
       let a=o.localToWorld(V.fromBufferAttribute(g.attributes.position,8+i)).clone();
       let b=o.localToWorld(V.fromBufferAttribute(g.attributes.position,9+n+i)).clone();
       if(studio){b=o.localToWorld(V.fromBufferAttribute(g.attributes.position,8+2*(n+1)+i)).clone()}
       let mid=a.add(b).multiplyScalar(.5);
       if(!i)side=Math.sign(mid.z-pt.z);
       const target=rx.line(x,offset?side*.7525:0);
       const diff=Math.hypot(mid.x-target.x,mid.z-target.z);
       if(!offset){wire=Math.max(wire,diff);continue}
       rail=Math.max(rail,diff);
       lines[side>0?1:0].push(mid);
       if(studio&&prev){
         const ang=Math.atan2(prev.z-mid.z,mid.x-prev.x);
         if(prevAng!==null)back=Math.max(back,-Math.sign(d)*(ang-prevAng));
         prevAng=ang
       }
       prev=mid;
      }
    }
    if(o.name==='Sleepers'||(tile.name.startsWith('Track')&&o.name==='box')){
      for(let i=0;i<o.count;i++){
        o.getMatrixAt(i,M);M.premultiply(o.matrixWorld);
        if(!studio&&Math.abs(M.elements[13]+.231)>.001)continue;
        const x=studio?(i-18)*.78:u-24+(i-240)/4*.6;
        const q=rx.line(x);tie=Math.max(tie,Math.abs(Math.atan2(M.elements[8],M.elements[10])-q.a));
      }
    }
   }
  }
  for(const line of lines)line.sort((a,b)=>a.x-b.x);
  for(const w of rx.rig.wheels){
    const m=w.matrixWorld.elements;
    for(const j of [-1,1]){
      const line=lines[j>0?1:0],x=m[12]+j*.7525*m[8],z=m[14]+j*.7525*m[10];
      const i=line.findIndex(p=>p.x>x);if(i<1)throw Error('short rail');
      const l=line[i-1],h=line[i];
      const off=z-(l.z+(x-l.x)*(h.z-l.z)/(h.x-l.x));
      err=Math.max(err,Math.abs(off));
      if(rx.config.id==='PRR4935'){
        for(let step=0;step<=20;step++)for(const sign of [-1,1]){
          const drop=.026*step/20,dx=sign*Math.sqrt(2*w.userData.radius_m*drop+drop**2),y=.694-.014*step/20;
          const a=m[12]+dx*m[0]+j*y*m[8],b=m[14]+dx*m[2]+j*y*m[10];
          const n=line.findIndex(p=>p.x>a),v=line[n-1],u=line[n];
          flange=Math.min(flange,-.035-j*(b-(v.z+(a-v.x)*(u.z-v.z)/(u.x-v.x))));
        }
      }
    }
  }
  if([0,.5,-.5,1,-1,80,160,240].includes(d))poses.push([mode,d,rx.rig.ends.map(({frame,pilot})=>[frame.rotation.y,frame.position.z,pilot.rotation.y,pilot.position.x,pilot.position.z])]);
 }
 return {N:ds.length,errMM:err*1000,flangeMM:Number.isFinite(flange)?flange*1000:null,railMM:rail*1000,wireMM:wire*1000,tie,back,poses};
}
;true
