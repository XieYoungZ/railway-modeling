import {Vector3} from 'three';

// A continuous, procedural approximation. Pitch follows wheel geometry, not frame rate.
export function gg1Drive(bus,body,camera,profile,attenuate){
 const {ctx,master,air}=bus,now=ctx.currentTime,parts=[],sources=[];
 const output=ctx.createGain();output.gain.value=0;output.connect(master);output.connect(bus.room.drive);
 const p=new Vector3(),inv=camera.quaternion.clone();
 function stage(x,y){
   const input=ctx.createGain(),filter=ctx.createBiquadFilter(),pan=ctx.createStereoPanner(),level=ctx.createGain();
   filter.Q.value=-3;level.gain.value=0;input.connect(filter).connect(pan).connect(level).connect(output);
   parts.push({input,filter,pan,level,point:new Vector3(x,y,0),lastD:-1,lastP:-2});
   return input;
 }
 function tone(to,hz,weights,amp){
   const o=ctx.createOscillator(),vol=ctx.createGain();
   o.setPeriodicWave(ctx.createPeriodicWave(new Float32Array(weights.length+1),Float32Array.of(0,...weights)));
   o.frequency.value=hz;vol.gain.value=amp;o.connect(vol).connect(to);o.start(now);sources.push(o);return o;
 }
 function noise(to,hz,q,amp,rate){
   const source=ctx.createBufferSource(),bp=ctx.createBiquadFilter(),vol=ctx.createGain();
   source.buffer=air;source.loop=true;source.playbackRate.value=rate;
   bp.type='bandpass';bp.frequency.value=hz;bp.Q.value=q;vol.gain.value=amp;
   source.connect(bp).connect(vol).connect(to);source.start(now,rate%1);sources.push(source);return bp;
 }
 const hum=stage(0,2.1),fans=stage(0,3.25);
 tone(hum,profile.lineHz*2,[.42,.89,.49,.3,.24,.18,.1,.065,.09,.055,.04,.03],.26);
 tone(hum,profile.lineHz,[.05,0,.24,0,.12,0,.07,0,.04],.034);
 const fan1=noise(fans,385,.86,1.02,.89),fan2=noise(fans,990,.72,.31,1.135);
 const blades=tone(fans,142,[1,.38,.17,.08],.044);
 const motors=[-1,1].map((s,i)=>{
   const motor=stage(s*3.6068,1.12),gear=stage(s*3.6068,.724);
   const mesh=tone(gear,30,[1,.46,.19,.08,.05],.105);
   const rotor=tone(motor,25,[.22,.7,1,.46,.22,.15,.085,.055],.154);
   const growl=noise(motor,300,1.1,.74,.95+i*.12);
   const sideband=tone(motor,100,[1,.49,.3,.13],.049);
   return {motor,gear,mesh,rotor,growl,sideband,s};
 });
 const target=(param,v,t=.12)=>param.setTargetAtTime(v,ctx.currentTime,t);
 let key='',lastSpeed=0,until=0,transient='steady',spatial,stats={};
 function update(state,a){
   const t=ctx.currentTime,v=state.speed,ratio=v/160;
   const live=Math.max(state.pantoA,state.pantoB)>.01;
   if(v!==lastSpeed){transient=v>lastSpeed?'rise':'fall';until=t+1.5;lastSpeed=v}
   if(t>=until||!v)transient='steady';
   const id=[v,live,a.drive,a.mode,transient].join('|');
   if(key!==id){
     key=id;
     const requested=a.mode==='auto'?(transient==='rise'?'power':transient==='fall'?'coast':'cruise'):a.mode;
     const mode=!v?'idle':!live?'coast':requested;
     const load=mode==='power'?1:mode==='cruise' ? .46:0;
     const wheelHz=v/3.6/(Math.PI*profile.diameter),motorHz=wheelHz*profile.gear/profile.pinion,meshHz=wheelHz*profile.gear;
     const fade=Math.min(1,v/8);
     target(output.gain,.34*a.drive/100,.035);
     target(hum.gain,live ? .17+.25*load:0);
     target(fans.gain,live ? .13+.21*load+.05*ratio:0,.28);
     target(fan1.frequency,390+120*load,.48);target(fan2.frequency,1070+340*load,.55);
     target(blades.frequency,139+34*load,.6);
     for(const m of motors){
       target(m.motor.gain,fade*load*(.67+.33*ratio));
       target(m.gear.gain,fade*(.12+.24*ratio+.28*load));
       target(m.mesh.frequency,Math.max(15,meshHz*(1+m.s*.00085)),.16);
       target(m.rotor.frequency,Math.max(16,motorHz*6),.18);
       target(m.growl.frequency,180+meshHz*1.5,.19);
       target(m.sideband.frequency,100+motorHz*(11+m.s*.04),.2);
     }
     stats={mode,live,speed:v,load,motorHz,meshHz};
   }
   inv.copy(camera.quaternion).invert();
   for(const part of parts){
     body.localToWorld(p.copy(part.point));p.sub(camera.position).applyQuaternion(inv);
     const d=p.length(),x=a.spatial ? .86*p.x/Math.max(1,d):0;
     if(spatial===a.spatial&&Math.abs(d-part.lastD)<.005&&Math.abs(x-part.lastP)<.001)continue;
     target(part.pan.pan,x,.03);target(part.level.gain,a.spatial?attenuate(d):1,.035);
     target(part.filter.frequency,a.spatial?Math.max(1600,9600/(1+d/26)):9600,.04);
     part.lastD=d;part.lastP=x;
   }
   spatial=a.spatial;
   return stats;
 }
 return {update,dispose(){
   target(output.gain,0,.008);
   sources[0].onended=()=>output.disconnect();
   for(const s of sources)s.stop(ctx.currentTime+.06);
 }};
}
