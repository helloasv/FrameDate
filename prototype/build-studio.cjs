const fs=require('node:fs'),path=require('node:path');
const read=(name,type='utf8')=>fs.readFileSync(path.resolve(__dirname,name),type);
const page=require('./lettering.cjs')(read('studio.html'),['DayInk','DayNote'])
  .replace('STORIES_URL',()=> 'data:image/webp;base64,'+read('media/poetry.webp','base64'))
  .replace('/*DAILY*/',()=>read('daily.js'))
  .replace('/*PROMPT*/',()=>JSON.stringify(read('../docs/xiaomao-template.txt')));
fs.writeFileSync(path.resolve(__dirname,'../Xiaomao.html'),page);
console.log('Xiaomao.html',Buffer.byteLength(page),'bytes');
