# Southern Unionists: move to govfresh-ui and govfresh-standards

## Goal

1. Southern Unionists follows `govfresh-standards` and vendors `govfresh-ui` like the other consumers.
2. Reusable things it has that GovFresh lacks move into `govfresh-ui`.

## Where things stand

- Phase 0 is done: private repo `lukefretwell/southern-unionists`, with the baseline in the first commit.
- `southern-unionists.lukefretwell.com` has no DNS record.
- It builds 76 HTML pages with Jekyll 4.4.1.
- Phases 1 to 5 are merged. Phase 6 is on `subfolder-paths`.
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

### 1. govfresh-standards (done)

- Added the site to the consumer lists; removed it from the out-of-scope line.
- Corrected `luke.fretwell.github.io` to `lukefretwell.github.io`.

### 2. govfresh-ui: register the consumer (done)

- Added the site to `check-sync.js`, `README.md` and `SYNCING.md`.
- `check-sync.js` skips a consumer until it has `assets/gf-ui/`, so this site's same-named includes are not overwritten early.

### 3. Adopt in southern-unionists (done)

- Bundle and fonts vendored; `check-sync.js` passes.
- Images moved to `assets/img/`; layouts moved to shared markup; stylesheet cut to site-only rules.
- The local `image.html` is now `figure.html`, so no skip option is needed in `check-sync.js`.
- `header.html` keeps its metadata and takes the rest from `head-meta.html`.
- The site index stays a local page: the shared layout lists collections, and this content is data. It moved to `/site-index/`.
- The shared `people.html` layout is vendored but unused; historical people use `profile`.
- Icon fonts replaced with the full files; the old ones held only the glyphs previously used.

Open items:

- The content security policy allows inline scripts until phase 5.

### 4. Promote components

One pull request per group, each followed by re-vendoring:

1. Footer links, related and source links, fact cards. **Done**: `data/nav.json` `footer` list, `link-list.html`, `fact-card.html`. Also fixes the mobile sideways scroll (`.toc-layout`) and the dark map tiles (OpenStreetMap with a dark filter, in this repo).
2. Timeline, gallery, terms. **Done**: `timeline-item.html`, `photo-card.html`, `term-card.html`. The photo page and term page layouts stay local: they depend on this site's data, and the term page already uses shared parts.
3. Map and chart. **Done**: `leaflet-map.html`, `bar-chart.html`, their scripts, and vendored Leaflet and Chart.js. Chart figures moved to `_data/soldiers.json`.

`check-sync.js --write` adds every new include to `lukefretwell.github.io` and `govfresh.github.io`, so each group needs pull requests there too. Changes to `gf-components.css` also reach `schemaGov`.

### 5. Standards pass (done)

- Automated WCAG 2.2 AA audit of all 76 pages (light, dark, 320px), plus keyboard focus checks.
- Fixed: dark-mode contrast of the footer feedback link; sideways scroll at 320px on book pages.
- Added a list of places under each map.
- Buttons and links are noun phrases; bold field labels removed.
- `script-src` no longer allows inline scripts. The shared share button moved to `js/share.js`.

Accepted exception: overlapping map pins are under the 24px target size. Position is essential on a map, and the list of places is the other way in.

Open:

- Screen reader testing has not been done.
- The chart figures have no cited source (skipped for now).

### 6. Deploy (in progress)

Done: licenses in the govfresh.com pattern (`LICENSE`, `LICENSE-CODE`, `/license/`, `README.md`); repo public; Pages source "GitHub Actions"; HTTPS enforced.

For now the site is served at `https://lukefretwell.com/southern-unionists/`, with no custom domain. The workflow takes `url` and `baseurl` from the Pages settings.

Left: merge `subfolder-paths`, then check the live site.

Later, for `southern-unionists.lukefretwell.com`: add a `CNAME` record at GoDaddy (host `southern-unionists`, value `lukefretwell.github.io`), set the domain under Settings → Pages, rerun the workflow, and update the links in `README.md` and `_config.yml`.

To check: Wikipedia text is excluded and credited on `/license/`; marker pages on hmdb.org could not be read, so monument and marker text is treated as third-party; the family photos of Riggs and Fretwell name no source.

Left, in order:

1. Make the repo public, or use a GitHub plan that publishes Pages from private repos.
2. Settings → Pages: source "GitHub Actions", custom domain `southern-unionists.lukefretwell.com`.
3. DNS (GoDaddy): `CNAME` record, host `southern-unionists`, value `lukefretwell.github.io`.
4. Run the workflow, then turn on "Enforce HTTPS" once the certificate is issued.
5. Check the live site.

## Done when

- `check-sync.js` passes with the new consumer.
- Every baseline URL still builds, apart from any deliberately unpublished.
- No browser console or CSP errors.
- Light, dark and mobile checked on each layout.
- The other consumers look unchanged after each re-vendor.

## Risks

- `govfresh-ui` is MIT: move code only, never the historical images or data.

## Merge order

1. govfresh-standards
2. govfresh-ui
3. southern-unionists

Component pull requests in phase 4 go `govfresh-ui` first, then each consumer.
