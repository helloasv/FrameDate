const fs=require('node:fs'),path=require('node:path');
const read=(f,e='utf8')=>fs.readFileSync(path.resolve(__dirname,f),e);
const portrait=fs.existsSync(path.resolve(__dirname,'../docs/portrait.jpg'))&&fs.existsSync(path.resolve(__dirname,'../docs/portrait-source.md'));
const file=read('widgets.html')
 .replace(/<a href="https:\/\/www.pexels.com\/[^>]+>[^<]+<\/a>/,m=>portrait?m:'示例画作 · Claude Monet')
 .replace('/*DEVELOP*/',()=>read('reveal.js'))
 .replace('/*DAILY*/',()=>read('daily.js'))
 .replace('FONT_URL',()=> 'data:font/woff2;base64,'+read('media/ia.woff2','base64'))
 .replace('PORTRAIT_URL',()=> 'data:image/jpeg;base64,'+read(portrait?'../docs/portrait.jpg':'media/field.jpg','base64'))
 .replace('PAINTING_URL',()=> 'data:image/jpeg;base64,'+read('media/sunrise.jpg','base64'))
 .replace('STORIES_URL',()=> 'data:image/webp;base64,'+read('media/poetry.webp','base64'))
 .replace('</body>',()=>'<script type="text/plain" id="credits">'+(portrait?read('../docs/portrait-source.md'):'')+'\n'+read('media/NOTICE.md')+'\n'+read('media/OFL.txt')+'</script></body>');
fs.writeFileSync(path.join(__dirname,'..','Widgets.html'),file);
console.log('Widgets.html',Buffer.byteLength(file),'bytes');
