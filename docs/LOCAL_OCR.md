# Local OCR & Manuscript Transcription

CrispFolio runs optical character recognition (OCR) and handwritten text recognition (HTR) **offline on your own device** without uploading scans to external servers. (Optional remote two-pass LLM OCR is a separate opt-in command/action with its own consent prompt.)

- For zero-install print OCR directly in the web app, see [Browser OCR](WEB_OCR.md).
- For historical prints, Fraktur, Arabic/Hebrew/Greek books, and medieval manuscripts on desktop or CLI, use the native local workflow below.

---

## 1. Quick Start in the Reader App

1. Open **Import** or **Batch OCR** and select your page scans (PNG, JPEG, TIFF, PDF, or an IIIF manifest).
2. Preview page order, check the first printed page, and select the document language (choose **German Fraktur** for historic German print).
3. On native desktop builds, open **Settings → OCR models** to download a verified GGUF recognizer or point to local `.gguf` files on disk.
4. Click **Run local OCR**. CrispFolio saves:
   - a strictly **diplomatic line edition** (preserving original line breaks, coordinates, and readings), and
   - an optional separate **reading edition** grouped by region and column (a snapshot — later edits to one do not alter the other).

---

## Compare two transcriptions

Use the [practice page and reference](WEB_OCR.md#practice-with-a-known-transcription) for an initial check. Save the original line output before correction. On a historical page select one ordinary line and one difficult region such as a marginal addition. Transcribe each independently from the image. Compare the same regions with each recognizer, preserving model ID, crop, decoding settings and image reference.

| Disagreement | First check | Editorial record |
|---|---|---|
| An entire line is absent | Inspect the line polygons and reading order | Mark the uncovered region and record any new segmentation |
| Long ſ appears as f | Enlarge the glyph and compare the same type elsewhere | Retain the diplomatic reading and document any normalisation separately |
| A Hebrew point or Greek breathing is absent | Check resolution, crop and the printed original | Record uncertainty rather than silently supplying a likely sign |

A line recognizer and a whole-page model can differ because of layout as well as character recognition. Evaluate segmentation separately where possible. See the [historical OCR evaluation](OCR_BENCHMARK.md) and [Hebrew HTR notes](HEBREW_MANUSCRIPT_HTR.md).

## 2. Choosing a Local Recognizer Model

| Use Case | Recommended Model | Approximate Weight Size & Notes |
|---|---|---|
| General print (first trial) | **PaddleOCR-VL 1.8 F16** | ~2.4 GB, full-page recognizer |
| Historical Latin print | **Lector 2B v1** or **4B v2** (`f16` / `q8_0` / `q4_k`) | 1.45–9.09 GB, full-page; requires Lector env flags |
| Arabic print | **Qari 2B Q4_K** | ~1.73 GB, full-page recognizer |
| Independent experimental print | **MiniCPM-OCR 1.0 Q8** | ~1.53 GB; requires `CRISPEMBED_MINICPM_OCR=1` |
| Layout region detection | **Heron F32** | ~169 MB, optional alongside full-page recognizers |
| Historical print & Fraktur | **Eynollah** text-line + OCR GGUF | ~128 MB; finds columns, preserves `ſ`, outputs baselines |
| Polytonic Greek print | [Greek Compact x1](ANCIENT_GREEK_MODELS.md#local-verification) | Local GGUF and a separate line segmenter. Confidence is unavailable. |
| Compact line OCR / HTR | **Tesseract LSTM** / **Kraken** / **TrOCR** GGUF | Pair with a **Kraken BLLA** or **Eynollah** line segmenter |

Leave extra RAM beyond weight size for page decoding and OS overhead. Managed downloads verify exact byte length and SHA-256 checksums before installation.

---

## 3. Command-Line Transcription (`folio transcribe`)

`folio transcribe` produces a strictly diplomatic pack with per-line bounding geometry, confidence scores, and doubt annotations. Completed folios are cached locally so interrupted runs resume automatically.

### Key Parameters

| Parameter | Default | Description |
|---|---|---|
| `<inputs…>` *(required)* | — | Image file(s), scan folder, or IIIF manifest |
| `--id` *(required)* | — | Pack ID for the resulting diplomatic edition |
| `--recognizer` | `$FOLIO_HTR_RECOGNIZER` | Path to a recognizer `.gguf` file or cached Lector alias (`lector-4b-v2-q8_0`) |
| `--segmenter` | `$FOLIO_HTR_SEGMENTER` | Line segmenter `.gguf` (Kraken BLLA or Eynollah text-line); omit for full-page VLMs |
| `--layout-model` | *(none)* | Optional Heron `.gguf` for full-page layout region annotations |
| `--engine` | `auto` | `auto`, `ppocrv6`, `greek_compact`, `trocr`, `qwen35`, `qwen2vl`, `tesseract`, `eynollah`, `lector2b`, `lector4b`, `paddleocr-vl`, `minicpm`, or `llm` |
| `--crop` | `band` | Line cropping mode: `band`, `polygon-mask`, or `baseline` (Kraken-style dewarping) |
| `--folios` | *(all)* | Select a folio subset, e.g. `1r-10v,12r` |
| `--doubt` | `0.75` | Confidence threshold below which lines are flagged for review |
| `--redo` | `nothing` | Resume behavior: `nothing`, `doubtful` (re-run flagged lines), or `all` (`--again`) |
| `--threads` | `4` | CPU threads for native inference |
| `--library` | `$CRISPEMBED_LIBRARY` | Path to the native CrispEmbed shared library |
| `--download-recognizer` | off | Allow downloading a missing managed Lector GGUF |
| `--title` / `--author` / `--language` / `--licence` / `--attribution` | *(optional)* | Standard edition metadata |
| `--json` | off | Emit a machine-readable summary |

### Examples

```sh
# 1. Full-page print OCR with PaddleOCR-VL + optional Heron layout detection
folio transcribe scans/ --id=print-1850 \
  --recognizer=/models/paddleocr-vl-1.8-f16.gguf \
  --layout-model=/models/layout-heron-f32.gguf

# 2. Historical Latin print with Lector (opt-in env flags required before startup)
export CRISPEMBED_QWEN35_OCR=1 CRISPEMBED_LECTOR_OCR=1 CRISPEMBED_QWEN35_QUANT=1
folio transcribe page.png --id=latin-1520 --recognizer=lector-4b-v2-q8_0

# 3. Historical Fraktur or multi-script line OCR (Eynollah or Kraken BLLA + line GGUF)
folio transcribe scans/ --id=fraktur-1819 \
  --segmenter=/models/eynollah-textline.gguf \
  --recognizer=/models/eynollah-ocr.gguf \
  --crop=baseline

# 4. Polytonic Greek lines with an independently selected segmenter
folio transcribe page.png --id=greek-print --language=grc --engine=greek_compact \
  --segmenter=/models/eynollah-textline.gguf --recognizer=/models/q8.gguf

# 5. Opt-in remote two-pass LLM OCR (requires a service configured via `folio services`)
folio transcribe scans/ --id=ms-draft --engine=llm --service=openrouter
```

---

## 4. Resuming, Dual-Model Comparison & Side-by-Side Proofreading

- **Stop & resume:** Stopping a batch takes effect cleanly between pages. Reopen the same scans in the same order with the same options to resume from the checkpoint, or choose **Discard saved OCR progress** to clear checkpoints without deleting imported editions.
- **Dual-recognizer comparison:** Select a second recognizer in **Settings** and enable comparison in **Batch OCR**. Differing readings and insertions are preserved for side-by-side review. Use **Next doubtful** to jump through disagreements, empty lines, and low-confidence lines (`< 0.8`).
- **Editing line baselines & regions:** In the scan controls of the proofreading view, open **Edit lines** to drag baseline or polygon points, split/join/add/delete lines, change region types, reorder reading order, and re-run local OCR on a single corrected line.
- **Exporting proofread transcriptions:** Export your diplomatic edition to **TEI XML**, **ALTO XML**, **PAGE XML** (preserving regions, baselines, and reading order for Kraken fine-tuning), or **JSON** (keeping full engine records and alternative readings).
- **Deriving a normalized reading layer:** Keep your diplomatic text untouched and run `folio screen` + `folio expand` to create a separate, reversible normalized `edition` layer (see [Scholarly Tools](SCHOLARLY_TOOLS.md#6-manuscript-shelfmarks--diplomatic-sync-folio-shelfmarks-folio-diplomatic-folio-expand-folio-screen)).
