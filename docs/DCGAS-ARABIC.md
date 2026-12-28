# HQ-AR: DCGAS scholarly Arabic e-texts — staged acquisition

This registry prepares **15 original TEI witnesses**, 2,803,622 bytes and
255,644 estimated Arabic words (16,552 with supplied marks). Source: [A Digital
Corpus for Graeco-Arabic Studies](https://www.graeco-arabic-studies.org/texts),
2025 digital editions. Each selected file explicitly declares CC BY-SA 4.0 in
its own publication statement. These are **Tier B**, optional downloads only,
not vendored into the store-safe corpus and not used as training or calibration
labels for Crisp Diacritics. Original bytes, bibliographies, contributor roles,
rights statements, SHA-256 and body-text pointing counts are preserved in
[`tool/dcgas_arabic_works.json`](../tool/dcgas_arabic_works.json). Counts are
estimates; an unmarked letter is not an explicit negative annotation.

| Acquisition | Witnesses | Estimated Arabic words |
|---|---:|---:|
| Ibn al-Nadīm, *Fihrist*, Flügel 1871 | 1 | 117,151 |
| Aristotle, Prior/Posterior Analytics and De anima | 3 | 85,433 |
| Al-Fārābī, treatise on poetics; Ibn Rušd, De sensu commentary | 2 | 15,196 |
| Ḥunayn ibn Isḥāq, bibliography and Galen epitome | 3 | 14,555 |
| Ibn Suwār and Porphyry, two Isagoge versions and commentary | 3 | 14,514 |
| Proclus, three surviving Arabic texts (Elements of Theology excerpt) | 3 | 8,795 |
| **Total** | **15** | **255,644** |

The Fihrist transcription was spot-checked and corrected by Uwe Vagelpohl;
its editorial declaration explicitly says vocalization and shadda were
removed. It has only 220 marked words. The Ḥunayn Galen epitome is a
manuscript transcription rather than a new printed critical edition. Proclus's
*Elements of Theology* witness contains twenty sections, not the whole work.
Aristotle's Posterior Analytics also appears in ALCorpus; keep this distinct
transcription as another source witness. The two Porphyry versions share a
work ID, not an edition ID. For Ibn Rušd's Poetics commentary, the available
XML has no individual publication/licence statement; exclude that file.

## Reproduction and publication plan

```sh
python -m unittest discover -s tool -p test_dcgas_arabic.py
python tool/mirror_dcgas_arabic.py --output /tmp/dcgas-arabic
# Only after the earlier HQ publisher is resolved; authorized HF token required:
python tool/mirror_dcgas_arabic.py --output /tmp/dcgas-arabic --publish
```

The importer verifies the downloaded TEI byte pins, explicit licence,
bibliography, contributors, body coverage and paths. It refuses to overwrite
immutable payloads or audit records, preserves existing author/work catalog
identities, uses a leased HF parent revision and byte-verifies all committed
payloads and catalogs. A local replay against the 3,895-entry current manifest
added exactly 15 variants and re-running was idempotent. No full import job is
required in ordinary CI.

**Status: published and independently verified.** Publication
[run 52308727521](https://github.com/CrispStrobe/CrispFolio/actions/runs/52308727521)
completed successfully. All 15 payloads, the immutable audit, four catalogue
tables and the manifest were reopened at
[revision `7780b56659e0eac7a17d02d2bcab84089e188b96`](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/7780b56659e0eac7a17d02d2bcab84089e188b96)
and checked against exact bytes and edition-specific metadata. Total XML bytes:
2,803,622. Publication estimates 255,644 Arabic words and 16,552 marked words;
the reader's NFC-aware counting convention counts one additional word (255,645).
No gold-mark claim is made.

The dedicated optional `dcgas` collection pins all 15 SHA-256 digests and the
immutable revision; the reader's existing checked TEI importer is used.
The coverage index includes the same 15 reader IDs with Tier B rights,
marked-word/letter/final counts, and unknown vocalization origin. No Tier B
store vendoring or model fit. Catalog rebuilding uses the immutable audit
and validates staged source bytes before restoring records.
Reproduce offline with `python tool/dcgas_index.py VERIFIED_HF_SNAPSHOT_DIRECTORY`
then the standard coverage and works generators.

Separately, [Misraj/SadeedDiac-25](https://huggingface.co/datasets/Misraj/SadeedDiac-25)
is a 1,200-paragraph CC BY-NC-SA-4.0 expert-reviewed evaluation dataset. Crisp
Diacritics uses the immutable upstream revision
`39dff9541fbfbc313c904c2c5853bc77eb69112d` as Tier B evaluation only. It is not a
continuous e-text and should not be presented as a book or vendored into the
application; retain the upstream reference in benchmark metadata instead.
