# Plan: a simpler, more standard page design

## Goal

Every page should read like a Wikipedia article: a title, one plain sentence
that says what the page is, a small facts box, then plain sections of
links. Less decoration, the same parts in the same places on every page, and
as many things linked as possible.

## What is uneven now

- **Cards are used in some places but not others.** Person pages box every
  section (Personal, Service, Map, Review status) in a card. Unit pages use
  divider lines between sections. List pages use neither.
- **Headings change size.** Person pages use full-size section headings. Place,
  date and list pages shrink them (`h4`). Unit pages use full size again.
- **Two fonts mix inside the content.** Fact lines, lead text, captions and
  bylines use the monospace font. Paragraphs and lists use the sans font.
- **The same facts look different on different pages.** A person's facts are
  a bulleted list with icons. A unit's facts are "Notes" cards with pin icons
  and "Stats" cards with chart icons. A battle's facts are in another layout.
- **Lists come in four styles:** paged tables (place, occupation), plain
  bullet lists (day pages), link grids with counts (index pages) and card
  grids (gallery, people on unit pages).
- **The photo sits beside the content on person pages, but above it on unit
  pages.**
- **Leads differ.** Some pages hide the description, some show it in large
  monospace, and some have none.

## The standard page

One article layout for every content page:

1. **Breadcrumb**, then the **title**.
2. **Lead:** one plain sentence in the body font, such as "Pneumonia is the
   recorded cause of death for 8 people." Data pages get it from the build;
   written pages use `metaDescription`.
3. **Facts box (infobox)** on the right on wide screens, at the top on
   phones. It has the photo or map, then a two-column table of key facts,
   each linked. People: born, died, occupation, unit, company, rank.
   Units: dates, size, commanders. Battles: date, place, result. Places: state
   and coordinates. Causes: type of condition.
4. **Sections:** each is an `h2` (one size everywhere), then plain content:
   a short list, a simple table, or a paragraph. No cards, no section
   borders, no icons in text.
5. **Long lists:** a plain table with numbered pages, used the same way on
   every page.
6. **References** at the end, as a numbered list, as on Wikipedia.
7. **"On this page"** on the right, as now.

## Page by page

- **Person:** facts move into the infobox (photo on top). Service events
  become a dated list ("April 12, 1864: enlisted at Decatur, Alabama").
  The map becomes its own section. Review status moves to a Research tab
  (/people/<slug>/research/): a table of the record's status, the scanned
  entry in a quote block, the name, date, photo and burial checks, and
  the references last.
- **Unit:** the infobox holds the photo and key numbers. Notes and Stats cards
  become one "Facts" list. The people card grid becomes a link to the People
  page filtered to that unit, plus a short list of notable people.
- **Battle and event pages:** an infobox (date, place, units), the lead, then
  "People", "Sources".
- **Place, date, company, rank, occupation, cause:** lead sentence, infobox
  where it helps (a small map on places), then one list in the standard table.
  Day pages keep one section per kind of event, as now.
- **Index pages** (Places, Dates, Occupations…): one plain multi-column list
  of links with counts, grouped under `h2` headings where groups exist.
- **People search:** stays the only page with search and filters, and uses
  the standard table.
- **Events:** the timeline stays, grouped under a heading for each year so it
  can be linked by year. The filter buttons stay.
- **Gallery and photo pages:** the gallery stays a grid of images (it is a
  gallery), with less framing. Photo pages use the article layout, with the
  image in the infobox and "About this image" as a table.
- **Home:** a short lead, then plain sections linking to People, Units,
  Events, Places and Map.

## Where the shared parts live

Layouts and parts that other sites also use go in govfresh-ui, so every site
gets the same look:

- `article.html` layout (title, lead, infobox, sections, "On this page").
- `infobox.html` include (photo or map, plus a facts table).
- One table style and one link-list style for lists.
- Fewer card rules, and one heading scale, in `gf-components.css`.

Site-only parts (the roster, gazetteer and timeline plugins) stay in this
repo and feed the shared parts.

## Build order

1. **Shared parts:** add `infobox.html` and the article layout to govfresh-ui,
   set one heading scale, and use the body font for content text.
2. **Person pages:** move to the article layout with an infobox, and
   replace the cards with plain sections.
3. **Data pages:** places, dates, companies, ranks, occupations and causes
   get a lead sentence and the standard list.
4. **Units and events:** infobox and plain sections, with no cards.
5. **Index pages, home, gallery and photo pages.**
6. **Clean-up:** remove styles and includes nothing uses, and re-sync
   govfresh-ui with every site.

Each step is its own pull request, checked with before-and-after screenshots
of one page of each type, the link check, and the govfresh-ui sync check.

## Decisions (answered 2026-12-12)

1. Icons come off text lines. They stay on map pins and the timeline.
2. All content text uses the body font. Monospace is only for small labels
   (dates, counts, bylines) and site chrome (menu, footer).
3. The Review status accordion becomes a plain "Record" section, always open.
4. On unit pages, the people card grid becomes a link to the People page
   filtered to that unit.

## Progress

- Step 1 done: govfresh-ui has `article.html`, `infobox.html`,
  `infobox-row.html`, `.link-columns`, one heading size inside articles, and
  the body font for leads, captions and card descriptions.
- Step 2 done: person pages use the article layout, with a lead sentence
  from the build, the photo and key facts in the infobox, and plain
  sections: Service (a dated list), Map, Notes, Related, Record (always
  open) and References (a numbered list, last). No cards or icons in text.
- Person pages got Profile and Research tabs; the record's review details
  and references moved off the profile. Service lines read label first ("Enlisted: date,
  place").
- Step 3 done: place, date, company, rank, occupation, cause and surname
  pages, and their index pages, use the article layout with a lead
  sentence from the build. Places get an infobox with a small map,
  coordinates (also in their JSON-LD) and event count; causes get one with
  their type. Long tables start below the infobox. Index lists use
  `.link-columns`, which now fits as many columns as there is room for.

- Step 4 done: unit and event pages use the article layout. Units have an
  infobox (photo, allegiance, branch, dates, roster counts, commanders),
  then About, one Facts list, People (a link to the People page filtered
  to the unit, plus the notable people), Events, Gallery, Map, Books,
  Related and References. Events have an infobox with a one-pin map, date,
  type and units.
- Every page has schema.org JSON-LD: the page itself (WebPage,
  CollectionPage for lists, WebSite for home) plus the thing it is about
  (Person, Organization, Event, Place, ImageObject, InfectiousDisease).
- "On this page" is off for the whole site (`toc_sidebar: false`). Text
  adapts to the screen: full width on phones, about 80 characters a line
  on wide screens; the infobox grows from 18rem to 24rem.

- Step 5 done: home, index pages (Units, Events, Books, Glossary, Notes,
  Stats, Gallery, People), written pages (About, Contact...), book,
  glossary, photo and gallery pages all use the article layout. Lists are
  plain lists of links; the Events timeline has a heading per year; photo
  grids have no card frames; photo pages put the image in the infobox and
  "About this image" in a table. Unit commanders link to their pages.

- Step 6 done: removed the includes and styles no site uses (this site's
  `page-share`, `people` and `section-link` includes and `.content-section`;
  govfresh-ui's `term-card.html` and `.sticky-sidebar`), and re-synced
  govfresh-ui into every site. govfresh.github.io had its own layout named
  `article`, which the shared one replaced; its research, papers and briefs
  layouts now use that old layout under the name `research-article`.

This file is in the `exclude` list in `_config.yml`, so it is not published.
