# Al-Ṭūsī, Tahḏīb al-aḥkām, volume 1

The reader contains 1,541 Arabic reports from [Thaqalayn book 41](https://thaqalayn.com/book/41). It excludes translations, grades and commentary. The 24 chapter inventories include two commentary-only chapters. Commentary 4/9 has English only. No marks were inferred. Of 89,122 words, 88,814 carry at least one mark. This metric does not establish editorial accuracy.

Stichting Thaqalayn [licenses public library content](https://thaqalayn.com/terms) under CC BY 4.0 for the rights it holds. The Tier A variant preserves reference URLs, Arabic source strings and per-report hashes. The extraction joins text nodes before translation, folds whitespace for CSV and skips introductory cross-references. Five individual report pages supplied independent token checks. The archived strings are extracted Arabic, not entire HTML responses.

Run `PYTHONPATH=tool python3 -m unittest test_screen_tusi` and `python3 tool/acquire_tusi_41.py` for fresh acquisition. HTML and audit digests can change on subsequent fetches. The publication verifier is deliberately tied to the reviewed bundle from run 52020171233. For offline replay call `verify(Path("review-tusi"))` from publish_tusi_41. Running that module directly also publishes with HF_TOKEN.

HF revision `58f9fcc191153ff586923e3da182b943306f7add` contains `audit/arabic-vocalized-c028a8a99bce5698.json` and `audit/licence-tiers-64b02051e7da1079.jsonl`. CSV and all 1,541 report hashes were verified after publication.

## Volumes 2–5

All four readers are pinned to HF revision `3d29bff05d3692cb4f9c7ec3587015f9fb194475` (Tier A, CC BY 4.0). Each volume has its own work ID to preserve the published volume 1 catalog and separate its attribution and source files. References follow the same Thaqalayn volume ID, book, chapter and report convention.

| Volume | Chapters | Reports | Words | Words with marks |
| --- | ---: | ---: | ---: | ---: |
| [2](https://thaqalayn.com/book/42) | 19 | 1,598 | 81,693 | 76,843 |
| [3](https://thaqalayn.com/book/43) | 32 | 1,047 | 72,566 | 69,950 |
| [4](https://thaqalayn.com/book/44) | 72 | 1,051 | 65,607 | 62,579 |
| [5](https://thaqalayn.com/book/45) | 26 | 1,771 | 96,242 | 92,470 |

The importer reads the Arabic body inside each report, including inline spans and line breaks. It checks ordered report and commentary IDs against the table of contents. All 5,467 report bodies matched a second extraction of the Arabic column after whitespace folding. The first and last reports of each volume also matched their individual pages. Coverage varies by chapter. Do not treat density as a measure of correctness. Keep 44.2.33.6 and 41.1.6.119 together in any evaluation split because their Arabic letters match when marks and punctuation are removed.

Run `python3 tool/thaqalayn_volumes.py --cache cache --output output` to reproduce the pinned batch. Add `--screen` for aggregate measurements only. The screening inventory also includes [Ibn Bābawayh](https://thaqalayn.com/book/49), whose 190 reports contained only 2,789 marked words out of 16,827, below the collection threshold. It is excluded from publication.

Verify the 19 archived files and replay every report from source with
`python3 tool/verify_thaqalayn_volumes.py 3d29bff05d3692cb4f9c7ec3587015f9fb194475 audit/arabic-vocalized-460b60933fc3f32d.json`.
The corresponding tier snapshot is `audit/licence-tiers-c8d6734158b43ccb.jsonl`.
