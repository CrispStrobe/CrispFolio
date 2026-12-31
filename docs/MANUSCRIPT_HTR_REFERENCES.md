# Folio transcription references

CrispFolio needs two collections for manuscript HTR. Published image–transcription pairs give us training data, integration checks, and comparisons with published results. A separately reviewed panel of manuscripts we intend to ingest measures whether changing the model or the pipeline helps our readers. Each reference should identify the exact image and witness, the transcription rules, and the page, region, and line coordinates.

## Sources by script

| Script | Paired sources to start with | Coverage and use |
| --- | --- | --- |
| Latin | [CREMMA Medii Aevi](https://github.com/HTR-United/CREMMA-Medieval-LAT) and [CATMuS Medieval](https://huggingface.co/datasets/CATMuS/medieval) | CREMMA pairs medieval literary and scholastic scans with ALTO. Its guidelines keep abbreviation marks and decompose some ligatures. CATMuS supplies a larger graphematic training collection and manuscript grouping. CREMMA is among the sources for CATMuS and PP-OCRv6. The [Vienna Winter School release](https://zenodo.org/records/14524944) has checked text in its `Final` export and also overlaps PP-OCRv6. |
| Greek | [EPARCHOS](https://zenodo.org/records/4095301) and [HTR_CPgr23](https://gitlab.huma-num.fr/ecrinum/anthologia/htr_cpgr23) | EPARCHOS releases 120 images and PAGE XML files from British Library Add MS 6791, in two hands. HTR_CPgr23 covers the Palatine Anthology, with [Heidelberg scans marked public domain](https://digi.ub.uni-heidelberg.de/diglit/iiif/cpgraec23/manifest.json). Both are named in PP-OCRv6 training. For a different period and hands, align the [14th-century Vatican and Florence PAGE deposit](https://zenodo.org/records/20718084) to the exact annotated images before scoring. Its deposit omits those images and uses a lightly normalized policy. |
| Arabic | [RASAM PAGE annotations](https://github.com/calfa-co/rasam-dataset), [RASAM-1 paired lines](https://huggingface.co/datasets/calfa-ai/RASAM-1), and [TariMa](https://huggingface.co/datasets/calfa-ai/tarima) | RASAM annotates 450 pages across two releases. It largely leaves short vowels unmarked and has both main text and marginal notes. TariMa adds Maghrebi material and labels manuscripts separately from lithographs. Both appear in PP-OCRv6 training. [Baybars](https://huggingface.co/datasets/calfa-ai/baybars) adds Oriental hands from modern copybooks in Middle Arabic. [AraMS-28k](https://arxiv.org/abs/2608.26921) is a separate research option under CC BY-NC-SA, with differing levels of verification and edition-guided text. Add a medieval Eastern manuscript with reviewed image-aligned text to the release panel. |
| Hebrew | [Pinkas](https://zenodo.org/records/3569694), [BiblIA](https://zenodo.org/records/5167263), and [Vienna Mishneh Torah](https://github.com/HTR-School-Vienna/2025-hebrew) | Pinkas has 30 paired pages of early-modern communal Hebrew/Yiddish. BiblIA supplies medieval Bible hands and ALTO under CC BY-NC-SA. Vienna supplies manually corrected 15th-century Sephardi material under CC BY-SA and overlaps PP-OCRv6. Keep Pinkas as a cursive control and add a blind bookhand panel for Anatoli. The [Munich f32v pilot](https://github.com/CrispStrobe/CrispFolio/pull/373) is available for development and needs independent human review. |

The [format-check receipt](benchmarks/htr-reference-smoke.json) pins one physical scan and annotation per script, with 157 nonempty source lines. The checked Arabic page is shared by BULAC with a Copyright Not Evaluated statement. The separate RASAM-1 cropped-line package declares Apache-2.0. EPARCHOS and Pinkas identify their paired releases as CC BY 4.0. CREMMA's catalogue describes the dataset as CC BY 4.0 and each holding institution's image terms still need to be recorded. Track usage and redistribution terms for scans, transcriptions, base weights and derived weights separately. [CREMMA metadata](https://github.com/HTR-United/CREMMA-Medieval-LAT/blob/292525969ad98380b398e6606a9c2a36d51913ae/htr-united.yml) · [BULAC manifest](https://bina.bulac.fr/iiif/2/150327/manifest) · [PP-OCRv6 small training inventory](https://huggingface.co/small-models-for-glam/kraken-ppocrv6-small#training-data) · [PP-OCRv6 medium training inventory](https://huggingface.co/small-models-for-glam/kraken-ppocrv6-medium#training-data)

PP-OCRv6 small returned all 157 predictions. Strict NFC CER with whitespace collapsed ranged from 5.59% on the selected Latin page to 35.04% on the selected Greek page. Each value covers one page with its source editorial conventions. Keep these cases as fixed regression inputs while building the blind panel. [Pinkas public test split](https://github.com/office883/HebOCRBench/blob/2cb763b50e70ed01991894cd0024b2a91b12db37/src/hebocrbench/converters/pinkas_webdataset.py)

For a scholarly edition or e-text, align the transcription to the same witness and verify the diplomatic layer against the image. Keep the edition's expanded text as an optional alignment and reading layer. Treat automatically generated transcriptions as suggestions. Princeton Geniza Project editions are useful for choosing Geniza fragments, with per-document image alignment and rights work. MiDRASH's automatic Geniza release is a discovery source. [PGP metadata and terms](https://github.com/princetongenizalab/pgp-metadata) · [MiDRASH Geniza release](https://zenodo.org/records/17734473)

## The evaluation panel

1. Select the hands we plan to ingest. Start with two independently reviewed hands or witnesses per script where possible. Reserve entire manuscripts or scribal hands for transfer evaluation. For adaptation to one hand, use non-overlapping folio blocks within that same hand and label the result as same-hand. Keep further witnesses for evaluation of transfer. Start with 20–30 reviewed pages per target hand as an annotation budget.
2. Freeze the panel by stable source and folio IDs, line IDs, scan and annotation hashes, coordinates and reading order. Record the diplomatic rules for abbreviation marks, ligatures, punctuation, diacritics, gaps, uncertain glyphs and marginalia. Have a second reader adjudicate the test set. Preserve source-specific profiles when comparing published material.
3. Record exposure separately for each model and weight revision. Match shelfmarks, alternate shelfmarks, canvases and image fingerprints across source collections. Use publisher splits for reproduction. Label a case `unverified` when pretraining exposure is unclear.
4. Evaluate recognizers on the same approved line crops. Report strict NFC and NFD character error rate (CER), word error rate, exact lines, omissions and insertions, and manuscript and region breakdowns. Folded metrics can help diagnose character conventions. Evaluate layout on uncropped scans separately, including missed or merged lines, reading order, marginalia and whole-page CER.
5. Freeze the reference JSONL before running models. `score --references` uses that file for the text and split, fails on duplicate or unexpected line identities, and scores missing predictions as deletions. The first four public pairs are format and execution checks. Check the source dimensions before extracting crops. The extractor decodes each scan once for the whole page. Use validation to set routing and review thresholds before scoring the locked panel.

```sh
python3 tool/htr_benchmark.py extract-gt --xml-dir page-and-alto \
  --images-dir scans --crops-dir crops --crop-mode polygon-mask \
  --source manuscript-id --split unverified --out references.jsonl
python3 tool/htr_benchmark.py run --model kraken-ppocrv6-small \
  --weights small.safetensors --direction rtl --gt references.jsonl \
  --out predictions.jsonl
python3 tool/htr_benchmark.py score --references references.jsonl \
  --json-out metrics.json predictions.jsonl
```

The example runs one RTL source. Use `--direction ltr` for Latin and Greek. For a multilingual panel, run each script with its own direction, then combine prediction files against the frozen panel. Keep the `source`, `folio` and `id` fields stable across runs.

## CrispEmbed ports

1. Start the production comparisons with the native PP-OCRv6 small and medium recognizers, native BLLA layout, and the existing Latin TrOCR and Medusa paths as comparators. Prioritize Arabic and Hebrew parity from page reading order through Unicode output, including embedded digits and LTR spans. Include Arabic and Hebrew fixtures in every exporter change. [CrispEmbed HTR implementation](https://github.com/CrispStrobe/CrispEmbed/blob/433981b2daa9bd1a7e0297086d94629fc5c27d3e/HISTORY.md#medieval-manuscript-htr--25-december-2026)
2. Add one shared Kraken VGSL line recognition profile for CATMuS Medieval and TariMa manuscript weights. Both are CC BY 4.0 and use a grayscale CNN, height-to-channel reshape, three bidirectional LSTMs and CTC. The converter needs the exact pool and reshape semantics, per-model codec and input transforms. BiblIA and Sephardi use the same graph family and are Hebrew comparators with CC BY-SA 4.0 weights. Require parity against pinned Python Kraken outputs on baseline polygons as well as approved crops. [CATMuS weights](https://zenodo.org/records/21488839) · [TariMa weights](https://zenodo.org/records/7810571) · [BiblIA weights](https://zenodo.org/records/5468286) · [Sephardi weights](https://zenodo.org/records/5468665)
3. Compare Stockhausen's CC BY-SA 4.0 Greek NFD preview against PP-OCRv6 on the Greek panel and inspect its graph before adding it. Test HAFITH and AMIDDA in Python on Arabic lines outside their training mixture. HAFITH requires a SigLIP2-based encoder, and AMIDDA uses overlapping Arabic source collections. Keep the noncommercial AraMS HATFormer weights in the research comparison. Start a larger native port once it improves the intended hands enough to justify the extra runtime. [Greek NFD weights](https://zenodo.org/records/15837901) · [HAFITH](https://huggingface.co/mdnaseif/hafith) · [AMIDDA](https://huggingface.co/calfa-ai/amidda1.0Line4B) · [AraMS HATFormer](https://huggingface.co/Archatext/hatformer-arams28k)

## Batch processing and review

Use the folio worker's pinned scan, layout, and weight hashes for repeatable jobs. Keep a single queued unit per canvas and pipeline version. Persist PAGE XML, logical-order text, raw line predictions and confidence, and review decisions. Extend the queue to prioritize unreadable, missing and disputed lines at page and region level. Put DeepSeek or a local vision model behind that queue as an independent crop transcription pass. Keep the original reading, alternate reading and both engines' IDs and crop hashes for review. Measure added corrections and regressions before enabling automatic acceptance. Export accepted text with its witness and line anchors to scholarly TEI and link the appropriate normalized layer in the reader. [Existing folio worker and two-pass pilot](https://github.com/CrispStrobe/CrispFolio/pull/377)

On the earlier Munich development folio, DeepSeek review increased edits on the Qwen draft from 127 to 129 over 300 Hebrew letters. LightOnOCR 0.8B timed out on the local attempts, and LightOnOCR 4B returned four lines for twelve reference lines. A new VLM experiment should compare coverage and edit changes on disputed crops as well as CER. [Munich pilot results](https://github.com/CrispStrobe/CrispFolio/blob/e034947e8561b82e5130eb5388a843c946158ec7/docs/HEBREW_MANUSCRIPT_HTR.md)

Start the next VPS run with a small shard of each target hand. Measure pages per hour, retry rates, flagged lines per page and reviewer minutes before scaling. Run the existing worker in resumable shards under Screen and use OpenCode or Hermes for spot checks and log summaries. Keep the reviewed results and the batch worker's repeatable outputs as the inputs to import.

## First Colab run

The [Munich review packet](ANATOLI_HTR_REVIEW.md) defines the first handwritten Hebrew split and the PAGE review and export commands.

Use an approved training bundle in a GPU runtime, starting with Kraken 7.3.0 and a pinned PP-OCRv6 small checkpoint. Start with one script and compare the unmodified checkpoint, the fine-tuned model and the strongest specialist on the same locked panel. Hebrew is the first target because CrispFolio has a real ingestion case and native parity already demonstrated on twelve crops. The first GPU run depends on a reviewed Anatoli training set and an independently reviewed test set. [Kraken recognition training](https://kraken.re/main/user_guide/training_recognition.html) · [Colab runtime versions](https://research.google.com/colaboratory/runtime-version-faq.html)

For training with approved image crops, export PNG with adjacent UTF-8 `<stem>.gt.txt` transcriptions. Build newline-delimited lists of image paths for each frozen split. Use the same normalization and direction during training and evaluation. Audit any characters absent from the model codec before opting into `--resize union`. PP-OCRv6 was pretrained on baseline polygons. Prefer `-f page` and lists of XML paths for production datasets with checked baselines and source scans, and compare the resulting geometry path separately from a bounding-box run.

```sh
python -m pip install 'kraken==7.3.0'
ketos -d cuda:0 -s 42 train -f path --load small.safetensors \
  -t train.txt -e validation.txt --base-dir R --normalization NFD \
  --quit fixed --epochs 5 --batch-size 4 --optimizer AdamW --lrate 0.0001 --output run
ketos -d cuda:0 test -f path -m "$BEST_WEIGHTS" \
  -e test.txt --base-dir R --normalization NFD
```

Use `--base-dir L` for Latin and Greek. Set `BEST_WEIGHTS` to the `best_*.safetensors` file reported by the current training run. Persist that file, a resumable training checkpoint, the split manifests, exact package versions, hashes, GPU/runtime details, and validation log outside the runtime. Re-run the frozen-reference scorer and test the selected export against Kraken and CrispEmbed before adopting the weights for a VPS batch.

A Kraken 7.3 CPU check on the Mac and under Screen on the VPS trained one batch on two annotated EPARCHOS word crops and ran `ketos test` on the exported Safetensors using a third crop. Both runs completed training, export and reload. The Mac's PyTorch 2.7.1 lacks the default Muon optimizer, so both checks used explicit AdamW. A GPU run on reviewed target-hand data is the next training milestone.
