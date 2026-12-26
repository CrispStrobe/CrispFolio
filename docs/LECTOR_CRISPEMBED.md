# Integrating `lector-4b-v2`, `lector-2b-v1`, `Qari-OCR`, and Tesseract Fraktur with CrispEmbed

CrispFolio already binds `CrispEmbed` via [native/crispembed.cmake](../native/crispembed.cmake)
and [NativeHtrEngine](../packages/folio_translate/lib/native.dart). [Lector page transcription](LECTOR.md)
uses six Apache-2.0 GGUFs. The table records the upstream sources. Rows pointing to
`main` are comparison candidates and require separate license and runtime review.

## 1. Upstream models

| Profile | HF Repository | Revision SHA | `model.safetensors` bytes & SHA-256 | `tokenizer.json` SHA-256 | Architecture | Licence |
|---|---|---|---|---|---|---|
| `lector-4b-v2` | `julioalonzom/lector-4b-v2` | `bb88fba590026c62d2c3e1f601b7028f633361bc` | `9,078,620,536` (`19193c3664e7b7b963da62625bf74dda224ef6cad2ddf579d9db2aec4f681914`) | `2f4dd754486e96054d0c841ddde816748be0116cbbc8ba8b5311ae4853432a21` | `Qwen3_5ForConditionalGeneration` (723 tensors, 32 layers, `d=2560`, identical to `LightOnOCR-3-4B`) | Apache-2.0 |
| `lector-2b-v1` | `julioalonzom/lector-2b-v1` | `b9cae26117e5c0571820f8d9251735d1ad6cd35e` | `4,426,558,864` (`7f03b82103f807dcc853bf2e463083620e4ba1679caecb50eea4aad9aebef209`) | `2f4dd754486e96054d0c841ddde816748be0116cbbc8ba8b5311ae4853432a21` | `Qwen3_5ForConditionalGeneration` (24 layers, `d=2048`, `ffn=6144`, `heads=8/2`, `lin=16/16`) | Apache-2.0 |
| `lightonocr3-4b` | `lightonai/LightOnOCR-3-4B` | `b71010f095dc3735de7ee6b9969bff8f8f50b39a` | `9,078,620,536` (`6b0dab74a2dab02d5b10ca56322255024ed8dca35c02746b42e9f296aaeb4e67`) | `87a7830d63fcf43bf241c3c5242e96e62dd3fdc29224ca26fed8ea333db72de4` | `Qwen3_5ForConditionalGeneration` (723 tensors, 32 layers, `d=2560`) | Apache-2.0 |
| `qari-ocr-2b` | `NAMAA-Space/Qari-OCR-0.2.2.1-VL-2B-Instruct` | `main` | Qwen2-VL-2B + merged LoRA | Qwen2-VL tokenizer | `qwen2vl` (`qwen2vl_ocr_*`) | Apache-2.0 |
| `tesseract-gt4histocr` / `tesseract-frk` / `tesseract-ara` | `tesseract-ocr/tessdata_best` | `main` | 2–4 MB GGUF | Tesseract unicharset | `tesseract_lstm` (`tesseract_lstm_*`) | CC-BY-4.0 / Apache-2.0 |

## 2. Lector page recognition

Use the [six explicit aliases](LECTOR.md) from the pinned registry. Both profiles
use the Qwen3.5 OCR runtime. The [conversion and quantization guide](https://github.com/CrispStrobe/CrispEmbed/blob/0ac316335929f725c157295c627f57f5aa3d4175/docs/lector-historical-ocr.md)
covers the source identities, tokenizer and prompts. Each Q8_0 and Q4_K file
was produced from F16 with `crispembed-quantize`. The Q4_K recipe uses Q8_0
for vision blocks. The patch and merger projections stay in F16.

`NativeHtrEngine` checks the reported Lector size against the requested profile.
The native engine supplies the trained prompt, so leave the prompt empty.
Full pages bypass line segmentation. A stop before EOS fails transcription.

## 3. CrispFolio integration

- **Importer**: `importLector` in `packages/folio_import/lib/src/lector.dart` (auto-detected by
  `guessFormat`, also `--format=lector`) runs `unloopLectorOutput`, preserves long `ſ` and diplomatic
  spelling, and maps `<!-- page: X -->`, `**headings**`, `^[footnotes]`, `^[⟦M⟧ marginalia]`,
  `^[⟦M⟧⟦R⟧ summaries]`, `⟦CONTINUED-NOTE⟧`, and `*italic*`/`**bold**` spans to `Pack` annotations.
- **FFI & App**: `native/crispembed.cmake` exports `qwen2vl_ocr_*` (`Qari-OCR` Arabic),
  `tesseract_lstm_*` (`frk` / `GT4HistOCR` Fraktur & `ara`/`grc`/`heb`), and `qwen35_ocr_*`;
  `NativeHtrEngine` supports full-page VLM OCR without a Kraken BLLA segmenter and uses the native
  Lector prompt. `ProofreadPage` applies `unloopLectorOutput`.
