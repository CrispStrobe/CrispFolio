# Folio transcription references

CrispFolio needs two collections for manuscript HTR. Published image–transcription pairs give us training data, integration checks, and comparisons with published results. A separately reviewed panel of manuscripts we intend to ingest measures whether changing the model or the pipeline helps our readers. Each reference should identify the exact image and witness, the transcription rules, and the page, region, and line coordinates.

## Sources by script

| Script | Paired sources to start with | Coverage and use |
| --- | --- | --- |
| Latin | [CREMMA Medii Aevi](https://github.com/HTR-United/CREMMA-Medieval-LAT) and [CATMuS Medieval](https://huggingface.co/datasets/CATMuS/medieval) | CREMMA pairs medieval literary and scholastic scans with ALTO. Its guidelines keep abbreviation marks and decompose some ligatures. CATMuS supplies a larger graphematic training collection and manuscript grouping. CREMMA is among the sources for CATMuS and PP-OCRv6. The [Vienna Winter School release](https://zenodo.org/records/14524944) has checked text in its `Final` export and also overlaps PP-OCRv6. |
| Greek | [EPARCHOS](https://zenodo.org/records/4095301), [HTR_CPgr23](https://gitlab.huma-num.fr/ecrinum/anthologia/htr_cpgr23), and [Vienna Byzantine Greek](https://github.com/HTR-School-Vienna/2023--byzantine-greek) | EPARCHOS releases 120 images and PAGE XML files from British Library Add MS 6791, in two hands. HTR_CPgr23 covers the Palatine Anthology, with [Heidelberg scans marked public domain](https://digi.ub.uni-heidelberg.de/diglit/iiif/cpgraec23/manifest.json). Both are named in PP-OCRv6 training. Vienna supplies checked TEI for 66 image surfaces of Dresden SLUB A. 151 under CC BY-SA 4.0. We paired 61 lines on three folios with the public-domain SLUB renditions and retained the TEI abbreviation layer. The [14th-century Vatican and Florence PAGE deposit](https://zenodo.org/records/20718084) needs the exact annotated images and uses a lightly normalized policy. |
| Arabic | [RASAM PAGE annotations](https://github.com/calfa-co/rasam-dataset), [TariMa](https://huggingface.co/datasets/calfa-ai/tarima), [Agapet](https://zenodo.org/records/15473122), and [British Library RASM](https://doi.org/10.23636/1135) | RASAM and TariMa cover Maghrebi writing. Agapet supplies expert-corrected Christian Arabic from 13th-century Sinai and 14th-century BnF witnesses. These collections appear in PP-OCRv6 training. The British Library's RASM release pairs scientific manuscript scans with PAGE XML and is a source to audit for independent Eastern witnesses. [Baybars](https://huggingface.co/datasets/calfa-ai/baybars) adds Oriental hands from later copybooks. [AraMS-28k](https://arxiv.org/abs/2608.26921) is a research option under CC BY-NC-SA, with differing levels of verification and edition-guided text. |
| Hebrew | [Pinkas](https://zenodo.org/records/3569694), [BiblIA](https://zenodo.org/records/5167263), and [Vienna Mishneh Torah](https://github.com/HTR-School-Vienna/2025-hebrew) | Pinkas has 30 paired pages of early-modern communal Hebrew/Yiddish. BiblIA supplies medieval Bible hands and ALTO under CC BY-NC-SA. Vienna supplies manually corrected 15th-century Sephardi material under CC BY-SA and overlaps PP-OCRv6. Keep Pinkas as a cursive control and add a blind bookhand panel for Anatoli. The [Munich f32v pilot](https://github.com/CrispStrobe/CrispFolio/pull/373) is available for development and needs independent human review. |

The [format-check receipt](benchmarks/htr-reference-smoke.json) pins one physical scan and annotation per script, with 157 nonempty source lines. The checked Arabic page is shared by BULAC with a Copyright Not Evaluated statement. The separate RASAM-1 cropped-line package declares Apache-2.0. EPARCHOS and Pinkas identify their paired releases as CC BY 4.0. CREMMA's catalogue describes the dataset as CC BY 4.0 and each holding institution's image terms still need to be recorded. Track usage and redistribution terms for scans, transcriptions, base weights and derived weights separately. [CREMMA metadata](https://github.com/HTR-United/CREMMA-Medieval-LAT/blob/292525969ad98380b398e6606a9c2a36d51913ae/htr-united.yml) · [BULAC manifest](https://bina.bulac.fr/iiif/2/150327/manifest) · [PP-OCRv6 small training inventory](https://huggingface.co/small-models-for-glam/kraken-ppocrv6-small#training-data) · [PP-OCRv6 medium training inventory](https://huggingface.co/small-models-for-glam/kraken-ppocrv6-medium#training-data)

PP-OCRv6 small returned all 157 predictions. Strict NFC CER with whitespace collapsed ranged from 5.59% on the selected Latin page to 35.04% on the selected Greek page. Each value covers one page with its source editorial conventions. Keep these cases as fixed regression inputs while building the blind panel. [Pinkas public test split](https://github.com/office883/HebOCRBench/blob/2cb763b50e70ed01991894cd0024b2a91b12db37/src/hebocrbench/converters/pinkas_webdataset.py)

For a scholarly edition or e-text, align the transcription to the same witness and verify the diplomatic layer against the image. Keep the edition's expanded text as an optional alignment and reading layer. Treat automatically generated transcriptions as suggestions. Princeton Geniza Project editions are useful for choosing Geniza fragments, with per-document image alignment and rights work. MiDRASH's automatic Geniza release is a discovery source. [PGP metadata and terms](https://github.com/princetongenizalab/pgp-metadata) · [MiDRASH Geniza release](https://zenodo.org/records/17734473)

For medieval Eastern Arabic, Agapet deposits 342 expert-corrected pages of Sinai Arabic 418 and 11 pages of BnF Arabe 76 alongside their images. Its deposit declares CC BY 4.0. Record holding-library scan terms for the chosen witness. The British Library describes its RASM repository deposit of 120 scanned scientific manuscript pages and PAGE transcriptions as public domain. Use the British Library deposit for that audit and check its shelfmarks against each model's sources. The Agapet archive returned HTTP 429 during this intake attempt. [Agapet dataset](https://zenodo.org/records/15473122) · [British Library dataset](https://bl.iro.bl.uk/entities/product/3bf57823-04bb-43e1-be2a-0114fc380d34)

For Byzantine Greek, the Dresden A. 151 study links each checked TEI line to a polygon through `lb/@facs`. The technical check preserved `<abbr>` within `<choice>`, scaled the polygons to the corresponding library images of ff. 15r, 15v and 16r, and spot-checked the resulting crops. The manuscript is absent by name from the public PP-OCRv6 Greek source inventory. Private pretraining exposure remains unverified. [Dresden crop receipt](benchmarks/dresden-greek-crop-check.json) · [SLUB digitisation](https://digital.slub-dresden.de/id345703170)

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
3. Stockhausen's CC BY-SA 4.0 Greek NFD checkpoint uses the same VGSL components, with four bidirectional LSTMs and a 122-class head. Its baseline-family normalization changes recognition substantially on EPARCHOS crops. Preserve that per-model transform and include it in the shared VGSL parity fixtures. Test HAFITH and AMIDDA in Python on Arabic lines outside their training mixture. HAFITH requires a SigLIP2-based encoder, and AMIDDA uses overlapping Arabic source collections. Keep the noncommercial AraMS HATFormer weights in the research comparison. Start a larger native port once it improves the intended hands enough to justify the extra runtime. [Greek NFD weights](https://zenodo.org/records/15837901) · [HAFITH](https://huggingface.co/mdnaseif/hafith) · [AMIDDA](https://huggingface.co/calfa-ai/amidda1.0Line4B) · [AraMS HATFormer](https://huggingface.co/Archatext/hatformer-arams28k)

## Batch processing and review

Use the folio worker's pinned scan, layout, and weight hashes for repeatable jobs. Keep a single queued unit per canvas and pipeline version. Persist PAGE XML, logical-order text, raw line predictions and confidence, and review decisions. Extend the queue to prioritize unreadable, missing and disputed lines at page and region level. Put DeepSeek or a local vision model behind that queue as an independent crop transcription pass. Keep the original reading, alternate reading and both engines' IDs and crop hashes for review. Measure added corrections and regressions before enabling automatic acceptance. Export accepted text with its witness and line anchors to scholarly TEI and link the appropriate normalized layer in the reader. [Existing folio worker and two-pass pilot](https://github.com/CrispStrobe/CrispFolio/pull/377)

On the earlier Munich development folio, DeepSeek review increased edits on the Qwen draft from 127 to 129 over 300 Hebrew letters. LightOnOCR 0.8B timed out on the local attempts, and LightOnOCR 4B returned four lines for twelve reference lines. A new VLM experiment should compare coverage and edit changes on disputed crops as well as CER. [Munich pilot results](https://github.com/CrispStrobe/CrispFolio/blob/e034947e8561b82e5130eb5388a843c946158ec7/docs/HEBREW_MANUSCRIPT_HTR.md)

The [Munich agent review](HEBREW_AGENT_REVIEW.md) records the same-crop comparison with Kraken and Tesseract, the CrispEmbed RTL audit, and the use of image-backed Sol and DeepSeek proposals on the 982 flagged lines.

Start the next VPS run with a small shard of each target hand. Measure pages per hour, retry rates, flagged lines per page and reviewer minutes before scaling. Run the existing worker in resumable shards under Screen and use OpenCode or Hermes for spot checks and log summaries. Keep the reviewed results and the batch worker's repeatable outputs as the inputs to import.

## First Colab run

The [Munich review packet](ANATOLI_HTR_REVIEW.md) defines the first handwritten Hebrew split and the PAGE review and export commands.

The same tool can freeze polygon crops for a publisher's PAGE files that lack baselines. `freeze --format path` keeps each original scan and annotation alongside the cropped images and writes paired `.gt.txt` files plus split manifests. The EPARCHOS check produced **2,158 annotated crops from 114 pages**, with 1,702 training, 228 validation, and 228 test lines. Use it to rehearse Greek training and evaluate the tooling. The base PP-OCRv6 training inventory includes EPARCHOS. [EPARCHOS crop receipt](benchmarks/eparchos-crop-bundle.json) · [Publisher release](https://zenodo.org/records/4095301)

Using Kraken 7.3 on the 228 EPARCHOS test crops, PP-OCRv6 small and medium recorded 36.58% and 28.14% CER. The Stockhausen NFD preview recorded 33.36% CER with its baseline-family transform. The reported Mac CPU test duration was 3m19s for small, 16m06s for medium, and 34s for the preview. On 61 Dresden lines, small and the preview recorded 46.06% and 42.21% CER. Keep the crop transform in the comparison manifest. These errors leave substantial scope for adaptation to the target hand and diplomatic policy. [EPARCHOS recognition check](benchmarks/eparchos-crop-bundle.json) · [Dresden recognition check](benchmarks/dresden-greek-crop-check.json)

Use an approved training bundle in a GPU runtime, starting with Kraken 7.3.0 and a pinned PP-OCRv6 small checkpoint. Start with one script and compare the unmodified checkpoint, the fine-tuned model and the strongest specialist on the same locked panel. Hebrew is the first target because CrispFolio has an active ingestion case and the native recognizer is close to Kraken on the development crops after external logical-order conversion. Qualifying a model for the reader requires a reviewed Anatoli training set and an independently reviewed test set. [Kraken recognition training](https://kraken.re/main/user_guide/training_recognition.html) · [Colab runtime versions](https://research.google.com/colaboratory/runtime-version-faq.html)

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

A Kraken 7.3 CPU check on the Mac and under Screen on the VPS trained one batch on two annotated EPARCHOS word crops and ran `ketos test` on the exported Safetensors using a third crop. Both runs completed training, export and reload. The Mac's PyTorch 2.7.1 lacks the default Muon optimizer, so both checks used explicit AdamW. The [Munich Colab pilot](HEBREW_AGENT_REVIEW.md#colab-fine-tune) tested adaptation on AI-assisted labels. A GPU run on reviewed target-hand data is the next training milestone.

## Greek Colab follow-up

Starting from the published PP-OCRv6 medium weights, the T4 run used 1,702 EPARCHOS training crops and 228 validation crops. It trained for two epochs with AdamW at 0.00005 and selected the checkpoint on validation. The same Kraken 7.3 recognition and scoring harness evaluated both checkpoints on the fixed crops below. Both models produced every expected line. [Run receipt](benchmarks/manuscript-colab-followup-greek.json)

| Evaluation set | Lines | Base NFD CER | Adapted NFD CER | Base NFC CER | Adapted NFC CER |
| --- | ---: | ---: | ---: | ---: | ---: |
| EPARCHOS test folios | 228 | 27.67% | 6.88% | 33.30% | 8.50% |
| Dresden SLUB A. 151 | 61 | 41.62% | 52.42% | 45.30% | 55.59% |

EPARCHOS is in the published training inventory of the base model. The improvement measures performance on supplied same-codex crops under the dataset's editorial policy. Dresden uses a separate manuscript and a diplomatic TEI reference aligned to its polygons. The adapted weights increased error on those crops. Compare mixed-hand training with another same-hand adaptation while keeping the Dresden and EPARCHOS test folios out of further training. [Training roadmap](../PLAN.md#manuscript-htr-training) · [Dresden reference receipt](benchmarks/dresden-greek-crop-check.json)

## Scoring uncropped manuscript pages

`tool/htr_page_score.py` scores the PAGE XML output of `tool/manuscript_htr.py` in reading order. Its reference JSON lists each page's worker `id`, PAGE XML, ALTO or UTF-8 diplomatic text `reference` path, `sha256`, training-exposure `split` and `scope` (`whole-page` or `annotated-text`). Run it on the primary PAGE reading or the pinned alternate from the worker report.

```sh
python3 tool/htr_page_score.py references.json prediction-dir --out primary.json
python3 tool/htr_page_score.py references.json prediction-dir --reading alternative --out alternate.json
```

It scores the full ordered text against the reference with NFC and NFD, including missing pages and extra text. It reports line counts for all formats, and approximate line-box correspondence and order inversions for references with geometry. Plain-text references use one line per transcription line. The report flags their geometry coverage as zero. [Dux 1520 full-page example](benchmarks/dux-1520-print-full-page.json) The two OCR passes over three uncropped Dresden scans found 66 lines for 61 reference lines. Sixty boxes matched, with no order inversions among them. Medium scored **37.74% NFC CER** and small **42.60%** against the annotated text. Model exposure to this manuscript is unverified. These results identify recognition as the larger error source on this sample and keep extra regions visible for review. [Uncropped run receipt](benchmarks/dresden-uncropped-page-score.json) · [Scholarly transcription](https://github.com/HTR-School-Vienna/2023--byzantine-greek/blob/c6d72fb1d28aa33bf67572f360c7d4c3dabcf11a/GroundTruth_Dresden_A_151_30.01.24.xml)

The four original format checks also ran from uncropped scans with the same automatic layout and both PP-OCRv6 models. Each row represents one page and its published annotation scope. The first three collections appear in the model training inventory. Pinkas pretraining exposure is unverified. [Four-script result receipt](benchmarks/htr-uncropped-four-script-smoke.json)

| Witness | Medium NFC CER | Small NFC CER | Reference / predicted lines |
| --- | ---: | ---: | ---: |
| Latin · Arras MS 861 | 10.19% | 11.86% | 71 / 70 |
| Greek · Add MS 6791 | 32.05% | 35.26% | 16 / 18 |
| Arabic · BULAC MS.ARA.1977 | 5.09% | 9.56% | 32 / 32 |
| Hebrew · Pinkas | 32.40% | 38.00% | 39 / 46 |

On the Arras development page, `--order=two-column-ltr` sorted the same 70 predictions by detected column starts. It reduced order inversions from 101 to zero and CER from 10.19% to 6.58%. One reference line still had no separate crop. Keep the existing reading order as the default and test the column alternative on independently reviewed multi-column folios before adopting it. [Column-order evidence](benchmarks/htr-uncropped-four-script-smoke.json)
