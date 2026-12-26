# AR-VOC: Thaqalayn source-supplied classical Arabic

Acquired 2026-12-26 through the official [API](https://api.thaqalayn.com/v1/docs)
and checked the library [terms](https://thaqalayn.com/terms), updated
2026-12-25. The public library content is CC BY 4.0 to the extent that
Stichting Thaqalayn holds the rights. Each API response explicitly declared
CC BY 4.0 and named Stichting Thaqalayn. No third-party translations,
commentary, grades, audio, generated vowels or OCR are included. Source Arabic
only, line breaks folded, original stable passage URLs retained. Not an
assertion of a critical edition; coverage is not grammatical gold accuracy.

| Edition | Scope | Passages | Arabic words | Words with marks |
| -- | -- | --: | --: | --: |
| Nahǧ al-balāġa, al-Šarīf al-Raḍī (compiled ca. 1010) | Complete API book 18, sermons, letters, sayings | 2259 | 75473 | 87.3% |
| Ṣifāt al-šīʿa, al-Ṣadūq (10th c.) | Complete API book 12 | 71 | 7397 | 99.7% |
| al-Kāfī, al-Kulaynī (10th c.) | Complete API volume 8 only, al-Rawḍa | 597 | 101426 | 94.9% |
| Total | | 2927 | 184296 | 92.0% |

A separator-only Nahǧ record (URL recorded in the audit) is excluded.
API requests were paginated (limit 100, stable IDs checked, pagination
exhausted) using book_id, languages=ar and volume_id=8 for al-Kāfī. The
free anonymous daily request limit was respected; do not repeatedly
re-acquire the source in CI. The frozen archive was staged in an isolated
Git branch only because the connected HF credential cannot write. It must
not be merged into main. The publisher verifies archive and audit SHA-256,
expected variants and source URL references, uniqueness, exact CSV bytes,
canonical record fields, and mark coverage before using the existing
atomic HF catalog publisher. Publication run [51990030452](https://github.com/CrispStrobe/CrispFolio/actions/runs/51990030452) succeeded at HF revision `3edbe07865308fa50b407e15275e387ad1996663`. The frozen archive, audit, all three payloads and their source and variant catalog records were independently verified again at the newer [reader snapshot](hq-reader-integration.md). The reader now offers the three editions, preserves their original reference URLs, and labels al-Kāfī as volume 8.

Excluded from this vocalized lane: Thaqalayn API books 5, 6, 14, 3,
24, 8 and 11 were acquired for coverage screening but had less than 50%
marked words. Eleven scholarly Graeco-Arabic TEI editions checked,
including the Fihrist, are CC BY-SA, not permissive; text of the Fihrist
was also almost wholly unmarked. Mendeley CC BY 4.0 expert-transcribed
page dataset was inaccessible (HTTP 403 on data download); do not claim
acquisition. Continue to seek edition-specific CC0, CC BY or PD fully
marked witness transcriptions, especially fiqh, adab, philosophical and
Sufi prose from the 11th–19th centuries.

These texts are unassigned to training/test splits. Cluster parallel
hadith and recurring quotations across sources before any benchmark split.
