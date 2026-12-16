// Fallback offsets in metres from Body. The P253 horn uses its actual emitter nodes.
export const profiles={
  CNW1066:{label:'RS-1 · 通用轮轨 / 合成风笛',traction:'diesel',role:'loco',horn:{fixed:true,offset:[-2.1,3.95,.401],notes:[247],harmonics:[1,.8,.51,.38,.31,.22,.14,.08],breath:.052}},
  PRR4935:{label:'GG1 · A-200 #2 合成',traction:'electric',role:'loco',
    drive:{lineHz:25,diameter:1.4478,gear:77,pinion:24},
    horn:{offset:[6.23,4.315,0],notes:[155.5],tyfon:true,
      harmonics:[.48,.11,.24,1,.8,.46,.29,.32,.53,.24,.18,.3,.09,.13,.08,.06,.045,.03],breath:.22}},
  'RX-00':{label:'RX-00 · 合成双音',traction:'electric',role:'loco',
    horn:{offset:[4.7,4.28,0],notes:[247,311],harmonics:[1,.83,.54,.46,.35,.24,.14,.12,.09],breath:.045}}
};
export const defaultsAudio=()=>({enabled:false,master:60,horn:80,bell:65,drive:65,roll:60,joint:58,curve:46,wind:38,brake:58,aux:48,jointed:true,spacing:36,custom:false,customGap:30,mode:'auto',spatial:true});
