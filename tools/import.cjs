// Only allowlisted source files and hand-selected classical works enter a candidate.
const fs = require('node:fs'), path=require('node:path'), assert=require('node:assert/strict');
const {execFileSync}=require('node:child_process');
const root=path.resolve(__dirname,'..');
const out=path.join(root,'tmp/candidates');
fs.mkdirSync(out,{recursive:true});
const sources={
  'cn-2026':'https://raw.githubusercontent.com/NateScarlet/holiday-cn/master/2026.json',
  'cn-2027':'https://raw.githubusercontent.com/NateScarlet/holiday-cn/master/2027.json',
  gb:'https://www.gov.uk/bank-holidays.json',
  tang:'https://raw.githubusercontent.com/chinese-poetry/chinese-poetry/master/'+encodeURI('全唐诗/唐诗三百首.json')
};
function fetchJSON(url){
  return JSON.parse(execFileSync('curl',['--proto','=https','--proto-redir','=https','--fail','--silent','--show-error','--location','--max-redirs','2','--retry','2','--max-time','35','--max-filesize','2000000',url],{encoding:'utf8',maxBuffer:2100000,windowsHide:true}));
}
const approved = require('../content/poems.json');
for(const [name,url] of Object.entries(sources)){
  const data=fetchJSON(url);
  let result=data;
  if(name==='gb'){
    result=data['england-and-wales'].events.filter(row=>/^202[67]-/.test(row.date)).map(({date,title,notes})=>({date,title,notes}));
    assert(result.length>=16);
  } else if(name==='tang'){
    result=approved.map(p=>{
      const hit=data.filter(r=>r.id.startsWith(p.key));
      assert.equal(hit.length,1,p.key);
      const {id,title,author,paragraphs}=hit[0];
      const original=paragraphs.find(line=>line.startsWith(p.match));
      assert(original,p.key+' missing verse');
      return {id,title,author,original};
    });
  } else {
    assert.equal(String(data.year), name.slice(-4));
    assert(data.days.length>=20 && data.days.length<100);
    assert(data.papers.some(x=>x.startsWith('https://www.gov.cn/')));
  }
  const body=JSON.stringify(result,null,2)+'\n';
  fs.writeFileSync(path.join(out,name+'.json'),body);
  console.log(name,Array.isArray(result)?result.length:result.days.length,'records');
}
console.log('Candidate only. Review diffs and official sources before replacing shared/upstream.');
