import * as T from 'three';
import {installMaskShader} from './weatheringShader.js';

export const channels=['rust','dust','oil','fade'];
const defaults={master:0,rust:1,dust:1,oil:1,fade:1,seed:4935};
export function parameters(input,base=defaults){
  const result={...base};
  for(const key of Object.keys(defaults)){
    const n=input?.[key];
    if(!Number.isFinite(n))continue;
    result[key]=key==='seed'?T.MathUtils.clamp(Math.round(n),0,65535):T.MathUtils.clamp(n,0,1);
  }
  return result;
}

// Multipliers in the fixed RGBA order rust / dust / oil / fade.
const regions={
  paint:[.48,.70,.025,1],
  roof:[.62,.88,.07,.76],
  fittings:[.65,.72,.09,.23],
  chassis:[.87,1,.65,.15],
  running:[.55,.89,1,.08],
  coupler:[1,.86,.90,.09]
};
function regionFor(mesh,body){
  const m=mesh.material;
  const id=mesh.name.replace(/[^a-z0-9]/gi,'').toLowerCase();
  if(!m.isMeshStandardMaterial||m.transparent||mesh.isSkinnedMesh||mesh.isInstancedMesh||
     !mesh.geometry.attributes.normal||mesh.morphTargetInfluences)return null;
  if(/^(glass|windshield|lamp[ab]\d*$|markerglass|slash|datum|index|carbon|tread|gasket|insulator)/.test(id))return null;
  if(/lens|rubber|smoked glass/i.test(m.name))return null;
  if(body.parent?.name==='CNW1066'){
    if(/^(tyre|rubber|glass|lamp)/.test(id))return null;
    for(let n=mesh;n;n=n.parent){
      if(/^Coupler_[AB]$/.test(n.name))return 'coupler';
      if(/^Frame[AB]$/.test(n.name))return 'running';
    }
    if(/^(cab|hood|doors|board|sash|blades|radfins|sill)/.test(id))return 'paint';
    if(/^(roof|stack|exhaust|hatches|topgrille|horn|hinges)/.test(id))return 'roof';
  }
  if(/^(shank|tongue|guard|pinfoot|pincrown|knuckle|hingecheek|socket|hitch|buffer)/.test(id))return 'coupler';
  if(/^(gg1|keystone|lettering|numberboard|teststripe|endmark|mark\d*$|door\d*$|block|sill|hatch)/.test(id))return 'paint';
  if(/^(roof|airhorn|conduit|collector)/.test(id))return 'roof';
  if(/^(axle|bearing|journal|hub|spoke|disc|rim|spring|leaf)/.test(id))return 'running';
  for(let n=mesh.parent;n;n=n.parent){
    if(n.userData.radius_m>0)return 'running';
    if(/^Pantograph/.test(n.name))return 'roof';
    if(n===body)return 'fittings';
  }
  return 'chassis';
}

export function bindWeathering(rig){
  const entries=new Map();
  const variants=new Map();
  const counts={protected:0};
  const uniforms={
    wearGain:{value:new T.Vector4()},
    wearSeed:{value:0},
    wearInspect:{value:-1}
  };

  // Capture before the first pose or style override. One source geometry may
  // be instanced at many different rest positions in the exported GLB.
  rig.model.updateMatrixWorld(true);
  const inverse=rig.model.matrixWorld.clone().invert();
  rig.model.traverse(mesh=>{
    if(!mesh.isMesh)return;
    const region=regionFor(mesh,rig.body);
    if(!region){counts.protected++;return}
    counts[region]=(counts[region]||0)+1;
    const source=mesh.material;
    entries.set(mesh,{
      geometry:mesh.geometry,source,region,
      rest:inverse.clone().multiply(mesh.matrixWorld),
      metal:source.metalness,rough:source.roughness
    });
  });

  function prepare(entry){
    const {source,geometry,region,rest,metal,rough}=entry;
    const key=source.uuid+':'+region;
    if(!variants.has(key)){
      const material=source.clone();
      material.metalness=metal;
      material.roughness=rough;
      installMaskShader(material,uniforms,new T.Vector4(...regions[region]));
      variants.set(key,material);
    }
    entry.material=variants.get(key);
    const g=geometry.clone();
    const positions=g.attributes.position,normals=g.attributes.normal;
    const data=new Float32Array(positions.count*4);
    const normalMatrix=new T.Matrix3().getNormalMatrix(rest);
    const v=new T.Vector3();
    for(let i=0;i<positions.count;i++){
      v.fromBufferAttribute(positions,i).applyMatrix4(rest).toArray(data,4*i);
      data[4*i+3]=v.fromBufferAttribute(normals,i).applyNormalMatrix(normalMatrix).y;
    }
    g.setAttribute('wearRest',new T.BufferAttribute(data,4));
    entry.boundGeometry=g;
  }

  function apply(params,preview,blocked,showMasks=false){
    const index=channels.indexOf(preview);
    const inspect=preview!=='off';
    const master=inspect?1:params.master;
    const active=!blocked && master>0 && (index>=0 ? showMasks||params[preview]>0 : channels.some(k=>params[k]>0));
    uniforms.wearGain.value.set(...channels.map(k=>master*params[k]*Number(index<0 || preview===k)));
    uniforms.wearInspect.value=showMasks?index:-1;
    uniforms.wearSeed.value=params.seed;
    for(const [mesh,entry] of entries){
      if(!active){
        mesh.geometry=entry.geometry;
        continue;
      }
      if(!entry.boundGeometry)prepare(entry);
      mesh.geometry=entry.boundGeometry;
      mesh.material=entry.material;
      mesh.material.wireframe=false;
    }
  }
  function dispose(){
    for(const [mesh,entry] of entries){
      mesh.geometry=entry.geometry;
      mesh.material=entry.source;
      entry.boundGeometry?.dispose();
    }
    for(const material of variants.values())material.dispose();
    entries.clear();
    variants.clear();
  }
  return {apply,dispose,counts};
}
