// Called by the shared share.html copy button.
function copyLink() {
  var button = document.querySelector('.share-copy-btn');
  navigator.clipboard.writeText(window.location.href).then(function () {
    button.setAttribute('aria-label', 'Link copied');
    button.title = 'Link copied';
  });
}
