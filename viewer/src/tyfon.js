import {pcm,scale} from './power.js';
// Periodic four-second reed loop, equalized offline with the audition B curve.
function reed(ctx){
 const bytes=Uint8Array.from(atob(pcm),c=>c.charCodeAt(0));
 const values=new Int16Array(bytes.buffer),buf=ctx.createBuffer(1,values.length,24000);
 const data=buf.getChannelData(0);
 for(let i=0;i<data.length;i++)data[i]=values[i]/scale;
 return buf;
}
export function tyfon(bus,spec,env,sources){
 const {ctx}=bus,t=ctx.currentTime;
 const source=ctx.createBufferSource(),colour=ctx.createBiquadFilter();
 source.buffer=bus.tyfon??=reed(ctx);source.loop=true;
 colour.type='lowpass';colour.Q.value=.38;
 colour.frequency.setValueAtTime(800,t);
 colour.frequency.exponentialRampToValueAtTime(3500,t+.049);
 colour.frequency.exponentialRampToValueAtTime(2540,t+.115);
 source.connect(colour).connect(env);sources.push(source);
 for(const [dt,gain] of [[.026,.18],[.073,.095]]){
   const delay=ctx.createDelay(.1),returnGain=ctx.createGain();
   delay.delayTime.value=dt;returnGain.gain.value=gain;
   colour.connect(delay).connect(returnGain).connect(env);
 }
 return (end,short)=>{
   colour.frequency.cancelScheduledValues(end);
   colour.frequency.setTargetAtTime(short?920:680,end,short ? .029:.052);
 };
}
