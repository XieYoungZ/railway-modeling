// The modal isolates focus and shortcuts. Keep the same iframe on every visit.
export function connectStudio(getAudio, resetClock) {
  const dialog = document.getElementById('photoStudio');
  const open = document.getElementById('openStudio');
  const viewerTitle = document.title;
  let frame, back, current;
  const labels={CNW1066:'RS-1',PRR4935:'GG1','RX-00':'RX-00',local:'GLB'};
  function setVehicle(input){
    current=input;
    const label=labels[input.id];
    open.querySelector('span').textContent=label;
    open.setAttribute('aria-label','进入 Railway Studio · '+label);
    open.dataset.tip='拍摄 '+label+'，返回时恢复当前场景。';
  }

  function leave() {
    dialog.close();
    document.title = viewerTitle;
    resetClock();
    getAudio().studioMode(false);
    open.focus({preventScroll:true});
  }

  function mount() {
    const loading = document.createElement('div');
    loading.id = 'loadingStudio';
    loading.innerHTML = '正在打开摄影棚…<button>← 返回 Viewer</button>';
    loading.querySelector('button').onclick = leave;
    dialog.append(loading);
    frame = document.createElement('iframe');
    frame.title = 'Railway Studio';
    frame.studioInput=current;
    frame.onload = () => {
      const doc = frame.contentDocument;
      const header = doc.querySelector('header');
      if (!header) return;
      const css = doc.createElement('style');
      css.textContent = `
        #toViewer{height:34px;padding:0 11px;color:#ffc175;background:#32291f;border:1px solid #815d37;margin-right:6px}
        #toViewer:hover{background:#483727;border-color:#ffbb67}
        #toViewer svg{width:16px;height:16px;fill:none;stroke:currentColor;stroke-width:1.8;stroke-linejoin:round;stroke-linecap:round}
        @media(max-width:1070px){.project{display:none}.model{display:block;font:12px var(--mono);margin-left:10px}}
        @media(max-width:820px){header{padding:0 10px;gap:7px}#resetAll span,#export span{display:none}#export{padding:8px}}
        @media(max-width:600px){.brand strong,#toViewer span{display:none}#toViewer{height:32px;gap:4px;padding:0 7px;margin:0}}
        @media(max-width:380px){.brand{display:none}header{padding:0 5px;gap:3px}}
      `;
      doc.head.append(css);
      back = doc.createElement('button');
      back.id = 'toViewer';
      back.setAttribute('aria-label','返回 Viewer');
      back.innerHTML = '<svg viewBox="0 0 24 24" aria-hidden="true"><path d="M20 12H4m7-7-7 7 7 7"/></svg><b><span>返回 </span>Viewer</b>';
      back.onclick = leave;
      header.prepend(back);
      loading.remove();
      if (dialog.open) back.focus({preventScroll:true});
    };
    const embedded = document.getElementById('studioPage');
    frame.srcdoc = JSON.parse(embedded.textContent);
    dialog.prepend(frame);
    embedded.remove();
  }

  // Esc belongs to the Studio controls (focus, export, immersive mode).
  dialog.addEventListener('keydown', event => event.stopPropagation());
  dialog.oncancel = event => event.preventDefault();
  open.onclick = async () => {
    if (dialog.open) return;
    dialog.showModal();
    document.title = 'Railway Studio · '+labels[current.id];
    getAudio().studioMode(true);
    if (!frame) mount();
    else {
      try{
        if(frame.contentWindow.enterStudio){
          await frame.contentWindow.enterStudio(current.id,current.bytes);
          frame.studioInput=current;
        }else if(frame.studioInput!==current){
          frame.studioInput=current;
          back=null;
          frame.srcdoc=frame.srcdoc;
        }
        if(dialog.open)back?.focus({preventScroll:true});
      }catch(e){
        leave();
        const toast=document.getElementById('toast');
        toast.textContent='暂时无法进入摄影棚，请稍后重试';
        toast.hidden=false;
        setTimeout(()=>toast.hidden=true,3200);
      }
    }
  };
  return {inStudio:()=>dialog.open,setVehicle};
}
