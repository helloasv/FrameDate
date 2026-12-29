'use strict';
function localDay(instant,zone){
 const opts={year:'numeric',month:'2-digit',day:'2-digit',calendar:'gregory',numberingSystem:'latn'};
 if(zone&&zone!=='device')opts.timeZone=zone;
 const p=Object.fromEntries(new Intl.DateTimeFormat('en',opts).formatToParts(instant).map(x=>[x.type,x.value]));
 return [p.year.padStart(4,'0'),p.month,p.day].join('-');
}
function ordinal(iso){
 if(!/^\d{4}-\d\d-\d\d$/.test(iso)||iso.startsWith('0000'))throw Error('Invalid date');
 const ms=Date.parse(iso+'T00:00:00Z');
 if(!Number.isFinite(ms)||new Date(ms).toISOString().slice(0,10)!==iso)throw Error('Invalid date '+iso);
 return ms/86400000;
}
function regionFor(catalog,region='auto',zone='device',localeRegion=''){
 if(region!=='auto')return Object.hasOwn(catalog.days,region)?region:'none';
 const local=!zone||zone==='device';
 if(local)zone=Intl.DateTimeFormat().resolvedOptions().timeZone;
 const code=catalog.zones?.[zone]||(local?localeRegion:'');
 return Object.hasOwn(catalog.days,code)?code:'none';
}
function choose(catalog,day,{region='auto',zone='device',localeRegion='',personal=false,mood='',weather=''}={}){
 const d=ordinal(day);
 const table=catalog.days[regionFor(catalog,region,zone,localeRegion)]||{};
 const next=new Date((d+1)*86400000).toISOString().slice(0,10);
 const tags=[table[day]?.tag,personal?'anniversary':'',table[next]?.kind==='exam'?'exam-eve':'',mood,weather];
 const rotating=group=>group[(d%group.length+group.length)%group.length];
 for(const tag of tags){
  if(!tag)continue;
  const group=catalog.cards.filter(x=>x.tag===tag);
  if(group.length)return rotating(group);
 }
 return catalog.cards.find(x=>x.id===catalog.picks[day])||rotating(catalog.cards.filter(x=>x.tag==='everyday'));
}
function validate(c){
 if(c.version!==1||!Array.isArray(c.cards)||!c.cards.length||c.cards.length>5000||!c.cards.some(x=>x.tag==='everyday'))throw Error('Invalid catalog');
 const ids=new Set();
 for(const x of c.cards){
  if(!Number.isInteger(x.art)||x.art<0||x.art>7||!['vertical','bottom','sky'].includes(x.layout)||ids.has(x.id))throw Error('Invalid record '+x.id);
  for(const k of ['id','tag','seal','by','zh','en','source'])if(typeof x[k]!=='string'||!x[k].trim()||x[k].length>140||/[<>]/.test(x[k]))throw Error('Invalid '+k+' '+x.id);
  if(x.original && (typeof x.original!=='string'||x.original.length>160||!x.lang||/[<>]/.test(x.original)))throw Error('Invalid original '+x.id);
  if(!Object.hasOwn(c.sources,x.source))throw Error('Unknown source');
  ids.add(x.id);
 }
 for(const [iso,id] of Object.entries(c.picks)){ordinal(iso);if(!ids.has(id))throw Error('Unresolved daily ID '+id)}
 for(const required of ['CN','US','GB'])if(!c.days[required])throw Error('Missing region');
 for(const [zone,code] of Object.entries(c.zones))if(!zone.includes('/')||!Object.hasOwn(c.days,code))throw Error('Unknown zone mapping');
 for(const region of Object.keys(c.days))for(const [iso,f] of Object.entries(c.days[region])){
  ordinal(iso);
  if(!['workday','holiday','festival','exam','term'].includes(f.kind)||!f.name||f.name.length>160||/[<>]/.test(f.name)||!c.cards.some(x=>x.tag===f.tag)||!Object.hasOwn(c.sources,f.source))throw Error('Invalid fact '+region+iso);
 }
 return c;
}
if(typeof module!=='undefined')module.exports={localDay,ordinal,choose,validate,regionFor};
