// Inline SVGs use the same 24-unit grid as the original toolbar.
export const symbols={
 cinema:"M2 5h20v14H2z M6 12h12M6 12l3-3m-3 3 3 3m9-3-3-3m3 3-3 3",
 side:'M2 7h17l3 5v4H2z M6 7v5h14 M5 18h3m8 0h3',
 top:'M8 3h8l2 4v10l-2 4H8l-2-4V7z M6 8h12M6 16h12',
 wheel:'M21 12a9 9 0 1 1-18 0 9 9 0 1 1 18 0 M12 3v18M3 12h18M6 6l12 12M18 6 6 18',
 hook:'M2 9h7l3-4h7l3 4-4 2-2-2h-2v6h2l2-2 4 2-3 4h-7l-3-4H2z',
 straight:'M9 22V3m6 19V3M6 7h12M6 13h12M6 19h12',
 left:'M10 22V14Q10 10 3 10M16 22V14Q16 4 3 4M7 2v11m0 4h12',
 right:'M14 22V14Q14 10 21 10M8 22V14Q8 4 21 4M17 2v11M5 17h12',
 back:'M21 12H3l6-6m-6 6 6 6',next:'M3 12h18l-6-6m6 6-6 6',
 wind:'M2 8h12a3 3 0 1 0-3-3M2 12h17a2 2 0 1 0-2-2M4 16h10a3 3 0 1 1-3 3',
 gauge:'M3 20V4M3 20h18M7 16v-4m5 4V6m5 10V9',
 bell:'M5 17h14l-2-4V9a5 5 0 0 0-10 0v4z M10 20h4M12 2v2',
 brake:'M18 12a6 6 0 1 1-12 0 6 6 0 1 1 12 0M5 5Q-1 12 5 19M19 5Q25 12 19 19M12 9v4m0 2v.1',
 bolt:'M14 2 4 14h7l-1 8 10-13h-7z',
 studio:'M3 19V5h18v14z M3 15h18M8 5l2 4H6zM16 5l2 4h-4z',
 layers:'M2 8l10-5 10 5-10 5zM2 12l10 5 10-5M2 16l10 5 10-5',
 palette:'M21 11Q21 3 12 3a9 9 0 1 0 0 18q4 0 2-4t4-3q3 0 3-3M7 10h.4M11 7h.4M16 8h.4M7 15h.4'
};
export function visuals(icon){
 const q=s=>document.querySelector(s);
 const add=(n,k)=>{if(n&&!n.querySelector('svg'))n.insertAdjacentHTML('afterbegin',icon(k))};
 const ids={chooseLocal:'import',clearAll:'reset',forward:'next',reverse:'back',straight:'straight',leftLine:'left',rightLine:'right',jawClose:'reset',detailView:'hook',detailA:'hook',detailB:'hook',zoomA:'hook',zoomB:'hook',overview:'cube',under:'layers',roofA:'panto',roofB:'panto',baseView:'focus',bridgeView:'focus',springView:'focus',hornA:'trumpet',hornB:'trumpet',normalLight:'reset',wearReset:'reset',wearMask:'layers',wearSurface:'cube'};
 for(const [id,k] of Object.entries(ids))add(q('#'+id),k);
 for(const [cam,k] of Object.entries({side:'side',front:'train',top:'top',wheel:'wheel',roof:'panto'}))add(q('[data-cam='+cam+']'),k);
 for(const [id,k] of Object.entries({engine:'bolt',rail:'track',space:'wind',advanced:'mix',layers:'layers'}))add(q('[data-fold='+id+']>summary'),k);
 for(const [id,k] of Object.entries({master:'speaker',drive:'bolt',brake:'brake',horn:'trumpet',bell:'bell',aux:'panto',roll:'wheel',wind:'wind',joint:'track',curve:'steer'})){
  const label=q('#'+id+'Volume').parentElement,span=document.createElement('span');
  span.append(label.firstChild);add(span,k);label.prepend(span);
 }
 const tips={
  '#mix > summary':'开启视窗右上角的扬声器后，按 H 鸣笛，按 B 切换响铃。',
  '#electricMix':'负载模拟只改变声音。双弓降下后电机停转，行驶时仍有齿轮声。',
  '#railModes':'接缝间距只改变轮轨节奏，轨道几何保持不变。',
  '#spatial':'开启后，距离和场景会改变音量和回声。','#auxVolume':'调节空压机和升降弓的音量。','#brakeVolume':'明显降低车速可听到制动声，拖到零可听到停车排气。',
  '#wear-master':'总强度与各分项共同决定做旧程度。调节这里可退出单层预览。',
  '#wearMask':'用颜色检查污迹强弱。再次点击退出遮罩。','[data-wear=mix]':'忽略总强度，预览四种效果的组合。',
  '#clay':'用中性灰查看车鼻曲面。灰模下暂停显示做旧。','#wire':'显示三角网格。关闭后恢复材质效果。',
  '#lineRadii':'最小半径决定弯道的紧密程度，单位为米。','#catenary':'接触网开启时，受电弓高度受接触线限制。',
  '#jawAngle':'调节当前端的钩舌开度。','#swingAngle':'向左右摆动车钩，单位为度。','#normalLight':'恢复正午、100% 亮度和中性色调。',
  '#lookAhead':'相机沿当前行驶方向观察线路。','#studio':'切换到摄影棚，在运动页手动调整曲率。',
  '[data-fold=performance]>summary':'静止时按需渲染，运行或旋转时可查看帧率。'
 };
 for(const [sel,msg] of Object.entries(tips)){
  const n=q(sel);for(const target of n.matches('button,input,summary')?[n]:n.querySelectorAll('input,button'))target.dataset.tip=msg;
 }
 for(const n of document.querySelectorAll('[data-wear][title]')){n.dataset.tip=n.title+'，再次点击退出。';n.removeAttribute('title')}
 const tip=document.createElement('div');tip.id='explain';tip.role='tooltip';tip.hidden=true;document.body.append(tip);
 let timer,anchor;
 function hide(){clearTimeout(timer);tip.hidden=true;anchor?.removeAttribute('aria-describedby');anchor=null}
 function show(e){
  const n=e.target.closest?.('[data-tip]');if(!n||n===anchor||e.pointerType==='touch')return;
  hide();anchor=n;
  timer=setTimeout(()=>{
    if(!n.getClientRects().length)return hide();
    n.setAttribute('aria-describedby','explain');tip.textContent=n.dataset.tip;tip.hidden=false;
    const r=n.getBoundingClientRect(),w=tip.offsetWidth,h=tip.offsetHeight;
    tip.style.left=Math.max(8,Math.min(innerWidth-w-8,r.left+(r.width-w)/2))+'px';
    tip.style.top=(r.top>h+12?r.top-h-8:r.bottom+8)+'px';
  },e.type==='focusin'?150:460)
 }
 document.addEventListener('pointerover',show);document.addEventListener('focusin',show);
 document.addEventListener('pointerout',e=>{if(anchor&&!anchor.contains(e.relatedTarget))hide()});
 for(const name of ['pointerdown','focusout','scroll','keydown'])document.addEventListener(name,hide,true);
 window.addEventListener('resize',hide)
}
