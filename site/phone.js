'use strict';
(() => {
  const visual = document.querySelector('.hero-visual');
  const phone = visual?.querySelector('.phone');
  const picture = phone?.querySelector('picture');
  if (!picture || visual.classList.contains('phone-interactive')) return;
  const motion = matchMedia('(prefers-reduced-motion: reduce)');
  const preview = new Image();
  preview.src = new URL('try/sunrise.jpg', document.baseURI).href;
  // Keep the native screenshot untouched if the enhancement asset cannot load.
  preview.decode().then(mount).catch(() => {});

  function mount() {
    const make = (tag, className, text) => {
      const element = document.createElement(tag);
      if (className) element.className = className;
      if (text !== undefined) element.textContent = text;
      return element;
    };
    const screen = make('div', 'phone-screen');
    phone.insertBefore(screen, picture);
    screen.append(picture);
    const scene = make('div', 'phone-scene');
    scene.setAttribute('aria-hidden', 'true');
    scene.append(make('div', 'phone-scene-sharp'), make('div', 'phone-scene-rim'));
    const detail = make('div', 'phone-detail');
    detail.setAttribute('aria-hidden', 'true');
    const ticks = make('div', 'phone-native-ticks');
    for (let i = 0; i <= 60; i++) ticks.append(make('i'));
    const scale = make('div', 'phone-native-scale');
    scale.append(make('span', '', '365 天'), make('span', '', '目标日'));
    const info = make('div', 'phone-native-info');
    const title = make('div', 'phone-native-title', '去海边看日出');
    const date = make('span', 'phone-native-date');
    title.append(date);
    const count = make('div', 'phone-native-value');
    const prefix = make('span', '', '还有');
    const number = make('strong');
    const suffix = make('span', '', '天');
    count.append(prefix, number, suffix);
    info.append(title, count);
    detail.append(ticks, scale, info);
    screen.append(scene, detail);

    const controls = make('div', 'phone-controls');
    controls.setAttribute('role', 'group');
    controls.setAttribute('aria-label', '照片显影交互预览');
    const head = make('div', 'phone-controls-head');
    const label = make('label', '', '拖动，靠近那一天');
    label.htmlFor = 'phone-reveal-range';
    const output = make('output');
    output.htmlFor = label.htmlFor;
    const range = make('input');
    range.type = 'range'; range.id = label.htmlFor;
    range.min = '0'; range.max = '365'; range.step = '1';
    const foot = make('div', 'phone-controls-foot');
    const ends = make('span', 'phone-controls-ends');
    ends.setAttribute('aria-hidden', 'true');
    ends.append(make('span', '', '365 天'), make('span', '', '当天'));
    const actions = make('div', 'phone-controls-actions');
    const play = make('button', '', '播放 7 秒');
    const replay = make('button', '', '重播');
    play.type = replay.type = 'button';
    play.setAttribute('aria-pressed', 'false');
    replay.setAttribute('aria-label', '从剩余 365 天重新播放显影');
    actions.append(play, replay); head.append(label, output); foot.append(ends, actions);
    controls.append(head, range, foot);
    visual.append(controls);
    visual.classList.add('phone-interactive');

    let raf = 0, elapsed = 0, remaining = 365, visible = false, automatic = false, interacted = false;
    function focusPhoto() {
      // Same lens, rim mask and paper veil as try/reveal.js.
      const a = Math.pow(Math.max(0, Math.min(1, remaining / 365)), .85);
      const tones = ` saturate(${1 - .34 * a}) contrast(${1 - .13 * a})`;
      scene.style.setProperty('--phone-lens', a > 0 ? `blur(${scene.clientWidth * .0046 * a}px)${tones}` : 'none');
      scene.style.setProperty('--phone-rim', a > 0 ? `blur(${scene.clientWidth * .016 * a}px)${tones}` : 'none');
      scene.style.setProperty('--phone-paper', String(.085 * a));
      scene.style.setProperty('--phone-mist', String(.56 * a));
    }
    function show(days) {
      remaining = Math.max(0, Math.min(365, days));
      const n = Math.ceil(remaining);
      focusPhoto();
      range.value = String(365 - n);
      range.setAttribute('aria-valuetext', n ? `还有 ${n} 天` : '当天');
      output.textContent = n ? `还有 ${n} 天` : '当天 · 原图';
      prefix.textContent = n ? '还有' : '';
      number.textContent = n ? String(n) : '今天';
      suffix.textContent = n ? '天' : '';
      // The native screenshot's current date is 2027-02-06. Keep its target date consistent.
      const target = new Date(Date.UTC(2027, 1, 6 + n));
      date.textContent = target.toISOString().slice(0, 10);
      ticks.querySelector('.now')?.classList.remove('now');
      ticks.children[Math.round((1 - remaining / 365) * 60)].classList.add('now');
    }
    function pause() {
      cancelAnimationFrame(raf); raf = 0;
      play.textContent = remaining === 0 ? '重播 7 秒' : elapsed ? '继续播放' : '播放 7 秒';
      play.setAttribute('aria-pressed', 'false');
    }
    function start(reset = false) {
      pause();
      if (motion.matches) { elapsed = 0; show(0); pause(); return; }
      if (reset || remaining === 0) { elapsed = 0; show(365); }
      const startTime = performance.now() - elapsed;
      play.textContent = '暂停'; play.setAttribute('aria-pressed', 'true');
      function frame(now) {
        if (document.hidden || !visible) { pause(); return; }
        // Same 650 ms opening, 4950 ms reveal, 1400 ms arrival: seven seconds total.
        elapsed = Math.max(0, now - startTime);
        const progress = Math.max(0, Math.min(1, (elapsed - 650) / 4950));
        show(365 * (1 - progress));
        if (elapsed >= 7000) { elapsed = 0; pause(); return; }
        raf = requestAnimationFrame(frame);
      }
      raf = requestAnimationFrame(frame);
    }
    range.addEventListener('input', () => {
      interacted = true; pause(); show(365 - Number(range.value));
      elapsed = 650 + Number(range.value) / 365 * 4950;
      pause();
    });
    play.addEventListener('click', () => { interacted = true; if (raf) pause(); else start(); });
    replay.addEventListener('click', () => { interacted = true; start(true); });
    const observer = new IntersectionObserver(entries => {
      visible = entries[0].isIntersecting && entries[0].intersectionRatio >= .15;
      if (!visible) pause();
      else if (!automatic) { automatic = true; if (!interacted && !motion.matches && !document.hidden) start(true); }
    }, { threshold: [0, .15] });
    observer.observe(phone);
    document.addEventListener('visibilitychange', () => { if (document.hidden) pause(); });
    window.addEventListener('pagehide', pause);
    motion.addEventListener('change', () => { if (motion.matches) pause(); });
    new ResizeObserver(focusPhoto).observe(scene);
    show(365);
  }
})();
