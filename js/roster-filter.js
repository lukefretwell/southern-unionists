// Search, filter and sort the roster table (_includes/roster-table.html).
// Every row shows without JavaScript.
document.addEventListener('DOMContentLoaded', function () {
  document.querySelectorAll('[data-roster]').forEach(function (root) {
    var tbody = root.querySelector('tbody');
    var rows = Array.prototype.slice.call(tbody.rows);
    var total = rows.length;
    var search = root.querySelector('[data-roster-search]');
    var company = root.querySelector('[data-roster-company]');
    var outcome = root.querySelector('[data-roster-outcome]');
    var photo = root.querySelector('[data-roster-photo]');
    var flagged = root.querySelector('[data-roster-flagged]');
    var count = root.querySelector('[data-roster-count]');
    var form = root.querySelector('form');
    var text = rows.map(function (row) { return row.textContent.toLowerCase(); });

    // Prefill the search from ?q= so a link can open a filtered roster.
    var params = new URLSearchParams(window.location.search);
    if (params.get('q')) { search.value = params.get('q'); }
    if (params.get('company')) { company.value = params.get('company'); }

    function apply() {
      var terms = search.value.toLowerCase().trim().split(/\s+/).filter(Boolean);
      var shown = 0;
      rows.forEach(function (row, i) {
        var ok = terms.every(function (t) { return text[i].indexOf(t) !== -1; }) &&
          (!company.value || row.dataset.company === company.value) &&
          (!outcome.value || row.dataset.outcome === outcome.value) &&
          (!photo.checked || row.dataset.photo === '1') &&
          (!flagged.checked || row.dataset.flagged === '1');
        row.hidden = !ok;
        if (ok) { shown++; }
      });
      count.textContent = shown === total
        ? 'Showing all ' + total.toLocaleString() + ' soldiers.'
        : 'Showing ' + shown.toLocaleString() + ' of ' + total.toLocaleString() + ' soldiers.';
    }

    form.addEventListener('submit', function (e) { e.preventDefault(); });
    [search, company, outcome, photo, flagged].forEach(function (el) {
      el.addEventListener(el.type === 'search' ? 'input' : 'change', apply);
    });

    var sortKey = 'order';
    var sortDir = 1;
    root.querySelectorAll('[data-sort]').forEach(function (button) {
      button.addEventListener('click', function () {
        var key = button.dataset.sort;
        sortDir = key === sortKey ? -sortDir : 1;
        sortKey = key;
        root.querySelectorAll('th[aria-sort]').forEach(function (th) { th.removeAttribute('aria-sort'); });
        button.closest('th').setAttribute('aria-sort', sortDir === 1 ? 'ascending' : 'descending');
        rows.sort(function (a, b) {
          var x = a.dataset[key] || '';
          var y = b.dataset[key] || '';
          if (key === 'age') {
            x = x === '' ? Infinity : Number(x);
            y = y === '' ? Infinity : Number(y);
            return (x - y) * sortDir || 0;
          }
          if (!x && y) { return 1; }
          if (x && !y) { return -1; }
          return x.localeCompare(y) * sortDir;
        });
        text = rows.map(function (row) { return row.textContent.toLowerCase(); });
        rows.forEach(function (row) { tbody.appendChild(row); });
      });
    });

    apply();
  });
});
