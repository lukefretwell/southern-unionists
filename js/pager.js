// Numbered page links for long tables: Previous 1 … 4 5 6 … 33 Next.
// Used by roster-filter.js and paged-table.js, which load after this file.
window.buildPager = function (nav, page, pages, go) {
  nav.innerHTML = '';
  nav.hidden = pages < 2;
  if (pages < 2) { return; }

  var list = document.createElement('ul');
  list.className = 'pagination flex-wrap mb-0';

  function item(label, target, opts) {
    opts = opts || {};
    var li = document.createElement('li');
    li.className = 'page-item' + (opts.active ? ' active' : '') + (opts.disabled ? ' disabled' : '');
    if (opts.gap) {
      var span = document.createElement('span');
      span.className = 'page-link';
      span.textContent = '…';
      li.appendChild(span);
    } else {
      var button = document.createElement('button');
      button.type = 'button';
      button.className = 'page-link';
      button.textContent = label;
      if (opts.label) { button.setAttribute('aria-label', opts.label); }
      if (opts.active) { button.setAttribute('aria-current', 'page'); }
      if (opts.disabled) { button.disabled = true; }
      button.addEventListener('click', function () { go(target); });
      li.appendChild(button);
    }
    list.appendChild(li);
  }

  item('Previous', page - 1, { disabled: page === 1 });
  var shown = [1, pages];
  for (var p = page - 2; p <= page + 2; p++) {
    if (p > 1 && p < pages) { shown.push(p); }
  }
  shown = shown.filter(function (v, i, a) { return a.indexOf(v) === i; }).sort(function (a, b) { return a - b; });
  shown.forEach(function (p, i) {
    if (i > 0 && p - shown[i - 1] > 1) { item('', 0, { gap: true }); }
    item(String(p), p, { active: p === page, label: 'Page ' + p });
  });
  item('Next', page + 1, { disabled: page === pages });

  nav.appendChild(list);
};
