# OTZ-04/05/06: fifth independent acquisition

## Verified local staging (2026-12-29)

All 13 exact payloads recovered and rehashed; all passed actual Dart reader packing, including 8,404 source passages, 811,890 Hebrew-script words, and 7,505,536 bytes. The independent Wikisource alternatives preserve 88 text-page oldids; their digital edition licence is CC BY-SA 4.0, not historical-author public domain. The Tikkunei Zohar is explicitly partial. The Judaeo-Arabic witness uses eight edition-specific Sefaria v3 sections for the Munk edition of the Guide; no Hebrew fallback. Ibn Tibbon's introduction is not present in the original-language version. Every source array was matched to the historical export for structural comparison, but only the live, explicitly public-domain arrays are in the new payload. No claim of independent scholarly proofreading.

| Work | Version | Tier | Source segments | Licence |
|---|---|---|---:|---|
| Ma'amar Mezakeh HaRabim | Piotrków, 1924 | A | 59 | LicenseRef-Public-Domain |
| Ma'amar Torat HaBayit | Piotrkow, 1907 | A | 65 | LicenseRef-Public-Domain |
| Pele Yoetz | Torat Emet | B | 1777 | CC-BY-NC-4.0 |
| Sefer Yetzirah | Sefer Yetzirah, Warsaw 1884 | A | 48 | LicenseRef-Public-Domain |
| Sha'arei Teshuvah | Torat Emet | B | 339 | CC-BY-NC-4.0 |
| Tikkunei Zohar | Constantinople, 1740 | B | 1991 | CC-BY-NC-4.0 |
| Tomer Devorah | Torat Emet | B | 133 | CC-BY-NC-4.0 |
| Pri Yitzhak on Sefer Yetzirah Gra Version | Sefer Yetzirah, Warsaw 1884 | A | 122 | LicenseRef-Public-Domain |
| Shevet Musar | Shevet Musar; Hebrew Wikisource, base print not established | B | 800 | CC-BY-SA-4.0 |
| Sefer HaBahir | Amsterdam 1651; Hebrew Wikisource unvocalized text | B | 202 | CC-BY-SA-4.0 |
| Orchot Tzadikim | Hebrew Wikisource, manuscript-corrected community edition | B | 1388 | CC-BY-SA-4.0 |
| Iggeret HaGra | Hebrew Wikisource; direct community text | B | 26 | CC-BY-SA-4.0 |
| Guide for the Perplexed | Judeo Arabic, Paris, 1856 [jrb] | A | 1454 | LicenseRef-Public-Domain |

The full edition registry, text pins, source revision IDs, and review decisions are in [otzar_thought_editions.json](../tool/otzar_thought_editions.json), [otzar_thought_version_audit.json](../tool/otzar_thought_version_audit.json), and [otzar_thought_review.json](../tool/otzar_thought_review.json). SeferFit remains discovery only; there are no SeferFit text payloads or copied catalogue contents.

## Publication gate

This branch is stacked on the fourth, 50-edition rabbinic batch. That batch's run is still queued; do not enqueue a competing pending job in the shared HF publisher concurrency group. Merge its verified receipt and use the single fifth-batch publisher only after completion. The generated index excludes the entire fifth registry until the immutable HF readback receipt matches its exact SHA-256 and file count. Catalogue merge uses a parent-commit lease and retains all extant editions; no force upload.

## Remaining holds

The partial 800-word Kav HaYashar, modern annotated Maharal editions, unclear modern editorial texts, stale exports and conflicting PD/share-alike source labels are not upgraded into Tier A. The existing direct Iggeret HaGra PD label, the Beur HaGra Wikisource acquisition and Torat HaOlah rights still require separate reconciliation; the pin-reviewed Iggeret alternate here is Tier B.

## Independent replacements folded into the same publication

Five additional Tier B page-revision witnesses were locally staged and reader-verified: Sefat Yeter (partial 1–90), Ritva Haggadah commentary, Noam Elimelekh, Yahel Ohr, and Mateh Efrayim (partial). Together: 508,565 Hebrew-script words, 4,656,451 bytes, 11,371 actual reader passages, 113 source pages. Four punctuation-only source blocks in Yahel Ohr are omitted by the reader; every Hebrew-bearing block survives. Noam Elimelekh's explicitly unproofread OCR letters appendix is withheld.

The expanded fifth batch now totals 18 variants (5 A, 13 B), 1,320,455 Hebrew-script words, 12,161,987 bytes, 19,775 reader passages, 201 pinned Wikisource text pages. These are additions to the same draft, not another CI job. See [replacement audit](../tool/otzar_replacement_audit.json). The original 13 edition pins remain unchanged; the combined registry requires a new readback receipt. No new HF revision or reader URLs claimed yet.


## Consolidated publication

The fourth hosted job passed reader verification but failed safe on two
concurrent exact TC sources. Those two pre-existing reader pins and immutable
HF bytes were verified independently. The fourth registry is now 48 new Tier A
editions. The combined publisher performs one leased atomic commit for both
batches, checks all current catalogue collisions before acquisition, and
requires separate digest-pinned readback receipts before activating either
registry. This replaces the earlier sequential job dependency.

### Publication retry

The combined run [52462489780](https://github.com/CrispStrobe/CrispFolio/actions/runs/52462489780) passed preflight and tests but stopped on a source HTTP error before HF upload. The exact Wikisource revision 952872 subsequently returned successfully and matched its registered normalized SHA-256. Requests now share a process-wide rate and concurrency limit with bounded retries for transient errors; permanent errors and content drift still fail closed. No mutable source fallback.

### Legacy Hebrew Eight Chapters rights hold

The older `sefaria-classics.eight-chapters` offer used a historic PD licence inferred from the author. The exact live Sefaria Hebrew Wikisource version points to Hebrew Wikisource revision 1356684, which explicitly credits external Daat text and notes. The existing HF payload (95,575 bytes; SHA-256 1e648d203d6ea26be7998cb027ba1c23535f882372dab16060763ef8800455da) was independently rehashed at revision 84a2cb41a89dd5444d6227a3e72b358062667895. The generated legacy reader excludes this exact variant; the separately licensed Gorfinkle Hebrew witness remains available. HF metadata-only quarantine preflight passes; apply the additional hold in the next leased publication, without modifying original bytes, historical licence claims or old receipts.
