'use strict';
const {test} = require('node:test');
const assert = require('node:assert/strict');
const c = require('../shared/catalog.json');
const {choose, ordinal, localDay, validate, regionFor} = require('../shared/engine.cjs');
const tag = (day,options={}) => choose(c,day,{region:'CN',...options}).tag;
test('every illustrated page has ordered Chinese glyphs and a clear date area',()=>{
  for(const {ink,id,zh,by} of c.cards){
    assert.equal(ink.glyphs.length,Array.from(zh.replaceAll('\n','')).length,id);
    assert.equal(ink.stamp.length,2);
    assert.equal(ink.art.length,3);
    assert.equal(Boolean(ink.credit),by!=='日帧',id);
    assert.ok(ink.art[1]+ink.art[2]/1.5<=(ink.credit?1440:1540),id);
    for(const [x,y,size,face] of ink.glyphs){
      assert.ok([x,y,size,face].every(Number.isInteger),id);
      assert.ok((face===0||face===1)&&size>=25&&size<=180,id);
      assert.ok(x-size/2>=0&&x+size/2<=1000&&y-size/2>=0&&y+size/2<=1540,id);
      assert.ok(x+size/2<=640||y-size/2>=430,id+' date collision');
    }
  }
});
test('Chinese follows the reading order and leaves room for a seal',()=>{
  for(const {ink:{glyphs,stamp:[sx,sy]},zh,id} of c.cards){
    const chars=Array.from(zh.replaceAll('\n',''));
    const lines=new Set();
    for(const [i,[x,y,em,face]] of glyphs.entries()){
      assert.equal(face,0,id);
      assert.ok(em>=60 && em===glyphs[0][2],id);
      assert.ok(Math.abs(x-sx)>=em/2+28 || Math.abs(y-sy)>=em/2+54,id);
      lines.add(y);
      if(!i)continue;
      const [px,py]=glyphs[i-1];
      if(y===py)assert.ok(x-px>=.6*em,id);
      else {
        assert.ok(y-py>=1.2*em,id);
        assert.doesNotMatch(chars[i],/^[，。？！、；：]/u,id);
      }
    }
    assert.ok(lines.size===2||lines.size===3,id);
    assert.ok(sx>=28 && sx<=972 && sy>=54 && sy<=1486,id);
    assert.ok(sx+28<=640 || sy-54>=430,id);
  }
});
test('daily seals and exam copy follow their reading context',()=>{
  assert.equal(c.cards.find(x=>x.id==='exam-next').tag,'exam-eve');
  for(const day of ['2026-06-07','2026-06-08']){
    const card=choose(c,day,{region:'CN'});
    assert.equal(card.tag,'exam');
    assert.doesNotMatch(card.zh,/明天|明早/);
  }
  for(const card of c.cards)assert.doesNotMatch(card.seal,/^宜/);
  const spring=choose(c,'2027-02-06',{region:'CN'});
  assert.equal(spring.seal,'新春');
  assert.equal(spring.zh,'回家不用带好消息，\n你回来，就是好消息。');
});
test('all calendars, schedules and references resolve',()=>{
  assert.equal(validate(c),c);
  assert.equal(Object.keys(c.picks).length,730);
  assert.ok(Object.keys(c.days).length>=240);
  assert.ok(Object.keys(c.zones).length>=500);
  assert.ok(Buffer.byteLength(JSON.stringify(c))<1048576);
  for (const [id,url] of Object.entries(c.sources))assert.equal(new URL(url).protocol,'https:',id);
  for(const year of [2026,2027]){
    assert.equal(Object.entries(c.days.CN).filter(([k,v])=>k.startsWith(String(year))&&v.term).length,24);
    for(const dates of Object.values(c.days))assert.ok(Object.keys(dates).some(d=>d.startsWith(String(year))));
  }
});
test('local dates across the date line, DST and New Year',()=>{
  const instant = new Date('2026-12-31T15:30:00Z');
  assert.equal(localDay(instant,'Asia/Tokyo'),'2027-01-01');
  assert.equal(localDay(instant,'Asia/Shanghai'),'2026-12-31');
  assert.equal(localDay(instant,'Pacific/Honolulu'),'2026-12-31');
  assert.equal(localDay(instant,'Pacific/Kiritimati'),'2027-01-01');
  assert.equal(ordinal('2026-03-09')-ordinal('2026-03-07'),2);
  assert.throws(()=>ordinal('2027-02-29'));
});
test('zone IDs distinguish countries sharing a UTC offset and honor overrides',()=>{
  for(const [zone,code]of Object.entries({'Asia/Tokyo':'JP','Asia/Hong_Kong':'HK','Asia/Shanghai':'CN','Asia/Singapore':'SG','Europe/Paris':'FR','Europe/Berlin':'DE','Asia/Calcutta':'IN','America/New_York':'US','America/Toronto':'CA','Australia/Sydney':'AU','Europe/London':'GB'}))
    assert.equal(regionFor(c,'auto',zone,'CN'),code,zone);
  assert.equal(regionFor(c,'auto','Etc/GMT-8','CN'),'none');
  assert.equal(regionFor(c,'CN','Asia/Tokyo'),'CN');
  assert.equal(regionFor(c,'none','Asia/Tokyo'),'none');
  assert.equal(regionFor(c,'auto','device','JP'),c.zones[Intl.DateTimeFormat().resolvedOptions().timeZone]||'JP');
  assert.equal(choose(c,'2027-07-14',{zone:'Europe/Paris'}).tag,'rest');
  assert.equal(choose(c,'2027-07-14',{zone:'Europe/Berlin'}).tag,'everyday');
});
test('public holidays, makeup workdays, exam eve and cultural observances',()=>{
  for(const [day,t] of Object.entries({'2027-01-31':'workday','2027-02-05':'eve','2027-02-06':'spring','2026-06-06':'exam-eve','2026-06-07':'exam','2026-06-08':'exam'}))assert.equal(tag(day),t,day);
  assert.notEqual(tag('2027-06-07'),'exam');
  assert.equal(tag('2027-02-06',{region:'SG'}),'spring');
  assert.notEqual(tag('2027-02-06',{region:'GB'}),'spring');
  assert.equal(tag('2027-07-05',{region:'US'}),'rest');
  assert.equal(tag('2027-01-11',{region:'JP'}),'rest');
  assert.equal(tag('2027-02-06',{personal:true,mood:'calm'}),'spring');
});
test('personal day, mood, forecast and scheduled literature have stable precedence',()=>{
  const d='2027-01-04';
  assert.equal(tag(d,{personal:true,mood:'energy',weather:'rain'}),'anniversary');
  assert.equal(tag(d,{mood:'energy',weather:'rain'}),'energy');
  assert.equal(tag(d,{weather:'rain'}),'rain');
  assert.equal(choose(c,d,{region:'CN'}).lang,'fa');
  for(const item of c.cards.filter(x=>x.original)){
    assert.ok(Object.values(c.picks).includes(item.id));
    assert.ok(item.lang&&item.zh&&item.en&&item.by);
  }
  assert.ok(new Set(c.cards.map(x=>x.lang).filter(Boolean)).size>=8);
  assert.equal(choose(c,'1969-12-31',{region:'none'}).tag,'everyday');
});
test('invalid schedule, artwork, date and source are rejected',()=>{
  for(const mutate of [x=>x.cards[0].art=8,x=>x.cards[0].source='?',x=>x.picks['2027-01-03']='?',x=>x.days.FR['2027-02-30']={},x=>x.zones['Asia/Tokyo']='??']){
    const changed=structuredClone(c);mutate(changed);assert.throws(()=>validate(changed));
  }
});
