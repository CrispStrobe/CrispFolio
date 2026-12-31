# Otzar exact-source reconciliation and Biur Halacha replacement

The [aggregate audit](../tool/otzar_reader_coverage.json) re-runs the discovery
link inventory against the official pinned Sefaria export index and exact
HF source paths at revision 814be38be344f3dd50b5c589ea5f90740e915a71, plus
actually generated direct reader rows on GitHub main 8d572a9c2337094a635b951d0ab59f8cd53e9f06.
Counts are source-version records, not independent titles or grants.

| Classification | Version records |
| --- | ---: |
| Exact active HF catalog path | 481 |
| Exact generated direct-reader path only | 2334 |
| Held exact paths | 9 |
| Unreconciled | 4091 |
| Total | 6915 |

Of 3670 matched titles, 2620 have at least one exact active HF or generated
direct-reader path and 1050 have none. An alternative witness might already
cover any of these titles. Prioritize title-level gaps, not another copy of a
known exact path. Preserve the discovery page only as an ephemeral input;
the reusable script stores aggregate results, not the catalogue.

## Biur Halacha

The edition index revision 2852527 links 526 siman pages. All were fetched
and inspected. Two pages (simanim 5 and 6) contain navigation only. They are
recorded with exact original revisions and excluded. All other 524 pages
contain substantive commentary. The source-specific selector rejects any
changed leading navigation layout and excludes its repeated label; source
siman keys and source paragraph/section blocks are retained. The final
payload has 472513 Hebrew-script words, 5338 reader passages and 4424672 bytes
before publication. No OCR generation or independent scholarly collation.
CC BY-SA 4.0, Tier B, each leaf independently pinned and credited. The
conflicting direct Sefaria PD witness remains held. Do not activate until
the full payload, catalog and immutable publication receipt have passed readback.
