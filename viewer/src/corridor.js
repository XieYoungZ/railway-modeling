import * as T from 'three';
import {local} from './path.js';
// Each reusable tile is baked once around its own tangent. Long surfaces are
// swept, short rigid instances (sleepers, poles, trees) keep their proportions.
export function bake(source,path,s){
  const line=local(path,s),tile=new T.Group(),M=new T.Matrix4(),R=new T.Matrix4();
  for(const old of source.children){
    const o=old.clone();
    if(o.isInstancedMesh){
      for(let i=0;i<o.count;i++){
        o.getMatrixAt(i,M);
        const e=M.elements,p=line(e[12],e[14]);
        M.premultiply(R.makeRotationY(p.a)).setPosition(p.x,e[13],p.z);
        o.setMatrixAt(i,M);
      }
      o.instanceMatrix.needsUpdate=true;o.boundingBox=null;o.boundingSphere=null;
    }else{
      o.updateMatrix();
      const g=o.geometry=old.geometry.clone().applyMatrix4(o.matrix);
      const pos=g.attributes.position,n=g.attributes.normal;
      for(let i=0;i<pos.count;i++){
        const q=line(pos.getX(i),pos.getZ(i));
        pos.setXYZ(i,q.x,pos.getY(i),q.z);
        if(n){
          const x=n.getX(i),z=n.getZ(i),c=Math.cos(q.a),s=Math.sin(q.a);
          n.setXYZ(i,c*x+s*z,n.getY(i),c*z-s*x);
        }
      }
      o.position.set(0,0,0);o.quaternion.identity();o.scale.setScalar(1);o.updateMatrix();
      g.computeBoundingSphere();
    }
    tile.add(o);
  }
  return tile;
}
export function curveLayer(root,path,source,period,name,wide){
  const count=period===240?4:wide?20:10;
  const cycle=480/period,templates=[],tiles=[];
  for(let i=0;i<count;i++){
    const j=i%cycle;
    const o=i<cycle?bake(source,path,i*period):templates[j].clone();
    templates.push(o);tiles.push(o);o.name=name+i;root.add(o);
  }
  // Dispose the original instance allocations. Shared materials and short
  // instance geometries are released with the active scene.
  for(const o of source.children)if(o.isInstancedMesh)o.dispose();else o.geometry.dispose();
  return m=>{
    const line=local(path,m),length=count*period;
    for(let i=0;i<count;i++){
      const o=tiles[i],u=i*period-m,d=u-length*Math.floor(u/length+.5),q=line(d);
      o.position.x=q.x;o.position.z=q.z;o.rotation.y=q.a;
      o.userData.chainage=d;
    }
  }
}
