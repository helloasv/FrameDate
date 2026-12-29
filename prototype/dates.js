(function (root) {
  'use strict';

  // Gregorian civil dates. Arithmetic never depends on a timezone or midnight.
  var DAY = 86400000;
  function leap(year) {
    return year % 4 === 0 && (year % 100 !== 0 || year % 400 === 0);
  }
  function monthDays(year, month) {
    return [31, leap(year) ? 29 : 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][month - 1];
  }
  function parse(iso) {
    if (typeof iso !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(iso)) return null;
    var year = Number(iso.slice(0, 4));
    var month = Number(iso.slice(5, 7));
    var day = Number(iso.slice(8, 10));
    if (year < 1 || month < 1 || month > 12 || day < 1 || day > monthDays(year, month)) return null;
    return { year: year, month: month, day: day };
  }
  function requireDate(iso) {
    var value = parse(iso);
    if (!value) throw new RangeError('Expected a valid YYYY-MM-DD date (0001–9999)');
    return value;
  }
  function format(year, month, day) {
    return String(year).padStart(4, '0') + '-' + String(month).padStart(2, '0') + '-' + String(day).padStart(2, '0');
  }
  function serial(value) {
    // setUTCFullYear avoids Date.UTC's special interpretation of years 00–99.
    var date = new Date(0);
    date.setUTCFullYear(value.year, value.month - 1, value.day);
    return date.getTime() / DAY;
  }
  function valid(iso) { return parse(iso) !== null; }
  function today(now) {
    if (now === undefined) now = new Date();
    if (!(now instanceof Date) || !Number.isFinite(now.getTime())) throw new RangeError('Expected a valid Date');
    var result = format(now.getFullYear(), now.getMonth() + 1, now.getDate());
    requireDate(result);
    return result;
  }
  function add(iso, days) {
    var value = requireDate(iso);
    if (!Number.isSafeInteger(days)) throw new RangeError('Expected an integer day offset');
    var date = new Date((serial(value) + days) * DAY);
    if (!Number.isFinite(date.getTime()) || date.getUTCFullYear() < 1 || date.getUTCFullYear() > 9999) {
      throw new RangeError('Result is outside 0001–9999');
    }
    return format(date.getUTCFullYear(), date.getUTCMonth() + 1, date.getUTCDate());
  }
  function diff(fromISO, toISO) {
    return serial(requireDate(toISO)) - serial(requireDate(fromISO));
  }
  function anniversary(original, year, policy) {
    if (original.month === 2 && original.day === 29 && !leap(year)) {
      if (policy === 'skip') return null;
      return format(year, policy === 'mar1' ? 3 : 2, policy === 'mar1' ? 1 : 28);
    }
    return format(year, original.month, original.day);
  }
  function describe(event, todayISO) {
    if (!event || typeof event !== 'object') throw new TypeError('Expected an event');
    var original = requireDate(event.date);
    var current = requireDate(todayISO);
    if (typeof event.annual !== 'boolean') throw new TypeError('Expected annual to be a boolean');
    var policy = event.leap === undefined ? 'feb28' : event.leap;
    if (['feb28', 'mar1', 'skip'].indexOf(policy) === -1) throw new RangeError('Unknown leap-day policy');
    var target = event.date;
    if (event.annual && todayISO > event.date) {
      var year = Math.max(current.year, original.year);
      for (; year <= 9999; year += 1) {
        var candidate = anniversary(original, year, policy);
        if (candidate && candidate >= todayISO && candidate >= event.date) {
          target = candidate;
          break;
        }
      }
      if (year > 9999) throw new RangeError('Next occurrence is outside 0001–9999');
    }
    // Completed calendar years, not number of annual occurrences. For skip,
    // a missing Feb 29 reaches its full-year boundary on March 1.
    var boundary = anniversary(original, current.year, policy === 'skip' ? 'mar1' : policy);
    var years = Math.max(0, current.year - original.year - (todayISO < boundary ? 1 : 0));
    var days = diff(todayISO, target);
    return {
      target: target,
      days: days,
      elapsed: diff(event.date, todayISO),
      years: years,
      label: days === 0 ? '今天' : days > 0 ? '还有 ' + days + ' 天' : '已过 ' + Math.abs(days) + ' 天'
    };
  }
  var api = { today: today, add: add, diff: diff, valid: valid, describe: describe };
  root.FrameDates = api;
  if (typeof module === 'object' && module.exports) module.exports = api;
}(typeof globalThis !== 'undefined' ? globalThis : this));
