const fs=require('node:fs'),path=require('node:path');
const read=name=>fs.readFileSync(path.join(__dirname,name),'utf8');
const data=name=>fs.readFileSync(path.join(__dirname,'media',name)).toString('base64');
const css = ['layout.css','editor.css','relief.css'].map(read).join('\n').replace('FONT_URL','data:font/woff2;base64,'+data('ia.woff2')).replace('STORIES_URL','data:image/webp;base64,'+data('poetry.webp'));
const js = 'const ART=['+['sunrise.jpg','field.jpg'].map(name=>JSON.stringify('data:image/jpeg;base64,'+data(name))).join(',')+'];\n'+
  ['dates.js','daily.js','save-day.js','reveal.js','editor.js','app.js'].map(read).join('\n;\n');
if(/<\/script\s*>/i.test(js))throw Error('Unexpected closing tag');
const result=require('./lettering.cjs')(read('shell.html'),['DayInk','DayNote']).replace('/*STYLE*/',()=>css).replace('/*SCRIPT*/',()=>js)
  .replace('</head>',()=>'<script type="text/plain" id="credits">'+read('media/NOTICE.md')+'\n'+read('media/OFL.txt')+'</script></head>');
fs.writeFileSync(path.join(__dirname,'..','FrameDate.html'),result);
console.log('FrameDate.html',Buffer.byteLength(result),'bytes');
