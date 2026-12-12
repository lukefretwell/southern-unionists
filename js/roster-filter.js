// Search, filter, sort and page a results list: the people list
// (_includes/roster-table.html) and the lists on place, date, company, rank
// and occupation pages (event-table.html, people-list.html). Search and
// sorting are used only where the list has them. Every row shows without
// JavaScript.
document.addEventListener('DOMContentLoaded', function () {
  document.querySelectorAll('[data-roster]').forEach(function (root) {
    var tbody = root.querySelector('tbody');
    var rows = Array.prototype.slice.call(tbody.rows);
    var search = root.querySelector('[data-roster-search]');
    var filters = Array.prototype.slice.call(root.querySelectorAll('[data-roster-filter]'));
    var count = root.querySelector('[data-roster-count]');
    var pager = root.querySelector('[data-roster-pager]');
    var link = root.querySelector('[data-filter-link]');
    var pageSize = parseInt(root.getAttribute('data-page-size'), 10) || 50;
    var page = 1;
    var matches = [];
    // Search covers the visible cells plus fields kept off the table, such as
    // occupation and birthplace (data-search).
    var text = new Map(rows.map(function (row) {
      return [row, (row.textContent + ' ' + (row.dataset.search || '')).toLowerCase()];
    }));

    // A link can open a filtered list: ?q=, ?unit=, ?company=, ?rank=.
    var params = new URLSearchParams(window.location.search);
    if (search && params.get('q')) { search.value = params.get('q'); }
    filters.forEach(function (el) {
      var value = params.get(el.getAttribute('data-roster-filter'));
      if (value) { el.value = value; }
    });

    function filter() {
      var terms = (search ? search.value : '').toLowerCase().trim().split(/\s+/).filter(Boolean);
      matches = rows.filter(function (row) {
        var haystack = text.get(row);
        return terms.every(function (t) { return haystack.indexOf(t) !== -1; }) &&
          filters.every(function (el) {
            // A row can hold several values, such as "Private|Corporal".
            var values = (row.dataset[el.getAttribute('data-roster-filter')] || '').split('|');
            return !el.value || values.indexOf(el.value) !== -1;
          });
      });
      page = 1;
      showLink();
      render();
    }

    // Picking a place, day or company also offers that item's own page.
    function showLink() {
      if (!link) { return; }
      link.textContent = '';
      filters.forEach(function (el) {
        var option = el.options[el.selectedIndex];
        if (!el.value || !option.dataset.url) { return; }
        var a = document.createElement('a');
        a.href = option.dataset.url;
        a.textContent = 'Go to the ' + option.textContent.replace(/\s*\(\d+\)$/, '') + ' page';
        if (link.childNodes.length) { link.appendChild(document.createTextNode(' · ')); }
        link.appendChild(a);
      });
      link.hidden = !link.childNodes.length;
    }

    function render() {
      var pages = Math.max(1, Math.ceil(matches.length / pageSize));
      page = Math.min(Math.max(page, 1), pages);
      var start = (page - 1) * pageSize;
      var visible = new Set(matches.slice(start, start + pageSize));
      rows.forEach(function (row) { row.hidden = !visible.has(row); });

      var n = matches.length.toLocaleString();
      count.textContent = matches.length === 1 ? '1 result' : n + ' results';
      window.buildPager(pager, page, pages, goTo);
    }

    function goTo(target) {
      page = target;
      render();
      root.scrollIntoView({ block: 'start' });
    }

    var form = root.querySelector('form');
    if (form) { form.addEventListener('submit', function (e) { e.preventDefault(); }); }
    if (search) { search.addEventListener('input', filter); }
    filters.forEach(function (el) { el.addEventListener('change', filter); });

    var sortKey = 'order';
    var sortDir = 1;
    root.querySelectorAll('[data-sort]').forEach(function (button) {
      button.addEventListener('click', function () {
        var key = button.dataset.sort;
        sortDir = key === sortKey ? -sortDir : 1;
        sortKey = key;
        root.querySelectorAll('th[aria-sort]').forEach(function (th) { th.removeAttribute('aria-sort'); });
        button.closest('th').setAttribute('aria-sort', sortDir === 1 ? 'ascending' : 'descending');
        function compare(a, b) {
          var x = a.dataset[key] || '';
          var y = b.dataset[key] || '';
          // Blanks always go last.
          if (!x && y) { return 1; }
          if (x && !y) { return -1; }
          if (key === 'age') { return (Number(x) - Number(y)) * sortDir; }
          return x.localeCompare(y) * sortDir;
        }
        rows.sort(compare);
        matches.sort(compare);
        rows.forEach(function (row) { tbody.appendChild(row); });
        page = 1;
        render();
      });
    });

    filter();
  });
});
