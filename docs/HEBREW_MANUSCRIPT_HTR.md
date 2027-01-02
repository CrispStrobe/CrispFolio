# Hebrew manuscript transcription

Use the scan to establish line boundaries and reading order before sending
text to a recognizer. An identification from an Arabic or Latin edition can
locate the Hebrew passage. The Hebrew scan supplies the wording.

## What the Munich check shows

The pilot uses twelve physical lines in two crops from
[Munich, BSB Cod. hebr. 106, f. 32v](https://www.digitale-sammlungen.de/en/view/bsb00095513?page=70).
The reference was read from the scan before the model calls. The right crop
contains nine lines and the left crop contains three. The partial fourth line
at the end of the earlier [TEI pilot](https://github.com/CrispStrobe/CrispFolio/pull/373)
is outside the benchmark. The scores below are linewise Levenshtein edits over
300 reference Hebrew letters. They exclude spacing, punctuation and pointing.
They measure recognition in the supplied crop order. This small, single-folio
test has no independent second transcription. The
[benchmark receipt](benchmarks/hebrew-htr-munich32v.json) records the source
hash, crop coordinates, readings and normalization.

| Candidate | Letter edits | Letter error |
| --- | ---: | ---: |
| Qwen3-VL-235B-A22B-Instruct draft | 127 | 42.3% |
| DeepSeek V4.1 Flash 1214 from the image alone | 194 | 64.7% |
| Qwen draft after DeepSeek V4.1 Flash 1214 image review | 129 | 43.0% |
| Kraken PP-OCRv6 small, manually bounded lines | 30 | 10.0% |
| Kraken PP-OCRv6 medium, manually bounded lines | 30 | 10.0% |

The three vision pipelines returned the expected line counts. Unknown readings marked
with `[?]` count as missing Hebrew letters. The second pass left the right
crop untouched and made the left crop two edits worse. The two-pass workflow
used for Drey's Fraktur remains useful for proposing changes. Disable automatic
replacement for this hand. Small and medium made different errors despite
the tied score. The existing CrispEmbed small GGUF reproduced the reference
decoder's output on all twelve crops. [Existing Drey workflow](HISTORICAL_OCR_BATCH.md)

On the same twelve manually bounded lines, BiblIA and its Sephardi
derivative each made 116 letter edits in a reference run using their
baseline transforms. LightOnOCR-3 4B made 103 letter edits when scored in
column order and returned four output lines for twelve physical lines.
Nuqta 4B returned Arabic for the three-line left crop. The LightOn and
Nuqta results are from their publisher demos. The pinned upstream
LightOnOCR-3 0.8B checkpoint loaded locally, but both the MPS run and
the bounded CPU attempt timed out during generation. The 0.8B Hebrew
accuracy remains unmeasured.

Start with PP-OCRv6 small. Kraken reports 6.50% and 5.06% CER for small and
medium respectively on its 3,426-line Hebrew sample. CrispEmbed already has
the converter and native recognizer. Kraken requires version 7.1 or later
for this architecture.
[BiblIA](https://zenodo.org/records/5468286) ·
[Sephardi model](https://zenodo.org/records/5468665) ·
[Kraken evaluation](https://kraken.re/main/changelog.html) ·
[PP-OCRv6 small weights](https://huggingface.co/small-models-for-glam/kraken-ppocrv6-small) ·
[CrispEmbed HTR implementation](https://github.com/CrispStrobe/CrispEmbed/blob/main/PLAN.md)

## Run a batch

1. Keep one immutable scan and one record per folio. Record IIIF canvas,
   shelfmark and folio label, source rights and image SHA-256. IIIF canvas
   sequence and manuscript foliation have independent identifiers. For
   BSB Cod. hebr. 106, canvas 70 is f. 32v.
2. Detect baselines and polygons using a pinned Kraken segmentation model.
   Verify right-to-left column order on representative folios and correct
   layout drift when the hand, page design or marginal annotation changes.
3. Use a single layout for the two recognizers. The batch writes one PAGE XML
   document with the primary draft and a JSON report with line IDs, geometry,
   both readings and confidence and disagreement flags. An image link lets a
   PAGE editor and Kraken find the exact scan. Keep the source directory with
   the output if you move a batch.
4. Review the flagged lines and a sample of lines where both models agree.
   The optional DeepSeek call sends only the polygon crop and the candidates.
   It saves a proposal beside the draft for comparison with the image.
5. Correct the PAGE XML in eScriptorium or the CrispFolio proofreader. Freeze
   a reviewed diplomatic layer with the original spelling, abbreviation
   marks, line fillers and capitals. Derive a reading layer and the
   Arabic–Hebrew–Latin links from the corrected layer.

The runner accepts the inventory from `htr_benchmark.py fetch-iiif` or a
JSON map with a `pages` array. Use this map shape for exact folio labels and
explicit scan hashes. Set a page's `layout_xml` to an edited PAGE XML file to
reuse its baselines and order on another recognition run.

```json
{"pages":[
  {"id":"munich-106-32v","image":"106-32v.jpg","leaf":"32v",
   "witness":"BSB Cod. hebr. 106",
   "canvas":"https://api.digitale-sammlungen.de/iiif/presentation/v2/bsb00095513/canvas/70",
   "sha256":"d456c4de7f13ea7204b8ddb6873ae34b2eec6e70c258a4f98456cb7257f6f451",
   "rights":"https://creativecommons.org/publicdomain/mark/1.0/"}
]}
```

The hash above is for the original full-resolution
[IIIF image](https://api.digitale-sammlungen.de/iiif/image/v2/bsb00095513_00070/full/full/0/default.jpg).
Use the appropriate hash for any resized derivative.

```sh
python3 tool/manuscript_htr.py scans/pages.json --out run/munich-106 \
  --layout models/blla.mlmodel --model models/small.safetensors \
  --compare models/medium.safetensors --threads 2 --start 1 --limit 50
```

Run a bounded range in each VPS Screen session. Interruption preserves finished
pages. Restart with the same input paths, weights and options to resume. Each
accepted cache entry checks the source, layout and recognition configurations
and output digest. Keep a distinct directory for a new model or layout run.
Model confidence is a review heuristic. Each page stays a draft until an
editor checks it.

Add `--vision-lines 12` to send up to 12 flagged crops from the selected
shard through OpenRouter. Use `--env-file` for a file already holding the
service key. The runner reuses existing proposals and keeps each alongside the
unchanged PAGE XML. Enable this only for scans cleared for the chosen service.
Use OpenCode or Hermes to inspect logs or compare selected examples. The batch
can run under Screen without an agent session.

The VPS pilot completed both Munich folios under Screen with Kraken 7.3
and CPU-only PyTorch, then replayed the cached outputs. The VPS and Mac
produced the same two readings for all 48 line IDs on f. 32v. This
PP-OCRv6 run produced 48 line records,
flagged 26 and saved two DeepSeek proposals. CrispFolio imported 46 passages
and reported two empty lines. All 48 geometries remain in the batch report.
The generic BLLA layout sometimes splits or omits lines. Verify coverage and
order while reviewing the first pages of each hand.

For an OpenCode spot check, attach the image with `opencode run --standalone
--format json --agent plan --model <provider>/<model> --file page.jpg -- <prompt>`.
Use an explicitly image-capable DeepSeek Flash 1214 provider profile and
disable tools. The verified OpenRouter profile used the
`@ai-sdk/openai-compatible` adapter, `attachment: true`, image input,
`reasoningEffort: "none"`, and an environment reference for the API key.
This submitted the image and returned all three left-crop lines. Use the
batch client for resumable proposals and OpenCode for interactive comparison.
[OpenCode CLI](https://opencode.ai/docs/cli/commands)

## Training and native use

Start with 20–30 fully checked pages for the first hand. Select for ordinary
text, abbreviations, column transitions, corrections and faint ink. Reserve
validation and test pages before training. Split by folio for a same-hand
model and by manuscript or scribe to measure transfer. Report CER with
spacing, WER, line coverage, column order, omission rate and editing time.
Use letter-only CER as a secondary comparison when models use different markup
conventions. Compare all results with the unmodified model at the same layout.

In Colab, use a GPU runtime and keep the PAGE XML and images together. Start
with a pinned PP-OCRv6 small checkpoint and a pinned Kraken version with
PP-OCRv6 support. Create one text manifest per split, with one approved PAGE
XML path per line. A first training and evaluation sequence is

```sh
ketos train -f page --load models/small.safetensors -t train.txt -e validation.txt
ketos test -f page -m model_best.safetensors -e test.txt
```

Record the split, renderer, transcription convention, model revision and
validation scores. Keep unreviewed OCR out of the training manifests.
After improvement on held-out pages, run the existing CrispEmbed converter and
compare Python and native recognition on the same line images before accepting
a GGUF in CrispFolio. Test native word order explicitly. The current native
CTC output is in visual order and native BLLA sorts columns left to right.
The Kraken runner emits logical Hebrew and uses RTL layout. [Kraken training guide](https://kraken.re/main/user_guide/training_recognition.html)

For a native port beyond PP-OCRv6, the Kraken recognition checkpoints
BiblIA, CATMuS Medieval and TariMa manuscript share the grayscale CNN,
BiLSTM and CTC family. One recognizer implementation would enable all three
while each checkpoint keeps its own layer sizes, codec, preprocessing and
licence. Keep Qari and Nuqta in the Arabic print comparison. A
LightOnOCR 0.8B vision-and-decoder LoRA is a reasonable follow-up if it improves
held-out manuscript results. Its English archival adaptation demonstrates
that recipe for another script. Train and evaluate the upstream weights first
so the benchmark can distinguish model quality from native conversion and
quantization. [CATMuS](https://zenodo.org/records/21488839) ·
[TariMa](https://zenodo.org/records/7810571) ·
[Nuqta](https://huggingface.co/SalahALHaismawi/Nuqta-Arabic-OCR-0.8B) ·
[LightOnOCR adaptation](https://huggingface.co/yale-cultural-heritage/LightOnOCR-3-0.8B-cultural-heritage-eng)
