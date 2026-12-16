// [label, low-pass Hz, seconds, diffuse energy (RMS), reflection taps]
const rooms={
 studio:['摄影棚 · 干声'],
 plains:['平原 · 微弱远距反射',2650,.78,.035,[[.154,.053],[.349,.027]]],
 forest:['森林 · 柔和散射',1180,1.12,.145,[[.053,.085],[.099,.068],[.181,.055],[.312,.035]]],
 desert:['沙漠 · 稀疏远回声',2490,1.56,.065,[[.208,.106],[.462,.084],[.803,.045]]],
 mountain:['山区 · 山谷回声',2200,2,.22,[[.112,.16],[.238,.12],[.435,.09],[.69,.055],[.96,.03]]]
};
export const roomName=id=>rooms[id]?.[0]||'空间音效已关闭';
function impulse(ctx,id){
 const [,cut,len,level,taps]=rooms[id],rate=ctx.sampleRate;
 const ir=ctx.createBuffer(2,Math.round(len*rate),rate);
 let seed=559;
 const random=()=>((seed=(Math.imul(1664525,seed)+1013904223)>>>0)/4294967296);
 for(let c=0;c<2;c++){
   const a=ir.getChannelData(c);
   let energy=0,lp=0,hp=0;
   const l=1-Math.exp(-2*Math.PI*cut/rate),h=1-Math.exp(-2*Math.PI*120/rate);
   for(let i=0;i<a.length;i++){
     const t=i/rate,front=taps[0][0]*.8;
     lp+=l*(random()*2-1-lp);hp+=h*(lp-hp);
     a[i]=(lp-hp)*Math.min(1,Math.max(0,(t-front)/.12))*Math.exp(-Math.max(0,t-front-.08)*7.2/len);
     energy+=a[i]*a[i];
   }
   const norm=level/Math.sqrt(energy);
   for(let i=0;i<a.length;i++)a[i]*=norm;
   for(const [dt,g] of taps)a[Math.round((dt+c*.012*(2*random()-1))*rate)]+=g;
 }
 return ir;
}
export function acoustics(ctx,master){
 const input=ctx.createGain(),cache=new Map();
 input.channelCount=1;input.channelCountMode='explicit';
 function send(g){const n=ctx.createGain();n.gain.value=g;n.connect(input);return n}
 let current=null,id=null;
 function select(next){
   if(next===id)return;
   id=next;
   const t=ctx.currentTime;
   if(current){
     const {filter,conv,out}=current;
     input.disconnect(filter);
     out.gain.cancelScheduledValues(t);out.gain.setTargetAtTime(0,t,.009);
     setTimeout(()=>{filter.disconnect();conv.disconnect();out.disconnect()},95);
     current=null;
   }
   if(!id||id==='studio')return;
   const filter=ctx.createBiquadFilter(),conv=ctx.createConvolver(),out=ctx.createGain();
   filter.frequency.value=rooms[id][1];filter.Q.value=-3;
   if(!cache.has(id))cache.set(id,impulse(ctx,id));
   conv.normalize=false;conv.buffer=cache.get(id);
   out.gain.value=0;out.gain.setTargetAtTime(1,t,.012);
   input.connect(filter).connect(conv).connect(out).connect(master);
   current={filter,conv,out};
 }
 return {select,horn:send(0),bell:send(.28),drive:send(.038),get id(){return id}};
}
