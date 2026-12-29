'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { pathToFileURL } = require('node:url');
const { chromium } = require('playwright-core');

function shellPath() {
  if (process.env.FRAMEDATE_HEADLESS_SHELL) return process.env.FRAMEDATE_HEADLESS_SHELL;
  const browserPath = chromium.executablePath();
  const revision = path.basename(path.dirname(path.dirname(browserPath))).replace('chromium-', '');
  const base = path.dirname(path.dirname(path.dirname(browserPath)));
  const shell = path.join(base, 'chromium_headless_shell-' + revision, process.platform === 'win32' ? 'chrome-headless-shell-win64/chrome-headless-shell.exe' : 'chrome-headless-shell-linux64/chrome-headless-shell');
  assert.ok(fs.existsSync(shell), 'Install matching Playwright headless shell or set FRAMEDATE_HEADLESS_SHELL');
  return shell;
}

test('standalone FrameDate prototype', { timeout: 90000 }, async t => {
  const browser = await chromium.launch({ headless: true, executablePath: shellPath() });
  t.after(() => browser.close());
  const context = await browser.newContext({ viewport: { width: 1600, height: 1100 }, acceptDownloads: true, reducedMotion: 'reduce' });
  const page = await context.newPage();
  page.setDefaultTimeout(8000);
  const errors = [];
  page.on('pageerror', error => errors.push(error.message));
  const url = pathToFileURL(path.resolve(__dirname, '../FrameDate.html')).href;
  const first = page.locator('.screen');

  await t.test('add, leap policy, edit, filter, detail, cover and delete', async () => {
    await page.goto(url);
    await page.locator('[data-size="standard"]').click();
    assert.equal(await first.count(), 1, 'device presets share one screen');
    await first.waitFor({ state: 'visible' });
    await first.getByRole('button', { name: '新建日子', exact: true }).click();
    await first.getByRole('textbox', { name: '日子名称' }).fill('测试闰日');
    await first.getByRole('button', { name: '纪念日', exact: true }).click();
    await first.getByLabel('年份', { exact: true }).selectOption('2028');
    await first.getByLabel('月份', { exact: true }).selectOption('2');
    await first.getByRole('button', { name: '2028年2月29日', exact: true }).click();
    await first.getByRole('switch', { name: '每年重复' }).click();
    await first.getByLabel('非闰年', { exact: true }).selectOption('skip');
    await first.getByLabel('提醒', { exact: true }).selectOption('week');
    await first.getByRole('button', { name: '保存', exact: true }).click();
    const savedRow = first.locator('[data-event]').filter({ hasText: '测试闰日' });
    await savedRow.first().click();
    assert.match(await first.innerText(), /每年/);
    assert.match(await first.innerText(), /提前一周/);
    await first.getByRole('button', { name: '编辑', exact: true }).click();
    assert.equal(await first.getByRole('textbox', { name: '日子名称' }).inputValue(), '测试闰日');
    assert.equal(await first.getByLabel('非闰年', { exact: true }).inputValue(), 'skip');
    assert.equal(await first.getByRole('button', { name: '2028年2月29日', exact: true }).getAttribute('aria-pressed'), 'true');
    assert.equal(await first.getByRole('switch', { name: '每年重复' }).getAttribute('aria-checked'), 'true');
    await first.getByRole('textbox', { name: '日子名称' }).fill('测试闰日已编辑');
    await first.getByRole('button', { name: '保存', exact: true }).click();
    await first.locator('[data-filter="工作"]').click();
    assert.equal(await first.locator('[data-event]').filter({ hasText: '测试闰日已编辑' }).count(), 0);
    assert.ok(await first.locator('[data-event]').count() > 0);
    for (const category of ['全部', '纪念日', '工作']) {
      assert.equal(await first.locator('[data-filter="' + category + '"]').count(), 1, category + ' has one filter');
    }
    await first.locator('[data-filter="纪念日"]').click();
    await first.locator('[data-event]').filter({ hasText: '测试闰日已编辑' }).first().click();
    await first.getByRole('button', { name: '设为封面', exact: true }).click();
    assert.match(await first.locator('.cover').innerText(), /测试闰日已编辑/);
    assert.ok(await first.locator('.cover').getAttribute('data-event'), 'cover opens its event');
    await first.locator('.cover').click();
    await first.getByRole('button', { name: '删除这个日子', exact: true }).click();
    await first.getByRole('button', { name: '保留日子', exact: true }).click();
    assert.match(await first.innerText(), /测试闰日已编辑/);
    await first.getByRole('button', { name: '删除这个日子', exact: true }).click();
    await first.getByRole('button', { name: '确认删除', exact: true }).click();
    assert.equal(await first.locator('[data-event]').filter({ hasText: '测试闰日已编辑' }).count(), 0);
  });

  await t.test('opening painting demo and seeking from 365 days left to Today', async () => {
    await page.goto(url+'#motion');
    const demo = page.locator('.demo');
    const sample = page.locator('#sample');
    await demo.waitFor({ state: 'visible' });
    const seek = sample.locator('.seek');
    assert.equal(await seek.getAttribute('type'), 'range');
    assert.equal(await seek.getAttribute('min'), '0');
    assert.equal(await seek.getAttribute('max'), '365');
    assert.equal(await sample.locator('.rulers i').count(), 73);
    assert.equal(await sample.locator('.ephe strong').innerText(), '365');
    assert.equal(await seek.inputValue(), '0', 'reduced motion keeps opening preview still');

    const frames = [];
    for (const [elapsed, remaining] of [[0, '365'], [182, '183'], [364, '1'], [365, 'Today']]) {
      await seek.fill(String(elapsed));
      await page.waitForFunction(expected => document.querySelector('#sample .ephe strong')?.textContent === expected, remaining);
      const frame = await sample.locator('.ephe canvas').evaluate(canvas => {
        const { width, height } = canvas;
        const pixels = canvas.getContext('2d').getImageData(0, 0, width, height).data;
        let sum = 0, square = 0, edges = 0, samples = 0;
        // Neighbour differences measure resolved brushwork separately from overall contrast.
        for (let y = 1; y < height - 1; y += 2) {
          for (let x = 1; x < width - 1; x += 2) {
            const offset = (y * width + x) * 4;
            for (let c = 0; c < 3; c++) {
              const value = pixels[offset + c];
              sum += value;
              square += value * value;
              edges += Math.abs(value - pixels[offset + 4 + c]) + Math.abs(value - pixels[offset + width * 4 + c]);
              samples++;
            }
          }
        }
        return { width, height, variance: square / samples - (sum / samples) ** 2, edges: edges / samples, pixels: canvas.toDataURL() };
      });
      assert.ok(frame.width > 0 && frame.height > 0);
      assert.ok(frame.variance > 0, 'painting contains varying pixels at elapsed ' + elapsed);
      frames.push(frame);
    }
    for (let i = 1; i < frames.length; i++) {
      assert.notEqual(frames[i].pixels, frames[i - 1].pixels, 'seek repaints elapsed checkpoint ' + i);
    }
    assert.ok(frames[3].variance > frames[0].variance, 'finished painting has more contrast than initial blur');
    const gain = frames[3].edges - frames[0].edges;
    const halfway = (frames[1].edges - frames[0].edges) / gain;
    assert.ok(halfway > .25 && halfway < .75, 'visible progress at halfway: ' + halfway);
    assert.ok(Math.abs(frames[3].edges - frames[2].edges) < gain * .03, 'no sudden jump on the last day');
    assert.ok(frames[3].edges > frames[0].edges * 1.1, 'Today resolves sharper brushwork than initial blur');

    await page.locator('[data-size="standard"]').click();
    assert.equal(await first.count(), 1);
    await first.waitFor({ state: 'visible' });
    await page.locator('[data-size="motion"]').click();
    await demo.waitFor({ state: 'visible' });
    assert.equal(await sample.locator('.rulers i').count(), 73);
    assert.equal(await first.count(), 1, 'motion and device presets do not create more screens');
  });

  await t.test('dark scheme and 393, 440, 360, 320 preview widths', async () => {
    await page.locator('[data-size="standard"]').click();
    await first.waitFor({ state: 'visible' });
    const before = await first.evaluate(node => getComputedStyle(node).backgroundColor);
    await page.locator('#scheme').click();
    assert.equal(await page.locator('body').evaluate(node => node.classList.contains('dark')), true);
    const after = await first.evaluate(node => getComputedStyle(node).backgroundColor);
    assert.notEqual(before, after);
    assert.equal(await page.locator('#scheme').getAttribute('aria-label'), '浅色外观');
    await first.getByRole('button', { name: '新建日子', exact: true }).click();
    await first.getByRole('textbox', { name: '日子名称' }).fill('尺寸切换保留草稿');
    for (const [width, height, preset] of [[393, 852, 'standard'], [440, 956, 'max'], [360, 800, 'android'], [320, 620, null]]) {
      if (preset) await page.locator('[data-size="' + preset + '"]').click();
      else await page.evaluate(({width, height}) => {
        document.documentElement.style.setProperty('--w', width + 'px');
        document.documentElement.style.setProperty('--h', height + 'px');
      }, {width, height});
      const screens = await page.locator('.screen').evaluateAll(nodes => nodes.map(node => ({ width: node.clientWidth, scroll: node.scrollWidth })));
      for (const screen of screens) {
        assert.equal(screen.width, width);
        assert.ok(screen.scroll <= screen.width + 1, JSON.stringify({width, screen}));
      }
      const editor = page.locator('.fd-edit-body');
      assert.equal(await editor.count(), 1);
      assert.equal(await first.count(), 1);
      assert.equal(await first.getByRole('textbox', { name: '日子名称' }).inputValue(), '尺寸切换保留草稿');
      const editorWidth = await editor.evaluate(node => ({ client: node.clientWidth, scroll: node.scrollWidth }));
      assert.ok(editorWidth.scroll <= editorWidth.client + 1, 'editor width ' + width);
    }
    await page.locator('#scheme').click();
    assert.equal(await page.locator('body').evaluate(node => node.classList.contains('dark')), false);
  });
  assert.deepEqual(errors, [], 'no uncaught browser errors');
});
