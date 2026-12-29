(function (global) {
  'use strict';
  const serif = '"KaiTi", "STKaiti", "SimSun", "Songti SC", serif';
  function imageSource() {
    const value = getComputedStyle(document.documentElement).getPropertyValue('--stories').trim();
    const match = /^url\(\s*(['"]?)([\s\S]*?)\1\s*\)$/.exec(value);
    if (!match || !match[2]) throw new Error('Daily artwork is unavailable');
    return match[2];
  }
  async function render(iso) {
    if (!/^\d{4}-\d{2}-\d{2}$/.test(iso)) throw new RangeError('Expected YYYY-MM-DD');
    const date = new Date(iso + 'T12:00:00Z');
    if (!Number.isFinite(date.getTime()) || date.toISOString().slice(0, 10) !== iso) throw new RangeError('Invalid date');
    const index = global.Daybook.at(iso);
    const card = global.Daybook.cards[index];
    const artwork = new Image();
    artwork.src = imageSource();
    await artwork.decode();
    if (document.fonts) await Promise.all([document.fonts.load('72px DayInk'),document.fonts.load('38px DayNote'),document.fonts.ready]);
    const canvas = document.createElement('canvas');
    canvas.width = 1200;
    canvas.height = 1650;
    const c = canvas.getContext('2d');
    c.fillStyle = '#ffffff'; c.fillRect(0, 0, canvas.width, canvas.height);
    c.fillStyle = '#181817';
    c.font = '26px ' + serif; c.fillText('日 帧  /  每 日 一 签', 95, 105);
    c.font = '34px ' + serif; c.fillText('把今天，留在纸上。', 95, 171);
    c.strokeStyle = '#b83f2f'; c.lineWidth = 3;
    c.beginPath(); c.moveTo(96, 201); c.lineTo(152, 201); c.stroke();
    c.textAlign = 'right';
    c.font = '29px "Times New Roman", serif'; c.fillText(iso.slice(0, 7).replace('-', ' / '), 1100, 104);
    c.font = '218px "Times New Roman", serif'; c.fillText(String(Number(iso.slice(8))), 1107, 274);
    c.font = '27px ' + serif; c.fillText('星期' + '日一二三四五六'[date.getUTCDay()], 1096, 315);
    c.textAlign = 'left';
    const cellWidth = artwork.naturalWidth / 2;
    const cellHeight = artwork.naturalHeight / 2;
    // Same four quadrants and order as Daybook.art; preserve the complete scene.
    const w = 1080;
    const h = Math.min(720, w * cellHeight / cellWidth);
    c.drawImage(artwork, (index % 2) * cellWidth, Math.floor(index / 2) * cellHeight, cellWidth, cellHeight, 60, 345 + (720 - h) / 2, w, h);
    c.fillStyle = '#191a19'; c.font = '72px DayInk,' + serif;
    card.lines.forEach((line, i) => c.fillText(line, 120, 1153 + i * 94));
    c.fillStyle = '#62635f'; c.font = '28px ' + serif;
    c.fillText(card.by + '  ' + card.source, 123, 1322);
    c.fillStyle = '#8a8982'; c.font = '38px DayNote,' + serif;
    c.fillText(card.aside, 123, 1411);
    c.strokeStyle = '#e7e6e2'; c.lineWidth = 1;
    c.beginPath(); c.moveTo(120, 1470); c.lineTo(1080, 1470); c.stroke();
    c.strokeStyle = '#b83f2f'; c.lineWidth = 2; c.strokeRect(121, 1510, 47, 47);
    c.fillStyle = '#b83f2f'; c.font = '33px ' + serif; c.fillText('宜', 128, 1546);
    c.fillStyle = '#77766f'; c.font = '29px ' + serif; c.fillText(card.tag, 191, 1545);
    c.textAlign = 'right'; c.font = '37px ' + serif; c.fillText('小毛', 1080, 1546);
    return canvas;
  }
  async function saveDay(iso) {
    const canvas = await render(iso);
    const blob = await new Promise(resolve => canvas.toBlob(resolve, 'image/png'));
    if (!blob) throw new Error('Could not export daily card');
    const url = URL.createObjectURL(blob);
    const link = document.createElement('a');
    link.download = '小毛日签-' + iso + '.png'; link.href = url;
    document.body.append(link); link.click(); link.remove();
    setTimeout(() => URL.revokeObjectURL(url), 60000);
    return canvas;
  }
  saveDay.render = render;
  global.saveDay = saveDay;
}(globalThis));
