# Quranic Toolkit & Scholarly Workflows

CrispFolio provides an offline-first scholarly workbench for Quranic texts, *tafsīr*, *qirāʾāt* (variant readings), morphology & dependency treebanks, early Quranic manuscripts via IIIF, Arabic HTR, and synchronized recitation audio — governed by CrispFolio’s strict two-tier Hugging Face dataset architecture (`cstr/crispfolio-sources`).

---

### Reading and source quality

The historical registry uses `readerId` for available digital editions. Readers can use that ID with `#/read/`. A historical record alone makes no claim of an available text. The English Palmer, Sale and Yusuf Ali reader routes retain their original IDs. New catalogue imports [restore independently verified opening letters](QURAN_COLLATION.md) with the provider readings in verse notes. Palmer has seven documented gaps. New imports keep these notices visible in brackets and exclude them from word counts. Reimport older copies to apply the change.

Choose Quran recitation to stream one ayah at a time from EveryAyah.com. Playback stops at the end of the sura. Offline-only mode prevents streaming. To check playback and automatic advance, set `FOLIO_AUDIO_LIVE=1` when running `tool/reader_quran_smoke.mjs`. Set `FOLIO_LIVE=1` for external Quran source tests.

### Finding roots, themes and parallel ayahs

Open **Roots, themes and parallel ayahs** from the reader menu or the **Words** panel. **Quran roots** puts roots in this ayah first, shows occurrence counts and opens the corresponding search. When the current text has no indexed Arabic roots, the reader can use an installed Quranic Arabic Corpus morphology edition or open the private QAC importer. Estimated roots are identified as estimates. **Themes** searches the curated comparative passages by topic, reference or tradition. Selecting one opens its entire Quran range. **Parallel ayahs** compares repeated Arabic wording and opens the chosen ayah alongside the current translation when applicable. Use the toolbar actions at the original ayah to open **Across languages** (starting in **Related passages** mode, automatically preferring `meaning-semitic` indexes when installed), open the **Reception workbench**, or compare **tafsīr**.

### Precomputed Tier A `meaning-semitic` direction indexes (`13f35a3453222f51cabac3b388d9a708fbb583bf`)

The reader offers 27 indexes covering 230,903 pieces across five Quran translations, seven Bibles and fifteen Oxford–BYU Syriac witnesses. The [build receipt](../tool/semitic_meanings_receipt.json) preserves all 28 measurements. The original exporter serialized the licence object as a placeholder. Catalogue review identified Swete as CC BY-SA 4.0, so its 29,353 pieces are excluded from this download list. New builds require an explicit eligible licence ID before loading the model.

Live cross-tradition pack benchmark ([`benchmark_semitic_reception.dart`](../packages/folio_tools/tool/benchmark_semitic_reception.dart), receipt [`tool/semitic_reception_benchmark.json`](../tool/semitic_reception_benchmark.json)) across same-language cross-work (`--same_language=auto|yes`) and cross-lingual targets: `pickthall → kjv` **`5/12` at `#1` (`41.7%` `@5`, `7/12` `@20`)**, `lxx-swete → sblgnt` **`3/4` at `#1` (`75.0%`, research benchmark only — Swete remains excluded from Tier A store downloads)**, `pickthall → CC-BY-4.0 Syriac` **`2/3` at `#1` (`3/3` `@20`)**, `pickthall → wlc/vandyck/sblgnt` **`1/6` `@5`** (`#3 GEN.37.9` in Hebrew WLC) / **`2/6` `@20`**, and **`0/4` (`0.0%` FPR)** on parallelomania negative controls. Single-ayah queries (`--window=0`, default) outperformed `--window=1` on sharp lexical motifs; `--window=1..3` remains available as an opt-in pericope-context flag for very short narrative verses.

### Repetition and local word timings

- **Repeat** offers the current ayah and the whole sura. For an inclusive loop, use **Go to** with a same-sura range such as `2:255-257`, then choose **Repeat selection**. Moving outside the loop stops it. Pause and resume preserve the current position. Automatic verse changes leave navigation history intact.
- In an Arabic Quran, open **Quran recitation**, tap the reciter name, then **Open ayah MP3 and timings JSON**. Select both files together. Offline-only mode offers this directly. Local playback covers one ayah, supports **Repeat ayah** and keeps both files on the device. Opening the files does not start playback.
- Use an authorized single-ayah recording and its corresponding QUL word segments. The JSON needs the fields below. The example uses dummy values for illustration. Calculate the SHA-256 values over the exact exported uncompressed `.folio` and MP3 bytes. Use lowercase hexadecimal. The MP3 limit is 16 MiB and the JSON limit is 256 KiB.

```json
{
  "edition": "quran-wikisource",
  "editionSha256": "<64 hexadecimal characters>",
  "recordingSha256": "<64 hexadecimal characters>",
  "narrator": "<reciter>",
  "credit": "<recording credit>",
  "source": "<recording source>",
  "recordingLicence": "<recording licence identifier>",
  "verses": [
    {"verse_key": "1:1", "segments": [[1, 0, 500], [2, 550, 940], [3, 960, 1250], [4, 1300, 2000]]}
  ]
}
```

Each segment contains a one-based token number followed by its start and exclusive end in milliseconds from the beginning of the file. The reader checks both digests, the exact reference, complete token coverage, order and non-overlap. Silence clears the highlight. These checks bind a supplied alignment to a particular edition and recording. They cannot establish that the supplied timestamps were measured correctly. Streaming playback continues to follow whole ayahs because EveryAyah URLs alone do not identify a verified word alignment.

## 1. Two-Tier HF Dataset Policy (`cstr/crispfolio-sources`)

See [`CORPUS_LICENCE_TIERS.md`](CORPUS_LICENCE_TIERS.md) and [`tool/quran_clearance.json`](../tool/quran_clearance.json). A wrapper repository’s code licence (e.g. MIT on repackaged JSON/SQL dumps) **never** clears underlying Arabic text, translation, image, or audio content.

| Tier | Eligibility | Quranic Resources |
|---|---|---|
| **Tier A** (`store_eligible: true`) | All builds incl. App Store (`FOLIO_STORE_BUILD=true`); PD, CC0, CC BY, MIT, Apache-2.0, Etalab 2.0, `LicenseRef-OGL-UK-3.0` | Cleared PD/CC0/CC-BY Arabic texts & bare *rasm*; PD translations (Pickthall 1930, Rodwell 1861, Yusuf Ali 1934, Sale 1734, Palmer 1880, Rückert 1888, Henning 1901, Kazimirski 1840, Marracci 1698); Tafsir Center (`CC-BY-4.0`) works; Corpus Coranicum `CC-BY-3.0` metadata; BnF Gallica & QDL/BL IIIF registries; OpenSLR SLR132 (`MIT`) cue manifests; Zenodo CC-BY/CC0 OpenITI MAKHZAN / AOCP datasets |
| **Tier B** (`store_eligible: false`) | Full open builds only (web/desktop/CLI); `CC-BY-SA`, `CC-BY-NC`, `CC-BY-NC-SA`, `GPL`, `ODbL` | QAC (`GPL-3.0`) stand-off `.folio-layer` / `CorpusGraph` overlays decoupled from ND Tanzil bytes; QUL per-asset Tier B exports; OpenITI classical tafsirs & *ʿulūm al-Qurʾān* (`CC-BY-NC-SA-4.0`); Cambridge Digital Library (`CC-BY-NC-4.0`) IIIF registries |
| **Excluded** (Local private import only) | Never mirrored in `cstr/crispfolio-sources`; imported privately on-device via `folio import` | Tanzil verbatim/no-modification editions (`LicenseRef-Tanzil-Verbatim`), `LicenseRef-QuranEnc` (Bubenheim), copyrighted/unverified Tanzil & AlQuran Cloud translations, holding-library-restricted scans |

Maintain and verify staged HF releases locally with:

```sh
PYTHONPATH=tool python3 tool/mirror_quran.py --check
PYTHONPATH=tool python3 -m unittest tool/test_quran_pipeline.py tool/test_quran_live.py
PYTHONPATH=tool ~/miniconda3/bin/python tool/stage_quran_release.py --publish
python3 tool/publish_quran.py readback build/hf-quran/audit/quran-<sha16>.json <40-char-sha>
```

### Verified HF Release (`65d952e7b152198e5d6c92500a4ae48bc09086ef`)

Published atomically to [`cstr/crispfolio-sources`](https://huggingface.co/datasets/cstr/crispfolio-sources/commit/65d952e7b152198e5d6c92500a4ae48bc09086ef) and independently read-back verified (`tool/quran_release_receipt.json`, audit `audit/quran-b2c434cb624e8438.json`, 10 payloads):

- **Tier A (`store_eligible: true`, 6 payloads):** Pickthall (1930), Rodwell (1861), Yusuf Ali (1934 original), Palmer (1880), Sale (1734) — 6,236 ayahs each, pinned in `packages/folio_import/lib/src/catalogue/corpora.dart` — plus the Tier A Landmark IIIF Codex Index (`CC0-1.0`).
- **Tier B (`store_eligible: false`, 4 payloads, opt-in open builds only):** Arabic Wikisource vocalized Quran (`CC-BY-SA-4.0`, 6,236 ayahs, `quran-wikisource` in `catalogue.dart`), QAC stand-off morphology (`GPL-3.0-or-later`, 130,030 segments / 77,429 words with column 2 surface Arabic text stripped), QAC root & lemma lexicon (`GPL-3.0-or-later`, 1,651 distinct roots), and Cambridge Digital Library `MS-ADD-01125` IIIF metadata summary (`CC-BY-NC-4.0`, 4 canvases).

---

## 6. Flutter GUI & MCP Integration

- **Reader → Compare tafsīr (`app/lib/pages/reader/tafsir.dart`):** Displays sura/revelation/*muqaṭṭaʿāt*/*sajdah*/Flügel metadata, a **Show rasm** paleographic toggle, tradition/tier filter chips, extracted classical authorities/*isnād*/*šawāhid* badges, an expandable **Canonical qirāʾāt readers (7/10/14)** drawer, and a **Comparative loci** panel.
- **Reader → Quran manuscript witnesses (`app/lib/pages/eiw_witness_page.dart`):** Adds a tier-gated **Landmark digitized codices (IIIF)** panel (BnF Gallica, QDL/BL, Corpus Coranicum, and in open builds CUDL) alongside EIW’s 1,881-manuscript coverage explorer.
- **Open files (`app/lib/pages/import_page.dart`):** Lists guided **Quranic local-import presets** (`tanzil-xml`, `tanzil-txt`, `qul-json`, `qac`, `alquran-cloud`, `quran-csv`) with one-tap format selection.
- **MCP (`folio mcp`):** Exposes all 9 Quran tools + 3 Cross-Tradition Reception tools, the `folio://quran/reference-system` and `folio://intertext/semitic-lexicon` resources, and the `quran_verse_study` & `cross_tradition_reception` guided workflow prompts. See [`INTERTEXT_RECEPTION.md`](INTERTEXT_RECEPTION.md) for the full 4-layer cross-lingual reception pipeline across Hebrew Bible, Apocrypha, Rabbinic, Syriac/Patristic, Quran, and Tafsīr.

---

## 2. Quranic Divisions, Verse-Numbering Crosswalks & Paleographic Rasm

- **Divisions (`folio_core`):** 114 suras (with Egyptian 1924 revelation order and Meccan/Medinan flags), 30 *juzʾ*, 7 *manzil*, 15 *sajdat al-tilāwa* loci (with school-specific legal annotations), 29 *muqaṭṭaʿāt* suras, Basmala metadata, and verified Medina page and hizb boundaries, and annotation-backed `Ruku` navigation.
- **Verse-Numbering Crosswalks:** Supports Kufan (Cairo 1924, 6,236), Madinan I/II, Meccan, Syrian, Basran, and Gustav Flügel (1834, 6,238) via `AyahCrosswalk` (`AyahCrosswalk.parseTsv`) with explicit disclosure on historical translations (`Rodwell`, `Palmer`, `Rückert`, `Kazimirski`, `Marracci`).
- **Paleographic *Rasm*:** `stripQuranicMarks()` and position-aware `toArabicRasm()` map initial/medial denticles (`ب ت ث ن ي ئ`) to dotless `ٮ` while keeping final `ں` and `ى` distinct, powering `classifyQuranicDiff()` (`identical`, `vocalization`, `dotting`, `rasm`).

---

## 3. Multi-Format Importers & Stand-Off Overlays

All importers work offline for both catalogue builds and private on-device imports (`folio import` auto-detects every format):

- **Tanzil XML (`tanzil-xml`) & Pipe Text (`tanzil-txt`):** Preserves upstream `#` / XML comment notices verbatim and records `bismillah` annotations.
- **QUL (`qul-json`):** Imports verse-keyed (`1:1`) and word-by-word (`1:1:1`) JSON with `gloss`, `translit`, `lemma`, `root`, and `page`/`line` annotations, or emits a stand-off `.folio-layer` via `buildQulWordOverlay()`.
- **AlQuran Cloud (`alquran-cloud`) & Community Datasets (`quran-csv`):** Imports `alquran.cloud` JSON, `malekverse/quran-dataset` CSV/JSON, `quRan` CSV/TSV, and `gaitco/quran-database` table exports.
- **Quranic Arabic Corpus Stand-Off Overlay (`qac`):** `buildQacStandOffOverlay()` builds a Tier B (`GPL-3.0-or-later`) `.folio-layer` / `CorpusGraph` (`sura → ayah → word`, plus `dep` syntactic treebank edges via `parseQacTreebank()`) strictly decoupled from ND Tanzil bytes, alongside `extractQacLexicon()` for root/lemma frequency studies.
- **Enhanced Quranic Treebank (`eqtb`):** `importEqtbConllx()` imports EQTB CoNLL-X syntactic treebanks with 140-label traditional Arabic *iʿrāb* glossary (`eqtbIrabGlossary`), explicit virtual ellipsis (*taqdīr*) nodes, and parallel Uthmani + Imlāʾī forms into native `CorpusGraph`.
- **Shamela (`shamela`) & KITAB `passim` (`passim_reuse.dart`):** `importShamelaJson()` imports private Shamela / `ragaeeb/shamela` / Maktabah Al-Miftah JSON exports with volume/page/heading/footnote preservation; `parsePassimReuse()` parses KITAB Project / `passim` JSONL & TSV reuse records with OpenITI AH author dates and Quranic verse links.
- **Scholarly Parallels, Taǧwīd, Isnād & Dossier Pipeline:** Offline **Mutašābihāt** internal parallel engine (`folio mutashabihat`, exact/near/bare-*rasm*), deterministic classical Ḥafṣ **Taǧwīd** rule analyzer (`folio tajwid`), directed **Isnād** narrator genealogy graph with common-link (*madār*) ranking & GraphML/DOT export (`folio isnad`), and a **10-stage read-only audited research dossier pipeline** (`folio quran-research` + GUI copy-dossier button).

---

## 4. Qirāʾāt, Tafsīr, Manuscripts, HTR & Audio

- **Qirāʾāt Apparatus (`folio qiraat`):** Canonical 7 / 10 / 14 readers, transmitters (*ruwāt*), and Companion codices; parses TSV or installed Tafsir Center `Qirāʾāt` packs; computes pairwise reader agreement matrices; exports Markdown and TEI `<listApp type="qiraat">`.
- **Tafsīr Scholarship (`folio tafsir`, `folio quran-parallels`):** Century/tradition/tier facets, structured extraction of Qurʾānic lemmata (`﴿...﴾`), *isnād* cues, classical authorities, and poetic *šawāhid*; 30+ curated non-prescriptive Comparative Loci across Hebrew Bible, New Testament, Rabbinic, and Syriac/Late-Antique traditions.
- **Early Manuscripts & IIIF (`folio quran-witnesses`):** Canonical IIIF adapters for **BnF Gallica** (`Etalab-2.0`, Tier A), **QDL / British Library** (`OGL-UK-3.0`, Tier A), **Corpus Coranicum** (`CC-BY-3.0` metadata, Tier A), and **Cambridge Digital Library** (`CC-BY-NC-4.0`, Tier B) alongside EIW’s 1,881-manuscript witness explorer.
- **Arabic HTR (`htr.dart`):** OpenITI AOCP classical Arabic print and OpenITI MAKHZAN manuscript Kraken model specs (`CC-BY-4.0`) alongside `qari-ocr-2b` (`Apache-2.0`).
- **Synchronized Audio (`quran_audio.dart`):** `importOpenSlrSlr132Manifest()` (`MIT`, Tier A) and `importQulAudioAlignment()` (per-reciter `Licence.parse`) emit SHA-256-verified `ReadAlongManifest` cues while keeping multi-GB audio external/on-demand.

---

## 5. CLI & MCP Examples

```sh
./folio quran --ref="1:1" --rasm=yes --roots=yes
./folio quran --presets=yes
./folio tafsir --ref="2:255" --tradition=Tradition --analyze=yes --format=markdown
./folio qiraat --readers=yes --agreement=yes --format=tei
./folio quran-witnesses --url="https://gallica.bnf.fr/ark:/12148/btv1b8415207g" --year_ce=700
./folio quran-parallels --ref="5:32" --tradition=rabbinic --format=markdown
```
