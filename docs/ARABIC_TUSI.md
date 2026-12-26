# Al-Ṭūsī, Tahḏīb al-aḥkām, volume 1

The reader contains 1,541 Arabic reports from [Thaqalayn book 41](https://thaqalayn.com/book/41). It excludes translations, grades and commentary. The 24 chapter inventories include two commentary-only chapters. Commentary 4/9 has English only. No marks were inferred. Of 89,122 words, 88,814 carry at least one mark. This metric does not establish editorial accuracy.

Stichting Thaqalayn [licenses public library content](https://thaqalayn.com/terms) under CC BY 4.0 for the rights it holds. The Tier A variant preserves reference URLs, Arabic source strings and per-report hashes. The extraction joins text nodes before translation, folds whitespace for CSV and skips introductory cross-references. Five individual report pages supplied independent token checks. The archived strings are extracted Arabic, not entire HTML responses.

Run `PYTHONPATH=tool python3 -m unittest test_screen_tusi` and `python3 tool/acquire_tusi_41.py` for fresh acquisition. HTML and audit digests can change on subsequent fetches. The publication verifier is deliberately tied to the reviewed bundle from run 52020171233. For offline replay call `verify(Path("review-tusi"))` from publish_tusi_41. Running that module directly also publishes with HF_TOKEN.

HF revision `58f9fcc191153ff586923e3da182b943306f7add` contains `audit/arabic-vocalized-c028a8a99bce5698.json` and `audit/licence-tiers-64b02051e7da1079.jsonl`. CSV and all 1,541 report hashes were verified after publication.
