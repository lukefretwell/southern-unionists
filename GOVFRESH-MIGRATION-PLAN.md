# Southern Unionists: move to govfresh-ui and govfresh-standards

## Goal

1. Southern Unionists follows `govfresh-standards` and vendors `govfresh-ui` like the other consumers.
2. Reusable things it has that GovFresh lacks move into `govfresh-ui`.

## Where things stand

- Phase 0 is done: private repo `lukefretwell/southern-unionists`, with the baseline in the first commit.
- `southern-unionists.lukefretwell.com` did not resolve.
- It builds 76 HTML pages with Jekyll 4.4.1.
- Phases 1 and 2 are on `add-southern-unionists` branches, awaiting merge.
- `govfresh-ui` consumers were in sync (111 file/repo pairs).
- Both use Bootstrap 5.3.2, so the framework itself does not change.

## Decisions

1. Repo is `lukefretwell/southern-unionists`, private until launch.
2. Drop Bungee Inline, the black/white palette and the gold selection color for the shared theme.
3. Main nav is About, People, Units, Events, Map, Gallery. The rest go in the footer and site index.
4. Analytics is off: leave the `analytics` key out of `_data/site.json`.
5. Generic components move into `govfresh-ui`, even though only this site uses them so far.
6. Podcast files are deleted. Take the layout and UI from govfresh.com when there is a real episode.

## What goes where

### Replace with the shared version

| Now | Becomes |
|---|---|
| `assets/css/bootstrap/` | `assets/gf-ui/` |
| `header.html` head tags, theme script | `head-meta.html`, `js/theme.js` |
| `nav`, `footer`, `breadcrumb`, `share`, `favicon`, `date`, `updated` includes | Same names from `govfresh-ui` |
| `toc.html`, `js/toc.js` | `toc.html`, `toc-layout.html`, `toc-active.js` |
| `image.html` | Shared `image.html`, if its branches can cover this site (see risks) |
| `_pages/site-index.md`, `404.md` | `site-index` and `not-found` layouts |
| `assets/images/` | `assets/img/` |
| `--color-*` / `--size-*` stylesheet | Short `css/style.css` with site-only rules |
| Roboto Mono SemiBold, PT Serif, Bungee Inline | Shared Public Sans and Roboto Mono |

### Add to govfresh-ui

| Component | Source here | Work to make it generic |
|---|---|---|
| Timeline | `events.html` | Items passed in; no unit or battle logic |
| Gallery grid and photo page | `gallery.html`, `photo*.html` | One card include; the same markup is repeated across several layouts |
| Fact cards | `notes-card.html` | Theme tokens |
| Related and source links | `related.html`, `links.html` | One include with a heading param |
| Term cards and term page | `glossary.html`, `glossary` layout | Neutral field names |
| Map | `map.html`, `map.js` | Markers and icons from data; no inline script; theme-aware tiles |
| Bar chart | `soldiers-chart.html` | Data from `_data`; table alternative; no inline script |
| Footer-only links | `nav-footer.json` | Optional list in `footer.html`; the shared footer has none |

Map and chart libraries should be vendored with their licenses, loaded only on pages that use them.

### Keep in this repo

- All data, images and marker icons.
- Person, unit, event and book layouts.
- The three Ruby plugins.
- `header.html`, `jumbotron.html`, `style.html`, `js.html`, which `govfresh-ui` leaves to each site. Keep the current Person, Book and DefinedTerm structured data.
- Font Awesome, as the other consumers do.

### Delete

- `leaflet.legend.js` and its CSS, `leaflet-arrowheads.js`, `leaflet.geometryutil.js`: the map script does not use them.
- Extra favicon sizes and `manifest.json`.
- `random-cards.js`, unless random "related" cards are worth keeping as a local script.

## Phases

### 0. Baseline (done)

- Removed the podcast files and an unused analytics include.
- Committed and pushed the site.
- Saved the built file list and screenshots (17 page types, light and dark, desktop and mobile) in `.baseline/`, which is local only and not in git.

### 1. govfresh-standards (in review)

- Added the site to the consumer lists; removed it from the out-of-scope line.
- Corrected `luke.fretwell.github.io` to `lukefretwell.github.io`.

### 2. govfresh-ui: register the consumer (in review)

- Added the site to `check-sync.js`, `README.md` and `SYNCING.md`.
- `check-sync.js` skips a consumer until it has `assets/gf-ui/`, so this site's same-named includes are not overwritten early.

### 3. Adopt in southern-unionists

1. Move images to `assets/img/` and update data, plugins, layouts and map icons.
2. Copy the bundle and fonts by hand, as `SYNCING.md` describes. Once `assets/gf-ui/` exists, `check-sync.js --write` adds every shared include and layout.
3. Add `_data/site.json`, `csp.json`, `site-index.yml`; change `nav.json` to `{ "docs": [...] }`.
4. Add `brand-mark` settings and favicon files.
5. Rebuild the local head, hero and script includes.
6. Move layouts to shared markup: `.card-link`, `.card-group` with `row-cols-*`, `toc-layout`.
7. Rewrite `css/style.css`. `check-sync.js` fails on redefined shared rules.

Name clash: the shared `people.html` layout is for author profiles and reads `site.people`. Historical people here use the `profile` layout and `site.data.people`. Keep them separate, and check that shared author includes render nothing.

### 4. Promote components

One pull request per group, each followed by re-vendoring:

1. Footer links, related and source links, fact cards.
2. Timeline, gallery, terms.
3. Map and chart.

`check-sync.js --write` adds every new include to `lukefretwell.github.io` and `govfresh.github.io`, so each group needs pull requests there too. Changes to `gf-components.css` also reach `schemaGov`.

### 5. Standards pass

- WCAG 2.2 AA: keyboard use, focus, contrast in both themes, text alternatives for map and chart.
- Content rules from `govfresh-ui`: noun-phrase buttons ("Learn more" and "Buy" change), no linked headings, no decorative bold, no uppercase labels.
- The shared `card-grid.html` links its headings, which contradicts that rule. Settle it in `govfresh-ui`.
- Strict CSP: move inline scripts to files.

### 6. Deploy

- GitHub Actions Pages workflow. The custom plugins will not run under the default Pages build.
- Add `CNAME` and the DNS record.

## Done when

- `check-sync.js` passes with the new consumer.
- Every baseline URL still builds, apart from any deliberately unpublished.
- No browser console or CSP errors.
- Light, dark and mobile checked on each layout.
- The other consumers look unchanged after each re-vendor.

## Risks

- `image.html` branches on `page.parent` and `img-*` fields; this site uses `image-*` fields and photo records. Aligning the fields may be more work than keeping a local include. Test this first in phase 3. Keeping a local `image.html` would need a per-consumer skip in `check-sync.js`.
- Pages build headings from data through includes, so the shared table of contents needs the body captured and headings given ids.
- Image URLs change. That matters only if the site has been published somewhere before.
- `govfresh-ui` is MIT: move code only, never the historical images or data.

## Merge order

1. govfresh-standards
2. govfresh-ui
3. southern-unionists

Component pull requests in phase 4 go `govfresh-ui` first, then each consumer.
