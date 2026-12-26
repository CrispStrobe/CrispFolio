# Transcribe a printed Latin page

Use the native desktop CLI with the CrispEmbed build pinned in
[native/build.sh](../native/build.sh). No weights are bundled. The first run below
allows downloading the 4B Q4_K model. Remove `--download-recognizer` to use only an
existing cache entry. Set `CRISPEMBED_CACHE_DIR` to share a cache with CrispEmbed.

```sh
export CRISPEMBED_QWEN35_OCR=1 CRISPEMBED_LECTOR_OCR=1 CRISPEMBED_QWEN35_QUANT=1
folio transcribe page.png --id=latin-print --recognizer=lector-4b-v2-q4_k --download-recognizer
CRISPEMBED_OFFLINE=1 folio transcribe page.png --id=latin-replay --recognizer=lector-4b-v2-q4_k
```

Omit `--segmenter` and unset `FOLIO_HTR_SEGMENTER` for full-page use.
Leave the prompt empty. The page is recorded as a single region. An incomplete
generation is reported as an error. For large pages, compare separate columns.

| Profile | F16 | Q8_0 | Q4_K |
|---|---|---|---|
| [2B v1](https://huggingface.co/cstr/lector-2b-v1-GGUF/tree/56f7ad470f46edc6b16382bdd7317a7f28df2129) | `lector-2b-v1-f16` (4.44 GB) | `lector-2b-v1-q8_0` (2.39 GB) | `lector-2b-v1-q4_k` (1.45 GB) |
| [4B v2](https://huggingface.co/cstr/lector-4b-v2-GGUF/tree/581c2ec364a32b1a98cd2e459a415a77734e10cf) | `lector-4b-v2-f16` (9.09 GB) | `lector-4b-v2-q8_0` (4.86 GB) | `lector-4b-v2-q4_k` (2.76 GB) |

Both checkpoints are Apache-2.0 conversions of julioalonzom's Lector models.
Sizes indicate downloads, not memory use. Each alias is verified against the
[registry receipts](https://github.com/CrispStrobe/CrispEmbed/tree/2f4c51547666c8d9bae65bc89963a1f27f373c1b/tests/results/lector).
The 4B model targets long ſ. The 2B model normalizes it to s. Check notes,
abbreviations and line endings against the scan. Incunabula, German Fraktur
and manuscript hands need separate comparisons on transcribed material.
