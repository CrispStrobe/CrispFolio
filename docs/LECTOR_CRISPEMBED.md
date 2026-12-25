# Integrating `lector-4b-v2`, `lector-2b-v1`, `Qari-OCR`, and Tesseract Fraktur with CrispEmbed

CrispFolio already binds `CrispEmbed` via [native/crispembed.cmake](../native/crispembed.cmake)
and [NativeHtrEngine](../packages/folio_translate/lib/native.dart). All four model families below
are **permissive / store-safe** (`Apache-2.0` or `CC-BY-4.0`) and run 100% on-device via CrispEmbed:

## 1. Verified Hugging Face Provenance Pins

| Profile | HF Repository | Revision SHA | `model.safetensors` bytes & SHA-256 | `tokenizer.json` SHA-256 | Architecture | Licence |
|---|---|---|---|---|---|---|
| `lector-4b-v2` | `julioalonzom/lector-4b-v2` | `bb88fba590026c62d2c3e1f601b7028f633361bc` | `9,078,620,536` (`19193c3664e7b7b963da62625bf74dda224ef6cad2ddf579d9db2aec4f681914`) | `2f4dd754486e96054d0c841ddde816748be0116cbbc8ba8b5311ae4853432a21` | `Qwen3_5ForConditionalGeneration` (723 tensors, 32 layers, `d=2560`, identical to `LightOnOCR-3-4B`) | Apache-2.0 |
| `lector-2b-v1` | `julioalonzom/lector-2b-v1` | `b9cae26117e5c0571820f8d9251735d1ad6cd35e` | `4,426,558,864` (`7f03b82103f807dcc853bf2e463083620e4ba1679caecb50eea4aad9aebef209`) | `2f4dd754486e96054d0c841ddde816748be0116cbbc8ba8b5311ae4853432a21` | `Qwen3_5ForConditionalGeneration` (24 layers, `d=2048`, `ffn=6144`, `heads=8/2`, `lin=16/16`) | Apache-2.0 |
| `lightonocr3-4b` | `lightonai/LightOnOCR-3-4B` | `b71010f095dc3735de7ee6b9969bff8f8f50b39a` | `9,078,620,536` (`6b0dab74a2dab02d5b10ca56322255024ed8dca35c02746b42e9f296aaeb4e67`) | `87a7830d63fcf43bf241c3c5242e96e62dd3fdc29224ca26fed8ea333db72de4` | `Qwen3_5ForConditionalGeneration` (723 tensors, 32 layers, `d=2560`) | Apache-2.0 |
| `qari-ocr-2b` | `NAMAA-Space/Qari-OCR-0.2.2.1-VL-2B-Instruct` | `main` | Qwen2-VL-2B + merged LoRA | Qwen2-VL tokenizer | `qwen2vl` (`qwen2vl_ocr_*`) | Apache-2.0 |
| `tesseract-gt4histocr` / `tesseract-frk` / `tesseract-ara` | `tesseract-ocr/tessdata_best` | `main` | 2–4 MB GGUF | Tesseract unicharset | `tesseract_lstm` (`tesseract_lstm_*`) | CC-BY-4.0 / Apache-2.0 |

## 2. Enabling `lector-4b-v2` and `lector-2b-v1` inside CrispEmbed

### `lector-4b-v2` (byte-identical 723-tensor layout to `LightOnOCR-3-4B`)
`julioalonzom/lector-4b-v2` is a full fine-tune of `lightonai/LightOnOCR-3-4B` with identical
`model.safetensors` byte length (`9,078,620,536`) and identical geometry (`embedding_length=2560`,
`feed_forward_length=9216`, `block_count=32`, `vision.block_count=24`, `vocab_size=248320`,
`eos=248046`). In `CrispEmbed`:
1. Admit the pinned `lector-4b-v2` identity tuple (`repository`, `revision`, `profile="lector-4b-v2"`,
   `checkpoint_sha256`, `tokenizer_sha256`) alongside `lightonocr3-4b` in:
   - `src/lighton4b_gguf_inspection.h`
   - `src/lighton4b_tokenizer.cpp`
   - `src/core/lighton4b_imatrix.h`
2. Convert & quantize with `tools/lighton4b_imatrix_q4km_recipe.py` or `tools/lighton4b_q6_convert.py`.
3. Export a C entry point (or route through `qwen35_ocr_init` / `qwen35_ocr_recognize_raw`) with
   `max_side=1600`, `max_tokens=3500`.

### `lector-2b-v1` (Qwen3.5-2B, 24 decoder layers + 24 vision layers)
`julioalonzom/lector-2b-v1` shares the exact same `qwen3_5_vision` tower (`depth=24`, `d=1024`,
`patch_size=16`, `spatial_merge_size=2`) and tokenizer SHA-256 as `lector-4b-v2`, with a compact
24-layer decoder (`hidden_size=2048`, `intermediate_size=6144`, `num_attention_heads=8`,
`num_key_value_heads=2`, `linear_num_key_heads=16`, `linear_num_value_heads=16`, `max_side=1280`).
In `CrispEmbed`, add a `qwen35_ocr.profile == "lector-2b-v1"` geometry table alongside the 0.8B
(`24×1024`) and 4B (`32×2560`) tables.

## 3. CrispFolio Integration (Complete)
- **Importer**: `importLector` in `packages/folio_import/lib/src/lector.dart` (auto-detected by
  `guessFormat`, also `--format=lector`) runs `unloopLectorOutput`, preserves long `ſ` and diplomatic
  spelling, and maps `<!-- page: X -->`, `**headings**`, `^[footnotes]`, `^[⟦M⟧ marginalia]`,
  `^[⟦M⟧⟦R⟧ summaries]`, `⟦CONTINUED-NOTE⟧`, and `*italic*`/`**bold**` spans to `Pack` annotations.
- **FFI & App**: `native/crispembed.cmake` exports `qwen2vl_ocr_*` (`Qari-OCR` Arabic),
  `tesseract_lstm_*` (`frk` / `GT4HistOCR` Fraktur & `ara`/`grc`/`heb`), and `qwen35_ocr_*`;
  `NativeHtrEngine` supports full-page VLM OCR without a Kraken BLLA segmenter and automatically
  injects `lector4bV2Prompt` / `lector2bV1Prompt` and applies `unloopLectorOutput` in `ProofreadPage`.
