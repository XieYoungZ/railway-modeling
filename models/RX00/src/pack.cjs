const fs=require('node:fs'),esbuild=require('esbuild');
const model=fs.readFileSync('out/TestLocomotive.glb').toString('base64');
const js=esbuild.buildSync({entryPoints:['src/viewer.js'],bundle:true,minify:true,write:false,format:'iife',target:'es2020',define:{GLB64:JSON.stringify(model)}}).outputFiles[0].text;
const license=fs.readFileSync('node_modules/three/LICENSE','utf8');
const html=fs.readFileSync('src/template.html','utf8').replace('/*APP*/',()=>('/*\n'+license+'\n*/\n'+js).replace(/<\/script/gi,'<\\/script'));
fs.writeFileSync('out/RailwayViewer_v0.1.html',html);
