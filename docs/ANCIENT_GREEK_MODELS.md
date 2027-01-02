# Ancient Greek models for the reader

Review of the [Hugging Face Ancient Greek catalogue](https://huggingface.co/models?language=grc&sort=downloads), 1 January 2027. The metadata survey covered 409 repositories. Downloads include conversions of the same model. Sizes below describe weights, and runtime memory will be higher. We checked cards and file metadata only.

## Engine trials on 2 January 2027

These experiments ran on a Colab CPU, with reference dumps before GGML replay. No model weights ship with these branches. The 12B translation trial is deferred.

- [Historical OCR and compact x1](https://github.com/CrispStrobe/CrispEmbed/blob/240634760/HISTORY.md) matched the reference outputs on synthetic line images. PP-OCRv6 needs an F32 backbone. PG has a standalone CPU runner. Greek Compact x1 also has a native line-recognition API. Confirm line segmentation and accuracy on real scans before adding reader downloads.
- [Dragoman](https://github.com/CrispStrobe/CrispEmbed/blob/240634760/docs/word-alignment.md) preserved 18 links with Q8 encoder matrices and a Q4_K token table. This measures implementation agreement. It does not establish accuracy on unseen dialogues.
- [MiniCPM5](https://github.com/CrispStrobe/CrispEmbed/blob/240634760/docs/greco-roman.md) passed the first-token probe at F16. Two smaller variants missed the intermediate tolerance. Keep experimental translations out of the catalogue.
- [Both MMS voices](https://github.com/CrispStrobe/CrispASR/blob/ab3bd30f2/docs/mms-grc.md) matched durations on two prompts. Preserve the measured precision floors and noncommercial restrictions. The [CFVOICE1 desktop reader](https://github.com/CrispStrobe/CrispASR/blob/ab3bd30f2/examples/grc-voice/README.md) uses a separate file. Its ASR readback exceeded the error limit. Listening tests and browser measurements remain open.

### Listening and numerical agreement

The [private listening protocol and measurements](https://github.com/CrispStrobe/CrispASR/blob/c222ad677/examples/grc-voice/listening.md) cover 15 paired prompts and seven controls. The desktop graph matched every reference duration sequence on Colab CPU. The largest absolute mel error was 0.00000668 and the lowest waveform correlation after clipping was 0.999988. These measurements establish implementation agreement only.

The isolated articles ἡ and τὰ were unusually quiet. The reader also clipped some phrase samples. Keep both gain settings in the blinded study and keep distribution restricted pending human evaluations of intelligibility, pronunciation convention and clipping. No listener scores have been collected.

### Local verification

For scanned Greek, follow the [compact x1 conversion and replay](https://github.com/CrispStrobe/CrispEmbed/blob/240634760/models/greek_compact.md). Select the local GGUF in recognition settings with automatic detection or **Greek Compact x1 (grc)**. The CLI accepts `--engine=greek_compact`. This requires a segmenter and a native library exporting `greek_compact_ocr_*`. The recognizer works on individual lines. It reports no calibrated confidence.

For Dragoman, follow the [pinned conversion and reference dump](https://github.com/CrispStrobe/CrispEmbed/blob/240634760/docs/word-alignment.md#dragoman) on a CPU worker. Start with the F32 comparison. Use a separate all-Q8_0 export for Dart. The native engine can also read the mixed Q4_K token table. The scripts below use local files only.

```sh
crispembed-quantize dr-f32.gguf dr-q8.gguf q8_0
crispembed-diff-dragoman dr-q8.gguf refs.gguf --quantized
dart run tool/check_dragoman.dart dr-q8.gguf refs.gguf
dart run tool/check_dragoman.dart dr-table.gguf refs.gguf /path/to/libcrispembed.so
dart run tool/benchmark_ugarit_models.dart /path/to/Alignment-Gold-Standards dr-q8.gguf 12 24 en --encoder=dragoman
```

The [benchmark](../tool/benchmark_ugarit_models.dart) checks the GGUF against the [registered digest](../tool/alignment_model_eval.dart) and uses the [pinned Ugarit revision](https://github.com/UgaritAlignment/Alignment-Gold-Standards/tree/71ecd92479ae7025a6d3a3b340edf14ffe148281). Four synthetic pairs check agreement with the upstream extraction algorithm. Independently annotated pairs are needed to judge alignment quality. No new reader downloads are enabled by this test.

### Remote compute benchmarks (2 January 2027)

Evaluated via [`tool/colab_eval_ancient_greek.py`](../tool/colab_eval_ancient_greek.py) on Colab Tesla T4 GPU ([receipt](../tool/ancient_greek_eval_receipt.json)); no new reader weights were published, MMS pronunciation profiles remain held for informed human listening checks, and the 12B model (`pyaegean-grc-gemma4-12b-gguf`) remains deferred.

- **Word alignment on full pinned Ugarit (`71ecd92479ae`, CC BY-SA 4.0, duplicate-grouped 30/70 dev/test split, thresholds tuned on dev only):**
  - Pre-quantization intermediate check on `open-greek/dragoman@d99cc149eb0c` (CC BY 4.0, layer 8, 20 probe sentences): FP32 vs `Q8_0` mean token cosine **`0.999919`** (`max_abs_diff_mean = 0.050972`, `max_abs_diff_max = 0.069908`).
  - Held-out test scores (unnormalized layer-8 dot-product softmax intersection): `Dragoman (FP32 / Q8_0)` achieved **`grc-la` 0.1769 / 0.1771 AER** (F1 `0.8232 / 0.8230`, 70 test rows), **`grc-pt` 0.3372 / 0.3383 AER** (F1 `0.6591 / 0.6580`, 128 test rows), and **`grc-en` 0.3669 / 0.3673 AER** (F1 `0.6301 / 0.6298`, 191 test rows) — preserving FP32 accuracy within `≤ 0.0011` AER across all three pairs, vs raw final-layer `intfloat/multilingual-e5-small` (`0.8253–0.8980` AER).
- **Printed polytonic Greek OCR on real Patrologia Graeca scans (PG Vol. 142 p. 300, 59 real line crops from [`tool/greek/check.json`](../tool/greek/check.json), compared against the automated CLLG-3 reference):**
  - `cruziii/ppocr-historical-ocr-onnx@96698c7c463b` (Apache-2.0): pre-quantization FP32 vs FP16 `max_abs_logit_diff = 0.01139` (`57/59` exact line agreement); vs CLLG-3 **`1.25%` NFC / `0.73%` base-letter diff** at **`15.76` lines/s CPU** (`FP32`, 11.87 MB) and **`1.32%` NFC / `0.77%` base diff** at **`9.36` lines/s CPU** (`FP16`, 5.99 MB).
  - `loay/pg-ocr-greek-v1@607f4869ad21` (Apache-2.0): `57/59` exact line agreement between `FP16` and `INT8`; vs CLLG-3 **`1.47%` NFC / `0.84%` base-letter diff** for both `FP16` (`3.24` lines/s CPU) and `INT8` (`3.44` lines/s CPU). Both models corrected CLLG-3's stray leading `υ` in line 3 (`των` vs `υτων`).
- **Multi-volume classical Greek print qualification ([`tool/colab_qualify_greek_ocr.py`](../tool/colab_qualify_greek_ocr.py), [receipt](../tool/greek_ocr_multivolume_receipt.json)):** Tested `PP-OCR Historical Greek` (`FP32`/`FP16`) and `PG-OCR Greek v1` (`INT8`) across 6 pages (185 segmented lines) from two visually rechecked non-PG editions in [`tool/vn_greek_print_samples.json`](../tool/vn_greek_print_samples.json) — Proclus *In Platonis Cratylum* (Teubner, 1908) and Alexander of Aphrodisias *In librum De sensu* (Reimer, 1901):
  - On cleanly segmented pages, both models generalized cleanly across both typefaces: Alexander `wendland-1901` p. 53 (**`1.77%` NFC CER** for `PP-OCR FP32/FP16`, **`1.88%` NFC / `1.77%` base CER** for `PG-OCR INT8`) and Proclus `pasquali-1908` pp. 31 & 60 (**`3.57%–3.77%` NFC CER** for `PP-OCR`, **`3.08%–3.14%` NFC CER** for `PG-OCR INT8`). `PP-OCR` ran **4.2× faster** on CPU (`11.54` vs `2.75` lines/s), with `FP16` matching `FP32` within `≤ 0.0002` CER.
  - On two skewed/dense Reimer pages (`wendland-1901` pp. 2 & 24), the simple horizontal-projection segmenter collapsed lines (`10` and `31` bands), raising CER identically across all three recognizers (`53.9%–74.9%`). This confirms that skew/layout-aware line segmentation (e.g., Eynollah/Kraken), rather than recognizer weights, is the remaining gate before unattended full-page Greek OCR downloads.

## First trials

| Use | Candidate | Licence reported by publisher | What to test |
| --- | --- | --- | --- |
| Printed pages | [PP-OCR Historical](https://huggingface.co/cruziii/ppocr-historical-ocr-onnx) | Apache-2.0 | Start here. Separate ONNX recognizers for polytonic Greek with Latin, German Fraktur, and Antiqua, around 6 MB FP16 or 12 MB FP32 each. Check the actual typeface before choosing. The Fraktur detector is a separate model. |
| Greek lines | [PG-OCR Greek](https://huggingface.co/loay/pg-ocr-greek-v1) and [Greek OCR x1](https://huggingface.co/fffoivos/greek-ocr) | Apache-2.0 | Compare INT8 ONNX around 22 MB with 15 MB safetensors on the same line crops. Both need a layout step. |
| Alignment | [Dragoman](https://huggingface.co/open-greek/dragoman) | CC BY 4.0 | Ancient Greek to English or Modern Greek word links. About 1.1 GB. Score on reviewed links, including split and merged tokens. German support is unverified. |
| Translation | [Pyaegean](https://huggingface.co/ryanpavlicek/pyaegean-grc-gemma4-12b-gguf) | Apache-2.0 tag | First remote LLM trial for Ancient Greek to English. Q4_K_M about 7.4 GB. Supply the documented parse context. Compare negation, speakers, proper names and omissions against two human translations. |
| Translation baseline | [MiniCPM5 Greco-Roman](https://huggingface.co/bclownin/ancient-translator-minicpm5-2b-greco-roman) | Apache-2.0 | 2.52B parameters, about 5 GB BF16. Greek, Latin and English. The publisher reports poor blind Latin results. Use as a research baseline only. |
| Read aloud | [sanoTTS grc nano](https://huggingface.co/ampixa/sanoTTS/blob/main/web/voices/mms-grc-nano/README.md) and [OpenVoiceOS VITS](https://huggingface.co/OpenVoiceOS-Model-Exports/vits-grc-mms-graphemes) | CC BY-NC 4.0 | Both derive from Meta MMS. Compare 207 KB plus a shared vocoder with the larger ONNX export. Keep out of permissive distributions. Test vowel quantity, breathings, pitch or stress and names with a reader of Greek before claiming a pronunciation tradition. |

## Euthyphro 3e–4a

1. Check Schleiermacher against the scan. Count errors in labels and line endings separately from errors in words. Keep source transcriptions available and save reviewed corrections with page references. The sentence aligner cannot restore corrupt OCR.
2. Prefer imported treebank tags for grammar. Use the existing GLAUx transfer in Word analysis and measure coverage and incorrect head transfers after tokenization changes. Keep inferred forms visibly marked.
3. For direct German translation [MADLAD](https://huggingface.co/google/madlad400-3b-mt) lists both languages. Compare native inference against the Bible-trained OPUS option on non-biblical passages. Record hallucinated verses explicitly. Neither specialist LLM above documents a direct German route.
4. Use remote Kaggle or Colab compute for inference trials. Verify licences and redistribution rights for each artifact before packaging. The translation size gate does not imply the browser already supports these OCR or speech runtimes.
