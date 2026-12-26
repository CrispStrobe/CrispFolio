# AR-VOC Tier B: Arabic Wikisource maqāmāt

Acquisition date: 2026-12-26. The Arabic Wikisource siteinfo API returns
CC BY-SA 4.0 (https://creativecommons.org/licenses/by-sa/4.0/deed.ar).
The Wikimedia Terms of Use permit reuse with attribution via source URLs;
the adapted text remains CC BY-SA 4.0. Checked the page wikitext and existing
discussion pages for additional attribution notices. The underlying classical
works are public-domain; the digital transcription/editorial marks are
retained under the site licence, without claiming a particular printed edition.

| Author/work | Scope | Segments | Words | Marked words |
| --- | --- | ---: | ---: | ---: |
| Badīʿ al-Zamān al-Hamaḏānī, Maqāmāt (10th–11th c.) | All 51 chapters linked by the pinned table of contents | 622 | 21,166 | 20,492 (96.8%) |
| Al-Ḥarīrī, Maqāmāt (11th–12th c.) | 49/50; chapter 45 unavailable, chapter 31 al-Ramliyya present | 1,498 | 49,682 | 35,257 (71.0%) |
| Total | 100 chapters | 2,120 | 70,848 | 55,749 (78.7%) |

Classical literary prose includes embedded verse. No inferred vowels, OCR,
or claims of gold vowel/case-ending labels. References are chapter and
deterministic source-segment numbers. Original Wikitext and SHA-256 per
pinned revision are preserved alongside reading CSVs; per-chapter oldid and
contributor history URLs are in wiki-source-pages.json. Only known templates
are expanded (poetry/salutation), navigation and layout stripped, whitespace
folded. Unknown markup fails closed. The two witnesses are unassigned to
training/test splits and excluded from commercial-training candidates by
default. Tier B is not bundled or offered in store builds.

Run:
```sh
PYTHONPATH=tool python -m unittest discover -s tool -p test_wikisource_maqamat.py
python tool/mirror_wikisource_maqamat.py --output /tmp/maqamat
```

Published by GitHub Actions run 51995367397. Independent SHA-256 readback
of both reader CSVs, both original wikitext snapshots, per-page attribution,
licence notices, content-addressed audit, and tier snapshot succeeded at
HF revision `621cdddc983baab0b75d00c70bf60680f51898ac`.
The corresponding audit is `audit/arabic-vocalized-050cdd579df1f71a.json`;
the licence-tier snapshot is `audit/licence-tiers-71ac405c85b828c8.jsonl`.
Both readers are pinned to this revision and SHA-256. No text data in Git.
