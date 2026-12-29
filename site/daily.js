'use strict';
(() => {
  const cards = window.FrameCards;
  const book = document.querySelector('.book');
  if (!book || !cards?.length) return;
  const dialog = document.querySelector('.cinema');
  const movie = dialog.querySelector('video');
  const link = document.querySelector('.film-link');
  if (dialog.showModal && movie.canPlayType('video/mp4')) {
    link.addEventListener('click', event => {
      if (event.ctrlKey || event.metaKey || event.shiftKey || event.altKey) return;
      event.preventDefault();
      dialog.showModal();
      sync();
      movie.src = link.href;
      movie.play().catch(() => {}); // Native controls remain available if playback is restricted.
    });
    dialog.querySelector('button').onclick = () => dialog.close();
    dialog.addEventListener('click', e => {
      const r = dialog.getBoundingClientRect();
      if (e.clientX < r.left || e.clientX > r.right || e.clientY < r.top || e.clientY > r.bottom) dialog.close();
    });
    dialog.addEventListener('close', () => {
      movie.pause();
      movie.removeAttribute('src');
      movie.load();
      sync();
    });
  }
  const motion = window.matchMedia('(prefers-reduced-motion: reduce)');
  const controls = book.querySelector('.reader-controls');
  const toggle = book.querySelector('.motion');
  const count = book.querySelector('.folio');
  const status = book.querySelector('.announce');
  const two = n => String(n).padStart(2, '0');
  const make = (tag, name, text) => {
    const node = document.createElement(tag);
    node.className = name;
    if (text != null) node.textContent = text;
    return node;
  };
  const leaf = make('div', 'leaf');
  leaf.tabIndex = 0;
  leaf.setAttribute('role', 'group');
  leaf.setAttribute('aria-roledescription', '日签');
  leaf.setAttribute('aria-label', '小毛日签，左右滑动或按方向键翻页');
  let current = 0, playing = !motion.matches, visible = false, weather;
  const position = (element, x, y) => {
    element.style.left = x / 10 + '%';
    element.style.top = y / 15.4 + '%';
  };
  function sheet(card) {
    const page = make('div', 'sheet');
    const {art, stamp, glyphs} = card.ink;
    const wash = make('div','wash');
    position(wash, art[0] - art[2] / 2, art[1]);
    wash.style.width = art[2] / 10 + '%';
    const image = make('div', 'watercolor');
    const index = card.art - 4;
    image.style.backgroundPosition = (index % 2 ? '100%' : '0%') + ' ' + (index >= 2 ? '100%' : '0%');
    wash.setAttribute('role','img');
    wash.setAttribute('aria-label', card.description);
    wash.append(image, make('canvas', 'ambience'));
    const date = make('time','',card.month);
    date.append(make('b','',two(card.day)));
    const verse = make('blockquote','inscription');
    const chars = Array.from(card.zh.replaceAll('\n',''));
    glyphs.forEach(([x,y,size,face],i) => {
      const ch = make('span',face ? 'glyph ink' : 'glyph', chars[i]);
      ch.style.fontSize = size / 10 + 'cqw';
      position(ch,x,y);
      verse.append(ch);
    });
    const seal = make('span','chop');
    for (const ch of card.seal) seal.append(make('span','',ch));
    position(seal,stamp[0],stamp[1]);
    page.append(wash,date,verse,seal);
    if (card.by !== '日帧') page.append(make('span','credit',card.by));
    return page;
  }
  function sync() {
    toggle.classList.toggle('paused',!playing);
    toggle.textContent = playing ? '暂停动效' : '播放动效';
    toggle.setAttribute('aria-label', playing ? '暂停画中动效' : '播放画中动效');
    weather?.setPlaying(playing && visible && !document.hidden && !dialog.open);
  }
  function turn(step) {
    current = (current + step + cards.length) % cards.length;
    const card = cards[current], next = sheet(card);
    const previous = leaf.lastElementChild;
    // Keep one incoming and at most one outgoing page, even on rapid swipes.
    while (leaf.childElementCount > 1) leaf.firstElementChild.remove();
    weather?.destroy();
    leaf.append(next);
    if (previous) {
      previous.setAttribute('aria-hidden','true');
      if (motion.matches || !leaf.animate) previous.remove();
      else {
        previous.getAnimations().forEach(a => a.cancel());
        const transition = {duration:500,easing:'cubic-bezier(.2,.8,.22,1)',fill:'both'};
        previous.animate([{transform:'none'},{transform:'translateX(' + -step*23 + '%)',opacity:0}],transition)
          .onfinish = () => previous.remove();
        next.animate([{transform:'translateX(' + step*100 + '%)',boxShadow:'0 0 38px #3b2f212b'},
          {transform:'none',boxShadow:'0 0 0 #3b2f2100'}],transition);
      }
      status.textContent = card.seal + '。' + card.zh + ' ' + card.by;
    }
    count.textContent = two(current+1) + ' / ' + two(cards.length);
    if (window.FrameWeather) {
      weather = window.FrameWeather(next.querySelector('canvas'));
      weather.setScene(card.art - 4);
      sync();
    } else toggle.hidden = true;
  }
  book.querySelector('.artwork').replaceWith(leaf);
  controls.hidden = false;
  document.querySelector('.flip-hint').textContent = '左右滑动，或用箭头翻看四张日签。';
  book.querySelector('.previous').onclick = () => turn(-1);
  book.querySelector('.next').onclick = () => turn(1);
  toggle.onclick = () => { playing = !playing; sync(); };
  leaf.onkeydown = event => {
    if (event.key === 'ArrowLeft' || event.key === 'ArrowRight') {
      event.preventDefault(); turn(event.key === 'ArrowRight' ? 1 : -1);
    }
  };
  let start;
  leaf.onpointerdown = event => {
    if (!event.isPrimary || event.button !== 0) return;
    leaf.setPointerCapture(event.pointerId);
    start = {x:event.clientX,y:event.clientY};
  };
  leaf.onpointercancel = () => { start = null; };
  leaf.onpointerup = event => {
    if (!start || !event.isPrimary) return;
    const dx = event.clientX - start.x, dy = event.clientY - start.y;
    start = null;
    if (Math.abs(dx) > 30 && Math.abs(dx) > Math.abs(dy)*1.25) turn(dx < 0 ? 1 : -1);
  };
  document.addEventListener('visibilitychange',sync);
  motion.addEventListener('change', () => { playing = !motion.matches; sync(); });
  new IntersectionObserver(entries => { visible = entries.at(-1).isIntersecting; sync(); }).observe(leaf);
  turn(0);
})();
