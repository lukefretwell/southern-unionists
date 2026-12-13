# Search plan

## Goal

Let people find a soldier, place, unit or event by typing a few letters,
from any page. Search works the way it does in MarinOS
(https://marincountygov.github.io/marin-os/), so it follows the rules in
marin-ui's `docs/components.md`, section "Search": a box with results that
show as you type, and a results page at `/search/?q=...`.

## What people get

1. **Nav:** a search icon at the right end of the menu, on every page. It
   opens the results page with the cursor in the box.
2. **Home page:** a search box under the description, three quarters of
   the width (full width on phones). As soon as there is text, the best 8
   results show under the box. With more than 8, a link to all of them.
   Enter opens the results page.
3. **Results page** (`/search/`): the box, a count line, then the
   results in groups by kind. The address holds the search, so links,
   Back and reload bring it back.

## What it searches

One file, `search-index.json`, built with the site by a plugin
(`_plugins/search_index.rb`), never typed by hand. One entry per page
people would want to open:

| Kind | About | Name | Other names | What it is |
|---|---|---|---|---|
| People | 1,678 | Phillip A. Sternberg | Stemberg, Stemburg | Captain, Company B, 1st Alabama Cavalry (1840–1863) |
| Units | 1 | 1st Alabama Cavalry Regiment | | Union cavalry regiment, 1862–1865 |
| Events | 19 | Battle of Cherokee Station | | Battle, October 1863 |
| Places | 399 | Buncombe County, North Carolina | Buncom, Buncum | County |
| Surnames | 1,129 | Sternberg | Stemberg | 1 person |
| Photos | 19 | Phillip A. Sternberg | | Photo, about 1862 |
| Books | 16 | Silent Cavalry | | Book by Howell Raines |
| Glossary | 6 | Free State of Winston | | Glossary term |
| Pages | about 12 | About | | Page |

About 3,300 entries, roughly 400 KB, or about 80 KB compressed. The file
loads only once someone uses a box, so pages that never search never
download it. Each entry is short keys, as in MarinOS: `k` kind, `n` name,
`h` address, `a` other names, `w` what it is, `d` a line of text.

The other names come from what the site already knows: printed spellings
and bracketed variants from the roster, and the misspellings the place
fixes merged (Buncom, Rheo). A search for "Stemberg" finds Sternberg.

Dates, ranks, companies, occupations and causes of death are left out:
they are lists of people, and the people are already in.

## Matching and order

- Every typed word must start a word of the name, another name or the
  "what it is" line. Case and accents do not matter ("phil stern" finds
  Phillip A. Sternberg).
- Order: an exact name first, then names that start with what was typed,
  then other matching names, then matches in other names or text.
- Groups are in the order of the table above (People first).

## The box (typeahead)

- Labelled "Search", with no placeholder and no help text, as in MarinOS.
- Down and Up move through the results; Escape clears the box. Enter
  opens the results page, never a result by itself.
- The results are a plain list of real links, not a combobox: Down moves
  focus from the box to the first link, Up and Down move between them.
  Links inside a listbox are not allowed, and real links keep "open in a
  new tab" working. A screen reader hears "8 results" after a pause in
  typing, not on every key.
- Results update after a short pause in typing (about 150 ms).
- Each result shows its name as the link and what it is in muted text
  below, with the typed words marked in the name.
- While the file loads: "Loading results…". If it fails: "Search could
  not load." with a Try again button. A failed load never says
  "0 results".

## Results page

- H1 "Search", then the box, then the count line:
  `55 results / matching “sternberg”`.
- Groups with headings and counts: "People (48)", "Places (2)". Each
  group lists 10, then a "Show all 48 in People" link to that kind in
  full (`?q=smith&kind=person`). Results have links only, no buttons.
- A result is at most three lines: the name as a link, what it is
  (muted), and a line of text with the words marked when there is one.
- No sort: the order is best match.
- Nothing found: `0 results / matching “xyz”`, and links to People,
  Places and the Site index to browse instead.
- Without JavaScript the page says search needs JavaScript and links to
  the Site index and the People page, which has its own filter.

## Where the parts live

Shared, in govfresh-ui, so every site can use the same search:

- `includes/site-search.html`: the box, for the home page
  (`mode="box"`) and the results page (`mode="page"`). Named
  `site-search` so it cannot replace a site's own `search*.html`.
- `js/site-search.js`: loads the index, matches, draws the typeahead and the
  results page. No library: plain matching on a few thousand short
  entries is fast, and it avoids shipping lunr (85 KB).
- Styles in `gf-components.css`: `.gf-search-*`, `mark.search-hit`
  (a tint of the link color, checked for contrast in light and dark
  mode, not the browser's yellow), `.search-snippet`.
- The nav icon already exists: `nav.html` draws icons from
  `site.data.nav.icons` with the `search` icon preset.

This site only:

- `_plugins/search_index.rb`: builds `search-index.json`.
- `_pages/search.md`: the results page.
- `_data/nav.json`: adds the search icon.
- `_layouts/home.html`: adds the box.

The old `search-lunr.html` and `search-box.html` stay until
govfresh.github.io moves to the new search; that is its own change.

## Safety

- Every name and line of text is added to the page as text
  (`textContent`), never as HTML, so nothing in the data or the search
  words can run as code. Marks are added by splitting text into nodes.
- The search words never go into the page as HTML, and nothing is sent
  anywhere: search runs in the browser.

## Build order

Each step is its own pull request, checked with screenshots (desktop and
phone, light and dark), the link check, the JSON-LD check and the
govfresh-ui sync check.

1. **Index:** the plugin builds `search-index.json`, with a test page of
   entry counts by kind. Check that every entry's address opens.
2. **Shared search in govfresh-ui:** `search.html`, `search.js` and the
   styles, with a test page in govfresh-ui.
3. **Results page:** `/search/` with groups, counts and Show all.
4. **Home page box** with the typeahead.
5. **Nav icon** on every page.
6. **Check it:** keyboard only, VoiceOver, a slow connection, a failed
   load, and searches for misspellings ("Stemberg", "Rheo").

## Decisions needed

1. The nav gets a search icon that opens the results page, not a box with
   its own typeahead (a box in the nav crowds it on phones).
2. The search parts go in govfresh-ui, shared, rather than in this site
   only.
3. Surnames are in the search, after People.
4. The first version searches names and short descriptions only, not the
   full text of notes and pages.

## Progress

- Step 1 done: `_plugins/search_index.rb` builds `/search-index.json`,
  3,287 entries, 327 KB. People carry their printed spellings as other
  names, and places carry the misspellings the place fixes corrected
  (65 places, such as Buncom and Buncum for Buncombe County).
  `scripts/check-search-index.rb` counts entries by kind and confirms
  every address opens, in place of a test page, so nothing extra is
  published. Run it after a build.
- Step 2 done (govfresh-ui, branch `site-search`): `site-search.html`,
  `site-search.js`, styles, and a test page at `tests/site-search/` with
  a browser test (`test.py`, 25 checks: matching, misspellings, accents,
  keyboard, Show all, no results, a failed load, and HTML in a name
  shown as text). Marked words keep 4.5:1 contrast in light and dark
  mode.
- Results use links only, no buttons: "Show all" opens the results page
  for that kind in full, and "Try again" reloads.
- Step 3 done: `/search/` (`_pages/search.md`) uses the shared search,
  copied from govfresh-ui's `site-search` branch. Its structured data is
  a SearchResultsPage, and the home page's WebSite data has a
  SearchAction pointing at `/search/?q=`, so search engines know about it.
  A browser test (14 checks) covers printed spellings, misspellings,
  groups, Show all, no results, typing on the page and no JavaScript.
- Step 4 done: the home page has the search box under the description
  (`_layouts/home.html`). Checked against WCAG 2.2 AA: axe-core finds no
  problems on the home page (empty and with results), the results page,
  one kind in full and no results, in light and dark. Keyboard checks
  pass (tab order, Down/Up/Escape, Enter, visible focus not hidden),
  every result link is at least 24px tall, nothing scrolls sideways at
  320px or 200% zoom or with WCAG text spacing, marked words stay
  visible in high contrast mode, and a hidden hint tells screen readers
  how the results work.
- Step 5 done: a search icon sits at the right end of the menu on every
  page (`_data/nav.json`). It opens `/search/` with the cursor in the
  box, and is marked as the current page there. govfresh-ui's
  `nav.html` now adds the site's base address to icon links. axe-core
  finds no WCAG 2.2 AA problems on 7 page types in light and dark; the
  icon is at least 24px, reachable by Tab after the menu links, with
  visible focus, and shows in the phone menu. The search label is no
  longer bold.
- Step 6 done: the box has a Search button (Enter still works), form
  field borders now have 3:1 contrast (they were 1.25:1), and the phone
  menu shows the word Search next to the icon. Checked: keyboard only
  from the nav icon to a person page; the screen reader view (field and
  button named Search, results as a list of links, the count as a status
  message); a slow connection shows "Loading results…" and then results;
  a failed load says so and offers Try again; "Stemberg", "Rheo" and
  "Buncom" find Sternberg, Rhea and Buncombe; axe-core finds no WCAG 2.2
  AA problems in light or dark.
