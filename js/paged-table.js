// Shows a long table 50 rows at a time (_includes/event-table.html).
// Every row shows without JavaScript.
document.addEventListener('DOMContentLoaded', function () {
  document.querySelectorAll('[data-paged-table]').forEach(function (root) {
    var rows = Array.prototype.slice.call(root.querySelector('tbody').rows);
    var size = parseInt(root.getAttribute('data-page-size'), 10) || 50;
    var pages = Math.ceil(rows.length / size);
    var pager = root.querySelector('[data-paged-pager]');
    var count = root.querySelector('[data-paged-count]');
    var prev = pager.querySelector('[data-page="prev"]');
    var next = pager.querySelector('[data-page="next"]');
    var label = pager.querySelector('[data-page-label]');
    var page = 1;

    count.textContent = rows.length === 1 ? '1 result' : rows.length.toLocaleString() + ' results';
    if (pages < 2) { return; }

    function render() {
      rows.forEach(function (row, i) {
        row.hidden = i < (page - 1) * size || i >= page * size;
      });
      label.textContent = 'Page ' + page + ' of ' + pages;
      prev.disabled = page === 1;
      next.disabled = page === pages;
    }

    function turn(step) {
      page = Math.min(Math.max(page + step, 1), pages);
      render();
      root.scrollIntoView({ block: 'start' });
    }

    pager.hidden = false;
    prev.addEventListener('click', function () { turn(-1); });
    next.addEventListener('click', function () { turn(1); });
    render();
  });
});
