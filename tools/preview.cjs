const fs=require('node:fs'),path=require('node:path');
const root=path.resolve(__dirname,'..');
const read=(pathName,enc='utf8')=>fs.readFileSync(path.join(root,pathName),enc);
const catalog=JSON.stringify(require('../shared/engine.cjs').validate(require('../shared/catalog.json'))).replaceAll('<','\\u003c');
const page=require('../prototype/lettering.cjs')(read('prototype/season.html'))
 .replace('/*ENGINE*/',()=>read('shared/engine.cjs'))
 .replace('/*CATALOG*/',()=>catalog)
 .replace('POETRY_ATLAS',()=>read('prototype/media/poetry.webp','base64'))
 .replace('SEASON_ATLAS',()=>read('shared/season.webp','base64'));
fs.mkdirSync(path.join(root,'output'),{recursive:true});
fs.writeFileSync(path.join(root,'output/Daily.html'),page);
console.log('output/Daily.html',Buffer.byteLength(page),'bytes');
