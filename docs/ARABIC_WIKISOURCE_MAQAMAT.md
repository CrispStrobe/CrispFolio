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

Publication requires the Tier B publisher from PR #69. Stage this branch
without triggering additional CI while #69's HF job remains queued. Once #69
is merged, transplant the acquisition files onto current main, run the single
publish workflow, verify HF immutable revision and payloads, then register
both readers and merge once green. No text data in Git.
