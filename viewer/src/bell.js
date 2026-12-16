import {Vector3} from 'three';
// Synthetic cast bell. Pre-render interleaved strike tails into a seamless loop.
// The audio clock keeps its cadence even if rendering slows down.
function makeLoop(ctx){
 const rate=ctx.sampleRate,n=Math.round(rate*2.4),buf=ctx.createBuffer(1,n,rate),d=buf.getChannelData(0);
 const partials=[[343,.37,.39],[346,.18,.37],[686,.75,.32],[695,.29,.21],[904,.45,.24],[1148,.31,.17],[1480,.28,.13],[2076,.21,.09],[3140,.21,.034],[4340,.11,.019]];
 for(const [on,amp] of [[0,1],[.594,.94],[1.202,.98],[1.796,.91]]){
   const offset=Math.round(on*rate);
   for(const [hz,w,tau] of partials){
     const step=2*Math.PI*hz/rate,decay=Math.exp(-1/(rate*tau));
     let g=w*amp*.35;
     for(let j=0;j<Math.min(n,tau*7*rate);j++,g*=decay)
       d[(offset+j)%n]+=g*Math.min(1,j/(rate*.002))*Math.sin(step*j);
   }
 }
 return buf;
}
export function ring(bus,body,camera,attenuation){
 const {ctx}=bus,source=ctx.createBufferSource(),level=ctx.createGain(),pan=ctx.createStereoPanner();
 source.buffer=bus.bellBuffer??=makeLoop(ctx);source.loop=true;
 level.gain.value=0;source.connect(level).connect(pan).connect(bus.master);pan.connect(bus.room.bell);
 const pos=new Vector3(),inv=camera.quaternion.clone();
 let lastGain=-1,lastPan=-2;
 source.onended=()=>pan.disconnect();
 return {
  start(){source.start()},
  update(a){
   body.localToWorld(pos.set(0,1.6,0));pos.sub(camera.position).applyQuaternion(inv.copy(camera.quaternion).invert());
   const d=pos.length(),x=a.spatial?pos.x/Math.max(1,d):0;
   const g=a.bell/100*(a.spatial?attenuation(d*.8):1);
   if(Math.abs(lastGain-g)>.0001||Math.abs(lastPan-x)>.001){
     const now=ctx.currentTime;
     level.gain.setTargetAtTime(g,now,lastGain<0 ? .001 : .021);
     pan.pan.setTargetAtTime(x,now,.025);lastGain=g;lastPan=x;
   }
  },
  stop(){const t=ctx.currentTime;level.gain.setTargetAtTime(0,t,.028);source.stop(t+.2)}
 };
}
