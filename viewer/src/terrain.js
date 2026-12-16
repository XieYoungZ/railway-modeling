import * as T from 'three';

const ground=-.68;
const period=240;

// The first and last columns use identical vertices. The terrain is continuous
// even when an entire tile is recycled during reverse running.
function ridge(tile,random,side,alpine){
  const positions=[],colors=[];
  const columns=alpine?156:64;
  const rows=alpine?[63,80,91,101,112,122,128,136,144,153,179,207]:[50,64,82,95,120];
  const peaks=Array.from({length:columns},(_,i)=>{
    const a=i*Math.PI*2/columns;
    if(alpine)return 1+.29*Math.cos(2*a+.25)+.17*Math.sin(5*a)+.09*Math.sin(13*a)+random()*.095;
    return 1+.32*Math.cos(4*a+.6)+.18*Math.sin(9*a)+random()*.24;
  });
  const grid=rows.map((distance,j)=>{
    const row=peaks.map((peak,i)=>{
      const x=i*period/columns-120;
      const h=alpine?[-1,2,4,6,9,13,16,19,22,25,10,-1][j]:[-1,4,10,6,-1][j];
      return [x,ground+h*peak*(alpine ? .91+random()*.13 : .8+random()*.33),side*(distance+random()*4)];
    });
    row.push([120,row[0][1],row[0][2]]);
    return row;
  });
  function face(a,b,c){
    const y=(a[1]+b[1]+c[1])/3;
    let color=0x365548;
    if(alpine){
      if(y>17+random()*5)color=0xeff6ff;
      else if(y>9+random()*3)color=0x475769;
      else if(y>4)color=0x405960;
      else color=0x46665b;
    }
    const tint=new T.Color(color).multiplyScalar(.76+random()*.38);
    positions.push(...a,...b,...c);
    for(let i=0;i<3;i++)colors.push(tint.r,tint.g,tint.b);
  }
  for(let j=1;j<rows.length;j++)for(let i=0;i<columns;i++){
    const a=grid[j-1],b=grid[j];
    face(a[i],a[i+1],b[i]);
    face(b[i],a[i+1],b[i+1]);
  }
  const geo=new T.BufferGeometry();
  geo.setAttribute('position',new T.Float32BufferAttribute(positions,3));
  geo.setAttribute('color',new T.Float32BufferAttribute(colors,3));
  geo.computeVertexNormals();
  tile.add(new T.Mesh(geo,new T.MeshLambertMaterial({side:T.DoubleSide,vertexColors:true})));
}

export function populate({tile,kind,random,shape,box,shade,pick}){
  const xPos=()=>random()*period-120;
  const forest=kind==='forest';
  const desert=kind==='desert';
  const rockColors=desert?[0xb55b39,0xce7949,0xd78956,0x9f5337]:[0x707775,0x898d87,0x535e60];
  function rock(x,z,r){
    shape('leaf',pick(rockColors),x,ground+r*.17,z,r*1.45,r,r*1.2,.24*random(),random(),random()*3);
    shade(x-.25*r,z,r*2.2,r*1.65);
  }
  function fir(x,z,h,far=false){
    const radius=h*(.14+random()*.11);
    const green=new T.Color(pick([0x234e40,0x30604a,0x315840,0x407052,0x24564e,0x3b6951]));
    if(!far){
      shade(x-.18*h,z-.07*h,radius*3.6,radius*2.6);
      shape('round',0x604331,x,ground+h*.25,z,.042*h,.5*h,.042*h);
    }
    const count=far?3:4;
    for(let j=0;j<count;j++){
      const f=j/(count-1);
      const crown=green.clone().multiplyScalar(.75+f*.57);
      const width=radius*(2.3-f);
      shape('pine',crown,x,ground+h*(.39+f*.4),z,width,h*(.64-.18*f),width,0,0,random()*3);
    }
  }
  function cactus(x,z,h){
    const tint=pick([0x486b49,0x527554,0x588064]);
    const r=.105*h;
    function stem(cx,y,len,w){
      shape('round',tint,cx,ground+y+len/2,z,w,len,w);
      shape('ball',tint,cx,ground+y+len,z,w,w,w);
    }
    stem(x,0,h,r);
    for(const sign of [-1,1]){
      const start=h*(.31+random()*.25),arm=h*(.17+random()*.1);
      shape('round',tint,x+sign*arm*.5,ground+start,z,r*.75,arm,r*.75,Math.PI/2);
      stem(x+sign*arm,start-r*.32,h*(.17+random()*.2),r*.78);
    }
    shade(x-.16*h,z,h*.94,h*.45);
  }
  function mesa(x,z,w,h){
    // Stepped buttresses share strata but vary in height and orientation.
    const layers=[[0,.23,1.46,0xb95c37],[.23,.34,1.2,0xe99c61],[.34,.74,1,0x9b381d],
      [.74,.8,.94,0xe08147],[.8,.96,.86,0xbd5736],[.96,1,.91,0xe48750]];
    const angle=random()*.53;
    for(const [lo,hi,k,color] of layers){
      shape('stratum',color,x,ground+(lo+hi)*.5*h,z,w*k,h*(hi-lo)+.025,w*.7*k,0,0,angle);
    }
    shade(x-w*.2,z,w*1.95,w*1.36);
  }
  for(const side of [-1,1]){
    if(desert){
      // Broad sandstone groups with open passes between them.
      for(const [x,z,w,h] of [[-106,152,48,17],[-70,123,19,24],[-55,128,10,18],
          [-8,169,55,15],[42,135,36,26],[74,114,14,17],[94,159,24,19]]){
        mesa(x,side*z,w,h);
        for(let j=0;j<5;j++){
          const offset=w*(j-2)*.26;
          mesa(x+offset,side*(z-w*.29),w*(.12+random()*.22),h*(.28+random()*.56));
        }
      }
      for(let i=0;i<29;i++){
        const x=xPos(),z=side*(44+random()*58);
        shape('ball',pick([0xd89c62,0xe0a468,0xedb97b]),x,ground-2,z,32+random()*25,6+random()*6,23+random()*17);
      }
      for(let i=0;i<20;i++)cactus(xPos(),side*(19+random()*17),1.2+random()*2.35);
      cactus(-15,side*23,3.8);
      cactus(14,side*21,2.6);
    }else{
      ridge(tile,random,side,!forest);
      if(forest){
        for(let i=0;i<160;i++)fir(xPos(),side*(44+random()*22),10+random()*12,true);
        for(let i=0;i<100;i++)fir(xPos(),side*(31+random()*14),6+random()*11);
        for(let i=0;i<105;i++)fir(xPos(),side*(21+random()*12),2.8+random()*6.8);
        for(let j=0;j<28;j++){
          const x=xPos(),z=side*(18+random()*13),h=3+random()*6;
          const amber=pick([0xb3451f,0xe68827,0xce6a20,0xe6ab30,0xb9a531]);
          shape('round',0xaf9980,x,ground+h*.32,z,.19,h*.64,.19);
          shade(x,z,h*.68,h*.61);
          for(let t=0;t<5;t++){
            const r=t===4?0:h*.16;
            shape('leaf',new T.Color(amber).multiplyScalar(.72+t*.105),
              x+Math.cos(t*1.57)*r,ground+h*(t===4 ? .84 : .64),z+Math.sin(t*1.57)*r,h*.41,h*.5,h*.38,.1,0,t);
          }
        }
        for(let i=0;i<125;i++){
          const x=xPos(),z=side*(14+random()*12);
          shape('leaf',pick([0x7c8833,0x526a27,0x577737]),x,ground+.26,z,2.1,1.42,1.8);
        }
        for(let i=0;i<10;i++){
          const x=-110+i*24,z=side*(13+random()*3);
          for(let n=0;n<3;n++){
            const offset=n===2?0:(n-.5)*.53;
            const y=ground+(n===2?.72:.25);
            shape('round',0x754931,x,y,z+offset,.51,3.8,.51,Math.PI/2);
            for(const end of [-1,1])shape('round',0xd6a468,x+end*1.91,y,z+offset,.42,.03,.42,Math.PI/2);
          }
        }
      }else{
        // A glacial lake between the railway embankment and the moraine.
        box(0x318c9b,0,ground+.015,side*47,240,.025,38);
        for(let j=0;j<180;j++){
          box(pick([0x65adb2,0x438fa0,0x92c2bf]),xPos(),ground+.034,side*(28.5+random()*36),.6+random()*4,.008,.04+random()*.09);
        }
        for(let i=0;i<135;i++)fir(xPos(),side*(66+random()*7),2+random()*4.5,true);
        for(let i=0;i<165;i++)rock(xPos(),side*(27+random()*1.7),.38+random()*1.5);
        for(let i=0;i<22;i++)fir(xPos(),side*(19+random()*6),1.1+random()*2.1);
      }
    }
    for(let i=0;i<125;i++){
      const x=xPos(),z=side*(9+random()*8.5);
      const r=.17+random()*.84;
      if(i%3===0)rock(x,z,r);
      else{
        const tint=desert?pick([0x949352,0xbe9549,0x80824b]):pick([0x517332,0x749138,0x416c40]);
        shape('leaf',tint,x,ground+.19*r,z,r*1.5,r*.8,r,0,0,random()*3);
        shade(x,z,1.8*r,1.4*r);
      }
    }
  }
}
