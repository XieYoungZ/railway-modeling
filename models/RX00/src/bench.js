import * as T from 'three';
import C from './vehicle.json';
export function bench(scene){
  const mat=c=>new T.MeshStandardMaterial({color:c,metalness:.24,roughness:.52});
  const steel=mat(0x96a8b7),wood=mat(0x364553),base=mat(0x23303b);
  const grid=new T.GridHelper(120,120,0x566573,0x647582);
  grid.position.y=-.36;grid.material.transparent=true;grid.material.opacity=.23;grid.material.depthWrite=false;
  scene.add(grid);
  const plane=new T.Mesh(new T.PlaneGeometry(144,144),new T.ShadowMaterial({opacity:.53}));
  plane.rotation.x=-Math.PI/2;plane.position.y=-.354;plane.receiveShadow=true;scene.add(plane);
  const ties=new T.InstancedMesh(new T.BoxGeometry(.25,.15,2.67),wood,37);
  scene.add(ties);ties.receiveShadow=true;
  const rails=[];
  for(let s of [-1,1]){
    for(let [height,width,y,m] of [[.14,.065,-.095,base],[.054,.092,-.027,steel],[.025,.15,-.167,steel]]){
      let g=new T.BoxGeometry(29,width,height,104,1,1);
      g.rotateX(Math.PI/2);g.translate(0,y,s*(C.gauge/2+.034));
      let mesh=new T.Mesh(g,m);mesh.receiveShadow=true;scene.add(mesh);
      rails.push([g,g.attributes.position.array.slice()]);
    }
  }
  // Schematic rails follow the two frame tangents and the outboard pilot tangents.
  const pivot=C.pilotPivot;
  return function steer(a){
    const q=Math.cos(a)*pivot,d=Math.tan(a),h=Math.tan(a*pivot/C.mainPivot)-d;
    function offset(x){
      let u=Math.abs(x);
      if(u<1.6)u=.8+u*u/3.2;
      let k=Math.max(0,u-q+.65),extra=k<.65?h*k*k*(k-.65)/(.65*.65):h*(u-q);
      return C.mainPivot*Math.sin(a)-u*d-extra;
    }
    for(const [g,orig] of rails){
      const attr=g.attributes.position;
      for(let i=0;i<orig.length;i+=3)attr.array[i+2]=orig[i+2]+offset(orig[i]);
      attr.needsUpdate=true;
    }
    for(let i=-18;i<=18;i++){
      const x=i*.78,m=new T.Matrix4().makeRotationY(Math.atan((offset(x-.01)-offset(x+.01))*50));
      m.setPosition(x,-.253,offset(x));ties.setMatrixAt(i+18,m);
    }
    ties.instanceMatrix.needsUpdate=true;
  }
}
