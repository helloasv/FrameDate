'use strict';
const fs = require('node:fs'), path = require('node:path'), assert = require('node:assert/strict');
const { Solar } = require('lunar-javascript');
const root = path.resolve(__dirname, '..');
const input = name => JSON.parse(fs.readFileSync(path.join(root,name+'.json'),'utf8'));
const upstream = process.argv.includes('--candidate') ? 'tmp/candidates/' : 'shared/upstream/';
const {validate} = require('../shared/engine.cjs');
const days={CN:{},US:{},GB:{}};
const tagByName={
 '春节':'spring','除夕':'eve','元旦':'newyear','清明节':'qingming','劳动节':'labor','端午节':'dragon',
 '中秋节':'midautumn','国庆节':'national','元宵节':'yuanxiao','重阳节':'chongyang','七夕节':'qixi'
};
const termTags={冬至:'winter',清明:'qingming'};
for (const [index,terms] of [
 ['立春','雨水','惊蛰','春分','清明','谷雨'],['立夏','小满','芒种','夏至','小暑','大暑'],
 ['立秋','处暑','白露','秋分','寒露','霜降'],['立冬','小雪','大雪','冬至','小寒','大寒']
].entries())for(const term of terms)termTags[term]??=['spring','summer','autumn','winter'][index]+'-term';
const periods=[2026,2027];
const allDates=[];
for(const y of periods){
 const official=input(upstream+'cn-'+y);
 assert.equal(official.year,y);
 assert.equal(new Set(official.days.map(d=>d.date)).size,official.days.length);
 for(const d of official.days){
  assert.equal(typeof d.isOffDay,'boolean');
  assert(d.date.startsWith(y+'-')&&Object.hasOwn(tagByName,d.name));
  const kind=d.isOffDay?'holiday':'workday';
  const tag=!d.isOffDay?'workday':d.name==='元旦'&&!d.date.endsWith('-01-01')?'newyear-rest':tagByName[d.name];
  days.CN[d.date]={name:d.name,kind,tag,source:'cn'+y};
 }
 for(let s=Solar.fromYmd(y,1,1);s.getYear()===y;s=s.next(1)){
  const iso=s.toYmd(),l=s.getLunar(),term=l.getJieQi(),festival=l.getFestivals().find(f=>Object.hasOwn(tagByName,f));
  allDates.push(iso);
  let f=days.CN[iso];
  if(!f&&(term||festival)){
   f=days.CN[iso]={name:festival||term,kind:festival?'festival':'term',tag:tagByName[festival]||termTags[term],source:'lunar'};
  }
  if(festival&&f&&f.kind!=='workday'){
   f.festival=festival;
   if(festival==='除夕'){f.name='除夕 · 春节';f.tag='eve'}
   if(festival==='春节'){f.name='春节 · 正月初一';f.tag='spring'}
  }
  if(term&&f)f.term=term;
 }
}
for(const date of ['2026-06-07','2026-06-08'])days.CN[date]={kind:'exam',tag:'exam',name:'全国统一高考',source:'moe2026'};
function holiday(region,iso,name,source){
 const tag=iso.endsWith('-01-01')&&/new year/i.test(name)?'newyear':
     /Chinese New Year|Lunar New Year|Korean New Year|Tết/i.test(name)?'spring':
     /Eid al-|Eid ul-|Hari Raya/i.test(name)?'eid':
     /Diwali|Deepavali|Festival of Lights/i.test(name)?'lights':
     /Easter (Monday|Sunday)|^Easter$/i.test(name)?'easter':
     /Thanksgiving/i.test(name)?'thanks':/Christmas/i.test(name)?'christmas':
     /Children.s Day/i.test(name)?'children':'rest';
 days[region][iso]={name,kind:'holiday',tag,source};
}
for(const {date,title,notes} of input(upstream+'gb'))holiday('GB',date,title+(notes?' ('+notes+')':''),'gb');
for(const [date,title] of Object.entries(input('content/us')))holiday('US',date,title,'us');
const globalRules=input(upstream+'regions');
const zones=globalRules.zones;
for(const [region,dates] of Object.entries(globalRules.regions)){
 assert(/^[A-Z]{2}$/.test(region) && !Object.hasOwn(days,region));
 days[region]={};
 for(const [date,name] of Object.entries(dates))holiday(region,date,name,'world');
}
const originals=input(upstream+'tang');
const poems=input('content/poems').map(({key,match,...p})=>{
 const hit=originals.find(r=>r.id.startsWith(key));
 assert(hit?.original.startsWith(match),key);
 return {...p,tag:'everyday',layout:p.art===4||p.art===6?'vertical':p.art===3||p.art===5?'sky':'bottom',source:'tang',originalId:hit.id};
});
const world=input('content/world').filter(x=>x.id!=='world-012');
const cards=[...poems,...world.map(({url,...card})=>card),...input('content/seasonal'),...input('content/notes')].map(c=>({
 ...c,source:c.source||({'hope':'dickinson','moon':'su','rumi-reed':'rumi'}[c.id]||'studio')
}));
const sources={
 ...Object.fromEntries(world.map(c=>[c.source,c.url])),
 world:'https://github.com/vacanza/holidays/tree/v'+globalRules.holidays,
 cn2026:input(upstream+'cn-2026').papers[0],cn2027:input(upstream+'cn-2027').papers[0],
 moe2026:'https://www.moe.gov.cn/jyb_xwfb/gzdt_gzdt/s5987/202606/t20260606_1438986.html',
 gb:'https://www.gov.uk/bank-holidays.json',us:'https://www.opm.gov/policy-data-oversight/pay-leave/federal-holidays/',
 lunar:'https://github.com/6tail/lunar-javascript',tang:'https://github.com/chinese-poetry/chinese-poetry',
 dickinson:'https://www.poetryfoundation.org/poems/42889/hope-is-the-thing-with-feathers-314',
 su:'https://zh.wikisource.org/zh-hans/水調歌頭_(蘇軾)',rumi:'https://ganjoor.net/moulavi/masnavi/daftar1/sh1',
 studio:'https://github.com/helloasv/FrameDate/tree/main/content'
};
// Dates already sent to readers have stable IDs. Changes are explicit editorial decisions.
const fixed=path.join(root,'content/picks.json');
const picks=fs.existsSync(fixed)?input('content/picks'):{'2026-12-29':'cloud','2026-12-30':'hope','2026-12-31':'moon','2027-01-04':'rumi-reed'};
const daily=cards.filter(x=>x.tag==='everyday');
let last=-1,previous='';
for(const [i,date] of allDates.entries()){
 if(!picks[date]){
  let at=(i*19+Math.floor(i/daily.length)*7)%daily.length;
  for(let j=0;j<daily.length&&(daily[at].art===last||daily[at].id===previous);j++)at=(at+1)%daily.length;
  picks[date]=daily[at].id;
 }
 const current=cards.find(x=>x.id===picks[date]);
 assert(current,'Missing scheduled card '+date);
 last=current.art;previous=current.id;
}
const composeInk=require('./ink.cjs');
for(const card of cards)card.ink=composeInk(card);
const catalog={version:1,edition:'2026.12.29.5',zones,days,cards,picks,sources};
validate(catalog);
if(!fs.existsSync(fixed)&&!process.argv.includes('--candidate'))fs.writeFileSync(fixed,JSON.stringify(picks,null,2)+'\n');
const dest=path.join(root,upstream.startsWith('tmp')?'tmp/candidates/catalog.json':'shared/catalog.json');
const bytes=JSON.stringify(catalog)+'\n';
assert(Buffer.byteLength(bytes)<1048576);
if(process.argv.includes('--check'))assert.equal(fs.readFileSync(dest,'utf8'),bytes,'catalog differs from reviewed inputs');
else fs.writeFileSync(dest,bytes);
console.log({cards:cards.length,bytes:Buffer.byteLength(bytes),days:allDates.length,regions:Object.keys(days).length,zones:Object.keys(zones).length,dates:Object.values(days).reduce((n,o)=>n+Object.keys(o).length,0)});
