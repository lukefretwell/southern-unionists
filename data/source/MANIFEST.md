# Source files

Saved once and used offline. Do not re-download on builds.

| File | Source URL | Downloaded |
| --- | --- | --- |
| 2024_Gaz_counties_national.zip | https://www2.census.gov/geo/docs/maps-data/data/gazetteer/2024_Gazetteer/2024_Gaz_counties_national.zip | 2026-12-12 |
| 2024_Gaz_place_national.zip | https://www2.census.gov/geo/docs/maps-data/data/gazetteer/2024_Gazetteer/2024_Gaz_place_national.zip | 2026-12-12 |

U.S. Census Bureau Gazetteer Files (public domain). `scripts/build-place-coords.rb`
turns them into `_data/place_coords.json` for the profile maps.

## Wikipedia and Wikimedia Commons (`wikipedia/`)

| File | Source URL | Downloaded |
| --- | --- | --- |
| 1st-alabama-cavalry-regiment-union.json | https://en.wikipedia.org/w/api.php?action=parse&page=1st_Alabama_Cavalry_Regiment_(Union)&prop=wikitext&format=json&formatversion=2 | 2026-12-12 |
| sternberg-commons-file.json | https://commons.wikimedia.org/w/api.php (imageinfo for File:Captain Phillip A. Sternberg of Co. B, 1st Alabama Cavalry Regiment, in uniform - Howard & Hall, artists, Corinth, Miss LCCN2017659608 (cropped).jpg) | 2026-12-12 |
| phillip-a-sternberg-800.jpg | The file's 960-pixel copy from thumb.wikimedia.org (URL in sternberg-commons-file.json) | 2026-12-12 |

The article text (CC BY-SA 4.0) was read for the commander list and the
Sternberg photo. The photo is public domain (Library of Congress,
LCCN 2017659608); `assets/img/people/sternberg-phillip-a.webp` and its
square crop are made from it.
