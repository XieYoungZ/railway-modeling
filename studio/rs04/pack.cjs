const fs=require('node:fs'),path=require('node:path');
const modules=path.resolve('../../viewer/node_modules');
const esbuild=require(path.join(modules,'esbuild'));
const profiles=require('./profiles.json');
const bytes=file=>fs.readFileSync(file).toString('base64');
const models={},thumbs={};
for(const [key,p] of Object.entries(profiles)){
  models[key]=bytes('../../viewer/out/'+p.file);
  thumbs[key]=p.shots.map((_,i)=>{
    const file='thumbs/'+key+'-'+i+'.jpg';
    return 'data:image/jpeg;base64,'+bytes(process.argv.includes('--sample')?'../rs02/thumbs/'+i+'.jpg':file);
  });
}
const js=esbuild.buildSync({
  entryPoints:['app.js'],nodePaths:[modules],bundle:true,write:false,target:'es2020',minify:true,format:'iife',
  define:{THUMBS:JSON.stringify(thumbs),STAGE:JSON.stringify(bytes('stage.glb')),VEHICLES:JSON.stringify(models)}
}).outputFiles[0].text;
const license=fs.readFileSync('../../viewer/THREE-LICENSE.txt','utf8');
const html=fs.readFileSync('index.html','utf8')
 .replace('/*STYLE*/',()=>fs.readFileSync('style.css','utf8'))
 .replace('/*BUNDLE*/',()=> '/*\n'+license+'\n*/\n'+js.replace(/<\/script/gi,'<\\/script'));
fs.writeFileSync('RailwayStudio_v0.4.0.html',html);
