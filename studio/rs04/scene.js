import * as T from 'three';
import { encodePhoto } from './formats.js';
import { GLTFLoader } from 'three/examples/jsm/loaders/GLTFLoader.js';
import { OrbitControls } from 'three/examples/jsm/controls/OrbitControls.js';
import { RectAreaLightUniformsLib } from 'three/examples/jsm/lights/RectAreaLightUniformsLib.js';
import profiles from './profiles.json';
import config from '../Studio.json';

// Blender +Z up to glTF +Y up. Preserve horizontal film gate across preview and export.
const xyz = ([x,y,z]) => new T.Vector3(x,z,-y);
const cam = config.camera;
const distance = xyz(cam.focus).sub(xyz(cam.position)).dot(xyz(cam.target).sub(xyz(cam.position)).normalize());
export const defaults = {
  lens:cam.lens_mm, aperture:cam.fstop, focus:distance, exposure:config.render.exposure,
  world:config.render.world,ambient:config.render.ambient, wallRough:config.backdrop.roughness,
  ...config.paint, gold:config.metals['Buff gold • study'][0], track:true, dof:true
};
const srgb = rgb => '#'+new T.Color(...rgb).getHexString();
defaults.wall=srgb(config.backdrop.color);
export const lights = Object.entries(config.lights).map(([label,[pos,aim,power,w,h,rgb]], i) => ({
  label, name:['主光','补光','轮廓光','长条光','背景光','车头光'][i],
  x:pos[0],y:pos[1],z:pos[2],aim,power,w,h,color:srgb(rgb),on:true
}));

// The aperture preview uses thin-lens circle of confusion in sensor millimetres.
// Scene depth stays in metres. Avoid blurring the focused subject into the backdrop.
const composite = new T.ShaderMaterial({
  uniforms: Object.fromEntries(['image','depth','near','far','lens','aperture','focus','width','enabled'].map(k=>[k,{value:null}])),
  vertexShader: 'varying vec2 v; void main(){ v=uv; gl_Position=vec4(position.xy,0.,1.); }',
  fragmentShader: `
    varying vec2 v;
    uniform sampler2D image,depth;
    uniform float near,far,lens,aperture,focus,width,enabled;
    float dist(vec2 uv){return near*far/(far-texture2D(depth,uv).r*(far-near));}
    void main(){
      float z=dist(v);
      float rad=min(max(18.,width*18./1920.),0.5*width/36.*lens*lens*abs(z-focus)/(aperture*z*max(1.,focus*1000.-lens)))*enabled;
      vec3 sum=texture2D(image,v).rgb;
      float count=1.;
      if(rad>.45){
        vec2 dir=vec2(0.,1.);
        for(int i=0;i<24;i++){
          dir=mat2(-.73737,.67549,-.67549,-.73737)*dir;
          vec2 q=v+dir*rad/vec2(textureSize(image,0))*sqrt((float(i)+.5)/24.);
          float wt=smoothstep(z*.85,z,dist(q));
          sum+=wt*texture2D(image,q).rgb; count+=wt;
        }
      }
      gl_FragColor=vec4(sum/count,1.);
      #include <tonemapping_fragment>
      #include <colorspace_fragment>
    }`
});
export async function studio(canvas){
  const renderer = new T.WebGLRenderer({canvas,alpha:false,preserveDrawingBuffer:true});
  renderer.toneMapping = T.AgXToneMapping;
  const scene = new T.Scene();
  const camera = new T.PerspectiveCamera(20,16/9,.12,300);
  const control = new OrbitControls(camera,canvas);
  control.minDistance=1.2; control.maxDistance=93; control.zoomSpeed=.75;
  control.minPolarAngle=.1; control.maxPolarAngle=Math.PI*.5+.08;
  const state={...defaults}, rig=lights.map(l=>({...l}));
  const loader=new GLTFLoader();
  const decode=text=>Uint8Array.from(atob(text),c=>c.charCodeAt(0)).buffer;
  const model=(await loader.parseAsync(decode(STAGE),'')).scene;
  scene.add(model);
  const cove=model.children.find(o=>o.material?.name==='RS Graphite');
  const track=model.children.filter(o=>o!==cove);
  let train,profile,id;
  const finishes=new Map(),extent={value:11.7};
  const mats = new Map();
  model.traverse(o=>{
    if(!o.isMesh)return;
    for(const m of [].concat(o.material))mats.set(m.name,m);
  });
  const floor=mats.get('RS Graphite');
  // Contact falloff from the fixed straight display track. Area lights do not cast ray-traced shadows.
  const contact={value:1};
  floor.onBeforeCompile = shader=>{
    shader.uniforms.rails = contact;shader.uniforms.halfBody=extent;
    shader.vertexShader='varying vec3 worldP;\n'+shader.vertexShader.replace('#include <worldpos_vertex>',
      '#include <worldpos_vertex>\nworldP=(modelMatrix*vec4(transformed,1.)).xyz;');
    shader.fragmentShader='varying vec3 worldP; uniform float rails,halfBody;\n'+shader.fragmentShader.replace('#include <opaque_fragment>',`
      float center=1.-smoothstep(.1,2.8,abs(worldP.z));
      float body=center*(1.-smoothstep(halfBody-1.9,halfBody+.9,abs(worldP.x)));
      float ties=(1.-smoothstep(.07,.26,abs(mod(worldP.x+.32,.64)-.32)))*(1.-smoothstep(1.32,1.5,abs(worldP.z)));
      outgoingLight *= (1.-.84*body)*(1.-.80*rails*ties*(1.-smoothstep(30.8,31.,abs(worldP.x))));
      #include <opaque_fragment>`);
  };
  // A single orthographic shadow pass approximates the key softbox on the fixed set.
  const caster = new T.DirectionalLight(0xffffff, 0);
  caster.position.set(4,22,6);
  caster.castShadow = true;
  Object.assign(caster.shadow.camera,{left:-15,right:15,top:10,bottom:-10,near:1,far:45});
  caster.shadow.camera.updateProjectionMatrix();
  caster.shadow.mapSize.set(2048,1536);
  caster.shadow.normalBias=.018;
  caster.shadow.bias=-.00013;
  renderer.shadowMap.enabled=true;
  renderer.shadowMap.type=T.PCFSoftShadowMap;
  renderer.shadowMap.autoUpdate=false;
  renderer.shadowMap.needsUpdate=true;
  model.traverse(o=>{
    if(!o.isMesh)return;
    o.castShadow=o.material!==floor;
    o.receiveShadow=true;
  });
  scene.add(caster);
  function shadow(m){
    const previous=m.onBeforeCompile;
    m.onBeforeCompile=(shader,r)=>{
      previous.call(m,shader,r);
      shader.fragmentShader=shader.fragmentShader
        .replace('#include <shadowmap_pars_fragment>', '#include <shadowmap_pars_fragment>\n#include <shadowmask_pars_fragment>')
        .replace('#include <opaque_fragment>', 'outgoingLight *= mix(.245,1.,getShadowMask());\n#include <opaque_fragment>');
    };
    m.customProgramCacheKey=()=>m===floor?'cove':'train';
  }
  mats.forEach(shadow);
  const fill = new T.HemisphereLight(0xffffff,0x91897f,1);
  scene.add(fill);
  RectAreaLightUniformsLib.init();
  const boxes=rig.map(()=>{const l=new T.RectAreaLight();scene.add(l);return l});
  const target=new T.WebGLRenderTarget(16,9,{
    type:renderer.extensions.has('EXT_color_buffer_float')?T.HalfFloatType:T.UnsignedByteType,
    depthTexture:new T.DepthTexture(16,9),samples:Math.min(4,renderer.capabilities.maxSamples)
  });
  const quad=new T.Mesh(new T.PlaneGeometry(2,2),composite);
  quad.frustumCulled=false;
  const screen=new T.OrthographicCamera(-1,1,1,-1,0,1);
  let request=0, moving=false, exporting=false;
  function draw(w,h,fullWidth=w){
    // Keep the sweep behind the train even when photographing its far side.
    cove.scale.z=camera.position.z<0?-1:1;
    if(canvas.width!==w||canvas.height!==h)renderer.setSize(w,h,false);
    target.setSize(w,h);
    renderer.setRenderTarget(target);
    renderer.render(scene,camera);
    renderer.setRenderTarget(null);
    const values={image:target.texture,depth:target.depthTexture,near:camera.near,far:camera.far,width:fullWidth,
      lens:state.lens,aperture:state.aperture,focus:state.focus,enabled:state.dof?1:0};
    for(const [k,v] of Object.entries(values))composite.uniforms[k].value=v;
    renderer.render(quad,screen);
  }
  function dirty(){
    if(!train||request||exporting)return;
    request=requestAnimationFrame(()=>{
      request=0;
      const w=Math.max(16,Math.min(moving?720:1920,Math.round(canvas.clientWidth*Math.min(devicePixelRatio,2))));
      draw(w,Math.round(w*9/16));
    });
  }
  function apply(){
    camera.fov=T.MathUtils.radToDeg(2*Math.atan(cam.sensor_mm/(2*camera.aspect*state.lens)));
    camera.updateProjectionMatrix();
    renderer.toneMappingExposure=2**state.exposure;
    fill.color.setRGB(...state.world);
    fill.intensity=state.ambient*3.8;
    floor.color.set(state.wall);
    floor.roughness=state.wallRough;
    scene.background=floor.color;
    if(track[0].visible!==state.track)renderer.shadowMap.needsUpdate=true;
    track.forEach(o=>o.visible=state.track);
    contact.value=Number(state.track);
    for(const name of profile.paint){
      const paint=finishes.get(name);
      if(!paint)continue;
      // Approximate lacquer in the area-light lobe, which lacks a separate coat pass in r173.
      paint.roughness=T.MathUtils.lerp(state.roughness,state.coat_roughness,.55*state.coat);
      paint.metalness=state.metallic;
      paint.clearcoat=state.coat;
      if(paint.isMeshPhysicalMaterial)paint.specularIntensity=.65+.65*state.coat;
      paint.clearcoatRoughness=state.coat_roughness;
    }
    const accent=finishes.get(profile.accent);
    if(accent)accent.metalness=state.gold;
    rig.forEach((l,i)=>{
      const light=boxes[i];
      light.color.set(l.color);
      light.width=l.w; light.height=l.h;
      light.intensity=l.on?l.power/(Math.PI*l.w*l.h)*.69:0;
      light.position.copy(xyz([l.x,l.y,l.z]));
      light.lookAt(xyz(l.aim));
    });
    dirty();
  }
  function position(i){
    const [,p,t,l,f]=profile.shots[i];
    camera.position.copy(xyz(p)); control.target.copy(xyz(t));
    state.lens=l; state.focus=f;
    control.update(); apply();
  }
  function pick(e){
    const rect=canvas.getBoundingClientRect(), ray=new T.Raycaster();
    ray.setFromCamera({x:2*(e.clientX-rect.left)/rect.width-1,y:1-2*(e.clientY-rect.top)/rect.height},camera);
    const hit=ray.intersectObject(model).find(h=>h.object.visible && h.object.parent.visible);
    return hit && -hit.point.applyMatrix4(camera.matrixWorldInverse).z;
  }
  async function capture(width,format,quality,signal,progress){
    const height=width*9/16;
    const grid=width>=3840?width/1920:1;
    const tw=width/grid, th=height/grid;
    // Render overlapping frusta. The halo covers the largest blur radius plus
    // texture filtering. Keep tile origins even for fragment-quad derivatives.
    const pad=grid===1?0:2+18*grid;
    const rw=tw+2*pad, rh=th+2*pad;
    const output=document.createElement('canvas');
    const gl=renderer.getContext();
    const previous=control.enabled;
    exporting=true;
    control.enabled=false;
    cancelAnimationFrame(request);
    request=0;
    try{
      output.width=width;
      output.height=height;
      const ctx=output.getContext('2d',{alpha:false,willReadFrequently:true});
      if(!ctx)throw new Error('Canvas unavailable');
      ctx.imageSmoothingEnabled=false;
      for(let row=0;row<grid;row++)for(let col=0;col<grid;col++){
        progress(row*grid+col,grid*grid);
        await new Promise(done=>setTimeout(done,25));
        signal.throwIfAborted();
        const x=tw*col,y=th*row;
        const left=Math.max(0,Math.min(width-rw,x-pad));
        const top=Math.max(0,Math.min(height-rh,y-pad));
        camera.setViewOffset(width,height,left,top,rw,rh);
        draw(rw,rh,width);
        if(gl.isContextLost()||gl.drawingBufferWidth!==rw||gl.drawingBufferHeight!==rh||
           gl.getError()!==gl.NO_ERROR)throw new Error('WebGL export buffer unavailable');
        ctx.drawImage(canvas,x-left,y-top,tw,th,x,y,tw,th);
      }
      progress(grid*grid,grid*grid);
      const file=await encodePhoto(output,format,quality);
      signal.throwIfAborted();
      if(gl.isContextLost()||ctx.isContextLost?.())throw new Error('Export buffer lost');
      return file;
    }finally{
      output.width=output.height=0;
      camera.clearViewOffset();
      control.enabled=previous;
      exporting=false;
      dirty();
    }
  }
  async function select(key,external){
    const bytes=external?new Uint8Array(external).slice().buffer:decode(VEHICLES[key]);
    const manager=new T.LoadingManager();
    manager.setURLModifier(url=>{
      if(!/^(data:|blob:)/i.test(url))throw Error('只支持内嵌资源');
      return url;
    });
    const next=(await new GLTFLoader(manager).parseAsync(bytes,'')).scene;
    let spec=profiles[key];
    if(external){
      const bounds=new T.Box3().setFromObject(next);
      const size=bounds.getSize(new T.Vector3());
      const scale=19/Math.max(size.x,size.y*1.9,size.z);
      if(!Number.isFinite(scale))throw Error('无法确定模型范围');
      next.scale.setScalar(scale);
      const mid=bounds.getCenter(new T.Vector3());
      next.position.set(-mid.x*scale,-bounds.min.y*scale,-mid.z*scale);
      spec={label:'本地 GLB',short:'GLB',version:'Local',slug:'Local',paint:[],half:size.x*scale/2,
        shots:[['经典斜侧',[29,-31,10],[1,0,size.y*scale/2],60,40],['正侧全景',[0,-39,4],[0,0,size.y*scale/2],54,38],
          ['前端',[19,-10,5],[size.x*scale*.32,0,2],52,14],['底部',[6,-8,1],[4,0,1],50,7],['俯视',[0,-5,32],[0,0,2],48,28]]};
    }
    if(train){
      model.remove(train);
      const disposed=new Set();
      train.traverse(o=>{
        if(!o.isMesh)return;
        o.geometry.dispose();
        for(const m of [].concat(o.material)){
          if(disposed.has(m))continue;
          disposed.add(m);
          for(const v of Object.values(m))if(v?.isTexture)v.dispose();
          m.dispose();
        }
      });
    }
    id=key;profile=spec;train=next;
    model.add(train);
    extent.value=profile.half;
    finishes.clear();
    train.traverse(o=>{
      if(o.isLight)o.visible=false;
      if(!o.isMesh)return;
      o.castShadow=o.receiveShadow=true;
      for(const m of [].concat(o.material)){
        if(finishes.get(m.name)!==m)shadow(m);
        finishes.set(m.name,m);
      }
    });
    renderer.shadowMap.needsUpdate=true;
    Object.assign(state,defaults,{gold:finishes.get(profile.accent)?.metalness??0});
    rig.forEach((l,i)=>Object.assign(l,lights[i]));
    position(0);
  }
  control.addEventListener('start',()=>{moving=true});
  control.addEventListener('end',()=>{moving=false;dirty()});
  control.addEventListener('change',()=>{
    if(camera.position.y<.06){
      control.target.y+=.06-camera.position.y;
      camera.position.y=.06;
    }
    dirty();
  });
  new ResizeObserver(dirty).observe(canvas);
  return {state,rig,apply,position,pick,capture,control,select,get id(){return id},get profile(){return profile}};
}
