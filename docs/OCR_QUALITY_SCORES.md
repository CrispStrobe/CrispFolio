# OCR / text quality scores

Per-volume measurements from the Kaggle CPU run (`chr1s4/folio-ocr-quality-corpus`) over every active corpus volume whose source file is present in the pinned HF source mirror.

Method: `text-only-char4gram-v1`. Each file is sampled from the start (HTTP Range; at most 256 KiB compressed/raw, larger retry for short text), TEI/XML wrappers stripped, JSON string values extracted. Metrics:

- `bpc` — character 4-gram cross-entropy in bits/character against a same-language clean reference mixture (lower is better).
- `junk_pct` — percentage of tokens containing letters mixed with non-word junk.
- `vowelless_pct` — percentage of alphabetic tokens of length ≥4 without a vowel.
- `weird_permille` — suspicious characters per 1,000 non-space characters.
- `chars` — sampled characters measured.

These are triage signals, not a proofread verdict. Compare only within a language and source type; inspect scans/text for final judgment. High junk% on JSON-extracted or heavily marked texts can reflect serialization or formatting rather than OCR damage; check the source format before judging.

## Coverage

- Active volumes represented in the HF source mirror: **16,666**
- Scored successfully: **16,666**
- Failed / unavailable: **0**
- Flagged `poor_ocr` by source metadata: **1,109**
- Dart score map entries: **16,666**

Volumes without a mirrored HF source path (external provider-only collections, pack-only volumes or CTS/Sefaria IDs) are not in this run and have no score.

## Per collection

| Collection | Scored | Median bpc | Median junk% | Median odd‰ | Poor-flagged |
|---|---:|---:|---:|---:|---:|
| `alcorpus` | 209 | 2.63 | 0.08 | 0 | 0 |
| `arabic-vocalized` | 52 | 3.29 | 2.07 | 0 | 0 |
| `aristotle` | 96 | 2.44 | 1.43 | 0 | 0 |
| `author-expansion` | 97 | 2.83 | 0.94 | 0 | 0 |
| `ayn-nazar` | 2 | 2.24 | 0.61 | 0.1 | 0 |
| `ben-yehuda` | 715 | 3.25 | 1.79 | 0 | 0 |
| `bonaventure` | 11 | 2.54 | 0.3 | 0.39 | 10 |
| `byzantine-nt` | 27 | 2.93 | 0 | 0 | 0 |
| `christian-commentaries` | 116 | 2.58 | 1.45 | 1.48 | 0 |
| `christian-sermons` | 150 | 2.47 | 1.09 | 0.94 | 0 |
| `church-fathers` | 372 | 2.44 | 0.24 | 0 | 0 |
| `classical-history` | 224 | 2.62 | 0.72 | 0.52 | 0 |
| `creeds-and-councils` | 12 | 2.46 | 0.15 | 0.06 | 1 |
| `dcgas` | 330 | 2.95 | 2.35 | 0 | 0 |
| `early-english-books` | 319 | 2.52 | 0.03 | 0 | 0 |
| `early-modern-tcp` | 271 | 2.44 | 0.09 | 0.04 | 0 |
| `early-modern-thought` | 4553 | 2.6 | 0.07 | 0.23 | 0 |
| `early-writings` | 127 | 2.39 | 0.1 | 0 | 127 |
| `french-thought` | 254 | 2.44 | 0.02 | 0 | 0 |
| `ganjoor` | 55 | 2.88 | 5.91 | 0 | 0 |
| `german-fathers` | 9 | 2.38 | 0.23 | 0 | 0 |
| `german-fathers-scans` | 336 | 2.42 | 0.41 | 0 | 336 |
| `german-thought` | 245 | 2.9 | 6.38 | 0 | 0 |
| `greek-nt-editions` | 135 | 2.97 | 0 | 0 | 0 |
| `hadith` | 9 | 3.45 | 0 | 0 | 0 |
| `historical-arabic-judaica` | 35 | 4.43 | 3.47 | 8.01 | 35 |
| `hq-arabic` | 1593 | 3.47 | 10.13 | 0.12 | 0 |
| `hq-hebrew` | 13 | 2.96 | 4.11 | 0.04 | 0 |
| `humarec` | 12 | 2.88 | 0.15 | 0 | 0 |
| `idealism-edition` | 305 | 2.7 | 0.06 | 0 | 0 |
| `judaica-etext-a` | 306 | 2.72 | 1.55 | 0 | 0 |
| `judaica-etext-b` | 128 | 3.35 | 21.4 | 0.04 | 0 |
| `lta-annotated` | 142 | 2.58 | 0.04 | 0 | 0 |
| `medieval-ocr` | 299 | 4.36 | 8.67 | 0.88 | 299 |
| `medieval-tei` | 13 | 2.51 | 6.68 | 0.16 | 0 |
| `medieval-tei-research` | 542 | 2.81 | 0.11 | 0 | 71 |
| `midrash` | 21 | 3.1 | 4.24 | 0.04 | 0 |
| `minor-tractates` | 13 | 2.79 | 15.91 | 0.11 | 0 |
| `mtp-classics-a` | 1 | 2.8 | 0.27 | 0 | 0 |
| `mtp-sanskrit-a` | 108 | 4.55 | 0 | 0 | 0 |
| `mtp-sanskrit-b` | 6 | 2.5 | 0.92 | 13.06 | 0 |
| `neoplatonic` | 7 | 2.42 | 0.07 | 0 | 0 |
| `openmgh` | 153 | 2.77 | 0.07 | 0 | 0 |
| `otzar-dicta` | 154 | 3.42 | 6.08 | 0 | 154 |
| `otzar-etext-a` | 561 | 3.28 | 9.42 | 0.04 | 16 |
| `otzar-etext-b` | 65 | 3.2 | 9.13 | 0 | 1 |
| `persian-translations` | 15 | 2.58 | 0.53 | 0 | 4 |
| `philosophy-originals` | 15 | 2.83 | 1.34 | 0.88 | 15 |
| `philosophy-translations` | 130 | 2.56 | 0.87 | 0.78 | 35 |
| `plato` | 84 | 2.48 | 0.61 | 0 | 0 |
| `political-philosophy` | 13 | 2.51 | 0.26 | 0.15 | 0 |
| `public-domain` | 209 | 2.47 | 0.54 | 0 | 0 |
| `quran-studies` | 50 | 3.36 | 5.55 | 0 | 0 |
| `ref-transcriptions` | 17 | 3.18 | 11.91 | 0 | 0 |
| `reformed-library-a` | 350 | 2.42 | 0.15 | 0.15 | 0 |
| `reformed-library-b` | 7 | 2.99 | 1.2 | 0.15 | 0 |
| `reichenau-ground-truth` | 3 | 3.23 | 7.78 | 3.27 | 0 |
| `salamanca` | 113 | 3.64 | 0.13 | 0.04 | 0 |
| `scholarly-etexts` | 677 | 2.84 | 0.28 | 0 | 0 |
| `scta` | 219 | 2.53 | 0.19 | 0 | 0 |
| `sefaria-classics` | 9 | 2.99 | 4.75 | 0.04 | 0 |
| `sefaria-vocalized` | 37 | 3.04 | 8.65 | 0 | 0 |
| `speculative-philosophy-a` | 32 | 2.61 | 1.33 | 1.1 | 5 |
| `speculative-philosophy-b` | 36 | 2.49 | 0.46 | 0 | 0 |
| `spiritual-texts` | 11 | 2.59 | 1.17 | 0.57 | 0 |
| `tafsir` | 70 | 3.19 | 8.06 | 0 | 0 |
| `tosefta` | 33 | 1.25 | 50.18 | 0.03 | 0 |
| `vetera-commentaries-a` | 20 | 2.27 | 0.02 | 0 | 0 |
| `vetera-commentaries-b` | 19 | 2.45 | 0.02 | 0 | 0 |
| `vetera-library-a` | 217 | 2.43 | 0.07 | 0 | 0 |
| `vetera-library-b` | 82 | 2.58 | 0.24 | 0 | 0 |
| `vetera-novis` | 240 | 2.55 | 0 | 0 | 0 |
| `vetera-novis-sa` | 80 | 2.77 | 0.25 | 0 | 0 |
| `vn-independent-replacements` | 1 | 2.34 | 0.7 | 0 | 0 |
| `vn-spanish-wikisource` | 9 | 2.4 | 1.55 | 0 | 0 |
| `wikisource-french` | 234 | 2.49 | 0 | 0 | 0 |
| `wikisource-german` | 111 | 2.53 | 0.2 | 0 | 0 |
| `wikisource-translations` | 121 | 2.63 | 0.12 | 0 | 0 |
| `world-literature` | 80 | 2.65 | 0.6 | 0.04 | 0 |
| `wroot-bonaventure` | 114 | 2.94 | 0.06 | 0.08 | 0 |
| `zwingli-oll` | 5 | 2.47 | 0.14 | 0 | 0 |

## Highest bpc volumes (sample ≥ 4,000 chars)

| Volume | Collection | Lang | bpc | junk% | odd‰ | Poor-flagged |
|---|---|---|---:|---:|---:|---|
| `otzar-etext-a.sefaria-otz-ccc1143628a9` | otzar-etext-a | en | 25.15 | 2.07 | 0 | no |
| `medieval-tei-research.digiliblt-open-758` | medieval-tei-research | la | 13.35 | 0 | 0 | no |
| `judaica-etext-b.sefaria-tc-17fc07825d91-arc` | judaica-etext-b | arc | 12.92 | 2.82 | 0.03 | no |
| `medieval-tei-research.digiliblt-open-803` | medieval-tei-research | la | 12.68 | 0.19 | 0 | no |
| `medieval-tei-research.digiliblt-open-671` | medieval-tei-research | la | 12.56 | 0.03 | 0.04 | no |
| `medieval-tei-research.digiliblt-open-649` | medieval-tei-research | la | 12.15 | 0.3 | 0 | no |
| `medieval-tei-research.digiliblt-open-808` | medieval-tei-research | la | 12.05 | 0.03 | 0 | no |
| `classical-history.pg48768` | classical-history | en | 11.06 | 1.69 | 0.08 | no |
| `medieval-tei-research.digiliblt-open-800` | medieval-tei-research | la | 10.18 | 1.91 | 0 | no |
| `classical-history.pg48664` | classical-history | en | 9.43 | 2.87 | 3.98 | no |
| `hq-hebrew.ra-avad-on-sefer-yetzirah` | hq-hebrew | he | 8.51 | 6.95 | 0.03 | no |
| `judaica-etext-a.sefaria-tc-b3d4934366b6-fr` | judaica-etext-a | fr | 7.45 | 9.79 | 0.03 | no |
| `dcgas.dcgas-2025-psmenander-sententiae-transl-ar1` | dcgas | ar | 6.82 | 0.03 | 0 | no |
| `early-modern-thought.eebo-a28067` | early-modern-thought | en | 5.99 | 0.03 | 1.5 | no |
| `wikisource.dionysius-thrax-ars-grammatica` | wikisource-translations | en | 5.84 | 1.21 | 0 | no |
| `judaica-etext-b.sefaria-tc-2e459b4eb622-arc` | judaica-etext-b | arc | 5.75 | 1.88 | 0.04 | no |
| `early-modern-thought.eebo-a47070` | early-modern-thought | en | 5.38 | 0.07 | 0.22 | no |
| `early-modern-thought.eebo-b00938` | early-modern-thought | en | 5.32 | 0.11 | 5.78 | no |
| `early-modern-thought.eebo-a85479` | early-modern-thought | en | 5.32 | 0.02 | 0.08 | no |
| `early-modern-thought.eebo-a36225` | early-modern-thought | en | 5.3 | 0.04 | 0.09 | no |
| `early-modern-thought.eebo-a81597` | early-modern-thought | en | 5.3 | 0.08 | 1.43 | no |
| `medieval-ocr.blb-7707993` | medieval-ocr | la | 5.28 | 7.67 | 0.76 | yes |
| `early-modern-thought.eebo-a36226` | early-modern-thought | en | 5.27 | 0 | 4.77 | no |
| `early-modern-thought.eebo-a95346` | early-modern-thought | en | 5.26 | 0 | 0.55 | no |
| `early-modern-thought.eebo-a36554` | early-modern-thought | en | 5.25 | 0.02 | 0.52 | no |

## Lowest bpc volumes (sample ≥ 4,000 chars)

| Volume | Collection | Lang | bpc | junk% | odd‰ | Poor-flagged |
|---|---|---|---:|---:|---:|---|
| `mtp-sanskrit-a.prativadhi-bhayankaram-annangaracaryah.shrivenkateshasuprabhatam` | mtp-sanskrit-a | sa | 1.98 | 0 | 0 | no |
| `tlg0086.tlg001.apr.gutenberg-deu` | aristotle | de | 2 | 1 | 0 | no |
| `tlg0086.tlg001.apo.reader-grc` | aristotle | grc | 2.01 | 2.05 | 0 | no |
| `vetera-library-a.aristotelis-analytica-posteriora-grc-section-view` | vetera-library-a | grc | 2.01 | 1.11 | 0 | no |
| `vetera-novis.aristotelis-analytica-posteriora` | vetera-novis | grc | 2.01 | 1.11 | 0 | no |
| `dcgas.dcgas-2025-nayrizi-euclid-elem-pt2-comm-sharh-ar1` | dcgas | ar | 2.01 | 7.39 | 0.04 | no |
| `dcgas.dcgas-2025-arist-analytpost-orig-gr1` | dcgas | grc | 2.02 | 7.22 | 0 | no |
| `ayn-nazar.ayn-al-nazar-en` | ayn-nazar | en | 2.04 | 1.08 | 0.2 | no |
| `scholarly-etexts.dbnl-een-nieu-gheestelijck-lietboecxken` | scholarly-etexts | nld | 2.05 | 0.12 | 0 | no |
| `early-modern-thought.eebo-b23186` | early-modern-thought | en | 2.06 | 0 | 0.18 | no |
| `tlg0086.tlg001.apo.reader-eng` | aristotle | en | 2.08 | 0.67 | 0 | no |
| `vetera-library-a.aristotelis-analytica-posteriora-en` | vetera-library-a | en | 2.09 | 0.02 | 0 | no |
| `scholarly-etexts.cme-cme00149-almanac-1445-horstmann` | scholarly-etexts | enm | 2.1 | 2.84 | 5.9 | no |
| `scta.kjde3s` | scta | la | 2.1 | 0 | 0 | no |
| `vetera-library-a.de-consideratione-pt` | vetera-library-a | pt | 2.11 | 0 | 0 | no |
| `dcgas.dcgas-2025-nayrizi-euclid-elem-pt3-comm-sharh-ar1` | dcgas | ar | 2.12 | 8.89 | 0 | no |
| `dcgas.dcgas-2025-alexaphrod-deintellectu-orig-gr1` | dcgas | grc | 2.12 | 0.04 | 0.07 | no |
| `scta.da-28` | scta | la | 2.12 | 0.44 | 0 | no |
| `early-modern-thought.eebo-a40196` | early-modern-thought | en | 2.13 | 0 | 2.79 | no |
| `neoplatonic.causis-la` | neoplatonic | la | 2.13 | 0 | 0 | no |
| `neoplatonic.elements-creuzer` | neoplatonic | grc | 2.13 | 1.75 | 0 | no |
| `vetera-commentaries-a.proclus-in-platonis-cratylum-grc` | vetera-commentaries-a | grc | 2.14 | 1.2 | 0 | no |
| `vetera-novis.proclus-in-platonis-cratylum` | vetera-novis | grc | 2.14 | 1.2 | 0 | no |
| `speculative-philosophy-b.leibniz-monadologie-nolen-fr` | speculative-philosophy-b | fr | 2.14 | 0 | 0.04 | no |
| `mtp-sanskrit-a.shankara.advaitanubhuti` | mtp-sanskrit-a | sa | 2.15 | 0 | 0 | no |

## Files

- `tool/ocr_quality_scores.jsonl.gz` — normalized per-volume rows (all attempted volumes).
- `tool/ocr_quality_scores.tsv.gz` — tab-separated version for spreadsheets.
- `packages/folio_core/lib/src/ocr_scores.g.dart` — generated Dart map used by GUI/CLI/MCP.
- Raw Kaggle output can be reproduced from kernel `chr1s4/folio-ocr-quality-corpus`; see the job script convention in `tool/ocr_quality_score.py`.
