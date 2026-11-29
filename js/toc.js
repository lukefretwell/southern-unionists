document.addEventListener('DOMContentLoaded', function () {
  var content = document.querySelector('main');
  var tocCol = document.getElementById('toc-col');
  var contentCol = document.getElementById('content-col');
  var tocList = document.querySelector('.toc-list');
  if (!content || !tocCol || !contentCol || !tocList) {
    return;
  }

  var headings = Array.prototype.filter.call(
    content.querySelectorAll('h2, h3'),
    function (heading) {
      return !heading.closest('.card') && !heading.classList.contains('toc-skip');
    }
  );
  if (!headings.length) {
    tocCol.style.display = 'none';
    contentCol.classList.remove('col-lg-9');
    contentCol.classList.add('col-lg-12');
    return;
  }

  headings.forEach(function (heading) {
    var title = heading.textContent.trim();

    if (!heading.id) {
      heading.id = title
        .toLowerCase()
        .replace(/[^\w\s-]/g, '')
        .replace(/[\s_-]+/g, '-')
        .replace(/^-+|-+$/g, '');
    }

    var anchor = document.createElement('a');
    anchor.href = '#' + heading.id;
    anchor.className = 'heading-anchor';
    anchor.setAttribute('aria-label', 'Link to "' + title + '"');
    anchor.textContent = '#';
    heading.appendChild(anchor);

    var li = document.createElement('li');
    var link = document.createElement('a');
    link.href = '#' + heading.id;
    link.textContent = title;
    li.appendChild(link);
    tocList.appendChild(li);
  });
});
