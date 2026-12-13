// Switches the Events page timeline (_includes/events.html) between
// filters: featured, all, battles, enlisted, mustered in, mustered out and
// deaths. A link can open one with ?show=deaths. Entries sit in one section
// per year; a year with nothing to show is hidden.
document.addEventListener('DOMContentLoaded', function () {
  document.querySelectorAll('[data-timeline]').forEach(function (root) {
    var buttons = Array.prototype.slice.call(root.querySelectorAll('[data-timeline-filter]'));
    var items = Array.prototype.slice.call(root.querySelectorAll('.timeline-item'));

    function show(key) {
      buttons.forEach(function (b) {
        var on = b.dataset.timelineFilter === key;
        b.classList.toggle('active', on);
        b.setAttribute('aria-pressed', on ? 'true' : 'false');
      });
      items.forEach(function (item) {
        item.hidden = item.dataset.tags.split(' ').indexOf(key) === -1;
      });
      // A year shows only when something in it does.
      root.querySelectorAll('[data-timeline-year]').forEach(function (year) {
        year.hidden = !year.querySelector('.timeline-item:not([hidden])');
      });
    }

    buttons.forEach(function (b) {
      b.addEventListener('click', function () {
        var key = b.dataset.timelineFilter;
        show(key);
        var url = new URL(window.location.href);
        if (key === 'featured') { url.searchParams.delete('show'); } else { url.searchParams.set('show', key); }
        history.replaceState(null, '', url);
      });
    });

    var start = new URLSearchParams(window.location.search).get('show');
    if (start && buttons.some(function (b) { return b.dataset.timelineFilter === start; })) { show(start); }
  });
});
