# CAT-11: Arabic Corpus Acquisition, Rights Reconciliation & Pipeline Benchmark

This document summarizes the reproducible corpus reconciliation audit and Arabic morphological/storage benchmark for **`CAT-11`**.

## 1. Rights & Acquisition Policy

- **No blanket corpus imports.** Every external release is audited item-by-item against CrispFolio's existing inventories (`tool/reconcile_arabic_corpora.py` and `packages/folio_core/lib/src/corpus_reconciliation.dart`).
- **Author death ≠ edition/transcription rights.** Historical public-domain authorship does not clear modern typesetting, critical apparatus, digitization, or transcription rights.
- **Three independent rights layers.** Text, linguistic/morphological annotations, and catalogue metadata licences are audited separately:
  - `CC-BY-SA` annotations are **Tier B only** (`CorpusTier.b`) where eligible, downgrading even PD/CC-BY text bundles to Tier B when bundled together.
  - `CC-BY-NC-SA` OpenITI-derived texts are **Tier B only** (`CorpusTier.b`).
- **Discovery references are not ingestion grants.** External catalogues such as [kashshaf.com/corpus](https://www.kashshaf.com/corpus) and [kashshaf.com/about](https://www.kashshaf.com/about) are tracked strictly as `discoveryReferenceOnly` leads; CrispFolio acquires independently cleared original sources and retains attribution, source versions, and SHA-256 digests.

## 2. Live Arabic Inventory Reconciliation Receipt

Reproducible command:

```sh
python3 tool/reconcile_arabic_corpora.py
PYTHONPATH=tool python3 -m unittest discover -s tool -p test_reconcile_arabic_corpora.py
```

Receipt: [`docs/benchmarks/cat11-arabic-inventory-reconciliation.json`](benchmarks/cat11-arabic-inventory-reconciliation.json)

| Metric | Measured count |
| --- | ---: |
| Held Arabic records across 11 CrispFolio inventories | **721** |
| Distinct SHA-256 digests | **564** |
| Distinct OpenITI version URIs / work prefixes held | **139 / 137** |
| Held licence breakdown (`Tier A` / `Tier B` / `Unverified scans`) | **259 / 320 / 142** |
| Early Islamic Works OpenITI leads audited (`eiw_openiti_candidates.json.gz`) | **799** |
| — Normalized OpenITI work-level overlap with held works | **279** |
| — Disjoint new Tier B candidates (pending individual edition/rights review) | **520** |

## 3. Crisp Arabic Pipeline vs. CAMeL Benchmark & Storage Budget

Reproducible command:

```sh
dart run tool/benchmark_arabic_pipeline.dart
```

Receipt: [`docs/benchmarks/cat11-arabic-pipeline-benchmark.json`](benchmarks/cat11-arabic-pipeline-benchmark.json)

| Dimension | Pure-Dart Crisp Pipeline (`arabic_morph.dart`) | Offline CAMeL + CAMeLBERT-CA (`tool/arabic_camelbert/README.md`) |
| --- | --- | --- |
| Mandatory model / corpus download | **0 MB** (store-safe, offline, zero weights) | ~436 MB neural checkpoint + offline CAMeL DB |
| CPU speed | **3.29 µs/token** (~304k tokens/sec) | Offline batch preprocessing only |
| 10k-token indexed `root:` query | **1.64 ms** | Uses same `.folio` inverted index |
| Stress accuracy (30 classical cases) | **24/30 (80.0%)** roots; **15/16 (93.8%)** proclitic stacks (7/8 clitic, 7/8 alternate readings, 7/8 archaic philosophical, 3/6 OCR rasm/tatweel) | 1,002 held-out classical readings: full candidate lists raised coverage (38→49 *Munqidh*, 22→35 *Ḥayy*), while frozen CAMeLBERT-CA gave minimal cross-work top-1 lift (9/40 → 10/40) |
| Installed `.folio` pack overhead (10k tokens) | **20.61 B/token** raw (`2.42×` over plain text) → ~**1.97 MB** per 100k-token work raw (on-demand per work; **0 GB mandatory bulk download**) | Optional per-edition `camelCandidates` compact table |

### Architectural Conclusion

- Keep Crisp's pure-Dart rule/clitic pipeline (`analyzeArabicWord`, `expandArabicClitics`) as the zero-download default across web, mobile, and store builds.
- Keep optional CAMeL morphological analysis strictly per-edition and offline-built, with zero mandatory 10 GB bulk download.
- For OCR witnesses with rasm dot-confusions (`ذ/د`, `ف/ق`, `ں/ن`), keep bounded rasm/edit-distance search fallback (`CAT-08` / `CAT-10`) rather than forcing exact rule-based root extraction to guess corrupted rasm.
