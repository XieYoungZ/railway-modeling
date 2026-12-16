import {bridge} from './bridge.js';
import {snapshot,restore} from './preset.js';
import profiles from './profiles.json';
let shots;
import {studio, defaults, lights} from './scene.js';

const $=id=>document.getElementById(id);
const icons={
  train:'M5 17h14V6q0-3-7-3T5 6ZM5 10h14M12 4v6M8 14h.1M16 14h.1M8 17l-4 4M16 17l4 4M7 20h10',
  reset:'M4 4v6h6M4 10a8.5 8.5 0 1 1 2 8',
  down:'m7 10 5 5 5-5',
  download:'M12 3v12m-5-5 5 5 5-5M4 15v5h16v-5',
  grid:'M3 3h18v18H3zM9 3v18m6-18v18M3 9h18M3 15h18',
  frame:'M3 9V3h6M15 3h6v6M21 15v6h-6M9 21H3v-6M12 8v8m-4-4h8',
  expand:'M4 10V4h6m4 0h6v6m0 4v6h-6m-4 0H4v-6',
  shrink:'M4 9h5V4m6 0v5h5m0 6h-5v5m-6 0v-5H4',
  camera:'M3 7h4l2-3h6l2 3h4v13H3ZM16 13a4 4 0 1 1-8 0 4 4 0 1 1 8 0Z',
  film:'M3 4h18v16H3zM3 8h18M3 16h18M7 4v4m5-4v4m5-4v4M7 16v4m5-4v4m5-4v4',
  info:'M21 12a9 9 0 1 1-18 0 9 9 0 1 1 18 0ZM12 11v5M12 8h.01',
  sun:'M17 12a5 5 0 1 1-10 0 5 5 0 1 1 10 0ZM12 2v2m0 16v2M2 12h2m16 0h2M5 5l1.5 1.5m11 11L19 19M5 19l1.5-1.5m11-11L19 5',
  image:'M3 4h18v16H3ZM3 17l6-6 5 5 3-3 4 4M16 8a1 1 0 1 0 0 .01',
  cube:'m12 2 9 5v10l-9 5-9-5V7Zm0 20V12L3 7m9 5 9-5M7.5 4.5l9 5',
  aperture:'M22 12a10 10 0 1 1-20 0 10 10 0 1 1 20 0ZM14 2.3 8 12m13.7-2.5H10M20 18l-6-8.5M10 21.7 16 12m-13.7 2.5H14M4 6l6 8.5',
  focus:'M12 2v4m0 12v4M2 12h4m12 0h4M20 12a8 8 0 1 1-16 0 8 8 0 1 1 16 0ZM12 12h.01',
  levels:'M4 6h5m4 0h7M4 12h9m4 0h3M4 18h3m4 0h9M9 4h4v4H9ZM13 10h4v4h-4ZM7 16h4v4H7Z'
};
const icon=name=>'<i data-icon="'+name+'"></i>';
function decorate(scope){
  scope.querySelectorAll('i[data-icon]').forEach(el=>{
    el.innerHTML='<svg viewBox="0 0 24 24" aria-hidden="true"><path d="'+icons[el.dataset.icon]+'"/></svg>';
  });
}
let api, state, rig, selected=0, tab=0, light=0, picking=false, toastTimer, markTimer;
const panel=$('panel'), photo=$('photo');
const nav=document.querySelector('nav');
const tabs=[['camera','相机'],['sun','布光'],['image','背景'],['cube','材质']];
const pressed=(node,val)=>node.setAttribute('aria-pressed',String(val));
const active=(v)=>'aria-pressed="'+!!v+'"';
const clamp=(v,min,max)=>Math.max(min,Math.min(max,v));
function message(text){
  clearTimeout(toastTimer);
  $('toast').textContent=text;
  $('toast').hidden=false;
  toastTimer=setTimeout(()=>$('toast').hidden=true,2500);
}
function readout(){
  $('lensRead').textContent=state.lens+' mm';
  $('fRead').textContent=state.dof?'ƒ / '+state.aperture.toFixed(1):'全景深';
  $('focusRead').textContent=state.dof?state.focus.toFixed(1)+' m':'—';
  $('evRead').textContent=(state.exposure>0?'+':'')+state.exposure.toFixed(1)+' EV';
  [...$('shots').children].forEach((b,i)=>pressed(b,i===selected));
}
const title=(symbol,name,keys='')=>'<div class="title">'+icon(symbol)+name+'<div class="spacer"></div>'+
  (keys?'<button data-reset="'+keys+'" title="重置'+name+'" aria-label="重置'+name+'">'+icon('reset')+'</button>':'')+'</div>';
function field(key,name,min,max,step,unit=''){
  const props=' min="'+min+'" max="'+max+'" step="'+step+'"';
  return '<div class="field" data-field="'+key+'"><div class="row"><label for="'+key+'">'+name+'</label>'+
    '<div class="num"><input aria-label="'+name+'数值" type="number"'+props+'>'+unit+'</div></div>'+
    '<input type="range" id="'+key+'"'+props+'></div>';
}
const toggle=(key,label)=>'<label class="row">'+label+'<input type="checkbox" id="'+key+'"></label>';
const color=(key,label)=>'<label class="row">'+label+'<span class="color"><input type="color" id="'+key+'"><span></span></span></label>';
function drawPanel(){
  [...nav.children].forEach((b,i)=>pressed(b,i===tab));
  if(tab===0){
    panel.innerHTML='<section>'+title('camera','镜头参数','lens exposure')+
      field('lens','焦距',18,180,1,'mm')+field('exposure','曝光补偿',-3,3,.1,'EV')+'</section>'+
      '<section>'+title('aperture','景深与对焦','dof aperture focus')+toggle('dof','模拟景深')+
      '<div id="depth">'+field('aperture','光圈',1,22,.1,'ƒ')+field('focus','对焦距离',.5,120,.1,'m')+
      '<button class="wide" id="pick" '+active(picking)+'>'+icon('focus')+'<span>'+(picking?'请点选画面中的对焦点':'在画面中选取焦点')+'</span></button></div></section>';
  }else if(tab===1){
    panel.innerHTML='<section>'+title('sun','灯光阵列','rig')+
      '<div class="lights">'+rig.map((l,i)=>'<button title="'+l.label+'" data-light="'+i+'" '+active(i===light)+'><b></b>'+l.name+'</button>').join('')+'</div>'+
      toggle('on',rig[light].name+' · '+rig[light].label.slice(3))+field('power','功率',0,9000,10,'W')+color('color','灯光颜色')+'</section>'+
      '<section>'+title('levels','柔光箱位置与尺寸','box')+
      field('x','纵向 X',-35,35,.1,'m')+field('y','横向 Y',-30,30,.1,'m')+field('z','高度 Z',.1,30,.1,'m')+
      field('w','灯面宽度',.5,30,.1,'m')+field('h','灯面高度',.5,20,.1,'m')+'</section>';
  }else if(tab===2){
    const palette=[['石墨',defaults.wall],['浅灰','#b3b2af'],['沙岩','#957c68'],['酒红','#572831'],['深海','#12394c'],['松绿','#1b403a']];
    panel.innerHTML='<section>'+title('image','无缝背景','wall wallRough')+
      '<div class="colors">'+palette.map(([label,c])=>'<button style="background:'+c+'" data-wall="'+c+'" title="'+label+'" aria-label="'+label+'"></button>').join('')+'</div>'+
      color('wall','背景色')+field('wallRough','表面粗糙度',.05,1,.01)+'</section>'+
      '<section>'+title('sun','环境','ambient track')+field('ambient','环境光强度',0,1.5,.01)+toggle('track','显示摄影轨')+'</section>';
  }else{
    panel.innerHTML='<section>'+title('cube','车身漆面','roughness metallic coat coat_roughness')+
      '<div class="looks"><button data-finish="0">原版</button><button data-finish="1">哑光</button><button data-finish="2">高光</button></div>'+
      field('roughness','粗糙度',.05,1,.005)+field('metallic','金属度',0,1,.01)+field('coat','清漆强度',0,1,.01)+
      field('coat_roughness','清漆粗糙度',.05,1,.005)+'</section>'+
      '<section>'+title('levels',api.profile.accentLabel,'gold')+field('gold','金属度',0,1,.01)+'</section>';
  }
  decorate(panel);
  sync();
}
const paintKeys=['roughness','metallic','coat','coat_roughness'];
const finishes=[paintKeys.map(k=>defaults[k]),[.68,.06,.06,.5],[.16,.38,.92,.08]];
function sync(){
  const data=tab===1?rig[light]:state;
  for(const group of panel.querySelectorAll('[data-field]')){
    const range=group.querySelector('[type=range]'), num=group.querySelector('[type=number]');
    const v=data[group.dataset.field];
    range.value=v;
    num.value=Number(range.value).toFixed((range.step.split('.')[1]||'').length);
    range.style.setProperty('--p',100*(range.value-range.min)/(range.max-range.min)+'%');
  }
  for(const input of panel.querySelectorAll('[type=checkbox]'))input.checked=data[input.id];
  for(const input of panel.querySelectorAll('[type=color]')){
    input.value=data[input.id];
    input.nextElementSibling.textContent=input.value;
  }
  panel.querySelectorAll('[data-light]').forEach((btn,i)=>btn.firstChild.style.background=rig[i].on?rig[i].color:'#50545a');
  panel.querySelectorAll('[data-wall]').forEach(b=>pressed(b,b.dataset.wall===state.wall));
  panel.querySelectorAll('[data-finish]').forEach((b,i)=>pressed(b,paintKeys.every((k,j)=>Math.abs(finishes[i][j]-state[k])<1e-6)));
  if($('depth')){
    $('depth').classList.toggle('muted',!state.dof);
    $('depth').inert=!state.dof;
    pressed($('pick'),picking);
    $('pick').querySelector('span').textContent=picking?'请点选画面中的对焦点':'在画面中选取焦点';
  }
  readout();
}
function setPicker(value){
  picking=value;
  document.body.classList.toggle('picking',value);
  api.control.enabled=!value;
}
function adjust(el){
  const data=tab===1?rig[light]:state;
  if(el.type==='checkbox'){
    data[el.id]=el.checked;
    if(!state.dof)setPicker(false);
  }else if(el.type==='color') data[el.id]=el.value;
  else{
    const group=el.closest('[data-field]');
    if(!group)return;
    const range=group.querySelector('[type=range]');
    if(el.value===''){sync();return}
    range.value=el.value;
    data[group.dataset.field]=Number(range.value);
  }
  api.apply();sync();
}
panel.oninput=e=>{if(e.target.type!=='number')adjust(e.target)};
panel.onchange=e=>{if(e.target.type==='number')adjust(e.target)};
panel.onkeydown=e=>{if(e.key==='Enter')e.target.blur()};
panel.onclick=e=>{
  const b=e.target.closest('button');
  if(!b)return;
  const d=b.dataset;
  if(d.light!==undefined){light=Number(d.light);drawPanel();return}
  if(d.reset){
    if(d.reset==='rig')rig.forEach((l,i)=>Object.assign(l,lights[i]));
    else if(d.reset==='box')for(const k of ['x','y','z','w','h'])rig[light][k]=lights[light][k];
    else for(const k of d.reset.split(' ')){
      state[k]=k==='gold'&&api.id==='RX-00' ? .36 : k==='lens'?shots[selected][3]:k==='focus'?shots[selected][4]:defaults[k];
    }
    setPicker(false);
  }
  if(d.wall)state.wall=d.wall;
  if(d.finish!==undefined)paintKeys.forEach((k,i)=>state[k]=finishes[d.finish][i]);
  if(b.id==='pick')setPicker(!picking);
  api.apply();sync();
};
function shot(i){
  setPicker(false);selected=i;
  api.position(i);sync();
}
function toggleGrid(){
  const mask=document.querySelector('.thirds');
  mask.hidden=!mask.hidden;
  pressed($('grid'),!mask.hidden);
}
function expand(){
  const on=document.body.classList.toggle('immersive');
  pressed($('expand'),on);
  $('expand').innerHTML=icon(on?'shrink':'expand');
  $('expand').title=on?'退出沉浸取景 (Esc)':'沉浸取景 (F)';
  $('expand').setAttribute('aria-label',$('expand').title);
  decorate($('expand'));
}
async function setup(){
  state=api.state;rig=api.rig;
  nav.innerHTML=tabs.map(([key,label],i)=>'<button data-tab="'+i+'">'+icon(key)+label+'</button>').join('');
  nav.onclick=e=>{
    const b=e.target.closest('button');if(!b)return;
    setPicker(false);tab=Number(b.dataset.tab);drawPanel();panel.scrollTop=0;
  };
  $('shots').onclick=e=>{const b=e.target.closest('button');if(b)shot(Number(b.dataset.shot))};
  $('home').onclick=()=>shot(selected);
  $('expand').onclick=expand;
  $('grid').onclick=toggleGrid;
  $('resetAll').onclick=()=>{
    rig.forEach((l,i)=>Object.assign(l,lights[i]));
    Object.assign(state,defaults,{gold:api.id==='RX-00' ? .36 : .49});
    if(!document.querySelector('.thirds').hidden)toggleGrid();
    light=0;shot(0);drawPanel();message('已恢复 Studio 默认机位和参数');
  };
  let format='png';
  function showSettings(open){
    $('settings').hidden=!open;
    $('options').setAttribute('aria-expanded',String(open));
  }
  function syncOutput(){
    const name=format.toUpperCase();
    const w=Number($('resolution').value);
    const size=w===7680?'8K':w===3840?'4K':w*9/16+'p';
    $('outputText').textContent=size+' · '+name;
    $('options').setAttribute('aria-label','导出设置，'+name+'，'+w+' × '+w*9/16);
    $('export').setAttribute('aria-label','导出 '+name);
    $('export').querySelector('span').textContent='导出 '+name;
    $('renderTitle').textContent='导出 '+name;
    $('jpegSettings').hidden=format!=='jpeg';
    $('percent').textContent=$('quality').value+'%';
    $('quality').style.setProperty('--p',2*($('quality').value-50)+'%');
    $('formatHelp').textContent={
      png:'无损图片，适合保留原图细节。',
      jpeg:'画质越高，压缩越少。建议分享时使用 92%。',
      pdf:'16∶9 横版单页，无白边。内嵌 95% 画质的 JPEG，约 '+Math.round(w/12.8)+' ppi。'
    }[format];
    for(const b of $('formats').children)pressed(b,b.dataset.format===format);
  }
  $('options').onclick=()=>showSettings($('settings').hidden);
  $('formats').onclick=e=>{
    if(!e.target.dataset.format)return;
    format=e.target.dataset.format;
    syncOutput();
  };
  $('resolution').onchange=syncOutput;
  $('quality').oninput=syncOutput;
  document.addEventListener('pointerdown',e=>{
    if(!$('output').contains(e.target))showSettings(false);
  });
  $('output').addEventListener('focusout',e=>{
    if(e.relatedTarget&&!$('output').contains(e.relatedTarget))showSettings(false);
  });
  syncOutput();
  $('export').disabled=false;
  const modal=$('rendering');
  $('export').onclick=async()=>{
    if(modal.open)return;
    showSettings(false);
    const quality=Number($('quality').value)/100;
    const name=format.toUpperCase();
    const w=Number($('resolution').value),h=w*9/16;
    const job=new AbortController();
    const cancel=()=>{
      job.abort();
      $('cancel').disabled=true;
      $('progressText').textContent='正在取消…';
    };
    modal.oncancel=e=>{e.preventDefault();cancel()};
    $('cancel').onclick=cancel;
    $('cancel').disabled=false;
    $('dimensions').textContent=w+' × '+h;
    modal.showModal();
    try{
      const file=await api.capture(w,format,quality,job.signal,(n,total)=>{
        $('progress').max=total;
        $('progress').value=n;
        $('progressText').textContent=n===total?'正在编码 '+name+'…':'正在渲染 '+(n+1)+' / '+total;
      });
      const link=document.createElement('a');
      const url=URL.createObjectURL(file);
      link.href=url;
      link.download=api.profile.slug+'_'+(selected+1)+'_'+w+'x'+h+'.'+(format==='jpeg'?'jpg':format);
      link.click();
      setTimeout(()=>URL.revokeObjectURL(url),60000);
      message('已生成 '+name+' · '+w+' × '+h);
    }catch(err){
      if(job.signal.aborted)message('已取消导出');
      else{console.error(err);message('导出失败，请尝试较低分辨率')}
    }finally{modal.close()}
  };
  photo.onclick=e=>{
    if(!picking)return;
    const hit=api.pick(e);
    if(!hit){message('未命中物体，请重新选取');return}
    state.focus=clamp(hit,.5,120);
    const box=photo.getBoundingClientRect();
    const mark=$('focusmark');mark.hidden=false;
    mark.style.left=e.clientX-box.left+'px';mark.style.top=e.clientY-box.top+'px';
    clearTimeout(markTimer);markTimer=setTimeout(()=>mark.hidden=true,950);
    setPicker(false);api.apply();sync();
  };
  const cache=new Map();
  let localBytes,changing=false;
  function read(){
    return snapshot(api,selected,{width:Number($('resolution').value),format,quality:Number($('quality').value)});
  }
  const vehicle=$('vehicle');
  for(const [key,spec] of Object.entries(profiles))vehicle.add(new Option(spec.label,key));
  async function change(key,preset,bytes){
    if(changing||modal.open)throw Error('请等待当前操作完成');
    changing=true;
    const busy=$('busy');
    vehicle.disabled=$('preset').disabled=$('export').disabled=true;
    document.querySelector('main').inert=true;
    busy.hidden=false;
    try{
      setPicker(false);
      if(api.id!==key||bytes&&bytes!==localBytes){
        if(api.id&&api.id!=='local')cache.set(api.id,read());
        await api.select(key,bytes);
        if(bytes){
          localBytes=bytes;
          if(!vehicle.querySelector('[value=local]'))vehicle.add(new Option('本地 GLB','local'));
        }
        selected=light=0;
        preset??=cache.get(key);
      }
      vehicle.value=key;
      const p=api.profile;
      shots=p.shots;
      $('version').textContent=p.version;
      document.title='Railway Studio · '+p.label;
      photo.setAttribute('aria-label',p.label+' 三维取景器');
      $('shots').innerHTML=shots.map(([name],i)=>'<button data-shot="'+i+'" title="'+name+' ('+(i+1)+')">'+
        (key==='local'?'':'<img alt="" src="'+THUMBS[key][i]+'">')+'<span><em>0'+(i+1)+'</em>'+name+'</span></button>').join('');
      if(preset){
        restore(api,preset);
        selected=preset.shot;
        $('resolution').value=preset.render.width;
        $('quality').value=preset.render.quality;
        format=preset.render.format;
      }
      if(tab===3&&key==='local')tab=0;
      nav.children[3].disabled=key==='local';
      syncOutput();drawPanel();
    }finally{
      document.querySelector('main').inert=false;
      vehicle.disabled=$('preset').disabled=$('export').disabled=false;
      busy.hidden=true;
      vehicle.value=api.id;
      changing=false;
    }
  }
  vehicle.onchange=()=>change(vehicle.value,null,vehicle.value==='local'?localBytes:null).catch(e=>message(e.message));
  bridge($,read,async p=>{await change(p.vehicle,p);message('已恢复 '+api.profile.label+' 摄影预设')});
  const boot=window.frameElement?.studioInput||{id:'PRR4935'};
  await change(boot.id,null,boot.bytes);
  window.enterStudio=(key,bytes)=>change(key,null,bytes);
  document.addEventListener('keydown',e=>{
    if(changing||$('bridge').open)return;
    if(!$('settings').hidden){
      if(e.key==='Escape'){showSettings(false);$('options').focus()}
      return;
    }
    if(modal.open||e.altKey||e.metaKey||e.ctrlKey||e.repeat||/INPUT|SELECT/.test(e.target.tagName))return;
    if(e.key==='Escape'){
      if(picking){setPicker(false);sync()}
      else if(document.body.classList.contains('immersive'))expand();
    }
    if(/^[1-5]$/.test(e.key))shot(+e.key-1);
    if(e.key.toLowerCase()==='g')toggleGrid();
    if(e.key.toLowerCase()==='f')expand();
  });
  decorate(document);
  drawPanel();
  $('live').textContent='实时取景';
  $('busy').hidden=true;
}
decorate(document);
studio(photo).then(result=>{api=result;return setup()}).catch(err=>{
  $('live').textContent='预览不可用';
  $('busy').textContent='无法启动摄影棚。请用支持 WebGL 2 的 Chrome 或 Edge 打开，并启用图形加速。';
  console.error(err);
});
