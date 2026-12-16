import {validate} from './preset.js';

export function bridge($,read,load){
  const dialog=$('bridge'), file=$('presetFile'), status=$('proofStatus');
  const origin=new URL(document.baseURI);
  const hosted=origin.hostname.endsWith('--preview.chatgpt.site')||['localhost','127.0.0.1'].includes(origin.hostname);
  let busy=false;
  $('preset').onclick=()=>{
    if(!busy){
      status.textContent='';
      $('proofLink').hidden=true;
      URL.revokeObjectURL($('proofLink').href);
    }
    const local=$('vehicle').value==='local';
    $('savePreset').disabled=local;
    $('cloudActions').hidden=!hosted||local;
    $('bridgeHelp').textContent=local?'本地 GLB 仅支持 WebGL 拍摄，不上传模型。切换到内置车辆后可使用预设。':
      hosted?'仅将摄影参数发送至你的 Cloud 环境。试拍采用 24 samples，下载的工程可在 Blender 中调整并按 F12 渲染。':
      '用配套 Blender 工具读取 JSON，按所选分辨率渲染。在线试拍请使用 Cloud Preview。';
    $('presetInfo').textContent=$('vehicle').selectedOptions[0].text+' · '+$('lensRead').textContent+' · '+$('outputText').textContent;
    dialog.showModal();
  };
  dialog.oncancel=e=>{if(busy)e.preventDefault()};
  $('closeBridge').onclick=()=>dialog.close();
  $('loadPreset').onclick=()=>file.click();
  file.onchange=async()=>{
    const f=file.files[0];file.value='';
    if(!f)return;
    try{
      if(f.size>65536)throw Error('预设不能超过 64 KiB');
      await load(validate(JSON.parse(await f.text())));
      dialog.close();
    }catch(e){status.textContent=e instanceof SyntaxError?'文件不是有效 JSON':e.message}
  };
  $('savePreset').onclick=()=>{
    try{
      const data=validate(read()),a=document.createElement('a');
      a.download=data.vehicle+'-Studio.json';
      a.href=URL.createObjectURL(new Blob([JSON.stringify(data,null,2)],{type:'application/json'}));
      a.click();setTimeout(()=>URL.revokeObjectURL(a.href),30000);
      status.textContent='已导出当前摄影参数';
    }catch(e){status.textContent=e.message}
  };
  $('proof').onclick=()=>generate(false);
  $('sceneFile').onclick=()=>generate(true);
  async function generate(scene){
    const a=$('proofLink');
    busy=true;
    $('closeBridge').disabled=$('proof').disabled=$('sceneFile').disabled=$('loadPreset').disabled=true;
    URL.revokeObjectURL(a.href);a.hidden=true;
    status.textContent=scene?'正在打包工程…':'Cycles 渲染中，请稍候…';
    try{
      const data=validate(read());
      const res=await fetch(new URL(scene?'/scene':'/cycles',origin),{method:'POST',headers:{'Content-Type':'application/json','X-Railway-Studio':'1'},
        body:JSON.stringify(data),signal:AbortSignal.timeout(115000)});
      if(res.status===429)throw Error('已有试拍任务，请稍后再试');
      if(!res.ok||res.headers.get('Content-Type')!==(scene?'application/octet-stream':'image/png'))throw Error('试拍服务不可用，请导出 JSON 在 Blender 中渲染');
      if(scene){
        const link=document.createElement('a');
        link.href=URL.createObjectURL(await res.blob());
        link.download=data.vehicle+'-Studio.blend';
        link.click();
        setTimeout(()=>URL.revokeObjectURL(link.href),60000);
        status.textContent='已生成 Blender 工程 · '+data.vehicle;
        return;
      }
      a.download=data.vehicle+'-Cycles.png';a.href=URL.createObjectURL(await res.blob());
      $('proofImage').src=a.href;a.hidden=false;
      status.textContent=data.vehicle+' · '+data.camera.lens_mm+' mm · Cycles 试拍完成';
    }catch(e){status.textContent=e.message}
    finally{busy=false;$('closeBridge').disabled=$('proof').disabled=$('sceneFile').disabled=$('loadPreset').disabled=false}
  };
}
