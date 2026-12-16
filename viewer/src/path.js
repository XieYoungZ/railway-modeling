// Arc length in metres. Positive heading turns +X toward -Z.
// A 480 m repeat has two 40 m tangents, cosine easements and two circular arcs.
const half=240,period=480,step=.125,N=period/step;
export const studioRadius=180;
export function circle(k){
  return {at(s){const a=k*s;return k?{x:Math.sin(a)/k,z:-2*Math.sin(a/2)**2/k,a,k}:{x:s,z:0,a:0,k:0}}}
}
export function route(radius,side){
  if(!side)return circle(0);
  const X=new Float64Array(N+1),Z=X.slice(),A=X.slice();
  function curvature(s){
    let u=s+120;
    const i=Math.floor(u/half);u-=i*half;
    const t=Math.min(1,Math.max(0,(Math.min(u,half-u)-20)/40));
    return side*(i%2?-1:1)*(.5-.5*Math.cos(Math.PI*t))/radius;
  }
  // Midpoint integration. The heading and curvature repeat, the position advances.
  for(let i=0;i<N;i++){
    const d=curvature((i+.5)*step)*step,angle=A[i]+d*.5;
    A[i+1]=A[i]+d;X[i+1]=X[i]+step*Math.cos(angle);Z[i+1]=Z[i]-step*Math.sin(angle);
  }
  function at(s){
    const lap=Math.floor(s/period),v=(s-lap*period)/step,i=Math.min(N-1,Math.floor(v)),t=v-i;
    return {x:lap*X[N]+X[i]+t*(X[i+1]-X[i]),z:lap*Z[N]+Z[i]+t*(Z[i+1]-Z[i]),a:A[i]+t*(A[i+1]-A[i]),k:curvature(s)}
  }
  return {at}
}
// Express the line in a train-fixed coordinate frame, including normal offset d.
export function local(path,m){
  const p=path.at(m),c=Math.cos(p.a),s=Math.sin(p.a);
  return (u,d=0)=>{
    const q=path.at(m+u),a=q.a-p.a,x=q.x-p.x,z=q.z-p.z;
    return {x:c*x-s*z+d*Math.sin(a),z:s*x+c*z+d*Math.cos(a),a,k:q.k}
  }
}
// Fit the two rigid driver frames about their shared hinge. Balance the mid-axle
// and end-axle errors, then fit each pilot chord in the parent frame.
export function align(ends,C,line){
  if(C.layout==='B-B')return fitBB(ends,C,line);
  let hinge=0;
  const poses=ends.map(({t,frame,pilot})=>{
    const f=t==='A'?1:-1, [l,m,r]=C.drivers.map(x=>line(f*x));
    const a=Math.atan2(f*(l.z-r.z),f*(r.x-l.x));
    hinge+=((l.z+2*m.z+r.z)/4+Math.tan(a)*(l.x+2*m.x+r.x)/4)*.5;
    return {f,frame,pilot,a}
  });
  for(const {f,frame,pilot,a} of poses){
    frame.rotation.y=a;frame.position.z=hinge;
    const [l,r]=C.pilots.map(d=>line(f*(C.pilotPivot+d)));
    const x=(l.x+r.x)/2,z=(l.z+r.z)/2-hinge;
    pilot.rotation.y=Math.atan2(f*(l.z-r.z),f*(r.x-l.x))-a;
    pilot.position.set(x*Math.cos(a)-z*Math.sin(a),0,x*Math.sin(a)+z*Math.cos(a));
  }
}

// Fit a rigid sill between two truck chord centres. Correct arc distances
// for chord shortening, then express each truck yaw relative to the sill.
function fitBB(ends,C,line){
  const chord=(a,b)=>Math.hypot(a.x-b.x,a.z-b.z);
  const angle=(a,b)=>Math.atan2(a.z-b.z,b.x-a.x);
  function truck(u){
    let h=C.halfBase;
    const a=line(u-h),b=line(u+h);
    h*=2*h/chord(a,b);
    const l=line(u-h),r=line(u+h);
    return {x:(l.x+r.x)/2,z:(l.z+r.z)/2,a:angle(l,r)};
  }
  let d=C.mainPivot;
  for(let i=0;i<2;i++)d*=2*C.mainPivot/chord(truck(-d),truck(d));
  const A=truck(d),B=truck(-d),yaw=angle(B,A),carrier=ends[0].carrier;
  carrier.position.set((A.x+B.x)/2,0,(A.z+B.z)/2);
  carrier.rotation.y=yaw;
  for(const e of ends)e.frame.rotation.y=(e.t==='A'?A:B).a-yaw;
}
