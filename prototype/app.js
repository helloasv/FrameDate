(function(){
'use strict';
const dates=FrameDates;
let base=dates.today(), serial=0, events=[], scenes=[], showCard=false, activeSize='motion';
const sizes={standard:[393,852],max:[440,956],android:[360,800]};
const reminders={off:'不提醒',day:'当天',before:'提前一天',week:'提前一周'};
let dayOffset=0;
const q=(s,e=document)=>e.querySelector(s);
const qa=(s,e=document)=>Array.from(e.querySelectorAll(s));
const longDate=(d,year=true)=> (year?d.slice(0,4)+'年':'') + Number(d.slice(5,7))+'月'+Number(d.slice(8))+'日';
const weekday=d=>'星期'+'日一二三四五六'.at((dates.diff('1970-01-04',d)%7+7)%7);
const safe=x=>String(x).replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;').replaceAll('"','&quot;');
const sym={
 book:'<path d="M3 5q3-2 9 1 6-3 9-1v14q-4-2-9 1-5-3-9-1ZM12 6v14"/>',
 calendar:'<rect x="3" y="5" width="18" height="16" rx="3"/><path d="M7 3v4m10-4v4M3 10h18m-14 4h2m3 0h2m-7 3h2"/>',
 pencil:'<path d="m15 5 4 4M4 20l5-1L20 8q2-2 0-4-2-2-4 0L5 15Z"/>',
 alarm:'<path d="M5 16h14l-1.5-3V9a5.5 5.5 0 0 0-11 0v4L5 16ZM10 19q2 3 4 0M12 2v2"/>',
 grid:'<rect x="3" y="3" width="7" height="7" rx="2"/><rect x="14" y="3" width="7" height="7" rx="2"/><rect x="14" y="14" width="7" height="7" rx="2"/><rect x="3" y="14" width="7" height="7" rx="2"/>',
 trash:'<path d="M3 6h18M9 6V3h6v3M5 6l1.5 14q5.5 1 11 0L19 6M10 10v6m4-6v6"/>',
 clock:'<circle cx="12" cy="12" r="9"/><path d="M12 6v6l4 2"/>',
 play:'<path fill="currentColor" stroke="none" d="M6 3.8v16.4L20 12Z"/>',
 pause:'<path stroke-width="3.3" d="M8.5 5v14m7-14v14"/>',
 back:'<path d="M5 5v14M19 5 9 12l10 7Z"/>',
 end:'<path d="M19 5v14M5 5l10 7-10 7Z"/>',
 image:'<rect x="3" y="4" width="18" height="16" rx="3"/><path d="m3 15 5-5 6 6 3-3 4 4"/><circle cx="15.5" cy="8.5" r="1.2"/>',
 camera:'<path d="M3 7h4l2-3h6l2 3h4a1 1 0 0 1 1 1v10q0 2-2 2H4q-2 0-2-2V8Z"/><circle cx="12" cy="13" r="4.1"/>',
 plus:'<path d="M12 4v16M4 12h16"/>',
 dots:'<g fill="currentColor" stroke="none"><circle cx="5" cy="12" r="1.65"/><circle cx="12" cy="12" r="1.65"/><circle cx="19" cy="12" r="1.65"/></g>',
 pin:'<path d="M7 3h10m-8 0v7l-4 5h14l-4-5V3M12 15v7"/>',
 left:'<path d="M15 5l-7 7 7 7"/>',
 right:'<path d="M9 5l7 7-7 7"/>',
 save:'<path d="M12 3v12m-5-5 5 5 5-5M4 15v4q0 2 2 2h12q2 0 2-2v-4"/>',
 sun:'<circle cx="12" cy="12" r="4"/><path d="M12 2v2m0 16v2M2 12h2m16 0h2M5 5l1.6 1.6M19 19l-1.6-1.6M5 19l1.6-1.6M19 5l-1.6 1.6"/>',
 moon:'<path d="M20.8 14.1A9 9 0 0 1 10 3.2a9 9 0 1 0 10.8 10.9Z"/>',
 reset:'<path d="M3 11a9 9 0 1 1 2.3 7M3 5v6h6"/>',
 briefcase:'<rect x="2.5" y="7" width="19" height="13.5" rx="3"/><path d="M8 7V5q0-2 2-2h4q2 0 2 2v2M3 12q9 3 18 0m-9 0v3"/>',
 heart:'<path d="M12 20.6C4 15 2 11.8 2 8a5 5 0 0 1 10-1 5 5 0 0 1 10 1c0 3.8-2 7-10 12.6Z"/>',
 cake:'<path d="M3 20h18M4.5 20v-8a2 2 0 0 1 2-2h11a2 2 0 0 1 2 2v8M5 14q2.5 3.5 5 0 2 3.5 4 0 2.5 3.5 5 0M8 7V5m4 2V3m4 4V5"/>',
 flag:'<path d="M5 21V4m0 1c7-5 9 3 15-1v10c-6 4-8-4-15 1"/>',
 check:'<path d="M5 13l4 4L19 7"/>'
};
const icon=(name,w=21)=>`<svg viewBox="0 0 24 24" width="${w}" height="${w}" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${sym[name]}</svg>`;
const btn=(label,name,act,klass='sbtn')=>`<button class="${klass}" data-act="${act}" aria-label="${label}" title="${label}">${icon(name)}</button>`;
const signals='<svg width="73" height="16" viewBox="0 0 73 16" fill="currentColor"><rect x="0" y="9" width="3" height="5" rx="1"/><rect x="4.5" y="7" width="3" height="7" rx="1"/><rect x="9" y="4.5" width="3" height="9.5" rx="1"/><rect x="13.5" y="2" width="3" height="12" rx="1"/><path d="M22 5q8-7 16 0l-1.6 1.7q-6.4-5.5-12.8 0ZM25 8q5-4.6 10 0l-1.7 1.9q-3.3-3-6.6 0ZM28 11.5q2-2 4 0L30 14Z"/><rect x="44" y="2.5" width="24" height="11" rx="3.4" stroke="currentColor" fill="none" opacity=".65"/><rect x="46" y="4.5" width="19.5" height="7" rx="1.8"/><rect x="69.5" y="6" width="1.7" height="4" rx=".8" opacity=".6"/></svg>';
const info=e=>dates.describe(e,base);
const get=id=>events.find(e=>e.id===id);

const classify=e=>e.category==='工作'?'briefcase':e.title.includes('生日')?'cake':e.category==='纪念日'?'heart':'flag';
function seed(){
  const e=(id,title,day,category,pinned=false,annual=false,remind='off')=>({id,title,date:dates.add(base,day),category,annual,pinned,leap:'feb28',remind});
  events=[e('sea','我们去看海',183,'倒计时',true),e('work','新年提案交付',3,'工作',false,false,'day'),e('mom','妈妈的生日',8,'纪念日',false,true,'week'),e('date','我们在一起',-437,'纪念日'),e('run','第一次半程马拉松',41,'倒计时')];
  for(const sample of events){sample.start=dates.add(sample.date,-365);sample.art=sample.category==='工作'?1:0}
}
const assets=[],types=['Claude Monet  ·  Impression, Sunrise','Claude Monet  ·  The Poppy Field','自选照片'];
const sample=q('#sample');
const reduced=matchMedia('(prefers-reduced-motion:reduce)');
let current=0, demoDay=0, progress=0, playing=false, raf=0,fadeTime=0;
let demoTarget=dates.add(base,365);
const clamp=x=>Math.max(0,Math.min(1,x));
function initial(e){
  const {days,target}=info(e);
  let start=e.start;
  if(e.annual && target>e.date) {
    // Start of a new annual cycle, including leap-only anniversaries.
    const eventYear=Number(target.slice(0,4));
    for(let year=eventYear-1;year>=Number(e.date.slice(0,4));year--){
      const prior=dates.describe(e,year+'-01-01').target;
      if(prior<target){if(prior>start)start=prior;break}
    }
  }
  return Math.max(1,dates.diff(start,target));
}
function cover(e,detail=false){
  const d=info(e);
  return `<button class="cover" data-event="${e.id}" aria-label="${safe(e.title)}，${d.label}，${d.target}">
    ${Develop.markup()}
    <span class="cover-name">${e.pinned?icon('pin',14):''}<span>${safe(e.title)}</span></span></button>`;
}
function paintHome(s) {
  const el=q('.cover',s.root);if(!el)return;
  const e=get(el.dataset.event||s.id);if(!e)return;
  const {days,target}=info(e),span=initial(e);
  const asset=assets[e.art??(e.category==='工作'?1:0)];
  const end=clamp(1-days/span);
  const started=performance.now();
  function frame(now) {
    if(!el.isConnected||activeSize==='motion')return;
    const t=reduced.matches?1:clamp((now-started)/900);
    const ease=1-(1-t)**4;
    const arrival=days===0?t*t*(3-2*t):days<0?1:0;
    Develop.update(el,asset,span,days,target,arrival,now/1000,days<=0?1:end*ease);
    if(t<1)requestAnimationFrame(frame);
  }
  frame(started);
}
function line(e){
  const {days,target}=info(e), type=classify(e);
  const caption=target.replaceAll('-','.');
  const label=days===0?'今天':days>0?'还有':'已过';
  return `<button class="event ${type}" data-event="${e.id}" aria-label="${safe(e.title)}，${info(e).label}">
    <span class="glyph">${icon(type,19)}</span>
    <span class="item-name"><b>${safe(e.title)}</b><small>${caption}${e.annual?' <em>每年</em>':''}</small></span>
    <span class="count ${days===0?'today':''} ${Math.abs(days)>9999?'long':''}">${days===0?'今天':'<em>'+label+'</em><b>'+Math.abs(days)+'</b>天'}</span>
    ${icon('right',14)}</button>`;
}
function home(s){
  const filtered=events.filter(e=>s.filter==='全部'||e.category===s.filter);
  const key=e=>info(e).days<0?[1,-info(e).days]:[0,info(e).days];
  filtered.sort((a,b)=>key(a)[0]-key(b)[0]||key(a)[1]-key(b)[1]);
  const lead=filtered.find(e=>e.pinned)||filtered[0];
  s.root.innerHTML=`<header class="top"><h1>${base.slice(8)} ${new Date(base+'T12:00:00Z').toLocaleDateString('en',{timeZone:'UTC',month:'short'}).toUpperCase()}<small>${base.slice(0,4)} · ${weekday(base)}</small></h1><button class="to-book" data-act="daily" aria-label="小毛日签">${icon('book',17)}日签</button>${btn('更多选项','dots','settings')}${btn('新建日子','plus','add','round add')}</header>
    ${lead?cover(lead):''}
    <div class="tabs" role="group" aria-label="日子分类">${['全部','工作','纪念日','倒计时'].map(k=>`<button data-filter="${k}" aria-pressed="${k===s.filter}">${k}</button>`).join('')}</div>
    <div class="list">${lead?filtered.filter(e=>e!==lead).map(line).join(''):`<div class="empty">${events.length?'这个分类还没有日子':'有哪一天，你想记得？'}<button data-act="add">＋ 记一个日子</button></div>`}</div>
    ${showCard?'<button class="short-daily" data-act="daily">'+Daybook.art(Daybook.at(base))+'<span>'+Daybook.cards[Daybook.at(base)].lines.join('<br>')+'</span>'+icon('right',16)+'</button>':''}`;
  paintHome(s);
}
function panel(s,title,body,action=''){
  s.root.innerHTML=`<section class="panel"><header class="top">${btn('返回','left','back')}${title}${action||'<div style="width:44px"></div>'}</header>${body}</section>`;
}
function detail(s,e){
  const {target,elapsed,years,days}=info(e);
  const row=(symbol,title,value)=>`<div class="property"><span class="tool-icon">${icon(symbol,18)}</span><span>${title}</span><b>${value}</b></div>`;
  panel(s,'日子详情',`${cover(e,true)}
    <div class="engraved">
     ${row('grid','分类',e.category)}
     ${row('calendar',e.annual?'下一次':'目标日','<time>'+target.replaceAll('-','.')+'</time>'+(e.annual?' · 每年':''))}
     ${e.annual&&elapsed>=0?row('heart','起始日',longDate(e.date)+' · 已满 '+years+' 年'):''}
     ${row('clock',days>0?'开始显影':'完整画面',days>0?'<time>'+dates.add(target,-initial(e)).replaceAll('-','.')+'</time>':'点上方查看原图')}
     ${row('alarm','提醒',reminders[e.remind]+(e.remind!=='off'?' · 演示':''))}
    </div>
    <button class="pin-row" data-act="pin"><span class="tool-icon">${icon('pin',18)}</span>${e.pinned?'取消封面置顶':'设为封面'}<span class="pin-switch ${e.pinned?'on':''}" aria-hidden="true"></span></button>
    <button class="erase" data-act="delete">${icon('trash',16)}删除这个日子</button>`,btn('编辑','pencil','edit'));
  paintHome(s);
  const c=q('.cover',s.root);c.disabled=info(e).days>0;c.removeAttribute('data-event');
  if(!c.disabled)c.onclick=()=>enlarge(e.art??(e.category==='工作'?1:0));
}
function daily(s){
  const iso=dates.add(base,dayOffset), index=Daybook.at(iso),card=Daybook.cards[index];
  const month=new Date(iso+'T00:00:00Z').toLocaleDateString('en',{month:'long',timeZone:'UTC'}).toUpperCase();
  panel(s,'小毛日签',`<article class="leaf">
    <div class="foliodate"><div><span>${month}</span><strong>${iso.slice(8)}</strong><small>${iso.slice(0,4)} · ${weekday(iso)}</small></div>
    <div class="verse"><p>${card.lines.join('<br>')}</p><small>${card.by} ${card.source}</small></div></div>
    <div class="story-artwork">${Daybook.art(index)}<b><em>宜</em>${card.tag}</b></div>
    <div class="postscript">${card.aside}</div><div class="sign"><i></i>小毛</div>
  </article>
  <div class="leafnav">${btn('前一天','left','day-prev')}<button data-act="day-now">${dayOffset===0?'今天':iso.replaceAll('-','.')}</button>${btn('后一天','right','day-next')}</div>`,
  btn('保存图文日签','save','day-save'));
  const leaf=q('.leaf',s.root);let x,y;
  leaf.ontouchstart=e=>{x=e.touches[0].clientX;y=e.touches[0].clientY};
  leaf.ontouchend=e=>{const dx=e.changedTouches[0].clientX-x;if(Math.abs(dx)>55&&Math.abs(e.changedTouches[0].clientY-y)<36){dayOffset+=dx<0?1:-1;daily(s)}};
}
function settings(s){
  panel(s,'偏好设置',`<h2>日帧</h2>
    <button class="pref" data-act="theme">深色外观<span>${document.body.classList.contains('dark')?'开启':'关闭'}</span></button>
    <button class="pref" data-act="show">首页显示「今日一帧」<span>${showCard?'开启':'关闭'}</span></button>

    <button class="pref" data-act="restore">还原示例日子<span>${icon('reset',17)}</span></button>
    <p class="note">这是离线交互原型。数据只在本次预览中保留，刷新后还原。提醒仅演示设置，不会发送系统通知。请使用示例数据。</p>
    <p class="note">「显影动画」使用独立示例，不会改变已保存的日子。真实事件按设备当天的日期展示。</p>`);
}
function editor(s){
  const blank={id:'',title:'',category:s.filter==='全部'?'倒计时':s.filter,date:base,annual:false,leap:'feb28',pinned:false,remind:'off'};
  mountEditor(s.root, s.id? get(s.id):blank,{
    async addPhoto(file){
      if(!['image/jpeg','image/png','image/webp'].includes(file.type))throw Error('type');
      const idx=Math.max(3,assets.length);
      assets[idx]=null;
      const url=URL.createObjectURL(file);
      try{await loadArt(url,idx);types[idx]='本地照片';return idx}
      catch(e){URL.revokeObjectURL(url);throw e}
    },
    close:()=>go(s,s.id?'detail':'home',s.id),
    save(e){
      if(e.id&&!get(e.id)){go(s,'home');return;}
      const prior=get(e.id);
      if(!prior||prior.date!==e.date||prior.annual!==e.annual||prior.leap!==e.leap)e.start=base;
      if(e.pinned)events.forEach(x=>x.pinned=false);
      if(e.id) Object.assign(get(e.id),e);
      else { e.id='saved'+(++serial);events.push(e); }
      s.filter='全部'; go(s,'home'); sync(s);
      const row=qa('[data-event]',s.root).find(el=>el.dataset.event===e.id);
      if(row){row.scrollIntoView({block:'nearest'});flash(row)}
    }
  });
}
function flash(el){
  if(!matchMedia('(prefers-reduced-motion:reduce)').matches) el.animate([{opacity:.36},{opacity:1}],{duration:330,easing:'ease-out'});
}
function go(s,view,id=''){
  s.view=view;s.id=id;
  if(view!=='editor'){
    for(let n=3;n<assets.length;n++){
      if(assets[n]&&!events.some(e=>e.art===n)){URL.revokeObjectURL(assets[n].img.src);assets[n]=null}
    }
  }
  s.root.scrollTop=0;
  if(view==='home')home(s);
  if(view==='detail')detail(s,get(id));
  if(view==='editor')editor(s);
  if(view==='daily'){dayOffset=0;daily(s)}
  if(view==='settings')settings(s);

  if(view==='delete')panel(s,'删除日子',`<h2>删除「${safe(get(id).title)}」？</h2><p class="note">这条日子会从当前预览中移除。</p><button class="pref remove" data-act="confirm">确认删除</button><button class="pref" data-act="cancel">保留日子</button>`);
  if(view==='restore')panel(s,'还原示例',`<h2>还原所有预览？</h2><p class="note">本次预览中新建和修改的内容会丢失。</p><button class="pref remove" data-act="reset">还原示例日子</button><button class="pref" data-act="back">取消</button>`);
  s.label.textContent=({home:'我的日子',detail:'日子详情',settings:'偏好设置',delete:'删除日子',restore:'还原示例',daily:'每日一帧',editor:id?'编辑日子':'新建日子'})[view];
  const main=s.root.firstElementChild;
  if(!matchMedia('(prefers-reduced-motion:reduce)').matches&&view!=='home')main.classList.add('show');
}
function sync(source){
  for(const s of scenes){
    if(s===source)continue;
    if(s.id&&!get(s.id))go(s,'home');
    else if(['detail','settings','home'].includes(s.view))go(s,s.view,s.id);
  }
}
function appearance(){
  const dark=document.body.classList.contains('dark');
  q('#scheme').innerHTML=icon(dark?'sun':'moon',18);
  q('#scheme').title=dark?'浅色外观':'深色外观';q('#scheme').setAttribute('aria-label',q('#scheme').title);
  scenes.forEach(s=>{if(s.view==='settings')settings(s)});
}
function toggleTheme(){document.body.classList.toggle('dark');appearance()}
function route(s,el){
  const {act,event,filter}=el.dataset;
  if(filter){s.filter=filter;home(s);flash(q('.cover,.empty',s.root));return}
  if(event){go(s,'detail',event);return}
  if(!act)return;
  switch(act){
    case 'daily': go(s,'daily');break;
    case 'day-prev':case 'day-next':case 'day-now':
      dayOffset=act==='day-now'?0:dayOffset+(act==='day-prev'?-1:1);daily(s);break;
    case 'day-save':saveDay(dates.add(base,dayOffset));break;
    case 'back': go(s,'home');break;
    case 'add':go(s,'editor');break;
    case 'edit':go(s,'editor',s.id);break;
    case 'settings':case 'restore':go(s,act);break;
    case 'delete':go(s,'delete',s.id);break;
    case 'cancel':go(s,'detail',s.id);break;
    case 'confirm':events=events.filter(e=>e.id!==s.id);go(s,'home');sync(s);break;
    case 'pin':{const value=!get(s.id).pinned;events.forEach(e=>e.pinned=e.id===s.id&&value);go(s,'home');sync(s);break}
    case 'theme':toggleTheme();break;
    case 'show':showCard=!showCard;sync();break;
    case 'reset':reset();break;

  }
}
const phone={root:q('.screen'),label:q('.stage-label b'),filter:'全部'};
scenes=[phone];
q('.stats').innerHTML='9:41'+signals;
phone.root.addEventListener('click',ev=>{const b=ev.target.closest('button');if(b&&phone.root.contains(b))route(phone,b)});
function resize(){
  const [w,h]=sizes[activeSize]||sizes.standard;
  document.documentElement.style.setProperty('--scale',String(Math.min(1.1,Math.max(.49,(innerHeight-164)/(h+22)))));
}
function device(size) {
  stop();
  const isMotion=size==='motion';
  activeSize=size;
  q('.demo').hidden=!isMotion;q('.stage').hidden=isMotion;
  for(const b of qa('[data-size]'))b.setAttribute('aria-pressed',String(b.dataset.size===size));
  document.body.classList.toggle('android',size==='android');
  if(isMotion){show(progress,fadeTime);return}
  const [w,h]=sizes[size];
  document.documentElement.style.setProperty('--w',w+'px');document.documentElement.style.setProperty('--h',h+'px');
  q('.stage-label span').textContent=w+' × '+h+(size==='android'?' dp':' pt');
  resize();paintHome(phone);
}
function updateButton(){
  const b=q('#play');
  b.classList.toggle('running',playing);
  b.innerHTML=icon(playing?'pause':progress===1&&fadeTime===1?'reset':'play',20);
  b.title=playing?'暂停':progress===1&&fadeTime===1?'重新播放':'播放';
  b.setAttribute('aria-label',b.title);
}
function stop(){playing=false;cancelAnimationFrame(raf);updateButton()}
function show(p,finish=p===1?1:0,time=0){
  fadeTime=finish;progress=clamp(p);demoDay=Math.max(0,Math.ceil(365-progress*365-1e-6));
  Develop.update(sample,assets[current],365,demoDay,demoTarget,finish,time,progress);
  const clear=finish>=1&&demoDay===0;
  sample.classList.toggle('ready',clear);
  const art=q('canvas',sample);
  art.tabIndex=clear?0:-1;
  if(clear){art.removeAttribute('aria-hidden');art.setAttribute('role','button');art.setAttribute('aria-label','查看完整画作')}
  else {art.setAttribute('aria-hidden','true');art.removeAttribute('role');art.removeAttribute('aria-label')}
  const text=clear?types[current]+'　·　点画面查看全图':'拖动刻度，预览从 365 天到今天的变化';
  const cap=q('.caption');
  if(cap.textContent!==text)cap.textContent=text;
}
// 12.9 s of elapsed days, then a 900 ms arrival. No frame can show the original early.
const RUN=12900, FADE=900;
function timeline(ms) {
  const t=clamp((ms-550)/RUN);
  const p=t<.78?t:1-.22*(1-(t-.78)/.22)**2;
  const f=clamp((ms-RUN-550)/FADE);
  show(p,f*f*(3-2*f),ms/1000);
}
function play(){
  if(playing){stop();return}
  if(progress===1&&fadeTime===1)show(0);
  const t=progress<.78?progress:.78+.22*(1-Math.sqrt((1-progress)/.22));

  const elapsed=progress===0?0:t*RUN+550+(progress===1?FADE*(.5-Math.sin(Math.asin(1-2*fadeTime)/3)):0);
  const begin=performance.now()-elapsed;
  playing=true;updateButton();
  let last=-1000;
  const loop=now=>{
    if(!playing)return;
    const ms=now-begin;
    const finished=ms>=RUN+550+FADE;
    if(finished||ms-last>=1000/36){timeline(ms);last=ms}
    if(finished){stop();return}
    raf=requestAnimationFrame(loop);
  };
  raf=requestAnimationFrame(loop);
}
function enlarge(i) {
  const modal=q('#large');
  q('img',modal).src=assets[i].img.src;
  q('div',modal).textContent=types[i];modal.showModal();
}
q('#large').onclick=()=>q('#large').close();
async function loadArt(url,index){
  const img=new Image();img.src=url;await img.decode();
  assets[index]={...Develop.prepare(img,index>=2),img};
}
function reset(){
  if(assets[2]){URL.revokeObjectURL(assets[2].img.src);assets[2]=null}
  stop();current=0;show(0);seed();showCard=false;phone.filter='全部';go(phone,'home');updateButton();
}
async function start(){
  sample.innerHTML=Develop.markup(true);
  await Promise.all(ART.map((url,i)=>loadArt(url,i)));
  await document.fonts.load('16px Writer');
  q('#scheme').onclick=toggleTheme;
  q('#reset').innerHTML=icon('reset',17);q('#reset').title='还原示例';q('#reset').setAttribute('aria-label','还原示例');
  q('#reset').onclick=()=>{if(confirm('还原示例并清除本次预览中的修改？'))reset()};
  for(const [id,i] of [['picture','image'],['end','end'],['rewind','back'],['upload','camera']])q('#'+id).innerHTML=icon(i,18);
  q('#play').onclick=play;
  q('#picture').onclick=()=>{stop();current=current===0?1:0;show(0);updateButton();if(!reduced.matches)play()};
  q('#rewind').onclick=()=>{stop();show(0);updateButton()};
  q('#end').onclick=()=>{stop();if(reduced.matches){show(1);updateButton()}else{show(1,0);play()}};
  const pick=q('.transport input');
  q('#upload').onclick=()=>{stop();pick.click()};
  pick.onchange=async()=>{
    const file=pick.files[0];if(!file)return;
    const url=URL.createObjectURL(file);
    try {
      if(!['image/jpeg','image/png','image/webp'].includes(file.type))throw Error('type');
      const previous=assets[2]?.img.src;await loadArt(url,2);if(previous)URL.revokeObjectURL(previous);

      current=2;show(0);updateButton();
      if(!reduced.matches)play();
    }catch{URL.revokeObjectURL(url);q('.caption').textContent='无法打开，请选用 JPG、PNG 或 WebP 图片。'}
    pick.value='';
  };
  const seek=q('.seek');
  seek.onpointerdown=stop;
  seek.oninput=()=>{stop();show(seek.valueAsNumber/365);updateButton()};
  const canvas=q('canvas',sample);
  canvas.onclick=()=>{if(sample.classList.contains('ready'))enlarge(current)};
  canvas.onkeydown=e=>{if(e.key==='Enter'||e.key===' '){e.preventDefault();canvas.click()}};
  qa('[data-size]').forEach(b=>b.onclick=()=>{device(b.dataset.size);if(b.dataset.size==='motion'&&progress===0&&!reduced.matches)play()});
  addEventListener('resize',resize);
  document.addEventListener('visibilitychange',()=>{if(document.hidden)stop()});
  function checkDate(){
    const next=dates.today();if(next===base)return;
    base=next;demoTarget=dates.add(base,365);
    if(['home','detail','daily'].includes(phone.view))go(phone,phone.view,phone.id);
    if(activeSize==='motion'&&!playing)show(progress,fadeTime);
  }
  setInterval(checkDate,30000);addEventListener('focus',checkDate);
  reset();appearance();
  function openPreview(){
    const direct=location.hash.slice(1);
    device(direct==='motion'?'motion':'standard');
    if(direct==='daily')go(phone,'daily');
    if(direct==='motion'&&!reduced.matches)play();
  }
  addEventListener('hashchange',openPreview);
  openPreview();
}
start().catch(err=>{console.error(err);q('.demo').hidden=false;q('.caption').textContent='文件未完整载入，请在浏览器中打开本地 HTML。'});
})();
