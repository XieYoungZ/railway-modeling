import * as T from 'three';
import C from './vehicle.json';
export function bench(scene){
  const mat=c=>new T.MeshStandardMaterial({color:c,metalness:.24,roughness:.52});
  const steel=mat(0x96a8b7),wood=mat(0x364553),base=mat(0x23303b);
  const grid=new T.GridHelper(120,120,0x566573,0x647582);
  grid.position.y=-.36;grid.material.transparent=true;grid.material.opacity=.23;grid.material.depthWrite=false;
  grid.name='Grid';scene.add(grid);
  const plane=new T.Mesh(new T.PlaneGeometry(144,144),new T.ShadowMaterial({opacity:.53}));
  plane.rotation.x=-Math.PI/2;plane.position.y=-.354;plane.name='Shadows';plane.receiveShadow=true;scene.add(plane);
  const ties=new T.InstancedMesh(new T.BoxGeometry(.25,.15,2.67),wood,37);
  scene.add(ties);ties.receiveShadow=true;
  const rails=[];
  for(let s of [-1,1]){
    for(let [height,width,y,m] of [[.14,.065,-.095,base],[.054,.070,-.027,steel],[.025,.15,-.167,steel]]){
      let g=new T.BoxGeometry(29,width,height,232,1,1);
      g.rotateX(Math.PI/2);g.translate(0,y,s*(C.gauge/2+.035));
      let mesh=new T.Mesh(g,m);mesh.receiveShadow=true;scene.add(mesh);
      mesh.name=m===steel?"RailHead":"RailWeb";rails.push([g,g.attributes.position.array.slice(),g.attributes.normal.array.slice()]);
    }
  }
  ties.name='Sleepers';
  return function steer(line){
    for(const [g,orig,norm] of rails){
      const pos=g.attributes.position,n=g.attributes.normal;
      for(let i=0;i<orig.length;i+=3){
        const q=line(orig[i],orig[i+2]),c=Math.cos(q.a),s=Math.sin(q.a);
        pos.array[i]=q.x;pos.array[i+2]=q.z;
        n.array[i]=c*norm[i]+s*norm[i+2];n.array[i+2]=c*norm[i+2]-s*norm[i];
      }
      pos.needsUpdate=n.needsUpdate=true;g.computeBoundingSphere();
    }
    for(let i=-18;i<=18;i++){
      const p=line(i*.78);
      ties.setMatrixAt(i+18,new T.Matrix4().makeRotationY(p.a).setPosition(p.x,-.253,p.z));
    }
    ties.instanceMatrix.needsUpdate=true;ties.computeBoundingSphere();
  }
}
