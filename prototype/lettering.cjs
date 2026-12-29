const fs = require('node:fs'), path = require('node:path');
const read = (name,type='utf8')=>fs.readFileSync(path.join(__dirname,'../shared/fonts',name),type);
module.exports = function lettering(html,faces=['DayInk','DayNote','DayLatin']){
  const rules = faces.map(name=>'@font-face{font-family:'+name+';src:url(data:font/ttf;base64,'+read(name+'.ttf','base64')+') format("truetype");font-weight:400;font-style:normal;font-display:block}').join('\n');
  return html.replace('</head>',()=>'<style>'+rules+'</style><script type="text/plain" id="font-credits">'+read('Notices.txt')+'</script></head>');
};
