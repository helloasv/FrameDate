(function (global) {
  'use strict';
  var sequence = 0;
  var icons = {
    close: '<path d="m6 6 12 12M18 6 6 18"/>',
    check: '<path d="m5 12 4 4L19 6"/>',
    left: '<path d="m14 6-6 6 6 6"/>',
    right: '<path d="m10 6 6 6-6 6"/>'
  };
  function icon(name) { return '<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">' + icons[name] + '</svg>'; }
  function escape(value) { return String(value == null ? '' : value).replace(/[&<>"']/g, function (c) { return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]; }); }
  function iso(year, month, day) { return year + '-' + String(month).padStart(2, '0') + '-' + String(day).padStart(2, '0'); }
  global.mountEditor = function (root, event, callbacks) {
    var dates = global.FrameDates;
    if (!dates) throw new Error('FrameDates must be loaded before editor.js');
    var draft = Object.assign({ id: '', title: '', date: dates.today(), category: '倒计时', annual: false, leap: 'feb28', remind: 'off', pinned: false }, event || {});
    if (!dates.valid(draft.date) || draft.date < '1900-01-01' || draft.date > '2199-12-31') draft.date = dates.today();
    if (draft.date < '1900-01-01' || draft.date > '2199-12-31') draft.date = '2027-01-15';
    if (['工作', '纪念日', '倒计时'].indexOf(draft.category) < 0) draft.category = '倒计时';
    if (['feb28', 'mar1', 'skip'].indexOf(draft.leap) < 0) draft.leap = 'feb28';
    if (['off', 'day', 'before', 'week'].indexOf(draft.remind) < 0) draft.remind = 'off';
    draft.annual = Boolean(draft.annual);
    draft.pinned = Boolean(draft.pinned);
    var year = Number(draft.date.slice(0, 4));
    var month = Number(draft.date.slice(5, 7));
    var prefix = 'fd-edit-' + (++sequence);
    var element = document.createElement('section');
    element.className = 'fd-edit';
    element.setAttribute('aria-label', draft.id ? '编辑日子' : '新建日子');
    element.innerHTML = '<header class="fd-edit-header">' +
      '<button class="fd-edit-action fd-edit-cancel" type="button" aria-label="取消">' + icon('close') + '</button>' +
      '<h1 class="fd-edit-heading">' + (draft.id ? '编辑日子' : '新建日子') + '</h1>' +
      '<button class="fd-edit-action fd-edit-save" type="button" aria-label="保存">' + icon('check') + '</button></header>' +
      '<div class="fd-edit-body"><div class="fd-edit-title-wrap"><label class="fd-edit-visually-hidden" for="' + prefix + '-title">日子名称</label>' +
      '<input class="fd-edit-title" id="' + prefix + '-title" placeholder="为这一天起个名字" maxlength="48" autocomplete="off" value="' + escape(draft.title) + '"></div>' +
      '<div class="fd-edit-categories" role="group" aria-label="分类">' + ['工作', '纪念日', '倒计时'].map(function (category) { return '<button class="fd-edit-category" type="button" data-category="' + category + '" aria-pressed="' + (draft.category === category) + '">' + category + '</button>'; }).join('') + '</div>' +
      '<section class="fd-edit-calendar" aria-label="选择日期"><div class="fd-edit-calendar-head"><div class="fd-edit-month-selects">' +
      '<label class="fd-edit-visually-hidden" for="' + prefix + '-year">年份</label><select class="fd-edit-year" id="' + prefix + '-year">' + Array.from({ length: 300 }, function (_, i) { var y = 1900 + i; return '<option value="' + y + '">' + y + '年</option>'; }).join('') + '</select>' +
      '<label class="fd-edit-visually-hidden" for="' + prefix + '-month">月份</label><select class="fd-edit-month" id="' + prefix + '-month">' + Array.from({ length: 12 }, function (_, i) { return '<option value="' + (i + 1) + '">' + (i + 1) + '月</option>'; }).join('') + '</select></div>' +
      '<div class="fd-edit-month-actions"><button class="fd-edit-nav" type="button" data-step="-1" aria-label="上个月">' + icon('left') + '</button><button class="fd-edit-nav" type="button" data-step="1" aria-label="下个月">' + icon('right') + '</button></div></div>' +
      '<div class="fd-edit-weekdays" aria-hidden="true">' + '一二三四五六日'.split('').map(function (day) { return '<span class="fd-edit-weekday">' + day + '</span>'; }).join('') + '</div><div class="fd-edit-days" role="group" aria-label="日期"></div></section>' +
      '<div class="fd-edit-preferences"><div class="fd-edit-row"><label class="fd-edit-row-label" for="' + prefix + '-art">显影画面</label><select class="fd-edit-select fd-edit-art" id="' + prefix + '-art"><option value="0">印象·日出</option><option value="1">罂粟花田</option><option value="choose">选择本地照片…</option></select><input type="file" class="fd-edit-file" accept="image/jpeg,image/png,image/webp" hidden></div><div class="fd-edit-row"><span class="fd-edit-row-label" id="' + prefix + '-annual">每年重复</span><button class="fd-edit-toggle" type="button" role="switch" aria-labelledby="' + prefix + '-annual" data-toggle="annual"></button></div>' +
      '<div class="fd-edit-row fd-edit-leap-row"><label class="fd-edit-row-label" for="' + prefix + '-leap">非闰年</label><select class="fd-edit-select fd-edit-leap" id="' + prefix + '-leap"><option value="feb28">2月28日</option><option value="mar1">3月1日</option><option value="skip">跳过这一年</option></select></div>' +
      '<div class="fd-edit-row"><label class="fd-edit-row-label" for="' + prefix + '-remind">提醒</label><select class="fd-edit-select fd-edit-remind" id="' + prefix + '-remind"><option value="off">不提醒</option><option value="day">当天</option><option value="before">提前一天</option><option value="week">提前一周</option></select></div>' +
      '<div class="fd-edit-row"><span class="fd-edit-row-label" id="' + prefix + '-pinned">设为封面</span><button class="fd-edit-toggle" type="button" role="switch" aria-labelledby="' + prefix + '-pinned" data-toggle="pinned"></button></div></div>' +
      '<p class="fd-edit-hint">演示版暂不发送系统通知</p></div>';
    root.replaceChildren(element);
    var titleInput = element.querySelector('.fd-edit-title');
    var yearInput = element.querySelector('.fd-edit-year');
    var monthInput = element.querySelector('.fd-edit-month');
    var reminderInput = element.querySelector('.fd-edit-remind');
    var leapInput = element.querySelector('.fd-edit-leap');
    const imagePicker=element.querySelector('.fd-edit-art');
    const filePicker=element.querySelector('.fd-edit-file');
    const saveButton=element.querySelector('.fd-edit-save');
    if(draft.art===undefined) draft.art=0;
    const setArt=function(value){
      if(value>=3&&!imagePicker.querySelector('option[value="'+value+'"]')){
        const option=document.createElement('option');
        option.value=value;option.textContent='已选本地照片';
        imagePicker.prepend(option);
      }
      draft.art=value;
      imagePicker.value=String(value);
    };
    setArt(draft.art);
    imagePicker.addEventListener('change',function(){
      if(imagePicker.value==='choose') {
        setArt(draft.art);
        filePicker.click();
      } else setArt(Number(imagePicker.value));
    });
    filePicker.addEventListener('change',async function(){
      const file=filePicker.files[0];if(!file)return;
      imagePicker.disabled=saveButton.disabled=true;
      try {setArt(await callbacks.addPhoto(file))}
      catch{alert('无法打开。请选择 JPG、PNG 或 WebP 图片。')}
      finally{imagePicker.disabled=saveButton.disabled=false;filePicker.value=''}
    });
    reminderInput.value = draft.remind;
    leapInput.value = draft.leap;

    function preferences() {
      element.querySelectorAll('[data-toggle]').forEach(function (button) { button.setAttribute('aria-checked', String(draft[button.dataset.toggle])); });
      element.querySelector('.fd-edit-leap-row').hidden = !(draft.annual && draft.date.slice(5) === '02-29');
      element.querySelector('.fd-edit-hint').textContent = '演示版暂不发送系统通知';
      element.querySelector('.fd-edit-hint').hidden = draft.remind === 'off';
    }
    function calendar(focusDate) {
      yearInput.value = String(year);
      monthInput.value = String(month);
      var first = iso(year, month, 1);
      // 1970-01-01 was Thursday; Monday is column zero.
      var weekday = ((dates.diff('1970-01-01', first) + 3) % 7 + 7) % 7;
      var start = dates.add(first, -weekday);
      var localToday = dates.today();
      var buttons = '';
      for (var i = 0; i < 42; i += 1) {
        var dayISO = dates.add(start, i);
        var outside = Number(dayISO.slice(5, 7)) !== month;
        var selected = dayISO === draft.date;
        var isToday = dayISO === localToday;
        var disabled = dayISO < '1900-01-01' || dayISO > '2199-12-31';
        buttons += '<button type="button" class="fd-edit-day' + (outside ? ' fd-edit-outside' : '') + '" data-date="' + dayISO + '" aria-label="' + Number(dayISO.slice(0, 4)) + '年' + Number(dayISO.slice(5, 7)) + '月' + Number(dayISO.slice(8)) + '日" aria-pressed="' + selected + '"' + (isToday ? ' aria-current="date"' : '') + (disabled ? ' disabled' : '') + '><span class="fd-edit-day-number">' + Number(dayISO.slice(8)) + '</span></button>';
      }
      element.querySelector('.fd-edit-days').innerHTML = buttons;
      element.querySelector('[data-step="-1"]').disabled = year === 1900 && month === 1;
      element.querySelector('[data-step="1"]').disabled = year === 2199 && month === 12;
      if (focusDate) element.querySelector('[data-date="' + focusDate + '"]').focus({ preventScroll: true });
    }
    element.addEventListener('click', function (click) {
      var button = click.target.closest('button');
      if (!button || !element.contains(button) || button.disabled) return;
      if (button.classList.contains('fd-edit-cancel')) { callbacks.close(); return; }
      if (button.classList.contains('fd-edit-save')) {
        draft.title = titleInput.value.trim();
        if(year!==Number(draft.date.slice(0,4))||month!==Number(draft.date.slice(5,7))){
          const msg=element.querySelector('.fd-edit-hint');
          msg.textContent='请先在当前月份选择具体日期';msg.hidden=false;
          msg.scrollIntoView({block:'nearest'});return;
        }
        if (!draft.title) { titleInput.setAttribute('aria-invalid', 'true'); titleInput.focus(); return; }
        callbacks.save(Object.assign({}, draft));
      } else if (button.dataset.category) {
        draft.category = button.dataset.category;
        element.querySelectorAll('[data-category]').forEach(function (item) { item.setAttribute('aria-pressed', String(item.dataset.category === draft.category)); });
      } else if (button.dataset.toggle) {
        draft[button.dataset.toggle] = !draft[button.dataset.toggle];
        preferences();
      } else if (button.dataset.date) {
        draft.date = button.dataset.date;
        year = Number(draft.date.slice(0, 4)); month = Number(draft.date.slice(5, 7));
        calendar(draft.date); preferences();
      } else if (button.dataset.step) {
        month += Number(button.dataset.step);
        if (month === 0) { month = 12; year -= 1; }
        if (month === 13) { month = 1; year += 1; }
        calendar();
      }
    });
    titleInput.addEventListener('input', function () { titleInput.removeAttribute('aria-invalid'); });
    yearInput.addEventListener('change', function () { year = Number(yearInput.value); calendar(); });
    monthInput.addEventListener('change', function () { month = Number(monthInput.value); calendar(); });
    reminderInput.addEventListener('change', function () { draft.remind = reminderInput.value; preferences(); });
    leapInput.addEventListener('change', function () { draft.leap = leapInput.value; });
    calendar(); preferences();
  };
}(globalThis));
