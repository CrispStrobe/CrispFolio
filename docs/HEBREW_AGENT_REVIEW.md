# Munich manuscript review and recognition

The Munich campaign covers Anatoli's Hebrew translations of Averroes's commentaries. It starts with 25 development folios from BSB Cod. hebr. 106. Five further folios from the same codex and six from Cod. hebr. 64 are reserved for testing. The campaign follows the pinned images and folio splits in the [review packet](ANATOLI_HTR_REVIEW.md).

## What we measured

The following comparisons use the same twelve line crops from f. 32v. The development reference was prepared with AI assistance, and the score preserves punctuation and abbreviation marks under NFC and collapses whitespace. Twelve lines from one folio cannot establish the expected error rate on the manuscript.

| Recognizer | Character edits of 355 | CER |
| --- | ---: | ---: |
| Kraken PP-OCRv6 small | 42 | 11.83% |
| Kraken PP-OCRv6 medium | 41 | 11.55% |
| CrispEmbed PP-OCRv6 small, raw visual order | 292 | 82.25% |
| CrispEmbed PP-OCRv6 small, external Python BiDi conversion | 43 | 12.11% |
| Tesseract Hebrew, single-line mode | 274 | 77.18% |
| Sol low, image only | 6 | 1.69% |
| DeepSeek, with both Kraken readings as hints | 43 | 12.11% |

Luna abstained on all twelve lines. The image-only DeepSeek request failed to return the required line schema. Using the reference to choose between the two Kraken readings on every line would yield 10.70% CER. That retrospective result puts a bound on what selecting between those two sets of readings could achieve on these crops. The next comparison needs better recognition, better crops, or both.

## Review passes

Drey's 1819 Fraktur pipeline already uses a Qwen vision draft, a scan-grounded DeepSeek revision, structural checks, and resumable per-page output. For the Munich manuscripts we kept the detected line geometry and sent numbered polygon crops to the reviewer in batches of eight. Each review record pins the source image, draft report, contact sheet, model, and exact line IDs. A malformed response can be retried without redoing completed batches. [Historical OCR workflow](HISTORICAL_OCR_BATCH.md)

```sh
python3 tool/htr_review_assist.py "$campaign" \
  --out "$review_dir/deepseek-proposals" --batch-size 8 --workers 4
```

Sol and DeepSeek proposed readings for all 982 flagged lines. DeepSeek returned 133 batches and marked 303 lines unclear. For the exploratory training set, we required readable Sol text to agree exactly after NFC and whitespace folding with either a readable DeepSeek proposal or both Kraken readings. We filtered short fragments by crop span and character count. This yielded 401 lines from 20 training folios and 85 from five disjoint validation folios. Of these 486 selected items, 160 readings differed from the primary Kraken reading. These are experimental labels. The scholarly review ledger remains pending.

The independently prompted Sol reading of f. 49r supplies a provisional comparison for the fine-tuning experiment. It contains 57 main-text lines from a full scan, excluding folio labels and marginalia. Native geometry was matched to the physical lines, with the three fragments at the start of the left column combined into one crop. This tests recognition on the same crops. An expert still needs to adjudicate the text, and a full-page evaluation needs independent layout and reading order references.

## Colab fine-tune

We trained PP-OCRv6 small for three epochs on the 401 selected crops with AdamW and a constant learning rate of 0.0001. The checkpoint was selected using the 85 validation crops. The Colab T4 run used Kraken 7.3. We pinned Safetensors 0.8.0 after the first run's dependency resolver installed 0.7.0, which Colab's Transformers 5.24.1 refused to load. The [run receipt](benchmarks/munich-agent-colab-pilot.json) records split counts, settings, weights, package versions, and both sets of scores.

| f. 49r lines | Base small | Tuned small |
| --- | ---: | ---: |
| All 57 | 13.45% (208 of 1,547) | 12.80% (198 of 1,547) |
| 40 without an uncertainty marker | 7.69% (80 of 1,040) | 6.54% (68 of 1,040) |
| 17 with an uncertainty marker | 25.25% (128 of 507) | 25.64% (130 of 507) |

Both checkpoints returned all 57 predictions. The tuned model matched 14 lines exactly, up from nine. The 17 marked lines account for 130 of the tuned model's 198 edits, including edits against uncertainty markers. Review these line images and their geometry first. Then add verified difficult examples from development folios to training. Keep f. 49r and the other test folios reserved for evaluation. This experiment supplies a modest improvement against a provisional single-folio reference. The full-folio score remains above 10%.

### Additional training

On a second Colab T4 run, we continued the selected small weights for eight epochs at a learning rate of 0.00003 with a fresh AdamW optimizer. We also fine-tuned the published medium weights for six epochs at 0.00008. Both runs used the same 401 training and 85 validation crops. The best validation epoch in each run was scored on the frozen f. 49r lines. [Follow-up receipt](benchmarks/manuscript-colab-followup-munich.json)

| Model | All 57 lines, strict NFC CER | 40 lines without an uncertainty marker |
| --- | ---: | ---: |
| Base small | 13.45% | 7.69% |
| Small after the first fine-tune | 12.80% | 6.54% |
| Small after continued training | 12.61% | 6.44% |
| Base medium | 12.93% | 6.44% |
| Medium after fine-tuning | 14.41% | 8.94% |

Continuing the small model removed three more edits on f. 49r. The adapted medium added 23 edits compared with base medium, despite achieving the highest accuracy on the agreement-filtered validation crops. The small continuation is the leading candidate on this provisional folio. The result supports improving the labels and crop geometry before spending more compute on this split.

## CrispEmbed and established pipelines

CrispEmbed's native recognition is close to Kraken on the development crops after external logical-order conversion. The native RTL BLLA entry point is in local CrispEmbed commit `c93179bbd`. Its regression checks preserve geometry and reverse column groups while retaining the top-to-bottom order within each group. On a bounded-resolution f. 39r scan the change reordered four detected groups without changing the 58 detected line geometries. Those groups still need comparison to the actual page regions.

CrispFolio's full-page call currently uses band crops. Its correction path requests baseline rectification, but the inspected CrispEmbed build lacks the optional rectifier symbol. The native PP-OCRv6 call returns visual-order UTF-8. Before qualifying the app path, wire the RTL ABI into the caller, port or expose baseline rectification, and verify logical text against Kraken for Hebrew and Arabic with punctuation, diacritics, digits, and embedded Latin.

Kraken and eScriptorium expose editable baselines, line regions, reading order, and separate recognition. eScriptorium can round-trip PAGE XML or ALTO with the images for review and training. Transkribus also offers editable segmentation, same-hand adaptation, and PAGE, ALTO, TEI, and text exports. The Sofer STAM Hebrew study reported 96.1% character accuracy after adaptation on one named manuscript, up from 83.2%. A public Transkribus 15th-century Sephardi model reports 2.96% validation CER. These are examples of adaptation to a specific hand under each study's reference rules. [eScriptorium export](https://escriptorium.readthedocs.io/en/latest/export/) · [Kraken recognition training](https://kraken.re/main/user_guide/training_recognition.html) · [Sofer STAM](https://www.cs.tau.ac.il/~nachumd/papers/SoferStam.pdf) · [Transkribus Sephardi model](https://www.transkribus.org/models/hebsefaradicsemicursive15) · [Transkribus medieval workflow](https://www.transkribus.org/medieval-manuscript-transcription)

For production, retain the pinned scan and PAGE XML with stable line IDs, baselines, polygons, reading order, recognizer hypotheses, and reviewer decisions per canvas. Generate diplomatic TEI and the normalized reader layer from accepted lines. Use a resumed queue of bounded shards on the VPS for bulk work, and use OpenCode and Hermes for spot checks and supervision. The batch reviewer calls the vision endpoint directly with image crops and a fixed schema. At the observed rate of 39 flagged lines per folio, 1,000 comparable pages would yield about 39,000 flags. Sample accepted lines as well as flags when tuning the review threshold. Track cost per page, omissions, and review time before expanding the queue. [OpenCode CLI](https://opencode.ai/docs/cli/) · [Hermes vision](https://hermesagent.com/docs/user-guide/features/vision)

Use the [four-script reference inventory](MANUSCRIPT_HTR_REFERENCES.md) to start with approved PAGE data for the target hand. Compare the base recognizer, a compatible specialist, and a same-hand fine-tune on identical locked crops. Require less than 10% strict CER on reviewed folios from each target hand and check whole-page recognition separately for omitted lines, split and merged lines, and reading-order errors. Report each transfer witness independently. Use Colab for GPU training and Kaggle for CPU jobs.
