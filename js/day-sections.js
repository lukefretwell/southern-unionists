// On a day page (_layouts/event-index.html), ?event=enlisted shows only the
// Enlisted section, with a link back to everything on that day. Without
// JavaScript the #enlisted anchor still lands on that section.
document.addEventListener('DOMContentLoaded', function () {
  var kind = new URLSearchParams(window.location.search).get('event');
  var sections = Array.prototype.slice.call(document.querySelectorAll('[data-day-section]'));
  if (!kind || !sections.some(function (s) { return s.id === kind; })) { return; }
  sections.forEach(function (s) { s.hidden = s.id !== kind; });
  var all = document.querySelector('[data-day-all]');
  if (all) { all.hidden = false; }
});
