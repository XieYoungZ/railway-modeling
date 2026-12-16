from pathlib import Path
import os
from playwright.sync_api import sync_playwright
base=Path(__file__).resolve().parent
with sync_playwright() as pw:
 b=pw.chromium.launch(executable_path=os.getenv('CHROME','/tmp/chromium'),args=['--no-sandbox','--enable-unsafe-swiftshader','--use-gl=angle','--use-angle=swiftshader'])
 p=b.new_page(viewport={'width':960,'height':640});p.context.set_offline(True)
 errs=[]
 p.on('pageerror',lambda e:errs.append(str(e)))
 p.add_init_script('window.requestAnimationFrame=f=>{window.frame=f;return 1};window.btn=id=>document.getElementById(id).click()')
 p.goto((base/'out/RailwayViewer_v0.8.5.html').as_uri())
 ev=p.evaluate
 p.wait_for_function('window.rx?.rig.tris===164342',polling=100,timeout=60000)
 ev("""()=>{
   btn('leftLine');btn('roofB');btn('bridgeView');btn('springView');btn('endA');btn('endB');btn('jawClose');
   btn('studio');rx.setPose({steer:-.81});btn('track');btn('plains');btn('studio');
   if(rx.snapshot().steer!==-.81||rx.bed.getObjectByName('RailHead').visible)throw Error('studio prefs');
   btn('track');btn('plains')
 }""")
 for land in ['plains','mountain','forest','desert']:
    values=ev("""k=>{
     btn(k);const scene=rx.rig.model.parent,root=scene.getObjectByName(k==='plains'?'Plains':k);
     btn('catenary');if(root.getObjectByName('Wire0').visible)throw Error('wires');btn('catenary');
     const v=root.position.clone(),M=root.matrix.clone();
     function points(m){
       rx.setPose({distance:m});root.updateMatrixWorld(true);
       let arr=[];
       for(const group of ['Landscape','Track','Wire']){
         const tiles=root.children.filter(o=>o.name.startsWith(group)&&Math.abs(o.userData.chainage)<(group==='Landscape'?250:90)).sort((a,b)=>a.userData.chainage-b.userData.chainage);
         for(const t of tiles)for(const o of t.children){
           if(o.isInstancedMesh){
             for(let i of [0,o.count-1]){
               o.getMatrixAt(i,M);M.premultiply(o.matrixWorld);arr.push(...M.elements)
             }
           }else{
             const pos=o.geometry.attributes.position;
             for(let i of [0,pos.count-1])arr.push(...o.localToWorld(v.fromBufferAttribute(pos,i)).toArray())
           }
         }
       }return arr
     }
     let err=0;
     for(const m of [-239.9,-120.01,-24.01,-.01,0,24,120,239.99,240,420.3]){
       const a=points(m),b=points(m+480);
       if(a.length!==b.length)throw Error('tile count');
       for(let i=0;i<a.length;i++)err=Math.max(err,Math.abs(a[i]-b[i]));
     }
     return err
    }""",land)
    print(land,'repeat max component error',values,flush=True)
    assert values<.0002
 ev("""btn('rightLine');document.querySelectorAll('[data-radius]')[1].click();btn('tab1')""")
 p.reload();p.wait_for_function("window.rx?.snapshot().side===-1&&rx.snapshot().radius===500&&rx.snapshot().scene==='desert'",polling=100)
 p.set_viewport_size({'width':390,'height':844})
 assert ev("document.body.scrollWidth<=390&&document.getElementById('lineTools').scrollWidth<=390")
 print('curve prefs, 390px width, studio toggle, cam controls PASS')
 assert not errs,errs
 b.close()
