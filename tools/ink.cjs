'use strict';
const assert = require('node:assert/strict');

// Optical centres on a 1000 × 1540 sheet. Keep the opening beside the date
// where it fits. Longer openings sit below it, preserving a comfortable em.
// Only whole lines move with the landscape. The glyphs follow normal Chinese
// reading order, including the closing punctuation.
const scenes = [
  // Watercolour [centre x, top, width], left margin, second-line inset, first baseline centre.
  [[490, 735, 1120], 83, 24, 270],
  [[480, 803, 1090], 90, 48, 310],
  [[496, 800, 1095], 88,  0, 314],
  [[506, 697, 1190], 86, 34, 255],
  [[456, 716, 1150], 76,  0, 260],
  [[485, 759, 1140], 80,  0, 302],
  [[460, 736, 1145], 82, 45, 273],
  [[506, 836, 1050], 93, 18, 318]
];
const advance = c => /[，。？！、；：]/u.test(c) ? .64 : 1.055;
function measure(chars) {
  return chars.slice(0,-1).reduce((n,c) => n + advance(c), 1);
}
function ink(card) {
  const [wash, left, indent, opening] = scenes[card.art];
  // A third line is useful when a short address or a reply has its own pause.
  // Preserve the original text and line breaks for widgets and accessibility.
  const clauses = card.zh.replaceAll('\n', '').split(/(?<=，)/u);
  const triplet = clauses.length === 3 && clauses[1].length <= 5;
  const rows = (triplet ? clauses : card.zh.split('\n')).map(line => Array.from(line));
  assert.ok((rows.length === 2 || rows.length === 3) && rows.every(r => r.length && r.length <= 11), card.id);
  const widths = rows.map(measure);
  const beside = left + widths[0] * 74 <= 628;
  const em = Math.floor(Math.min(91, ((beside ? 628 : 938) - left) / widths[0],
                                 (938 - left - indent) / widths[1]));
  const y = beside ? opening - (triplet ? 72 : 0) : 482;
  const bottom = Math.max(y + Math.round(1.52 * em),
                          left + indent + widths[1] * em > 630 ? 480 : 0);
  const size = triplet ? Math.min(em, 77, Math.floor((928 - left) / widths[2])) : em;
  const centres = triplet ? [y, y + 118, Math.max(480, y + 236)] : [y, bottom];
  const glyphs = rows.flatMap((chars, line) => {
    let x = left + (line === 1 ? indent : 0) + size / 2;
    return chars.map(c => {
      const glyph = [Math.round(x), centres[line], size, 0];
      x += advance(c) * size;
      return glyph;
    });
  });
  const end = glyphs.at(-1)[0] + size / 2;
  // On full-width endings the seal is a header in the blank upper margin.
  const stamp = end < 846 ? [Math.round(end + 58), Math.max(490, centres.at(-1) + 5)]
                        : beside ? [left + 29, 115] : [left + 29, 296];
  const out = {art:wash, glyphs, stamp};
  if (card.by !== '日帧') {
    const [x, top, width] = wash;
    out.art = [x, top, Math.min(width, Math.floor((1440 - top) * 1.5))];
    out.credit = [84, 1484];
  }
  return out;
}
module.exports = ink;
