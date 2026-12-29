'use strict';
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const {pathToFileURL}=require('node:url');
const {chromium}=require('playwright-core');
const root=path.resolve(__dirname,'..');
const url=pathToFileURL(path.join(root,'output/Daily.html')).href;
(async()=>{
 const browser=await chromium.launch({headless:true});
 try {
  const p=await browser.newPage({viewport:{width:1350,height:800},deviceScaleFactor:2,reducedMotion:'reduce',locale:'zh-CN'});
  const errors=[];p.on('pageerror',e=>errors.push(e.message));
  await p.goto(url+'#gallery');
  if(errors.length)throw Error(errors.join(', '));
  assert.equal(await p.locator('#gallery article').count(),3);
  await p.evaluate(async()=>{await Promise.all(["DayInk","DayNote","DayLatin"].map(name=>document.fonts.load("20px "+name)));await document.fonts.ready});
  assert.deepEqual(await p.evaluate(()=>[...document.fonts].filter(font=>font.status==='loaded').map(font=>font.family).sort()),['DayInk','DayLatin','DayNote']);
  assert.ok(await p.locator('#gallery .seal').evaluateAll(seals=>seals.every(el=>getComputedStyle(el).transform==='none')));
  await p.locator('#gallery').screenshot({path:path.join(root,'docs/screens/seasonal.png')});
  await p.goto(url+'?single');
  assert.match(await p.locator('.verse').textContent(),/你回来，就是好消息/);
  assert.equal(await p.locator('.seal').innerText(),'新春');
  assert.doesNotMatch(await p.locator('#current').innerText(),/宜|小毛 · 日帧|法定节假日|FrameDate/);
  await p.locator('#next').click();assert.equal(await p.locator('#date').inputValue(),'2027-02-07');
  await p.locator('#prev').click();assert.equal(await p.locator('#date').inputValue(),'2027-02-06');
  await p.locator('.reading summary').click();
  await p.getByText('鲁米',{exact:true}).click();
  assert.equal(await p.locator('.original').getAttribute('lang'),'fa');
  assert.match(await p.locator('.verse').textContent(),/芦笛/);
  await p.locator('#zone').selectOption('Asia/Tokyo');
  assert.match(await p.locator('#where').innerText(),/日本/);
  await p.locator('#region').selectOption('FR');
  assert.match(await p.locator('#where').innerText(),/法国/);
  await p.locator('#date').fill('2027-07-14');await p.locator('#date').dispatchEvent('change');
  assert.match(await p.locator('.fact').textContent(),/National Day/);
  await p.locator('#region').selectOption('none');
  await p.locator('#mood').selectOption('calm');
  await p.locator('#today').click();
  assert.match(await p.locator('#where').innerText(),/当地今天/);
  for(const width of [320,360,393,440,780,1080]){
   await p.setViewportSize({width,height:900});
   const broken=await p.evaluate(()=>{
     const problems=[];
     for(const item of catalog.cards)for(const lang of ['zh','en']){
      const card=paint('2027-01-04','CN',lang,item);el('current').replaceChildren(card);
      const a=card.querySelector('.art').getBoundingClientRect(),v=card.querySelector('.verse').getBoundingClientRect();
      if(lang==='zh'){
       const letters=[...card.querySelectorAll('.verse span')],text=card.querySelector('.verse');
       if(letters.map(e=>e.textContent).join('')!==item.zh.replaceAll('\n','')||text.getAttribute('aria-label')!==item.zh)problems.push([item.id,'reading order']);
       const day=card.querySelector('.date').getBoundingClientRect();
       for(const part of [...letters,card.querySelector('.seal'),card.querySelector('.credit')]){
        if(!part.textContent)continue;
        const r=part.getBoundingClientRect();
        if(r.left<a.left-1||r.right>a.right+1||r.top<a.top-1||r.bottom>a.bottom+1)problems.push([item.id,'clipped']);
        if(r.right>day.left+1&&r.top<day.bottom-1)problems.push([item.id,'date collision']);
       }
      }
      if(v.left<a.left-1||v.right>a.right+1||v.top<a.top-1||v.bottom>a.bottom+1||document.documentElement.scrollWidth>innerWidth)problems.push([item.id,lang]);
     }
     return problems;
   });
   assert.deepEqual(broken,[],width+'px '+JSON.stringify(broken.slice(0,10)));
  }
  assert.deepEqual(errors,[]);
  console.log('OK: date navigation, RTL, regional overrides, 144 cards × 2 languages × 6 widths.');
 }finally{await browser.close()}
})().catch(e=>{console.error(e.message);process.exitCode=1});
