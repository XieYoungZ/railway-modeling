const fs = require('node:fs');
const path = require('node:path');
const modules = path.resolve('../../viewer/node_modules');
const esbuild = require(path.join(modules, 'esbuild'));
const bundle = esbuild.buildSync({
  entryPoints: ['app.js'], nodePaths: [modules], bundle: true, write: false,
  target: 'es2020', minify: true, format: 'iife',
  define: {
    THUMBS: JSON.stringify([0,1,2,3,4].map(i=>'data:image/jpeg;base64,'+fs.readFileSync('thumbs/'+i+'.jpg').toString('base64'))),
    STUDIO_MODEL: JSON.stringify(fs.readFileSync(process.argv[2]).toString('base64')) }
});
const inject = (html, key, content) => html.replace(key, () => content);
let html = inject(fs.readFileSync('index.html','utf8'), '/*STYLE*/', fs.readFileSync('style.css','utf8'));
const license = fs.readFileSync('../../viewer/THREE-LICENSE.txt','utf8');
html = inject(html, '/*BUNDLE*/', '/*\n'+license+'\n*/\n'+bundle.outputFiles[0].text.replace(/<\/script/gi,'<\\/script'));
fs.writeFileSync('RailwayStudio_v0.2.2.html',html);
