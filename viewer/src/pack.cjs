const fs=require('node:fs'),esbuild=require('esbuild');
const model=fs.readFileSync('out/TestLocomotive.glb').toString('base64');
const js=esbuild.buildSync({entryPoints:['src/viewer.js'],bundle:true,minify:true,write:false,format:'iife',target:'es2020',define:{RS64:JSON.stringify(fs.readFileSync("out/CNW1066_R12.glb").toString("base64")),GLB64:JSON.stringify(model),GG64:JSON.stringify(fs.readFileSync('out/PRR_GG1_4935_P253.glb').toString('base64'))}}).outputFiles[0].text;
const license=fs.readFileSync('THREE-LICENSE.txt','utf8');
const sceneCSS=['plains','mountain','forest','desert'].map(id=>{
  const thumb=fs.readFileSync('src/'+id+'.webp').toString('base64');
  return '#'+id+':before{background-image:url(data:image/webp;base64,'+thumb+')}';
}).join('\n');
const selectors={rs:"#selectRS .mini",gg:'#selectGG .mini',rx:'#selectRX .mini',studio:'#studio:before',clay:'#clay:before',real:'#original:before,[data-look=real]:before'};
for(const [attr,keys] of Object.entries({time:['dawn','noon','dusk','night'],look:['scale','toy'],wear:['rust','dust','oil','fade']}))
 for(const key of keys)selectors[key]='[data-'+attr+'='+key+']:before';
const photos=Object.entries(selectors).map(([key,sel])=>sel+'{background-image:url(data:image/webp;base64,'+fs.readFileSync('src/thumbs/'+key+'.webp').toString('base64')+')!important}').join('\n');
const html=fs.readFileSync('src/template.html','utf8').replace('</style>',fs.readFileSync('src/folds.css','utf8')+fs.readFileSync('src/visuals.css','utf8')+photos+'</style>').replace('/*SCENES*/',sceneCSS).replace('/*APP*/',()=>('/*\n'+license+'\n*/\n'+js).replace(/<\/script/gi,'<\\/script'));
fs.writeFileSync('out/RailwayViewer_v0.9.4.html',html);
