'use strict';
(() => {
  const $ = id => document.getElementById(id);
  const source = 'sunrise.jpg';
  const reducedMotion = window.matchMedia('(prefers-reduced-motion: reduce)');
  const strip = document.querySelector('.ticks');
  const stops = [...document.querySelectorAll('[data-day]')];
  let photo = null, raf = 0, remaining = 365, selection = 0;
  let elapsed = 0;
  for (let i = 0; i <= 60; i++) strip.appendChild(document.createElement('i'));

  function original(on) {
    $('picture').classList.toggle('original', on);
    $('compare').setAttribute('aria-pressed', String(on));
    $('compare').textContent = on ? '返回显影' : '查看原图';
  }
  function focusPhoto(days) {
    const box = $('picture');
    const a = Math.pow(Math.max(0, Math.min(1, days / 365)), .85);
    const tones = ` saturate(${1 - .34 * a}) contrast(${1 - .13 * a})`;
    box.style.setProperty('--lens', a > 0 ? `blur(${box.clientWidth * .0046 * a}px)${tones}` : 'none');
    box.style.setProperty('--rim', a > 0 ? `blur(${box.clientWidth * .016 * a}px)${tones}` : 'none');
    box.style.setProperty('--paper-veil', String(.085 * a));
    box.style.setProperty('--mist', String(.56 * a));
  }
  function show(days) {
    remaining = Math.max(0, Math.min(365, days));
    const n = Math.ceil(remaining);
    focusPhoto(remaining);
    $('range').value = String(365 - n);
    $('range').setAttribute('aria-valuetext', n ? `还有 ${n} 天` : '当天');
    const number = document.createElement('strong');
    number.textContent = n ? String(n) : '今天';
    $('value').replaceChildren(number, ...(n ? [document.createTextNode(' 天后')] : []));
    $('hint').textContent = n === 0 ? '等到了，清清楚楚。' : n > 180 ? (photo ? '薄雾里，仍能认出熟悉的表情。' : '薄雾里，画面已在眼前。') : '一点一点，靠近那一天。';
    strip.querySelector('.now')?.classList.remove('now');
    strip.children[Math.round((1 - remaining / 365) * 60)].classList.add('now');
    stops.forEach(button => button.setAttribute('aria-pressed', String(n === Number(button.dataset.day))));
  }
  function stop(pause = false) {
    cancelAnimationFrame(raf);
    raf = 0;
    if (!pause) elapsed = 0;
    $('play').textContent = elapsed ? '继续播放' : '播放 7 秒';
    $('play').setAttribute('aria-pressed', 'false');
  }
  function choose(days) { stop(); original(false); show(days); }
  $('range').addEventListener('input', event => choose(365 - Number(event.target.value)));
  stops.forEach(button => button.addEventListener('click', () => choose(Number(button.dataset.day))));
  $('play').addEventListener('click', () => {
    if (raf) { stop(true); return; }
    original(false);
    if (reducedMotion.matches) { show(0); return; }
    const start = performance.now() - elapsed;
    if (!elapsed) show(365);
    $('play').textContent = '暂停播放';
    $('play').setAttribute('aria-pressed', 'true');
    function animate(now) {
      // Seven seconds in total: pause on the first day, reveal, then pause on arrival.
      elapsed = Math.max(0, now - start);
      const progress = Math.max(0, Math.min(1, (elapsed - 650) / 4950));
      show(365 * (1 - progress));
      if (now - start >= 7000) { stop(); return; }
      raf = requestAnimationFrame(animate);
    }
    raf = requestAnimationFrame(animate);
  });
  $('compare').addEventListener('click', () => { stop(); original(!$('picture').classList.contains('original')); });
  function use(link) {
    const previous = photo;
    photo = link;
    $('sharp').src = $('frost').src = photo || source;
    if (previous) URL.revokeObjectURL(previous);
    $('sharp').alt = photo ? '所选本机照片，仅在当前页面显示' : '示例画作，莫奈《印象·日出》';
    $('title').textContent = photo ? '我的照片' : '去海边看日出';
    $('reset').hidden = !photo;
    $('message').textContent = '';
    $('file').value = '';
    choose(365);
  }
  $('reset').addEventListener('click', () => { selection++; use(null); $('message').textContent = '已清除所选照片，换回示例画作。'; });
  $('file').addEventListener('change', async event => {
    const item = event.target.files[0];
    if (!item) return;
    const current = ++selection;
    $('file').value = '';
    if (!/^image\/(png|jpeg|webp|avif)$/.test(item.type) || item.size > 33554432) {
      $('message').textContent = '请选择不超过 32 MB 的 JPEG、PNG、WebP 或 AVIF 照片，当前画面已保留。';
      return;
    }
    const link = URL.createObjectURL(item);
    const probe = new Image();
    probe.src = link;
    try {
      await probe.decode();
      if (current !== selection) { URL.revokeObjectURL(link); return; }
      use(link);
      $('message').textContent = '照片已在本页打开，没有上传。';
    } catch {
      URL.revokeObjectURL(link);
      if (current === selection) $('message').textContent = '这张照片无法在浏览器中打开，请换一张。当前画面已保留。';
    }
  });
  $('sharp').addEventListener('error', () => {
    if (photo) { selection++; use(null); $('message').textContent = '照片无法显示，已换回示例。请重新选择照片。'; }
    else $('message').textContent = '示例暂时无法显示，可以选择本机照片继续体验。';
  });
  function motionPreference() { $('motion-note').hidden = !reducedMotion.matches; if (reducedMotion.matches) stop(); }
  reducedMotion.addEventListener('change', motionPreference);
  new ResizeObserver(() => focusPhoto(remaining)).observe($('picture'));
  document.addEventListener('visibilitychange', () => { if (document.hidden) stop(true); });
  window.addEventListener('pagehide', () => { selection++; stop(); if (photo) use(null); });
  motionPreference();
  show(365);
})();
