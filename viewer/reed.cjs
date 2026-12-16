function reed(ctx,spec){
 const rate=24000,N=4*rate,buf=ctx.createBuffer(1,N,rate),data=buf.getChannelData(0);
 let seed=559;
 function rand(){seed=(Math.imul(1664525,seed)+1013904223)>>>0;return seed/2147483648-1}
 function noise(n){
   const v=Float32Array.from({length:n},rand);
   return x=>{const p=x*n,i=Math.floor(p),u=p-i;return v[i]+(v[(i+1)%n]-v[i])*u*u*(3-2*u)};
 }
 const breath=noise(37),flutter=noise(311),rough=noise(1153),pressure=noise(19);
 const phases=[0,.4,2.8,.2,-1.2,.68,2.2,1.7,-.7,2.4,-1.6,.8,3,.61,-2,.3,2.1,-1];
 let energy=0;
 for(let j=0;j<N;j++){
   const x=j/N,b=breath(x),f=flutter(x),r=rough(x);
   const phase=2*Math.PI*spec.notes[0]*4*x+.19*pressure(x)+.091*b+.029*f+.009*r;
   let y=0;
   for(let k=0;k<spec.harmonics.length;k++){
     const a=spec.harmonics[k]*(1+(k<3 ? -.14 : .10)*b+(k>6 ? .23 : .066)*f);
     y+=a*Math.sin((k+1)*phase+phases[k]);
   }
   data[j]=Math.tanh(.38*y)*(1+.041*b+.063*r);energy+=data[j]**2
 }
 const norm=.375/Math.sqrt(energy/N);
 for(let j=0;j<N;j++)data[j]*=norm;
 return data;
}
const src=require('fs').readFileSync('src/audioProfiles.js','utf8').replaceAll('export ','');
const spec=Function(src+';return profiles.PRR4935.horn')();
const wave=reed({createBuffer:(_,n)=>({getChannelData:()=>new Float32Array(n)})},spec);
process.stdout.write(Buffer.from(wave.buffer))
