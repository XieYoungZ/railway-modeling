// Stable markup keys survive label changes and movement between tabs.
const key='railway.viewer.folds.v1';
const el=id=>document.getElementById(id);
const txt=id=>el(id).textContent;
const on=id=>el(id).classList.contains('active');
const choice=node=>node.querySelector('button.active')?.textContent.trim()||'';
const hints={
 fleet:()=>on('selectRS')?'RS-1 #1066':on('selectGG')?'GG1 #4935':on('selectRX')?'RX-00':'本地 GLB',
 import:()=> 'GLB',
 info:n=>n.querySelector('dd')?.textContent,
 speed:()=>txt('digits')+' km/h · '+(on('forward')?'前进':'倒退'),
 engine:()=> '鸣笛 '+txt('hornPercent')+' · 铃 '+txt('bellPercent'),
 rail:()=> '轮轨 '+txt('rollPercent'),
 space:()=>on('spatial')?'空间音效开':'空间音效关',
 advanced:n=>{
   const gap=n.querySelector('[data-rail].active');
   const spacing=gap?.dataset.rail==='custom'?el('gapRange').value+' m':gap?.textContent;
   const load=el('electricMix').hidden?'':n.querySelector('[data-drive].active')?.textContent;
   return [load,spacing].filter(Boolean).join(' · ');
 },
 ends:()=>(on('endB')?'B':'A')+' 端 · '+txt('jawValue'),
 bow:()=>'A '+txt('av')+' · B '+txt('bv'),
 lights:()=>on('autoLights')?'自动':'手动',
 scene:choice,field:()=>on('catenary')?'接触网开':'接触网关',
 bg:choice,platform:()=>el('shadow').disabled?'无轨':'阴影 '+txt('shadowOut'),
 style:n=>n.querySelector('button.active')?.firstChild.textContent,
 time:choice,light:()=>txt('brightnessOut')+' · '+txt('toneOut'),
 surface:choice,wear:()=>el('wearExit').hidden?txt('value-master'):txt('wearExit').split(' · ')[0],
 layers:n=>on('wire')||on('clay')?'已暂停':(n.querySelector('[data-wear].active')?.textContent||'')+(on('wearMask')?' · 遮罩':''),
 inspect:()=>[on('wire')?'线框':'',on('hide')?'隐藏车身':''].filter(Boolean).join(' · '),
 stats:n=>n.querySelector('dd')?.textContent+' tris',
 performance:()=>txt('perfFps')
};
export function setupFolds(){
 let state={};
 try{const saved=JSON.parse(localStorage.getItem(key));if(saved&&typeof saved==='object'&&!Array.isArray(saved))state=saved}catch{}
 const defaults=new Map();
 const save=()=>{try{localStorage.setItem(key,JSON.stringify(state))}catch{}};
 for(const d of document.querySelectorAll('details[data-fold]')){
   const id=d.dataset.fold,initial=d.open;
   defaults.set(d,initial);
   if(typeof state[id]==='boolean')d.open=state[id];
   // Observe only the open attribute, including keyboard and bulk changes.
   new MutationObserver(()=>{
     if(d.open===(state[id]??initial))return;
     state[id]=d.open;save();
   }).observe(d,{attributes:true,attributeFilter:['open']});
   const read=hints[id],head=d.firstElementChild,body=d.lastElementChild;
   const hint=head.querySelector('.hint');
   if(!read){hint?.remove();continue}
   const update=()=>{const value=read(body)||'';if(hint.textContent!==value)hint.textContent=value};
   new MutationObserver(update).observe(body,{childList:true,subtree:true,attributes:true,attributeFilter:['class','hidden','disabled']});
   body.addEventListener('input',update);
   update();
 }
 for(const page of document.querySelectorAll('article')){
   const bar=document.createElement('div');bar.className='foldTools';
   for(const open of [true,false]){
     const b=document.createElement('button');b.textContent=open?'全部展开':'全部收起';
     b.onclick=()=>{
       // Descendants inside closed details have no client rect. Filter by capability instead.
       for(const d of page.querySelectorAll('details.fold'))if(!d.closest('[hidden]'))d.open=open;
     };
     bar.append(b);
   }
   (page.id==='page1'?el('motionPanel'):page).prepend(bar);
 }
 return ()=>{state={};try{localStorage.removeItem(key)}catch{}for(const [d,v] of defaults)d.open=v};
}
