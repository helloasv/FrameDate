const {test}=require('node:test');
const {strict:assert}=require('node:assert');
const {pathToFileURL}=require('node:url');
const path=require('node:path');
const {chromium}=require('playwright-core');
const url=pathToFileURL(path.join(__dirname,'../FrameDate.html')).href;
test('Playback, transparent photo, day changes and phone layouts', {timeout:55000},async t=>{
  const browser=await chromium.launch();
  t.after(()=>browser.close());
  const page=await browser.newPage({viewport:{width:393,height:852},isMobile:true,hasTouch:true,timezoneId:'Asia/Shanghai'});
  const problems=[];
  page.on('pageerror',error=>problems.push(error.message));
  page.on('request',r=>{if(/^https?:/.test(r.url()))problems.push(r.url())});
  page.setDefaultTimeout(6000);
  await page.clock.setFixedTime(new Date('2026-12-29T09:41:00+08:00'));
  await page.goto(url+'#motion');
  await page.waitForFunction(()=>Number(document.querySelector('#sample strong')?.textContent)<359);
  await page.tap('#play');
  const paused=await page.inputValue('.seek');
  await page.waitForTimeout(170);
  assert.equal(await page.inputValue('.seek'),paused);
  await page.tap('#play');await page.waitForFunction(x=>Number(document.querySelector('.seek').value)>Number(x),paused);
  await page.tap('#end');
  await page.locator('#sample.ready').waitFor({state:'visible'});
  assert.equal(await page.locator('#sample strong').textContent(),'Today');
  await page.tap('#sample canvas');assert.equal(await page.locator('dialog[open]').count(),1);await page.tap('dialog button');
  await page.emulateMedia({reducedMotion:'reduce'});
  const png=await page.evaluate(()=>{
    const c=document.createElement('canvas');c.width=960;c.height=522;
    const ctx=c.getContext('2d');ctx.fillStyle='#ee5d23';ctx.fillRect(290,0,350,522);
    return c.toDataURL().split(',')[1];
  });
  const photo={name:'transparent.png',mimeType:'image/png',buffer:Buffer.from(png,'base64')};
  await page.setInputFiles('.transport input',photo);
  await page.waitForFunction(()=>document.querySelector('#sample strong').textContent==='365');
  await page.fill('.seek','182');await page.fill('.seek','365');
  assert.deepEqual(await page.locator('#sample canvas').evaluate(c=>{
    const ctx=c.getContext('2d');
    return [ctx.getImageData(80,80,1,1).data[3],...ctx.getImageData(400,200,1,1).data];
  }),[0,238,93,35,255]);
  await page.tap('[data-size=standard]');
  await page.tap('.add');
  await page.fill('.fd-edit-title','七天后');
  await page.tap('[data-date="2027-01-05"]');
  await page.setInputFiles('.fd-edit-file',photo);
  await page.waitForFunction(()=>+document.querySelector('.fd-edit-art').value>=3);
  await page.tap('[data-toggle=pinned]');await page.tap('.fd-edit-save');
  const read=()=>page.locator('.screen .reading strong').textContent();
  assert.equal(await read(),'7');
  assert.equal(await page.locator('.screen .marks span').first().innerText(),'7');
  assert.equal(await page.locator('.screen input[type=range]').count(),0);
  for(const [width,height,size] of [[393,852,'standard'],[440,956,'max'],[360,800,'android'],[320,620,'standard']]){
    await page.setViewportSize({width,height});await page.tap('[data-size='+size+']');
    const issues=await page.evaluate(()=>Array.from(document.querySelectorAll('body,.bar,.screen,.cover,.item-name,.reading')).filter(e=>e.scrollWidth>e.clientWidth+1).map(e=>[e.className,e.scrollWidth,e.clientWidth]));
    assert.deepEqual(issues,[],String(width));
  }
  for(const [d,expect] of [['2027-01-04','1'],['2027-01-05','Today'],['2027-01-06','1']]){
    await page.clock.setFixedTime(new Date(d+'T09:00:00+08:00'));
    await page.evaluate(()=>window.dispatchEvent(new Event('focus')));
    assert.equal(await read(),expect);
  }
  assert.deepEqual(problems,[]);
});
