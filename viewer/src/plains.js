import {curveLayer} from './corridor.js';
import {route} from './path.js';
import {populate} from './terrain.js';
import * as T from 'three';

// A seeded landscape repeats every five 48 m spans. Adjacent copies share GPU buffers.
const length = 240;
const span = 48;
const ground = -.68;
const haze = 0xe1e8d9;

function randomSource() {
  let seed = 4935;
  return () => {
    seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0;
    return seed / 4294967296;
  };
}

function surfaceTexture(random, stone, kind) {
  const canvas = document.createElement('canvas');
  canvas.width = canvas.height = 512;
  const ctx = canvas.getContext('2d');
  ctx.fillStyle = stone ? '#998d81' : '#9ca757';
  if(kind==='desert')ctx.fillStyle='#e5b479';
  if(kind==='mountain')ctx.fillStyle='#8c9c65';
  if(kind==='forest')ctx.fillStyle='#63793e';
  ctx.fillRect(0,0,512,512);
  const palette = kind==='desert'?['#d1834c','#f9cf90','#a76b44','#ffdfac','#cd945d']:
    kind==='forest'?['#73954d','#4e673c','#8c9546','#594c30','#395638']:
    kind==='mountain'?['#718866','#babb8e','#667655','#576746','#aaa46d']:stone ? ['#655f5b','#b5a99e','#746d66','#d6c5b0','#928c86'] :
    ['#a6aa4d','#e8d57b','#6b803e','#617034','#c8bf60'];
  // Draw across both edges for a seamless tile.
  for (let i=0;i<26000;i++) {
    const x=random()*512, y=random()*512;
    const r=stone ? 1+random()*2.6 : i<850 ? 6+random()*20 : .6+random()*2;
    ctx.fillStyle=palette[Math.floor(random()*palette.length)];
    ctx.globalAlpha=stone ? .75 : i<850 ? .13 : .31;
    const rotation=random()*3;
    for (const dx of x<r?[0,512]:x>512-r?[0,-512]:[0]) {
      for (const dy of y<r?[0,512]:y>512-r?[0,-512]:[0]) {
        ctx.beginPath();
        ctx.ellipse(x+dx,y+dy,r,r*(stone ? .75 : .45),rotation,0,Math.PI*2);
        ctx.fill();
      }
    }
  }
  const map=new T.CanvasTexture(canvas);
  map.colorSpace=T.SRGBColorSpace;
  map.wrapS=map.wrapT=T.RepeatWrapping;
  map.anisotropy=4;
  return map;
}

function skyDome(kind) {
  const material=new T.ShaderMaterial({
    side:T.BackSide, depthWrite:false,
    uniforms:{range:{value:kind==='mountain'?1:kind==='desert'?2:0},zenith:{value:new T.Color()},cloudTint:{value:new T.Color()},night:{value:0},horizon:{value:new T.Color(haze)}},
    vertexShader:`
      varying vec3 ray;
      void main(){
        ray=position;
        gl_Position=projectionMatrix*vec4(mat3(viewMatrix)*position,1.);
      }`,
    fragmentShader:`
      varying vec3 ray;
      uniform vec3 horizon,zenith,cloudTint;
      uniform float night,range;
      float hash(vec2 p){
        vec3 q=fract(p.xyx*.1031);
        q+=dot(q,q.yzx+33.33);
        return fract((q.x+q.y)*q.z);
      }
      float noise(vec2 p){
        vec2 i=floor(p),f=fract(p);
        f=f*f*(3.-2.*f);
        return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
                   mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
      }
      void main(){
        vec3 d=normalize(ray);
        float h=max(d.y,0.);
        vec3 sky=mix(horizon,zenith,1.-exp(-5.*h));
        vec2 p=d.xz/max(h,.025)*vec2(.76,1.1);
        float cloud=noise(p)*.55+noise(p*2.31)*.26+noise(p*5.)*.13+noise(p*11.)*.06;
        float cover=smoothstep(.49,.77,cloud)*smoothstep(.015,.15,h);
        vec2 stars=d.xz/(1.+h)*420.;
        float point=1.-smoothstep(.02,.24,length(fract(stars)-.5));
        sky+=night*point*step(.993,hash(floor(stars)))*smoothstep(.01,.18,h);
        sky=mix(sky,cloudTint,cover*.84);
        // Seamless distant silhouettes sampled in viewing direction.
        if(range>0. && h<.24){
          vec2 bearing=normalize(d.xz);
          float hills=noise(bearing*7.)*.67+noise(bearing*21.)*.23+noise(bearing*53.)*.10;
          float plateau=smoothstep(.41,.49,hills)*.036+smoothstep(.57,.61,hills)*.023;
          float crest=range==1. ? .035+.15*hills : .018+.04*hills+plateau;
          vec3 tint=range==1. ? vec3(.51,.63,.77) : vec3(.83,.55,.44);
          float mask=(1.-smoothstep(crest-.002,crest+.002,h))*smoothstep(.0,.045,h);
          sky=mix(sky,horizon*tint,mask*(range==1. ? .67 : .76));
        }
        gl_FragColor=vec4(sky,1.);
        #include <colorspace_fragment>
      }`
  });
  const mesh=new T.Mesh(new T.SphereGeometry(255,32,16),material);
  mesh.frustumCulled=false;
  mesh.renderOrder=-10;
  return mesh;
}

// Batch repeated shapes by geometry and material. Only the parent tiles move.
function grassClump() {
  const geo=new T.BufferGeometry();
  const positions=[];
  for(let i=0;i<5;i++){
    const angle=i*2.4;
    const x=Math.sin(angle), z=Math.cos(angle);
    const width=.12;
    const height=i===0?1:.58+.12*(i%3);
    const tip=i===0?0:.56;
    const a=[.21*x-width*z,-.5,.21*z+width*x];
    const b=[.21*x+width*z,-.5,.21*z-width*x];
    const c=[tip*x,height-.5,tip*z];
    positions.push(...a,...b,...c,...b,...a,...c);
  }
  geo.setAttribute('position',new T.Float32BufferAttribute(positions,3));
  geo.computeVertexNormals();
  return geo;
}

function sandstone(){
  const g=new T.CylinderGeometry(.47,.5,1,16);
  const pos=g.attributes.position;
  for(let i=0;i<pos.count;i++){
    const x=pos.getX(i),z=pos.getZ(i);
    if(!x&&!z)continue;
    const a=Math.atan2(z,x);
    const scale=1+.13*Math.sin(5*a)+.09*Math.cos(7*a);
    pos.setX(i,x*scale);
    pos.setZ(i,z*scale);
  }
  const rock=g.toNonIndexed();
  rock.computeVertexNormals();
  return rock;
}

function batch(parent,kind) {
  const shapes={
    pine:new T.ConeGeometry(.5,1,8),stratum:sandstone(),
    box:new T.BoxGeometry(), round:new T.CylinderGeometry(.5,.5,1,12),
    leaf:new T.DodecahedronGeometry(.5), tuft:grassClump(),
    ball:new T.SphereGeometry(.5,12,8)
  };
  const groups=new Map();
  const helper=new T.Object3D();
  const material=new T.MeshLambertMaterial();
  function shape(type,color,x,y,z,w,h,d,rz=0,rx=0,ry=0) {
    // Continuous longitudinal members need intermediate stations.
    if(type==='box' && w>5 && !ry && !rx && (!kind || w>18)){
      const rail=!kind&&w===48;
      const segments=Math.ceil(w/(rail?.25:kind?2:.5));
      const obj=new T.Mesh(new T.BoxGeometry(w,h,d,segments),new T.MeshLambertMaterial({color}));
      obj.name=rail?(y>0?'ContactWire':y>-.05?'RailHead':'RailWeb'):'Ribbon';
      obj.position.set(x,y,z);obj.rotation.z=rz;obj.receiveShadow=true;
      parent.add(obj);return;
    }
    helper.position.set(x,y,z);
    helper.scale.set(w,h,d);
    helper.rotation.set(rx,ry,rz);
    helper.updateMatrix();
    if (!groups.has(type)) groups.set(type,[]);
    groups.get(type).push([helper.matrix.clone(),new T.Color(color)]);
  }
  function finish(){
    for (const [type,items] of groups) {
      const surface=kind && kind!=='plains'?material.clone():material;
      const mesh=new T.InstancedMesh(shapes[type],surface,items.length);
      items.forEach(([matrix,color],i)=>{
        mesh.setMatrixAt(i,matrix);
        mesh.setColorAt(i,color);
      });
      mesh.receiveShadow=true;
      // Preserve a clear sightline when orbiting behind foreground vegetation.
      if(kind && kind!=='plains' && !['box','tuft'].includes(type)){
        surface.onBeforeCompile=shader=>{
          const project=T.ShaderChunk.project_vertex.replace(
            'mvPosition = instanceMatrix * mvPosition;',`
            mvPosition = instanceMatrix * mvPosition;
            float z = instanceMatrix[3].z;
            float sameSide = smoothstep(2.,10.,sign(z)*cameraPosition.z);
            float inFront = smoothstep(abs(z)-7.,abs(z)+1.,abs(cameraPosition.z));
            float clearance = smoothstep(8.,10.,abs(z));
            mvPosition.y = mix(mvPosition.y,min(mvPosition.y,0.45*(mvPosition.y+.68)/max(1.,instanceMatrix[3].y+1.)-.68),sameSide*inFront*clearance);
          `);
          shader.vertexShader=shader.vertexShader.replace('#include <project_vertex>',project);
        };
      }
      mesh.name=type;
      parent.add(mesh);
    }
  }
  return {shape,box:(...args)=>shape('box',...args),finish};
}

function makeScenery(random,kind) {
  const tile=new T.Group();
  const {shape,box,finish}=batch(tile,kind);
  const pick=colors=>colors[Math.floor(random()*colors.length)];
  const meadow=surfaceTexture(random,false,kind);
  const width=kind==='mountain'||kind==='desert'?584:528;
  meadow.repeat.set(20,width/12);
  const land=new T.Mesh(new T.PlaneGeometry(length,width,120,4),new T.MeshLambertMaterial({map:meadow}));
  land.rotation.x=-Math.PI/2;
  land.position.y=ground;
  land.receiveShadow=true;
  tile.add(land);

  const shadeCanvas=document.createElement('canvas');
  shadeCanvas.width=shadeCanvas.height=96;
  const ctx=shadeCanvas.getContext('2d');
  const fade=ctx.createRadialGradient(48,48,0,48,48,48);
  fade.addColorStop(0,'#192515bb');fade.addColorStop(.65,'#24361377');fade.addColorStop(1,'#25362000');
  ctx.fillStyle=fade;ctx.fillRect(0,0,96,96);
  const shadows=[];
  function shade(x,z,w,d) {
    shadows.push(new T.Matrix4().makeScale(w,1,d).setPosition(x,ground+.038,z));
  }
  function tree(x,z,h) {
    const w=h*(.52+random()*.4);
    const leaf=pick([0x5f803d,0x748939,0x4b713e,0x7f943f,0x426747,0x9a9a37]);
    shade(x-h*.2,z-h*.16,w*1.65,w*1.25);
    shape('round',0x675038,x,ground+h*.26,z,h*.067,h*.56,h*.067);
    for (let j=0;j<5;j++) {
      const a=j*1.57+random()*.45;
      const r=j===4?0:w*.25;
      const s=w*(.58+random()*.23);
      const tint=new T.Color(leaf).multiplyScalar(j===4?1.28:.77+random()*.33);
      shape('leaf',tint,x+r*Math.cos(a),ground+h*(j===4?.81:.58+random()*.1),
        z+r*Math.sin(a),s,h*.53,s,random()*.7,random(),a);
    }
  }
  function barn(x,z) {
    const cream=0xffedcb, red=0xaa4131;
    shade(x-2,z-2,26,17);
    box(red,x,ground+2.4,z,14,4.8,8);
    for (const side of [-1,1]) {
      box(0x3a4851,x,ground+6,z+side*2.1,14.9,.23,5.11,0,side*.54);
      box(cream,x,ground+4.65,z+side*4.11,14.6,.22,.18);
      for (let j=-6;j<=6;j+=3) {
        box(cream,x+j,ground+2.3,z+side*4.03,.14,4.6,.13);
        if (j!==0) box(0x384143,x+j*.87,ground+3.45,z+side*4.09,.85,.85,.08);
      }
      box(cream,x,ground+1.99,z+side*4.13,4.38,3.98,.12);
      box(0x812e25,x,ground+1.94,z+side*4.22,4,3.8,.1);
      for(const sign of [-1,1])box(cream,x,ground+1.93,z+side*4.29,5.4,.12,.08,sign*.75);
      for(let j=0;j<12;j++)box(red,x+side*6.94,ground+4.88+j*.2,z,.14,.22,8-j*.66);
    }
    shape('round',0xc9bca0,x+9,ground+5,z-2,4,10,4);
    shape('ball',0x657779,x+9,ground+10,z-2,4.2,3.6,4.2);
    for(let j=1;j<=5;j++)shape('round',0x898981,x+9,ground+j*1.9,z-2,4.07,.08,4.07);
  }
  if(kind!=='plains'){
    populate({tile,kind,random,shape,box,shade,pick});
  }else{
    barn(-39,-40);
    barn(73,42);
    for(const side of [-1,1]) {
      for(let i=0;i<8;i++) {
        const x=-105+i*30;
        const z=side*(32+random()*3);
        const field=pick([0xc9aa50,0xb9b44d,0xb59b4d,0x8d9a41,0xbec45f]);
        box(field,x,ground+.008,z,29,.02,26);
        for(let j=0;j<24;j++)box(new T.Color(field).multiplyScalar(.82),x-13.8+j*1.2,ground+.024,z,.38,.01,25.8);
        if(i%3===0)for(let j=0;j<6;j++){
          const bx=x-12+random()*24,bz=z-8+random()*16;
          if(side>0 && Math.abs(bx-73)<13 && Math.abs(bz-42)<7)continue;
          shape('round',0xd6b363,bx,ground+.72,bz,1.5,1.55,1.5,Math.PI/2);
          shade(bx-.4,bz,2.7,2.1);
        }
        for(let j=0;j<3;j++)tree(x+random()*26-13,side*(47+random()*12),5+random()*7);
      }
      for(let j=0;j<26;j++){
        const x=random()*length-length/2;
        if(Math.abs(x)<19 || (side<0 && x>-54 && x<0))continue;
        tree(x,side*(17+random()*4),3.7+random()*5.5);
      }
      for(let j=0;j<90;j++){
        const x=random()*length-length/2;
        const h=1+random()*3;
        shape('leaf',pick([0x647d36,0x4e6f39,0x849441]),x,ground+h*.28,side*(56+random()*9),h*2,h,h*2);
      }
      for (let j=0;j<17;j++){
        const x=-120+j*14.5;
        shape('ball',pick([0x688466,0x52785b,0x708b67]),x,-3,side*(115+random()*39),
          64+random()*70,16+random()*25,65+random()*24);
      }
      // Low timber fence and hedgerow, set back from the track.
      for(let j=0;j<80;j++){
        const x=j*3-120,z=side*(side>0?14:12);
        box(0x78674f,x,ground+.61,z,.14,1.22,.14);
        for(const h of [.45,.96])box(0x9e8764,x+1.5,ground+h,z,3,.13,.09);
        if(random()<.44){
          const size=.5+random();
          shade(x,z,2.8,1.5);
          shape('leaf',pick([0x738334,0x7e983c,0x526c35]),x,ground+.3,z+side*.52,2*size,size,size);
        }
      }
    }
    for(const [x,z,h] of [[-13,-22,8],[-17,-23,6],[14,-19,6.7],[22,16,7],[-24,16,6]])tree(x,z,h);
  }
  const shadow=new T.InstancedMesh(new T.PlaneGeometry().rotateX(-Math.PI/2),
    new T.MeshBasicMaterial({map:new T.CanvasTexture(shadeCanvas),transparent:true,depthWrite:false}),shadows.length);
  shadows.forEach((matrix,i)=>shadow.setMatrixAt(i,matrix));
  tile.add(shadow);
  finish();
  return tile;
}

function makeTrack(random,kind) {
  const tile=new T.Group();
  const {box,shape,finish}=batch(tile);
  const ballast=surfaceTexture(random,true);
  ballast.repeat.set(12,1);
  const mat=new T.MeshLambertMaterial({map:ballast});
  const profile=[[-2.77,ground-.01],[-1.64,-.292],[1.64,-.292],[2.77,ground-.01]];
  for (let j=0;j<3;j++) {
    const [z,y]=profile[j], [z2,y2]=profile[j+1];
    const slope=new T.Mesh(new T.PlaneGeometry(span,Math.hypot(z2-z,y2-y),96),mat);
    slope.rotation.x=-Math.PI/2-Math.atan2(y2-y,z2-z);
    slope.position.set(0,(y+y2)/2,(z+z2)/2);
    slope.receiveShadow=true;
    tile.add(slope);
  }
  for (const s of [-1,1]) {
    const z=s*.7525;
    box(0x57433a,0,-.161,z,span,.035,.15);
    box(0x644f42,0,-.096,z,span,.127,.039);
    box(0xaba9a1,0,-.023,z,span,.046,.07);
    for(let j=0;j<80;j++){
      const x=-24+j*.6;
      if(s===1)box(new T.Color(0x604b3b).multiplyScalar(.64+random()*.5),x,-.231,0,.241,.13,2.65);
      box(0x403b36,x,-.16,z,.17,.048,.32);
      for(const offset of [-.108,.108])box(0x797168,x,-.12,z+offset,.055,.06,.051);
    }
    for(let j=0;j<(kind==='desert'?225:1050);j++){
      const x=random()*48-24, z=s*(2.68+random()**2*5.1);
      const h=.12+random()*.34;
      const color=kind==='desert'?[0xb18946,0xd69c50,0xac994e][j%3]:
        kind==='forest'?[0x406134,0x7b992e,0x556c2e][j%3]:[0x778331,0x929833,0xb4ae4e,0xc3ad49,0x65763c][j%5];
      shape('tuft',color,x,ground+h*.38,z,h*1.2,h,h*.96,random()*.4-.2,0,random()*3);
      if(j%11===0)shape('leaf',j%22?0xf3d386:0xf6e5c2,x,ground+h*.86,z,.082,.066,.082);
    }
  }
  finish();
  return tile;
}

function makeCatenary() {
  const group=new T.Group();
  const {box,shape,finish}=batch(group);
  const steel=0x4c5a59,wire=0x343537;
  const x=-24,z=-3.6;
  box(0x938d82,x,-.26,z,.65,.84,.65);
  for(const dx of [-.11,.11])box(steel,x+dx,4,z,.055,8.3,.26);
  box(steel,x,4,z,.2,8.3,.04);
  box(steel,x,7.74,-1.55,.115,.113,4.36);
  box(steel,x,6.9,-2.18,.082,.09,3.25,0,-.53);
  box(steel,x,6.515,-1.48,.055,.055,3.04);
  for(let j=0;j<5;j++)shape('round',0x6b4636,x,7.62-j*.081,0,.23,.05,.23);
  const contact=6.492;
  box(wire,0,contact,0,span,.026,.026);
  const height=t=>7.27-1.92*t*(1-t);
  for(let i=0;i<8;i++){
    const a=height(i/8),b=height((i+1)/8);
    box(wire,x+i*6+3,(a+b)/2,0,Math.hypot(6,b-a),.025,.025,Math.atan2(b-a,6));
    box(wire,x+i*6,(a+contact)/2,0,.016,a-contact,.016);
  }
  finish();
  return group;
}

export function createLandscape(scene,kind,side=0,radius=320) {
  const path=route(radius,side);
  const random=randomSource();
  const root=new T.Group();
  root.name=kind==='plains'?'Plains':kind;
  scene.add(root);
  const sky=skyDome(kind);
  root.add(sky);
  // A soft contact shadow stays with the vehicle while the bed scrolls.
  const shadowCanvas=document.createElement('canvas');
  shadowCanvas.width=512;
  shadowCanvas.height=128;
  const ctx=shadowCanvas.getContext('2d');
  ctx.filter='blur(13px)';
  ctx.fillStyle='#1e1712';
  ctx.fillRect(29,30,454,68);
  const occlusion=new T.Mesh(new T.PlaneGeometry(25.6,5.5),
    new T.MeshBasicMaterial({map:new T.CanvasTexture(shadowCanvas),transparent:true,
      opacity:.69,depthWrite:false}));
  occlusion.rotation.x=-Math.PI/2;
  occlusion.position.y=-.125;
  root.add(occlusion);
  const layer=(source,period,count,name)=>{
    if(side)return curveLayer(root,path,source,period,name,wide);
    const tiles=[];
    for(let i=-count;i<=count;i++){
      const item=i===0?source:source.clone();
      item.name=name+i;
      root.add(item);
      tiles.push(item);
    }
    return m=>{
      const phase=m-period*Math.floor(m/period+.5);
      tiles.forEach((tile,i)=>tile.position.x=(i-count)*period-phase);
    };
  };
  const wide=kind==='mountain'||kind==='desert';
  const landscape=layer(makeScenery(random,kind),length,wide?2:1,'Landscape');
  const track=layer(makeTrack(random,kind),span,wide?8:6,'Track');
  const wires=layer(makeCatenary(),span,wide?8:6,'Wire');
  const poles=root.children.filter(o=>o.name.startsWith('Wire'));
  const fog=new T.Fog(haze,22,161);
  function move(m){
    landscape(m);
    track(m);
    wires(m);
  }
  function setWires(on,config) {
    // Both supplied rigs share the same 133 mm shoe stack above the pivot.
    const p=config.pantograph;
    const angle=p&&p.minAngle+(p.maxAngle-p.minAngle)*config.default.pantoB;
    const top=!p?6.479:p.z+2*p.length*Math.sin(angle)+.133;
    for(const o of poles){
      o.visible=on;
      o.position.y=top+.013-6.492;
    }
  }
  function setSky(time,style){
    const u=sky.material.uniforms;
    u.horizon.value.set(time.horizon);
    if(kind==='desert')u.horizon.value.multiply(new T.Color(1.08,.85,.69));
    u.zenith.value.set(time.sky);
    u.cloudTint.value.set(time.cloud);
    u.night.value=time.label==='夜晚'?1:0;
    fog.color.copy(u.horizon.value);
    fog.near=style==='scale'?36:kind==='plains'?22:32;
    fog.far=(wide?282:161)-(style==='scale'?10:0);
  }
  function dispose(){
    scene.remove(root);
    const resources=new Set();
    root.traverse(o=>{
      if(!o.isMesh)return;
      if(o.isInstancedMesh)o.dispose();
      resources.add(o.geometry);
      resources.add(o.material);
      if(o.material.map)resources.add(o.material.map);
    });
    for(const item of resources)item.dispose();
  }
  return {kind,side,radius,path,root,fog,move,setWires,setSky,dispose};
}
