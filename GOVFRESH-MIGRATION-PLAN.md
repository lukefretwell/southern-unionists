# Southern Unionists: move to govfresh-ui and govfresh-standards

## Status

Complete. The site is live at <https://lukefretwell.com/southern-unionists/>, follows `govfresh-standards` and vendors `govfresh-ui`.

## Decisions

1. Repo is `lukefretwell/southern-unionists`, private until launch. Now public.
2. Bungee Inline, the black/white palette and the gold selection color were dropped for the shared theme.
3. Main nav is About, People, Units, Events, Map, Gallery. The rest are in the footer and site index.
4. Analytics is off: no `analytics` key in `_data/site.json`.
5. Generic components moved into `govfresh-ui`, even where only this site uses them.
6. Podcast files were deleted. Take the layout and UI from govfresh.com when there is a real episode.
7. Card titles may be links; other headings and table headers may not.
8. No custom domain for now.

## Added to govfresh-ui

| Component | Files |
|---|---|
| Footer-only links | `nav.footer` list, read by `footer-nav.html` |
| Source and related links | `link-list.html` |
| Fact cards | `fact-card.html` |
| Timeline | `timeline-item.html` |
| Gallery and glossary cards | `photo-card.html`, `term-card.html` |
| Map, with a list of places | `leaflet-map.html`, `leaflet-map.js`, vendored Leaflet |
| Bar chart, with a data table | `bar-chart.html`, `bar-chart.js`, vendored Chart.js |
| Share button without inline script | `share.js` |

Also fixed there: sideways scroll on phones (`.toc-layout`), dark-mode contrast of the footer prompt, and paths for sites served from a subfolder.

## What stays in this repo

- Data, images and marker icons.
- Person, unit, event, book, glossary term and photo layouts.
- The three Ruby plugins.
- `header.html`, `jumbotron.html`, `style.html`, `js.html`.
- `figure.html`: the shared `image.html` expects different fields.
- Small includes that map this site's data to shared components, such as `map.html` and `gallery-photo.html`.
- The site index page: the shared layout lists collections, and this content is data.

## Deployment

- `.github/workflows/pages.yml` builds and publishes on every push to `main`. The default Pages build would skip the plugins, so the Pages source must stay "GitHub Actions".
- The workflow takes `url` and `baseurl` from Settings → Pages.
- Link within the site with `relative_url` or `site.baseurl`, since the site is served from a subfolder.
- Licenses: `LICENSE` (CC BY 4.0), `LICENSE-CODE` (MIT), `/license/`.

To use `southern-unionists.lukefretwell.com` later:

1. Add a `CNAME` record at GoDaddy: host `southern-unionists`, value `lukefretwell.github.io`.
2. Set the domain under Settings → Pages and rerun the workflow.
3. Turn on "Enforce HTTPS" once the certificate is issued.
4. Update the links in `README.md`, `_config.yml` and this file.

## Checks at completion

- `check-sync.js` passes.
- Every earlier page still builds, apart from the two podcast pages. `/site-index.html` moved to `/site-index/`.
- Live site: no failed requests or console errors, and internal links resolve.
- Automated WCAG 2.2 AA audit and keyboard focus checks done before launch. Overlapping map pins under 24px are an accepted exception: their position matters, and the list of places is the other way in.

## Open

- No screen reader testing.
- The soldier figures in `_data/soldiers.json` have no cited source.
- Some event summaries and one biography are copied from Wikipedia. They are credited on `/license/` as CC BY-SA 4.0; rewriting them would let all site text be CC BY.
- Text on hmdb.org marker pages could not be compared, so marker text is treated as third-party.
- The photos of John W. Riggs and William Erby Fretwell name no source.
