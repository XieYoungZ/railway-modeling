// Rest coordinates are in vehicle metres. The fourth component is the
// normal's vertical projection before articulation and wheel rotation.
const masks=`
varying vec4 vWearRest;
uniform vec4 wearGain;
uniform vec4 wearRegion;
uniform float wearSeed;
uniform int wearInspect;

float wearHash(vec3 v){
  vec3 q=fract(v*vec3(.1031,.11369,.13787));
  q+=dot(q,q.yzx+19.19);
  return fract((q.x+q.y)*q.z);
}
float wearNoise(vec3 p){
  vec3 i=floor(p),f=fract(p);
  f=f*f*(3.-2.*f);
  vec3 x=vec3(1.,0.,0.),y=x.yxz,z=x.zyx;
  return mix(
    mix(mix(wearHash(i),wearHash(i+x),f.x),mix(wearHash(i+y),wearHash(i+x+y),f.x),f.y),
    mix(mix(wearHash(i+z),wearHash(i+x+z),f.x),mix(wearHash(i+y+z),wearHash(i+x+y+z),f.x),f.y),f.z);
}
vec4 coverage(){
  vec3 p=vWearRest.xyz;
  vec3 q=p+vec3(mod(wearSeed,251.),floor(wearSeed/251.),mod(wearSeed,107.));
  float up=max(vWearRest.w,0.);
  float low=1.-smoothstep(.45,2.7,p.y);
  float exposure=smoothstep(1.4,4.5,p.y);
  float broad=wearNoise(q*1.42);
  float patches=wearNoise(q*5.8);
  float grain=mix(wearNoise(q*32.),.5,smoothstep(.013,.06,length(fwidth(p))));
  float streak=wearNoise(q*vec3(15.,1.35,15.));
  float sill=1.-smoothstep(.05,.38,abs(p.y-1.58));
  // Broken oxide patches with narrow runoff on exposed vertical panels.
  float corrosion=.32*broad+.36*patches+.32*grain;
  float bloom=smoothstep(.52,.68,corrosion+.066*low+.05*sill);
  float runoff=smoothstep(.65,.86,streak)*(.3+.7*patches)*(1.-up);
  float rust=max(bloom,runoff)*(.52+.42*low+.27*sill);

  // Ballast spray below the sill, settled powder above.
  float dust=(.075+.62*low+.49*up+.17*sill)*(.45+.48*broad+.29*grain+.15*patches);
  // Grease collects around axle height, with finer gravity-fed trails.
  float axle=1.-smoothstep(.08,.52,abs(p.y-.84));
  float pool=smoothstep(.34,.67,.54*patches+.26*broad+.20*grain+.1*axle);
  float oil=(.05+.56*low+.48*axle)*max(pool,.86*smoothstep(.48,.8,streak));
  float fade=(.08+.72*exposure+.36*up)*(.54+.47*broad+.09*patches);
  return clamp(vec4(rust,dust,oil,fade)*wearRegion*wearGain,0.,1.);
}
// Linear-space layering. Recover local oxide density independently of gain.
void applyResponse(vec4 w,inout vec3 albedo,inout float rough,inout float metal){
  float luminance=dot(albedo,vec3(.2126,.7152,.0722));
  albedo=mix(albedo,albedo*.75+vec3(luminance*.53+.075,luminance*.53+.081,luminance*.53+.067),w.a*.84);
  rough=mix(rough,.78,w.a*.76);
  float depth=smoothstep(.24,.84,w.r/max(.001,wearGain.r*wearRegion.r));
  vec3 oxide=mix(vec3(.37,.105,.021),vec3(.107,.024,.008),depth);
  albedo=mix(albedo,oxide,w.r);
  vec3 powder=mix(vec3(.165,.116,.076),vec3(.34,.265,.174),max(0.,vWearRest.w));
  albedo=mix(albedo,powder,w.g*.67);
  float deposit=1.-(1.-w.r)*(1.-w.g);
  rough=mix(rough,.96,deposit);
  metal*=1.-deposit;
  albedo=mix(albedo,albedo*vec3(.16,.103,.064)+vec3(.003,.0015,.0006),w.b);
  rough=mix(rough,.115,w.b);
  metal*=1.-.88*w.b;
}
vec3 maskColor(float value){
  vec3 low=vec3(.006,.016,.034);
  vec3 mid=vec3(.015,.49,.46);
  vec3 high=vec3(1.,.79,.21);
  return mix(mix(low,mid,smoothstep(0.,.45,value)),high,smoothstep(.36,.88,value));
}
`;

export function installMaskShader(material,uniforms,weights){
  material.customProgramCacheKey=()=>'railway-weather-v3';
  material.onBeforeCompile=shader=>{
    Object.assign(shader.uniforms,uniforms,{
      wearRegion:{value:weights}
    });
    shader.vertexShader='attribute vec4 wearRest; varying vec4 vWearRest;\n'+
      shader.vertexShader.replace('#include <begin_vertex>','#include <begin_vertex>\n vWearRest=wearRest;');
    shader.fragmentShader=masks+shader.fragmentShader
      .replace('#include <metalnessmap_fragment>',`#include <metalnessmap_fragment>
        vec4 w=coverage();
        applyResponse(w,diffuseColor.rgb,roughnessFactor,metalnessFactor);`)
      .replace('#include <opaque_fragment>',`
        if(wearInspect>=0)outgoingLight=maskColor(w[wearInspect])*(.65+.35*abs(normal.z));
        #include <opaque_fragment>`);
  };
}
