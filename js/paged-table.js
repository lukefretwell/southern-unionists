// Shows a long table 50 rows at a time with numbered page links
// (_includes/event-table.html and people-list.html). Every row shows
// without JavaScript.
document.addEventListener('DOMContentLoaded', function () {
  document.querySelectorAll('[data-paged-table]').forEach(function (root) {
    var rows = Array.prototype.slice.call(root.querySelector('tbody').rows);
    var size = parseInt(root.getAttribute('data-page-size'), 10) || 50;
    var pages = Math.ceil(rows.length / size);
    var pager = root.querySelector('[data-paged-pager]');
    var count = root.querySelector('[data-paged-count]');
    var page = 1;

    count.textContent = rows.length === 1 ? '1 result' : rows.length.toLocaleString() + ' results';
    if (pages < 2) { return; }

    function render() {
      rows.forEach(function (row, i) {
        row.hidden = i < (page - 1) * size || i >= page * size;
      });
      window.buildPager(pager, page, pages, goTo);
    }

    function goTo(target) {
      page = Math.min(Math.max(target, 1), pages);
      render();
      root.scrollIntoView({ block: 'start' });
    }

    render();
  });
});
