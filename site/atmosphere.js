'use strict';

// An independent, transparent atmosphere layer. The watercolor underneath never moves.
(() => {
  const TAU = Math.PI * 2;
  const fract = value => value - Math.floor(value);
  const random = seed => fract(Math.sin(seed * 127.1 + 311.7) * 43758.5453);
  const smooth = value => value * value * (3 - 2 * value);
  const pulse = value => Math.sin(Math.PI * Math.max(0, Math.min(1, value)));
  const inEllipse = (x, y, cx, cy, rx, ry) => ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 < 1;

  window.FrameWeather = function FrameWeather(canvas) {
    const ctx = canvas.getContext('2d');
    if (!ctx) return { setScene() {}, setPlaying() {}, destroy() {} };
    let scene = 0, playing = false, destroyed = false, frame = 0;
    let clock = 0, previous = null, lastPaint = -Infinity, width = 0, height = 0;
    const particles = Array.from({ length: 84 }, (_, i) => ({
      a: random(i * 7 + 1), b: random(i * 7 + 2), c: random(i * 7 + 3),
      d: random(i * 7 + 4), e: random(i * 7 + 5)
    }));

    function clear() { ctx.setTransform(1, 0, 0, 1, 0, 0); ctx.clearRect(0, 0, canvas.width, canvas.height); }
    function safeArea() {
      // Keep the upper-left inscription and the upper-right date clear in every scene.
      ctx.beginPath();
      ctx.moveTo(0, 190); ctx.lineTo(315, 190); ctx.lineTo(315, 0);
      ctx.lineTo(612, 0); ctx.lineTo(612, 110); ctx.lineTo(768, 110);
      ctx.lineTo(768, 512); ctx.lineTo(0, 512); ctx.closePath(); ctx.clip();
    }
    function snow(time) {
      const glow = .13 + .055 * Math.sin(time * .9) + .025 * Math.sin(time * 2.1);
      const light = ctx.createRadialGradient(666, 174, 3, 666, 174, 58);
      light.addColorStop(0, `rgba(255,195,83,${glow})`);
      light.addColorStop(.42, `rgba(255,187,65,${glow * .54})`);
      light.addColorStop(1, 'rgba(255,187,65,0)');
      ctx.fillStyle = light; ctx.fillRect(600, 114, 132, 132);
      for (let i = 0; i < 65; i++) {
        const p = particles[i], near = i % 3 === 0;
        const phase = fract(p.b + time * (near ? .062 : .034) * (.75 + p.c * .5));
        const x = 250 + p.a * 510 + Math.sin(time * .7 + p.c * TAU) * (near ? 15 : 9) + phase * 13;
        const y = 52 + phase * 421;
        if (inEllipse(x, y, 646, 330, 59, 61)) continue;
        const alpha = pulse(phase) * (near ? .76 : .51);
        ctx.fillStyle = `rgba(255,255,253,${alpha})`;
        ctx.shadowColor = `rgba(94,115,132,${alpha * .25})`; ctx.shadowBlur = near ? 2 : 1;
        ctx.beginPath(); ctx.ellipse(x, y, near ? 1.9 : 1.1, near ? 2.5 : 1.35, -.2, 0, TAU); ctx.fill();
      }
      ctx.shadowBlur = 0;
    }
    function sea(time) {
      ctx.lineCap = 'round';
      for (let i = 0; i < 70; i++) {
        const p = particles[i];
        const depth = p.a;
        const y = 237 + depth * 127;
        const center = 417 - depth * 22;
        const x = center + (p.b - .5) * (26 + depth * 128) + Math.sin(time * .52 + p.c * TAU) * (3 + depth * 5);
        const shimmer = .5 + .5 * Math.sin(time * (1.1 + p.d) + p.c * TAU);
        const alpha = .08 + shimmer * .37;
        ctx.strokeStyle = `rgba(255,226,157,${alpha})`;
        ctx.lineWidth = .8 + depth * 1.1;
        const length = 3 + p.e * (7 + depth * 14);
        ctx.beginPath(); ctx.moveTo(x - length / 2, y); ctx.quadraticCurveTo(x, y + Math.sin(time + p.c * 10) * 1.2, x + length / 2, y); ctx.stroke();
      }
      // Two distant birds follow a long, unhurried path away from the painted gulls.
      for (let i = 0; i < 2; i++) {
        const progress = fract(time / 36 + i * .11 + .27);
        const x = 180 + progress * 365, y = 170 - Math.sin(progress * Math.PI) * 43 + i * 19;
        const wing = Math.sin(time * 3.2 + i * 1.4) * 3.3;
        ctx.strokeStyle = `rgba(111,119,114,${pulse(progress) * .48})`; ctx.lineWidth = 1;
        ctx.beginPath(); ctx.moveTo(x - 6, y - wing); ctx.quadraticCurveTo(x - 2, y - 2, x, y);
        ctx.quadraticCurveTo(x + 2, y - 2, x + 6, y - wing); ctx.stroke();
      }
    }
    function rain(time) {
      ctx.save();
      // Cut the complete umbrella, handle and cat out of the rain field.
      ctx.beginPath(); ctx.rect(0, 0, 768, 512);
      ctx.moveTo(379, 244); ctx.bezierCurveTo(415, 182, 520, 149, 608, 180);
      ctx.lineTo(643, 221); ctx.lineTo(706, 367); ctx.lineTo(696, 382);
      ctx.lineTo(516, 382); ctx.lineTo(487, 271); ctx.closePath();
      ctx.clip('evenodd');
      for (let i = 0; i < 66; i++) {
        const p = particles[i], phase = fract(p.b + time * (.32 + p.c * .22));
        const y = 52 + phase * 324, x = 240 + p.a * 505 - phase * 35;
        ctx.strokeStyle = `rgba(128,157,163,${pulse(phase) * (.13 + p.d * .14)})`;
        ctx.lineWidth = .6 + p.e * .5; ctx.lineCap = 'round';
        ctx.beginPath(); ctx.moveTo(x, y); ctx.lineTo(x - 3.4, y + 10 + p.c * 8); ctx.stroke();
      }
      ctx.restore();
      const pools = [[281, 400, 24], [355, 411, 32], [427, 431, 31], [674, 401, 22], [596, 438, 30], [307, 381, 16]];
      pools.forEach(([x, y, size], i) => {
        const phase = fract(time / (2.7 + i * .17) + i * .217);
        const radius = 3 + phase * size;
        ctx.lineWidth = .8;
        ctx.strokeStyle = `rgba(255,255,250,${pulse(phase) * .66})`;
        ctx.beginPath(); ctx.ellipse(x, y, radius, radius * .19, 0, 0, TAU); ctx.stroke();
        ctx.strokeStyle = `rgba(128,153,158,${pulse(phase) * .21})`;
        ctx.beginPath(); ctx.ellipse(x, y + 1.5, radius * .81, radius * .15, 0, 0, TAU); ctx.stroke();
      });
    }
    function garden(time) {
      // Soft dappled light on the path, kept below and away from the character.
      for (let i = 0; i < 8; i++) {
        const p = particles[i];
        const x = 490 + p.a * 218 + Math.sin(time * .38 + p.c * TAU) * 5;
        const y = 378 + p.b * 61;
        const radius = 12 + p.d * 21;
        const shade = ctx.createRadialGradient(x, y, 0, x, y, radius);
        shade.addColorStop(0, `rgba(112,132,78,${.025 + .017 * Math.sin(time * .6 + p.c * TAU)})`);
        shade.addColorStop(1, 'rgba(112,132,78,0)');
        ctx.fillStyle = shade; ctx.beginPath(); ctx.ellipse(x, y, radius, radius * .32, -.18, 0, TAU); ctx.fill();
      }
      for (let i = 0; i < 7; i++) {
        const p = particles[i + 20];
        const phase = fract(p.b + time / (13 + p.c * 9));
        const y = 90 + smooth(phase) * 349;
        const x = 432 + p.a * 277 + Math.sin(phase * TAU * 1.6 + p.c * TAU) * 24;
        if (inEllipse(x, y, 412, 328, 82, 80)) continue;
        const alpha = pulse(phase) * .53;
        ctx.save();ctx.translate(x, y);ctx.rotate(Math.sin(phase * TAU * 2 + p.d) * .8 + phase * 2);
        ctx.scale(.55 + Math.abs(Math.sin(phase * TAU + p.e)) * .45, 1);
        ctx.fillStyle = `rgba(${i % 2 ? '168,170,78' : '184,159,76'},${alpha})`;
        ctx.beginPath();ctx.moveTo(-4.8, 0);ctx.quadraticCurveTo(0, -5.2, 5.8, 0);ctx.quadraticCurveTo(0, 4.2, -4.8, 0);ctx.fill();
        ctx.strokeStyle = `rgba(112,126,67,${alpha * .55})`;ctx.lineWidth = .55;ctx.beginPath();ctx.moveTo(-4, 0);ctx.lineTo(5, 0);ctx.stroke();ctx.restore();
      }
    }
    function paint() {
      clear();
      if (!width || !height || destroyed) return;
      ctx.save();ctx.scale(canvas.width / 768, canvas.height / 512);safeArea();
      [snow, sea, rain, garden][scene](clock);ctx.restore();
    }
    function resize() {
      if (destroyed) return;
      const box = canvas.getBoundingClientRect();
      width = box.width;height = box.height;
      const ratio = Math.min(2, window.devicePixelRatio || 1);
      const w = Math.max(1, Math.round(width * ratio)), h = Math.max(1, Math.round(height * ratio));
      if (canvas.width !== w || canvas.height !== h) { canvas.width = w;canvas.height = h;paint(); }
    }
    function tick(now) {
      frame = 0;
      if (!playing || destroyed) return;
      if (previous !== null) clock += Math.min(.12, Math.max(0, (now - previous) / 1000));
      previous = now;
      const interval = 1000 / 30, elapsed = now - lastPaint;
      if (elapsed >= interval - .5) {
        paint();
        lastPaint = Number.isFinite(lastPaint) ? lastPaint + interval * Math.max(1, Math.floor((elapsed + .5) / interval)) : now;
      }
      frame = requestAnimationFrame(tick);
    }
    const observer = new ResizeObserver(resize);
    observer.observe(canvas);resize();clear();
    return {
      setScene(index) {
        if (destroyed) return;
        const next = Number(index);
        scene = Number.isInteger(next) && next >= 0 && next <= 3 ? next : 0;
        clock = 0;previous = null;lastPaint = -Infinity;paint();
      },
      setPlaying(value) {
        if (destroyed || playing === Boolean(value)) return;
        playing = Boolean(value);previous = null;lastPaint = -Infinity;
        if (playing) frame = requestAnimationFrame(tick);
        else { cancelAnimationFrame(frame);frame = 0; }
      },
      destroy() {
        if (destroyed) return;
        destroyed = true;playing = false;cancelAnimationFrame(frame);observer.disconnect();clear();
      }
    };
  };
})();
