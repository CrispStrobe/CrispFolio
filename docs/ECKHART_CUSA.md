# Meister Eckhart & Nicholas of Cusa — Corpus, Concordance & Manuscript Guide

CrispFolio provides scholarly tooling for working across historical editions, translations, and digitized medieval manuscripts of **Meister Eckhart** (c. 1260–1328) and **Nicholas of Cusa** (1401–1464).

All primary texts, concordances, and manuscript registries are published append-only to the HuggingFace dataset [`cstr/crispfolio-sources`](https://huggingface.co/datasets/cstr/crispfolio-sources) with SHA-256 verification and strict rights-tier separation (Tier A store-safe public domain / `CC0-1.0` vs. Tier B opt-in open licences such as `CC-BY-SA-4.0` / `CC-BY-NC-4.0`).

---

## 1. Multi-Edition Meister Eckhart Concordance

Meister Eckhart's German sermons and treatises are cited under incompatible numbering schemes across 19th- and 20th-century editions (e.g. Quint/Steer *Die deutschen Werke* `DW`, Pfeiffer 1857, Strauch *Paradisus anime intelligentis* 1919, Sievers 1872, Jostes 1895, Landauer 1903, Büttner 1903/09, Claud Field 1909, Evans 1924/31, and Walshe).

CrispFolio ships a `CC0-1.0` factual cross-reference table (`tool/eckhart_concordance.json` and Dart runtime [`EckhartConcordance`](../packages/folio_core/lib/src/eckhart_concordance.dart)) mapping:

- **121 canonical `DW` German sermons** (`DW 1`–`DW 4,2`, including all **32/32** *Paradisus anime intelligentis* sermons)
- **114 Pfeiffer 1857 sermons** (84 linked to `DW` + 30 historical Pfeiffer-only witnesses)
- **4 authentic `DW V` treatises** (*Buch der göttlichen Tröstung*, *Von dem edeln Menschen*, *Die rede der underscheidunge*, *Von abegescheidenheit*)
- **5 text-verified Claud Field (1909) English translations** (`I` = `Pf. 68`, `II` = `DW 68 / Pf. 69`, `III` = `DW 22 / Pf. 88`, `IV` = `DW 12 / Pf. 96`, `VI` = *Von abegescheidenheit* / `Pf. Tr. IX`)

### Universal Edition Concordance API & CLI

CrispFolio's universal declarative [`EditionConcordanceDocument`](../packages/folio_core/lib/src/edition_concordance.dart) engine handles multi-edition numbering crosswalks for **any** author or corpus (Meister Eckhart `DW`/Pfeiffer/*Paradisus*, Plato Stephanus, Aristotle Bekker, Avicenna Cairo/Latin, Averroes Bouyges/Crawford, Proclus Dodds/Cousin, etc.) from external JSON or TSV datasets — no author-specific Dart class is needed for new corpora. Legacy `eckhartConcordance` and `tool/eckhart_concordance.json` interoperate directly via `eckhartConcordance.toUniversal()` and `parseEditionConcordanceJson(...)`:

```dart
import 'package:folio_core/folio_core.dart';

// Universal multi-edition concordance (works identically for Eckhart, Avicenna, Plato, Proclus, ...):
final univ = eckhartConcordance.toUniversal();
final pf87 = univ.crosswalk('dw', 'pfeiffer', 'DW 52');    // DW 52 -> Pfeiffer 87 (pp. 280,1-284,12)
final dw87 = univ.crosswalk('paradisus', 'dw', 'Par. 1');  // Paradisus 1 -> DW 87
final vab = univ.resolveAny('Field VI');                   // Von abegescheidenheit

// Diacritic-folded search across titles, incipits, biblical loci, and edition refs:
final matches = univ.search('stella matutina');
```

```bash
# CLI / MCP (edition_concordance):
folio edition-concordance --concordance=eckhart --from=dw --to=pfeiffer --ref="DW 52"
folio edition-concordance --action=import --concordance=@my-author.tsv --id=avicenna-shifa
folio edition-concordance --concordance=avicenna-shifa --from=cairo --to=van_riet --ref="I.5"
```

---

## 2. Structural Segmentation & OCR Quality Screening

Monolithic historical print scans (such as Franz Pfeiffer's 1857 *Meister Eckhart*, the Paris 1514 Badius/Lefèvre *Opera* of Nicholas of Cusa, and Franz Anton Scharpff's 1862 *Wichtigste Schriften*) can be segmented deterministically without altering the original archived bytes using [`tool/segment_eckhart_cusa.py`](../tool/segment_eckhart_cusa.py):

```bash
# Segment Pfeiffer 1857 (gmh) into Predigten, Tractate, Sprüche, and Liber positionum
# and tag sermons with canonical DW concordance identifiers:
python3 tool/segment_eckhart_cusa.py pfeiffer path/to/pfeiffer_1857.txt --out out/pfeiffer

# Segment the Paris 1514 Badius/Lefèvre print (la) into 20 individual Cusa treatises:
python3 tool/segment_eckhart_cusa.py badius path/to/badius_1514.txt --out out/badius

# Audit Fraktur OCR cleanliness (long-s counts, alpha ratio, suspicious token ratio)
# before admitting a historical print to text-only reading:
python3 tool/segment_eckhart_cusa.py scharpff path/to/scharpff_1862.txt --out out/scharpff
```

---

## 3. Rights-Verified Corpus Acquisition

[`tool/acquire_eckhart_cusa.py`](../tool/acquire_eckhart_cusa.py) fetches, verifies licence terms and OCR cleanliness, and publishes cleared works append-only to `cstr/crispfolio-sources` (also runnable via `.github/workflows/eckhart-cusa-publish.yml`):

```bash
# Dry-run: download, verify CC0/PD/Wikisource revids & OCR gates without uploading
PYTHONPATH=. python3 tool/acquire_eckhart_cusa.py --dry-run

# Append-only publication with immutable audit receipt and SHA-256 read-back verification
HF_TOKEN=... PYTHONPATH=. python3 tool/acquire_eckhart_cusa.py --publish
```

### Curated Primary Witnesses Included

| Author | Witness / Edition | Language | Tier / Licence |
|---|---|---|---|
| **Nicholas of Cusa** | *De docta ignorantia* (Libri I–III), *Cribratio Alkorani*, *De beryllo*, *De deo abscondito*, *Commentatio de notione creandi*, *Autobiographia* (Latin Wikisource, revid-pinned) | `la` | Tier B (`CC-BY-SA-4.0`) |
| **Nicholas of Cusa** | *The Single Eye* (*De visione Dei*), tr. Giles Randall (London, 1646), EEBO-TCP `A87711` | `en` | Tier A (`CC0-1.0`) |
| **Nicholas of Cusa** | *The Idiot in Four Books* (London, 1650), EEBO-TCP `A87710` (already in dataset) | `en` | Tier A (`CC0-1.0`) |
| **Meister Eckhart** | *Paradisus anime intelligentis* (incl. 32 Eckhart sermons), ed. Philipp Strauch (1919) | `gmh` | Tier A (`Public Domain`) |
| **Meister Eckhart** | *Meister Eckhart und seine Jünger*, ed. Franz Jostes (1895) | `gmh` | Tier A (`Public Domain`) |
| **Meister Eckhart** | *Eine lateinische Rechtfertigungsschrift* (*Responsio*, Soest Cod. 33b), ed. Augustinus Daniels (1923) | `la` | Tier A (`Public Domain`) |
| **Meister Eckhart** | *Opus tripartitum*, Cologne/Avignon Process records & Cusanus Codex C (`Cod. Cus. 21`) report, ed. Heinrich Denifle (*ALKMA* 2, 1886) | `la` | Tier A (`Public Domain`) |
| **Meister Eckhart** | *Mystische Schriften*, tr. Gustav Landauer (1903) | `de` | Tier A (`Public Domain`) |

---

## 4. Digitized Manuscripts (IIIF) & HTR Transcription Workflow

[`tool/eckhart_cusa_manuscripts.json`](../tool/eckhart_cusa_manuscripts.json) indexes **16 verified IIIF manuscripts** across Erfurt (Bibliotheca Amploniana), Basel, Oxford (Bodleian), Paris (BnF Gallica), St. Gallen, Einsiedeln, Engelberg, and Rome (Biblioteca Apostolica Vaticana), plus an explicit gap ledger for offline holdings (Avignon BM `MS 1071`, Bernkastel-Kues `Cod. Cus. 1–316`, and British Library ex-Kues Harley codices).

[`tool/iiif_manuscript_fetch.py`](../tool/iiif_manuscript_fetch.py) enforces strict separation between **image redistribution rights** and **independent transcription rights**:

- **Tier A Open Scans** (`Public Domain Mark 1.0` / `CC0-1.0`: Erfurt `Dep. Erf. CA 2° 181`, `321`, `36`; Basel UB `B VI 16`, `A X 117`): both folio scans and transcriptions are freely redistributable.
- **Tier B Non-Commercial Scans** (`CC-BY-NC-4.0` / Gallica NC: Bodleian `MS. Laud Misc. 222`, BnF `Ms. allemand 222`, St. Gallen `Cod. Sang. 966`/`967`, Einsiedeln `Cod. 277`/`278`, Engelberg `Cod. 124`): images are linked via IIIF for local study/HTR only and refused for public pack bundling.
- **Study-Only Scans** (BAV DigiVatLib `Vat. lat. 1086`, `Vat. lat. 3899`, and Nicholas of Cusa's two master sermon codices `Vat. lat. 1244` & `Vat. lat. 1245`): images are **never** redistributed in HuggingFace or Git. Local study downloads allow human or HTR transcription, and the resulting independent transcription of the 14th/15th-century public-domain text can be published cleanly under Tier A (`CC0-1.0` / `CC-BY-4.0`).

### CLI Usage

```bash
# List all registered manuscripts, rights tiers, and offline gaps
python3 tool/iiif_manuscript_fetch.py --list

# Inspect live IIIF manifest canvases for Eckhart's later Parisian Questions (Codex V)
python3 tool/iiif_manuscript_fetch.py --id bav-vat-lat-1086 --inspect --label-regex "116v|117r"

# Download selected folios locally for study or HTR (never committed to Git/HF)
python3 tool/iiif_manuscript_fetch.py --id bav-vat-lat-1244 --start 1 --end 5 \
  --download-study-folios /tmp/cusa_study

# Create a rights-safe Tier A (CC0-1.0) transcription scaffold without bundling images
python3 tool/iiif_manuscript_fetch.py --id bav-vat-lat-1086 \
  --prepare-transcription-stub transcriptions/vat_lat_1086

# Policy guard: refuses --publish-images on BAV or NC witnesses with a permission error
python3 tool/iiif_manuscript_fetch.py --id bav-vat-lat-1086 --publish-images
```

---

## 5. Private Research-Only Vault (Non-Redistributable Assets)

For study-only manuscript folios (such as BAV DigiVatLib `Vat. lat. 1086`, `3899`, `1244`, `1245`), non-commercial manuscript images staged for HTR, and educational/TDM research texts (e.g., Bibliotheca Augustana, `eckhart.de`), CrispFolio provides [`tool/private_research_vault.py`](../tool/private_research_vault.py) targeting a **strictly private** HuggingFace dataset (`cstr/crispfolio-research-private`, `private=true`):

- **Hard Isolation Guard:** Before any commit, the tool refuses `cstr/crispfolio-sources` and verifies via the HuggingFace API that `repo_info.private is True`.
- **Append-Only Provenance:** Writes `vault_manifest.jsonl`, an immutable `audit/vault-*.json` receipt, and verifies SHA-256 digests on read-back.
- **Clean Promotion Path:** Restricted scans and non-redistributable reference texts stay strictly inside the private vault and never enter public catalogue builds. Once an independent diplomatic or HTR transcription of a 14th/15th-century public-domain text is produced, that pure-text transcription (with zero restricted images bundled) can be promoted to the public corpus under `CC0-1.0` / `CC-BY-4.0`.

```bash
# Bootstrap key BAV Eckhart/Cusa folios and research texts into a private HF dataset
HF_TOKEN=... PYTHONPATH=. python3 tool/private_research_vault.py \
  --repo cstr/crispfolio-research-private --init --publish bootstrap-eckhart-cusa

# Archive an entire IIIF codex resumably in chunks (skips already archived folios)
HF_TOKEN=... PYTHONPATH=. python3 tool/private_research_vault.py \
  --repo cstr/crispfolio-research-private --publish \
  archive-codex --id bav-vat-lat-1244 --chunk-size 100 --max-width 1200

# Export archived folios as a tool/manuscript_htr.py-compatible page_map.json for Kraken HTR
HF_TOKEN=... PYTHONPATH=. python3 tool/private_research_vault.py \
  export-htr-pagemap --id bav-vat-lat-1086 --out-dir /tmp/htr_vat1086
```

---

## 6. Cross-Edition & Multilingual Stand-Off Alignments

CrispFolio aligns Nicholas of Cusa's Latin treatises against historical German and English translations (and across Latin witnesses such as Wikisource vs. the Paris 1514 Badius/Lefèvre edition) and aligns Meister Eckhart's Middle High German sermon collections against each other and English translations using the [`EC-01` concordance](#1-multi-edition-meister-eckhart-concordance) as non-monotonic section anchors.

All alignments are stored as offset-only, SHA-256-verified `AlignmentExchangeDocument` (`schemaVersion: 2`, `.align.json.gz`) files under `alignments/` in `cstr/crispfolio-sources`—zero copyrighted or third-party text is copied into alignment files, and every pack is validated against CrispFolio's four reader modes (side-by-side panes, aligned sentences, word hover links, and interlinear glosses).

### Concordance-Anchored Sermon Alignment (`tool/align_eckhart_cusa.py`)

Because Meister Eckhart's sermons appear in completely different orders across *Paradisus anime intelligentis* (Strauch 1919), Pfeiffer (1857/1906), and Claud Field (1909), standard monotonic paragraph aligners misalign unrelated sermons. Setting `"anchorMode"` on a pair entry in `tool/standoff_alignment_pairs.json` resolves canonical sermon spans via `tool/eckhart_concordance.json` before aligning paragraphs, sentences, and words inside each shared sermon, leaving unshared sermons honestly omitted (`1:0` / `0:1`):

| `anchorMode` | Source Witness | Target Witness | Canonical Anchor Basis |
|---|---|---|---|
| `eckhart-paradisus-pfeiffer` | *Paradisus* Eckhart sermons (`gmh`) | Pfeiffer *Deutsche Predigten* (`gmh`) | 12 shared `DW` / `Paradisus` / `Pfeiffer` sermons |
| `eckhart-pfeiffer-field` | Pfeiffer *Deutsche Predigten* (`gmh`) | Claud Field 1909 *Sermons* (`en`) | 4 text-verified biblical-lemma sermons (`Pf. 68, 69, 88, 96`) |
| `eckhart-abegescheidenheit-field` | *Von abegescheidenheit* (`DW V` / `Pf. Tr. IX`, `gmh`) | Claud Field 1909 Sermon VI (`en`) | Treatise span (`ST Luke x. 42` / *Ich hân vil geschrift gelesen*) |

### Building, Verifying & Publishing Alignments

```bash
# Dry-run: export real CrispFolio packs (including dataset-etext.* HF works),
# align all 18 Eckhart & Cusa pairs, and verify all 4 Dart reader views locally
python3 tool/publish_standoff_alignments.py \
  --encoder none \
  --lane EC-05 \
  --only cusanus-de-docta-ignorantia-la-de,eckhart-paradisus-pfeiffer-gmh,eckhart-abegescheidenheit-gmh-en

# Publish with multilingual-e5-small semantic embeddings (also available via
# GitHub Actions workflow `.github/workflows/publish-standoff-alignments.yml`)
HF_TOKEN=... python3 tool/publish_standoff_alignments.py \
  --encoder e5 --lane EC-05 --publish --only <comma-separated-pair-ids>
```

---

## 7. Two-Pass Oracle-Guarded Medieval HTR Workflow

When transcribing digitized medieval manuscripts (`Vat. lat. 1086`, `Vat. lat. 1244`/`1245`, `Basel B VI 16`) with `tool/manuscript_htr.py` or CrispEmbed's native `pylaia-home-alcar` / `trocr-medieval` recognizers, comparing Pass-1 HTR output against a critical or historical edition requires strict protection against silently erasing genuine manuscript variants.

[`tool/htr_oracle_guard.py`](../tool/htr_oracle_guard.py) implements a two-pass triage and anti-hallucination audit:

1. **Pass 1 (Blind Reading):** Transcribe manuscript folios with two independent engines (e.g. `pylaia-home-alcar` + `trocr-medieval` or Kraken `CATMuS-Medieval`), recording per-line text, alternative reading, and minimum character confidence.
2. **Oracle Alignment & Four-Way Triage (`triage`):** Align Pass-1 lines against a reference edition using medieval orthography normalization (`u/v`, `i/j`, `ae/e`, `ti/ci`, long-s `ſ`):
   - `clean_training_seed`: high confidence (`>= 0.80`), engine agreement, and low normalized CER (`<= 0.08`) vs. oracle — safe to export for manuscript-adapted Pass-2 fine-tuning, **always training on the manuscript's own spelling** rather than copying the oracle.
   - `paleographical_variant_candidate`: high confidence and engine agreement, yet substantive divergence from the oracle (`CER > 0.08`) — preserved for critical apparatus review and **never** overwritten by the oracle.
   - `ocr_error_candidate`: low confidence or engine disagreement — held out from Pass-2 training and re-read after adaptation.
   - `unaligned_or_marginalia`: rubrics, marginal glosses, or witness-only passages with no oracle match.
3. **Pass-2 Verification (`audit`):** Measure CER reduction on held-out `ocr_error_candidate` lines while verifying that `paleographical_variant_candidate` readings were not silently overwritten toward the printed edition.

```bash
# Step 1: Triage Pass-1 HTR JSON against a reference edition oracle and export Pass-2 training seeds
python3 tool/htr_oracle_guard.py triage \
  --pass1 /tmp/htr_vat1086/pass1.json \
  --oracle /tmp/oracle_quaestiones.txt \
  --lang la \
  --out /tmp/htr_vat1086/triage.json \
  --seed-jsonl /tmp/htr_vat1086/pass2_seeds.jsonl

# Step 2: Audit Pass-2 HTR output for held-out CER improvement and zero variant erasure
python3 tool/htr_oracle_guard.py audit \
  --triage /tmp/htr_vat1086/triage.json \
  --pass2 /tmp/htr_vat1086/pass2.json \
  --lang la \
  --out /tmp/htr_vat1086/pass2_audit.json
```


