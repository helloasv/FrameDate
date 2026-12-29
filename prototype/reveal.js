// Original implementation of an event-dependent, progressive painting.
// Render levels offscreen once. A blur works even on browsers lacking canvas.filter.
globalThis.Develop=(()=>{
  const W=960,H=522;
  const clamp=x=>Math.min(1,Math.max(0,x));
  const smooth=(a,b,x)=>{const t=clamp((x-a)/(b-a));return t*t*(3-2*t)};
  const buffer=(w,h)=>{const c=document.createElement('canvas');c.width=w;c.height=h;return c};
  function blur(data,w,h,r) {
    let a=new Uint8ClampedArray(data),b=new Uint8ClampedArray(a.length);
    for(let pass=0;pass<6;pass++){
      const cross=pass%2, len=cross?h:w, lines=cross?w:h, step=cross?w*4:4, base=cross?4:w*4;
      for(let l=0;l<lines;l++) {
        for(let c=0;c<4;c++){
          const start=l*base+c;
          let sum=0;
          for(let i=-r;i<=r;i++)sum+=a[start+Math.max(0,i)*step];
          for(let i=0;i<len;i++){
            b[start+i*step]=sum/(2*r+1);
            sum+=a[start+Math.min(i+r+1,len-1)*step]-a[start+Math.max(i-r,0)*step];
          }
        }
      }
      [a,b]=[b,a];
    }
    return new ImageData(a,w,h);
  }
  // Preserve high-frequency detail at the centre even at day 365.
  // Blend two full-resolution rasters. No grids or tile averaging are involved.
  function prepare(img, photo=false) {
    const src=buffer(W,H),ctx=src.getContext('2d');
    const iw=img.naturalWidth,ih=img.naturalHeight,k=Math.max(W/iw,H/ih);
    ctx.imageSmoothingQuality='high';
    ctx.drawImage(img,(W-iw*k)/2,(H-ih*k)/2,iw*k,ih*k);
    const pixels=ctx.getImageData(0,0,W,H).data;
    const soft=blur(pixels,W,H,photo?3:5);
    const cloud=buffer(W,H),rgba=soft.data;
    for(let y=0;y<H;y++){
      for(let x=0;x<W;x++){
        const i=(y*W+x)*4;
        const radius=Math.hypot(x/W-.5,y/H-.45);
        const edge=smooth(.19,.69,radius);
        const weight=photo ? .09+.49*edge:.35+.56*edge;
        const mist=photo ? .018+.16*edge:.065+.21*edge;
        const lum=.26*pixels[i]+.61*pixels[i+1]+.13*pixels[i+2];
        for(let c=0;c<3;c++){
          const v=pixels[i+c]+(rgba[i+c]-pixels[i+c])*weight;
          const muted=v+(lum-v)*(photo ? .08:.26);
          rgba[i+c]=muted+((249-3*c)-muted)*mist;
        }
        rgba[i+3]=pixels[i+3];
      }
    }
    cloud.getContext('2d').putImageData(soft,0,0);
    return {src,cloud};
  }
  function paint(canvas,asset,p,finish=0){
    if(!asset)return;
    if(canvas.width!==W||canvas.height!==H){canvas.width=W;canvas.height=H}
    const ctx=canvas.getContext('2d');
    const veil=(.23+.77*Math.pow(1-clamp(p),1.16))*(1-clamp(finish));
    ctx.globalAlpha=1;
    ctx.clearRect(0,0,W,H);
    ctx.drawImage(asset.src,0,0);
    if(veil>0){
      ctx.globalAlpha=veil;
      ctx.drawImage(asset.cloud,0,0);
      ctx.globalAlpha=1;
    }
  }
  const label=(r)=>r===0?'今天':r<0?'已过 '+Math.abs(r)+' 天':'还有 '+r+' 天';
  function markup(demo=false){
    const ticks=Array.from({length:73},(_,i)=>'<i style="left:'+i*100/72+'%;height:'+(i%18===0?4.4:i%3===0?3.2:1.85)+'cqw"></i>').join('');
    return '<div class="ephe"><canvas width="960" height="522" aria-hidden="true"></canvas><div class="measure"><div class="rulers">'+ticks+
      '<div class="spent"></div><b class="caret"></b></div><div class="marks"></div>'+
      (demo?'<input class="seek" type="range" min="0" max="365" step="1" value="0" aria-label="已走过的天数，可拖动预览">':'')+
      '</div><div class="reading"><div><strong></strong><span></span></div><time></time></div></div>';
  }
  function update(el,asset,span,remaining,target,finish,time=0,fraction=null){
    const p=fraction===null?clamp(1-remaining/Math.max(1,span)):fraction;
    const e=el.querySelector('.ephe');
    const marks=e.querySelector('.marks');
    if(!marks.childElementCount) {
      const count=span>=8?4:span>=2?2:1;
      for(let i=0;i<=count;i++){
        const mark=document.createElement('span');mark.textContent=Math.round(span*(1-i/count));
        mark.style.left=(100*i/count)+'%';marks.appendChild(mark);
      }
    }
    e.style.setProperty('--done',p*100+'%');
    const read=e.querySelector('strong');
    read.textContent=remaining===0?'Today':Math.abs(remaining);
    const phone=e.closest('.screen');
    if(phone){
      e.classList.toggle('past',remaining<0);
      e.classList.toggle('today',remaining===0);
      e.classList.toggle('digits',Math.abs(remaining)>999);
      e.classList.toggle('big-digits',Math.abs(remaining)>99999);
    }
    read.nextElementSibling.textContent=phone?(remaining===0?'':'天'):remaining===0?'':remaining>0?'d left':'d ago';
    const t=e.querySelector('time');t.textContent=target.replaceAll('-','.');t.dateTime=target;
    const seek=e.querySelector('input');
    if(seek){seek.value=span-remaining;seek.setAttribute('aria-valuetext',label(remaining))}
    paint(e.querySelector('canvas'),asset,p,finish,time);
  }
  return {prepare,paint,markup,update};
})();
