# Local transcription

Open the scans in Import or Batch OCR. Preview the page order and check the first printed page. The chosen language drives [browser recognition](WEB_OCR.md). Use German Fraktur for historic German print. On native builds open Settings → OCR models to install a recognizer, or point the GGUF fields at existing files. Run local OCR creates a diplomatic line edition and a separate reading edition grouped by region and column. The latter is a snapshot. Later corrections in one edition do not propagate to the other.

The local route sends no scan to an OCR service. Model downloads contact Hugging Face on native devices and the app origin on the web. Remote two-pass OCR remains a separate action with its own consent dialog.

## Choosing a model

| Use | Model | Requirements |
| --- | --- | --- |
| First general print trial | PaddleOCR-VL 1.8 F16 | 2.39 GB weights, full page |
| Historical Latin print | Lector 2B v1 or 4B v2 | 1.45–9.09 GB, enable Lector at launch |
| Arabic print | Qari 2B Q4_K | 1.73 GB, full page |
| Independent experimental reading | MiniCPM-OCR 1.0 Q8 | 1.53 GB, enable MiniCPM at launch |
| Layout regions | Heron F32 | 169 MB, optional alongside a full-page recognizer |
| Historical print, above all Fraktur | Eynollah text lines and OCR GGUF | 128 MB, convert it yourself |
| Small line recognizers | Tesseract LSTM GGUF | Kraken BLLA or Eynollah segmenter for whole pages or pre-existing line boxes |

Sizes cover weights only. Leave room for the rendered page, working memory, the model cache and the OS. Use a single smaller model first on memory-constrained hardware. Downloads stream into a temporary file. Only a pinned byte count and SHA-256 match allows installation. Locally selected custom files are user-managed. Remove an unselected managed copy from its model card. Permissions and licences for source scans remain separate.

Native libraries must be built with the pinned CrispEmbed revision from the native build scripts. Lector and MiniCPM are opt-in upstream. Launch the executable from an environment with the indicated variables set before startup. The manager lists missing flags. For example, for Lector Q8 use

```sh
export CRISPEMBED_QWEN35_OCR=1 CRISPEMBED_LECTOR_OCR=1 CRISPEMBED_QWEN35_QUANT=1
folio transcribe page.png --id=latin --recognizer=lector-4b-v2-q8_0
```

For MiniCPM set `CRISPEMBED_MINICPM_OCR=1` in place of the Lector flag. The upstream experimental LightOnOCR-3-4B format 5 cannot be loaded by this revision. A Lector model must use its trained prompt. For other native page models use the local path, optionally with Heron.

```sh
folio transcribe scans/ --id=print --recognizer=/models/paddleocr-vl-1.8-f16.gguf \
  --layout-model=/models/layout-heron-f32.gguf
```

To prepare native line weights with Python, use the matching CrispEmbed checkout with numpy and gguf installed. Its converter also writes the source URL, digest, converted digest and licence. These files belong in a user model folder. Keep the licence and receipts.

```sh
python3 ../CrispEmbed/tools/prepare_historical_lines.py /models/lines deu_latf lat grc ara heb syr deu
folio transcribe scans/ --id=fraktur --recognizer=/models/lines/deu_latf.gguf --segmenter=/models/blla.gguf
```

Eynollah, the segmentation and reading program of the OCR-D project, had 0.7 % wrong characters on four pages of 1819 where Tesseract's `deu_latf` had 8.8 %. [Convert its two models](https://github.com/CrispStrobe/CrispEmbed/blob/main/docs/eynollah.md), then choose the text line model as segmenter and the OCR model as recognizer. It finds the columns itself, keeps `ſ` and gives every line an outline and a baseline. It needs a CrispEmbed library newer than the one `native/build.sh` pins today: set `CRISPEMBED_SOURCE` to a newer checkout to build one.

```sh
folio transcribe scans/ --id=print --segmenter=/models/textline.gguf --recognizer=/models/ocr.gguf
```

## Resuming and checking

Stop takes effect between pages. For a retry, open the same scans in the same order with the same options. One interrupted batch is retained per storage location. Its local checkpoints contain raw recognized text, geometry and model names. Successfully importing a local batch clears them. Discard saved OCR progress removes them without deleting imported editions. Matching uses page bytes, slot, engine configuration and local file metadata. Discard progress if externally replacing a model while preserving metadata.

Select a second recognizer in Settings and enable comparison in Batch OCR. The first model finishes all pages before the second loads. The comparison keeps differing readings and insertions for review. Alignment follows line order and can be ambiguous if segmentation differs. Use Next doubtful to inspect disagreements, empty lines and low-confidence lines. Confidence below 0.8 is a review heuristic. Approve only after checking the scan. Use as draft replaces the current editor contents and requires saving. Arabic root hints are estimates.

Edit lines, in the scan controls of the proofreading view, corrects where the lines of a page stand. Drag the points of a baseline, or of the outline. Divide, join, add or delete lines, change what kind of region they belong to and tap them in reading order. Divided lines share their text at the nearest space, so check it afterwards. Local OCR can then read a single line again. It follows the outline and baseline you set with Eynollah and with Kraken models, and takes the box around the line with all others. On the command line, `--crop=baseline` does the same for whole pages. The reading text made from a batch does not change with the lines.

The proofreading export menu uses the saved diplomatic text. JSON preserves full engine records, original readings and alternatives. TEI, ALTO and PAGE XML support interchange. PAGE XML keeps regions, their kind and the reading order, and Kraken can [train on it](https://github.com/CrispStrobe/CrispEmbed/blob/main/docs/kraken-fine-tuning.md). Full-page transcripts can lack true line boxes. Heron regions are independent layout observations and cannot establish where each word was printed. Keep the original scans separately. See the [Drey comparison](OCR_BENCHMARK.md) for measured accuracy and limitations.
