'use strict';
const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const vm = require('node:vm');
const { execFileSync } = require('node:child_process');
const dates = require('../prototype/dates.js');
const fixtures = require('./date-cases.json');
const scriptPath = path.resolve(__dirname, '../prototype/dates.js');

for (const fixture of fixtures.cases) {
  test(fixture.id, () => assert.deepEqual(dates[fixture.op](...fixture.args), fixture.expected));
}

test('strict date validation and rejected arithmetic', () => {
  for (const value of [null, undefined, 0, {}, '', '0000-01-01', '10000-01-01', '2026-00-01', '2026-13-01', '2026-01-00', '2026-01-32', '2026-01-01T00:00:00Z', ' 2026-01-01']) {
    assert.equal(dates.valid(value), false);
    assert.throws(() => dates.add(value, 1), RangeError);
    assert.throws(() => dates.diff('2026-01-01', value), RangeError);
  }
  for (const offset of [0.5, NaN, Infinity, '1', Number.MAX_SAFE_INTEGER + 1]) {
    assert.throws(() => dates.add('2026-01-01', offset), RangeError);
  }
  assert.throws(() => dates.add('0001-01-01', -1), RangeError);
  assert.throws(() => dates.add('9999-12-31', 1), RangeError);
  assert.throws(() => dates.today(new Date(NaN)), RangeError);
  assert.throws(() => dates.describe({ date: '2026-02-30', annual: false }, '2026-01-01'), RangeError);
  assert.throws(() => dates.describe({ date: '2026-01-01', annual: true, leap: 'unknown' }, '2026-01-01'), RangeError);
  assert.throws(() => dates.describe({ date: '2026-01-01' }, '2026-01-01'), TypeError);
  assert.throws(() => dates.describe({ date: '9999-01-01', annual: true }, '9999-12-31'), RangeError);
});

test('early years preserve their literal year and arithmetic is reversible', () => {
  assert.equal(dates.add('0001-12-31', 1), '0002-01-01');
  assert.equal(dates.diff('0099-12-31', '0100-01-01'), 1);
  for (const iso of ['1900-02-28', '2000-02-29', '2026-03-08', '2100-03-01', '2200-12-31']) {
    for (const offset of [-366, -1, 0, 1, 366]) {
      const result = dates.add(iso, offset);
      assert.equal(dates.diff(iso, result), offset);
      assert.equal(dates.add(result, -offset), iso);
    }
  }
});

test('classic browser script exports without require and never parses date strings', () => {
  const context = vm.createContext({});
  vm.runInContext(`class SafeDate extends Date {
    constructor(...args) { if (typeof args[0] === 'string') throw Error('String date parsing'); super(...args); }
    static parse() { throw Error('Date.parse forbidden'); }
  }; globalThis.Date = SafeDate;`, context);
  vm.runInContext(fs.readFileSync(scriptPath, 'utf8'), context);
  assert.equal(vm.runInContext("FrameDates.add('2100-02-28', 1)", context), '2100-03-01');
  assert.equal(vm.runInContext("FrameDates.describe({date:'2024-02-29',annual:true},'2025-02-28').days", context), 0);
});

test('today uses local date across midnight and civil math survives DST', () => {
  const cases = [
    ['America/New_York', '2026-03-08T04:59:59Z', '2026-03-07'],
    ['America/New_York', '2026-03-08T05:00:00Z', '2026-03-08'],
    ['America/New_York', '2026-03-08T07:00:00Z', '2026-03-08'],
    ['America/New_York', '2026-11-01T06:30:00Z', '2026-11-01'],
    ['Asia/Shanghai', '2026-12-31T16:00:00Z', '2027-01-01'],
    ['Pacific/Kiritimati', '2026-12-31T10:00:00Z', '2027-01-01']
  ];
  for (const [zone, instant, expected] of cases) {
    const source = `const d=require(${JSON.stringify(scriptPath)}); console.log(JSON.stringify([d.today(new Date(${JSON.stringify(instant)})),d.diff('2026-03-07','2026-03-09'),d.add('2026-10-31',2)]));`;
    const result = JSON.parse(execFileSync(process.execPath, ['-e', source], { env: { ...process.env, TZ: zone }, encoding: 'utf8' }));
    assert.deepEqual(result, [expected, 2, '2026-11-02'], zone + ' ' + instant);
  }
});
