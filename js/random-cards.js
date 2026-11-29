// Shows a random subset of a card grid. Every card shows without JavaScript.
document.addEventListener('DOMContentLoaded', function () {
  document.querySelectorAll('.card-group[data-random-limit]').forEach(function (group) {
    var limit = parseInt(group.getAttribute('data-random-limit'), 10);
    var items = Array.prototype.slice.call(group.children);
    if (!limit) {
      return;
    }

    for (var i = items.length - 1; i > 0; i--) {
      var j = Math.floor(Math.random() * (i + 1));
      var tmp = items[i];
      items[i] = items[j];
      items[j] = tmp;
    }

    items.slice(limit).forEach(function (item) {
      item.hidden = true;
    });
  });
});
