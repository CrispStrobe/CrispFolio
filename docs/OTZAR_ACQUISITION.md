# Independent Otzar Judaica acquisition — 2026-12-28

[Plan OTZ-01–08](../PLAN.md). SeferFit is discovery-only; none of its catalogue
or UI is reproduced in the dataset. The independent [Sefaria export](https://github.com/Sefaria/Sefaria-Export)
and [Dicta download manifest](https://github.com/Dicta-Israel-Center-for-Text-Analysis/Dicta-Library-Download/blob/992e6b563afa15a504fba9c05a1c622dbc592dbe/books.json)
are the acquisition sources.

## Discovery and edition audit

The page snapshot has 2,477 articles. 3,670 unique direct Sefaria link targets match
exact titles in the independent export index, which is more than the shelf count
because many entries group volumes, tractates and individual commentaries. Of
6,915 non-merged exact edition paths in that slice, 89 match the pinned HF
catalogue and 56 match the pending TC registry; 6,770 remain unreconciled by this
URL comparison. These counts do not measure text completeness or all coverage
(especially direct reader-only registrations, different sources and variant paths).
[Coverage and exclusions](../tool/otzar_coverage.json).

The first batch stages 42 independently acquired and validated variants:
32 Sefaria exports (30 Tier A, two Tier B) and ten Dicta variants (five historical
editions, paired unpointed and pointed OCR, Tier B only); 37,973,870 bytes,
37,677 nonempty source segments. The [edition registry](../tool/otzar_editions.json)
pins exact payload bytes and SHA-256, version, attribution, rights evidence and
quality. All 32 Sefaria versions were checked against the live versions API and
the exact export JSON. Bare Sefaria CC BY/SA labels follow its explicit
[3.0 mapping](https://github.com/Sefaria/Sefaria-Project/blob/124cfe7f4e6993153ef2a16f745253d7abbff5c4/static/js/sefaria/sefaria.js#L1331-L1338);
do not turn those into 4.0 grants. A tiny Hebrew Ben Sira fragment is held,
ten versions lack an adequate licence, and three exact edition paths overlap
pending or existing acquisitions.

Dicta's five selected nineteenth-century prints are named individually in the
registry. Its official text download README specifies CC BY-SA 4.0. Page ZIPs
are verified against source hashes, safe filenames, page identities and bounded
archive sizes; the generated JSON keeps page numbers (including gaps). In
all five pairs, the Hebrew-letter sequences agree on every matched source page
(618 source pages per variant layer). This is not a proofreading or niqqud
accuracy measure. The text is OCR-derived, the pointed layer generated and
neither layer is scholarly gold. Attribution of HaEmunah VeHaBitachon is
explicitly uncertain. The remaining 1,200 manifest entries are not approved
en masse; perform edition-specific review, including modern contributors,
before additional text downloads. The 1,205 manifest entries are editions or
volumes, not distinct works.

## Reader, quality and alignment

The three reader collections are separately rights-gated; the Dicta OCR
collection is not mixed with curated e-texts. No reader rows are generated
without a receipt for the exact registry digest and immutable HF revision.
Each text is checked again by SHA-256 on read. Mark metrics count vowel-marked
Hebrew-script words (not automatically correct vowel signs), meteg and
cantillation separately. Hebrew-script words can include Aramaic; no language
classifier or accuracy claim is implied. The [structural correspondence audit](../tool/otzar_alignment_audit.json)
reports four bilingual candidate pairs; none are attested semantic alignments.
The remaining rare historical editions and scan-only references, fuller corpus
reconciliation, independently edited Hebrew variants, semantic links and
quality review stay open.

## Reproducibility

- `python -m unittest discover -s tool -p test_otzar_acquisition.py`
- `python tool/otzar_acquire.py --inputs INPUTS --output STAGING` with local
  discovery HTML, official manifests, candidate targets and pinned HF catalogues;
  see code for input names. It does not publish SeferFit catalogue bytes.
- `python tool/otzar_publish.py --output STAGING --commit-dir COMMIT_DIR`
  verifies the exact pinned downloads without an HF token.
- `dart run tool/verify_otzar_packs.dart tool/otzar_editions.json STAGING`
  tests actual collection ingestion, rights gate, source page locators and pack
  content using only local bytes.
- The one branch publication job uses the existing HF_TOKEN after checks,
  merges additive catalogue records against the current HF parent, rechecks
  payload and catalogue bytes at the resulting revision, then generates reader
  rows and a receipt. Do not equate local staging with remote publication.

## Publication

First batch published and read back by [workflow 52391382462](https://github.com/CrispStrobe/CrispFolio/actions/runs/52391382462) at [HF revision `0e4e12ef426368615ae9f7b24fa078d303dd197d`](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/0e4e12ef426368615ae9f7b24fa078d303dd197d). The receipt covers 48 files (42 variants, five catalogue tables, one audit); 37,674 passages passed the actual Dart reader import.

## Independent alternatives beyond Sefaria and Dicta

The alternative-source register `tool/otzar_alternative_sources.json` records
positive and held candidates. Project Ben-Yehuda's *Sefer ha-Mevaqqesh* (Falaquera,
Warsaw 1924) is directly available through the existing Tier A pinned PBY reader;
exact dump bytes and actual reader import verified (323,200 bytes, 31,611 Hebrew
words, 1,373 passages). The provider's file grant explicitly states public
domain, and the work page supplies the 1924 print year absent from the rights
index. The separate HF mirror is pending, not claimed. The register also
identifies Ibn Janah's *Riqmah* (1856-based corrected Hebrew Wikisource edition,
CC BY-SA 4.0; chapter pins still needed), partial Radak *Shorashim* (individual
letters needed), and held historical editions or manuscript references for
Abraham bar Hiyya, Abba Mari and Gersonides. No scans or unlicensed modern text
have been acquired.
