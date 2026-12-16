import * as T from 'three';

export const times={
  dawn:{label:'早晨',sky:0x80b7dd,horizon:0xffd7ad,cloud:0xffefdd,sun:0xffcd93,fill:0xabcfff,
    pos:[-17,8,9],power:[1.22,3.1,.86],beam:55},
  noon:{label:'正午',sky:0x57a5e5,horizon:0xe0edee,cloud:0xfffdf4,sun:0xfff5dd,fill:0xc4deff,
    pos:[10,19,9],power:[1.38,2.55,.83],beam:0},
  dusk:{label:'黄昏',sky:0x77679e,horizon:0xff9b67,cloud:0xffbd8c,sun:0xff9253,fill:0xb9bbff,
    pos:[19,6,-7],power:[1.05,3.6,.71],beam:240},
  night:{label:'夜晚',sky:0x08132f,horizon:0x334665,cloud:0x45577a,sun:0x9abfff,fill:0x8ca9ed,
    pos:[-8,15,12],power:[.35,.72,.45],beam:730}
};

export function lighting(scene) {
  const [ambient,key,rim]=scene.children.filter(o=>o.isLight);
  const canvas=document.createElement('canvas');
  canvas.width=canvas.height=96;
  const ctx=canvas.getContext('2d');
  const gradient=ctx.createRadialGradient(48,48,0,48,48,48);
  for(const [stop,alpha] of [[0,1],[.09,.87],[.24,.32],[.53,.082],[1,0]]){
    gradient.addColorStop(stop,'rgba(255,255,255,'+alpha+')');
  }
  ctx.fillStyle=gradient;
  ctx.fillRect(0,0,96,96);
  const flare=new T.CanvasTexture(canvas);
  const halos=Array.from({length:6},()=>{
    const sprite=new T.Sprite(new T.SpriteMaterial({map:flare,transparent:true,depthWrite:false,
      fog:false,blending:T.AdditiveBlending}));
    sprite.visible=false;
    scene.add(sprite);
    return sprite;
  });
  const finishes=new WeakMap();
  const beams=Array.from({length:2},()=>{
    const beam=new T.SpotLight(0xffe5b7,0,56,.29,.72,1.65);
    scene.add(beam,beam.target);
    return beam;
  });
  return (env,rig,state,onlyBeams=false)=>{
    if(!onlyBeams){
    const time=times[env.time];
    const warmth=env.tone/100;
    const tint=new T.Color(1+Math.min(0,warmth)*.42,1-.15*Math.abs(warmth),1-Math.max(0,warmth)*.5);
    key.position.set(...time.pos);
    rim.position.set(-time.pos[0],9,-time.pos[2]);
    ambient.groundColor.set(time.horizon).multiplyScalar(.66);
    const toy=env.style==='toy';
    [ambient,key,rim].forEach((lamp,i)=>{
      lamp.intensity=time.power[i]*env.brightness/100*(toy?[1.32,1.06,1.2][i]:1);
      lamp.color.set(i===1?time.sun:time.fill).multiply(tint);
    });
    // Always derive the finish from the loaded material, even after repeated style changes.
    if(rig.ends)rig.model.traverse(node=>{
      if(!node.isMesh || !node.material.isMeshStandardMaterial || state.clay)return;
      const m=node.material;
      if(!finishes.has(m))finishes.set(m,[m.metalness,m.roughness]);
      const [metal,rough]=finishes.get(m);
      m.metalness=toy ? .045 : metal;
      m.roughness=toy ? .28 : env.style==='scale'?Math.max(.44,rough):rough;
    });
    }
    const timeBeam=times[env.time];
    for(const sprite of halos)sprite.visible=false;
    beams.forEach((beam,i)=>{
      const end=rig.ends?.[i];
      beam.intensity=end?.mode==='white'&&!state.hide?timeBeam.beam:0;
      if(!end)return;
      const center=end.head.userData.center;
      if(center?.isVector3)end.head.localToWorld(beam.position.copy(center));else end.head.getWorldPosition(beam.position);
      const sign=i===0?1:-1;
      const red=end.mode==='red';
      const sources=red&&end.markerNodes.length?end.markerNodes:[end.head];
      if(end.mode!=='off'&&!state.hide&&!state.wire)sources.slice(0,3).forEach((source,j)=>{
        const halo=halos[i*3+j];
        if(center?.isVector3)halo.position.copy(beam.position);else source.getWorldPosition(halo.position);
        halo.position.x+=sign*.07;
        const diameter=(red ? .71 : 1.32)*(env.time==='night'?1.55:1);
        halo.scale.set(diameter,diameter,1);
        halo.material.color.set(red?0xff1204:0xffe5ae);
        halo.material.opacity=red ? .98 : .28+.66*timeBeam.beam/730;
        halo.visible=true;
      });
      beam.position.x+=sign*.12;
      beam.target.position.set(beam.position.x+sign*16,0,0);
    });
  };
}

// Use scene depth to keep the train in focus and soften distant scenery.
// The normal inspection path still uses the browser's native antialiasing.
export function createRenderer(renderer,scene,camera,orbit){
  const size=new T.Vector2();
  const target=new T.WebGLRenderTarget(1,1,{samples:2,depthTexture:new T.DepthTexture(1,1)});
  const pass=new T.Scene();
  const lens=new T.OrthographicCamera(-1,1,1,-1,0,1);
  const uniforms={
    frame:{value:target.texture},depthMap:{value:target.depthTexture},
    pixel:{value:new T.Vector2()},focus:{value:1},clip:{value:new T.Vector2()},toy:{value:false}
  };
  const shader=new T.ShaderMaterial({
    uniforms,depthTest:false,depthWrite:false,
    vertexShader:`varying vec2 v; void main(){v=uv;gl_Position=vec4(position.xy,0.,1.);}`,
    fragmentShader:`
    varying vec2 v;
    uniform sampler2D frame,depthMap;
    uniform vec2 pixel,clip;
    uniform float focus;
    uniform bool toy;
    float depth(vec2 uv){
      float z=texture2D(depthMap,uv).x;
      return clip.x*clip.y/(clip.y-z*(clip.y-clip.x));
    }
    void main(){
      float d=depth(v);
      vec4 col=texture2D(frame,v);
      if(toy){
        float edge=max(abs(depth(v+vec2(pixel.x,0.))-d),abs(depth(v+vec2(0.,pixel.y))-d));
        float lum=dot(col.rgb,vec3(.2126,.7152,.0722));
        col.rgb=mix(vec3(lum),col.rgb,1.48);
        col.rgb=pow(max(col.rgb,vec3(0.)),vec3(.88));
        col.rgb*=1.-.38*smoothstep(.035,.13,edge/max(d,1.));
      }else{
        float blur=smoothstep(.17,.85,abs(d-focus)/max(focus,2.));
        if(blur>.01){
          vec4 sum=col;
          float count=1.;
          for(int i=1;i<=16;i++){
            float a=float(i)*2.4;
            vec2 uv=v+pixel*vec2(cos(a),sin(a))*sqrt(float(i))*blur*1.55;
            float w=smoothstep(.01,.15,abs(depth(uv)-focus)/max(focus,2.));
            sum+=texture2D(frame,uv)*w;
            count+=w;
          }
          col=sum/count;
        }
        col.rgb*=vec3(1.055,1.,.92)*(1.-.56*dot(v-.5,v-.5));
      }
      gl_FragColor=col;
      #include <colorspace_fragment>
    }`
  });
  pass.add(new T.Mesh(new T.PlaneGeometry(2,2),shader));
  return style=>{
    if(style==='real'){renderer.render(scene,camera);return}
    renderer.getDrawingBufferSize(size);
    target.setSize(size.x,size.y);
    uniforms.pixel.value.set(1/size.x,1/size.y);
    uniforms.focus.value=camera.position.distanceTo(orbit.target);
    uniforms.clip.value.set(camera.near,camera.far);
    uniforms.toy.value=style==='toy';
    renderer.setRenderTarget(target);
    renderer.render(scene,camera);
    renderer.setRenderTarget(null);
    renderer.render(pass,lens);
  };
}
