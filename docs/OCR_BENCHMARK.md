# Comparing OCR with reference pages

Use one UTF-8 text file per page under `refs/`, then one directory per recognizer with the same filenames. Keep page numbers, running heads, footnotes, catchwords and punctuation in diplomatic order. Each nonblank physical line should occupy its own line. Use the same images, crops and orientation for all engines. Record engine versions, model hashes, decoding parameters and image checksums alongside the score. Freeze references independently before inspecting OCR, and keep tuning pages separate from held-out pages.

```sh
python3 tool/ocr_benchmark.py panel/refs panel/draft panel/reviewed panel/browser \
  --footnotes panel/footnotes.json --output panel/results.json
```

The optional footnote JSON maps reference file stems to inclusive ranges of **nonblank lines**, indexed from one. For instance, `{"page2":[[5,8],[21,23]]}` labels two notes on page2.txt. Include continued notes even if the opening marker occurs on another page. Each prediction directory needs a distinct name. Missing pages fail the run. Empty predictions count as complete losses. Extra files outside the reference panel are ignored. The report includes SHA-256 digests of the text after UTF-8 decoding and universal newline conversion.

## Reading the metrics

* CER and WER divide summed Levenshtein edits by summed reference characters or whitespace-separated words. As in `historical_audit.py`, scores use NFC, collapse whitespace and standardize line-end ⸗, =, ¬ and - to -. Diacritics count. WER is segmentation-dependent, especially for scripts without word spaces.
* Folded CER merges ſ and s only for that comparison. Raw long-s counts help flag normalization but cannot prove correct placement.
* Greek and punctuation CER compare the respective projected character sequences. Greek includes alphabetic characters named GREEK by Unicode. Punctuation includes Unicode P categories. Position changes relative to other characters can disappear under projection. A zero denominator produces JSON null.
* For review, reference lines pair greedily with at most one candidate each, preferring lower edit distance relative to the longer line, then proximity. The cutoff is 30% after long-s folding. The count outside the longest increasing subsequence estimates how many paired lines moved. The alignment section records one-based pairs and unmatched reference lines. Review flagged lines against the image. Splits, joins, damage and repeated text can look like omissions or reordering.
* Footnote CER scores each labelled line against its matched line, charging the full length for missing lines. It ignores unassigned extra lines and note order. Consult whole-page CER and the alignment as well.

## Drey 1819, Bern eight-page panel

The panel covers pages 96, 99, 206, 207, 216, 217, 226 and 227. The edition report describes these reference pages as independently transcribed and subsequently incorporated into the edited edition. That makes edited agreement an incorporation check. The panel contains 13,192 reference characters, 2,016 words, 258 lines, 497 long ſ and 423 punctuation marks. It contains no Greek letters. It cannot establish volume-wide accuracy.

From the repository root, set `panel` to the unified edition's `benchmark` directory and place the two Tesseract runs under `build/panel/`. The following note ranges follow the edition's block labels, including continued notes on 99 and 216.

```sh
echo '{"96":[[19,33]],"99":[[2,12],[25,32]],"206":[[5,19]],"216":[[2,6]],"226":[[9,36]]}' > build/panel/footnotes.json
python3 tool/ocr_benchmark.py "$panel/refs" "$panel/initial" "$panel/reviewed" "$panel/edited" \
  build/panel/frk build/panel/Fraktur --footnotes build/panel/footnotes.json \
  --output build/panel/benchmark.json
```

| Run | CER | WER | Folded CER | Punctuation CER | Note CER | Unmatched lines | ſ count |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Initial | 1.64% | 5.65% | 1.57% | 4.96% | 6.53% | 6 | 490 |
| Reviewed | 0.99% | 4.27% | 0.93% | 4.26% | 1.10% | 2 | 496 |
| Tesseract frk | 3.15% | 16.37% | 3.15% | 37.12% | 3.21% | 8 | 488 |
| Tesseract Fraktur | 3.30% | 17.11% | 3.29% | 30.02% | 3.64% | 5 | 491 |

No paired lines were flagged as reordered. Of the 82 labelled note lines, four were unmatched in the initial run and none in the other three. This panel suggests checking punctuation closely when reviewing the Tesseract output. The [browser smoke test](WEB_OCR.md) exercises additional scripts on synthetic text. Use independently transcribed historical scans for accuracy estimates in those scripts.

## Reproducing the two local Drey runs

The 2026-12-27 comparison used Homebrew Tesseract 5.5.2 on the Bern PNGs at their original resolution, default segmentation, one CPU thread. The SHA-256 values of the installed language files were `7cd1b541e9d3884b9546a7d292c4f349cdb45ff646b4b43166dfc5099a8ad1a1` for `frk` (identical to the browser’s pinned `deu_latf` weights) and `ac985c3020e42986f8a19e07f1c1b501d47ed7d8e96de69f685bb907aa8db55c` for `script/Fraktur`. Browser resizing and segmentation can change the result. Set `DREY` to the local directory containing `scans/` and `benchmark/`.

```sh
mkdir -p build/panel/frk build/panel/Fraktur
for lang in frk script/Fraktur; do
  for p in 96 99 206 207 216 217 226 227; do
    OMP_THREAD_LIMIT=1 nice -n 19 tesseract "$DREY/scans/$p.png" "build/panel/${lang##*/}/$p" -l "$lang"
  done
done
python3 tool/ocr_benchmark.py "$DREY/benchmark/refs" "$DREY/benchmark/initial" \
  "$DREY/benchmark/reviewed" build/panel/frk build/panel/Fraktur \
  --footnotes tool/drey_notes.json --output build/panel/benchmark.json
```

## Browser and native replay on the same scans

The local release-mode Wasm build imported the eight Bern PNGs through the normal file chooser in Chromium. With German Fraktur enabled it produced 259 lines in about 19 seconds from starting OCR to the proofreader. Exporting OCR JSON kept the scan digests, original geometry and both diplomatic and edited text. The native run reused these boxes with one persistent ARM64 CPU session. It tests line recognition only. The two paths use different weights, segmentation procedures and machine loads, so the timings are unsuitable for a direct speed comparison.

| Engine | CER | WER | Punctuation error | Footnote CER |
| --- | ---: | ---: | ---: | ---: |
| Browser Tesseract.js 7.0.0, fast deu_latf | 3.19% | 16.37% | 37.59% | 3.36% |
| CrispEmbed 2fb321e1, best deu_latf FP16 GGUF | 3.59% | 18.70% | 36.64% | 3.77% |

The native file had SHA-256 `44286d49255fef5b5300a1b72ed4900b8ec5bebc511418511edf90da62975907`. See [model preparation](LOCAL_OCR.md). Use a new output folder and the original rendered images with filenames matching those in the export. Set `CRISPEMBED_LIBRARY` to the compiled library.

```sh
dart packages/folio_tools/tool/replay_ocr.dart export.ocr.json "$DREY/scans" \
  /models/lines/deu_latf.gguf build/panel/native
python3 tool/ocr_benchmark.py "$DREY/benchmark/refs" build/panel/native \
  --footnotes tool/drey_notes.json --output build/panel/native-results.json
```

On an exploratory subset (96, 206, 216 and 226), browser upscaling before recognition increased CER from 2.85% to 3.05% at 1.5× and 3.09% at 2×. The default keeps original resolution for these scans.

## Reproducing a native full-page run

Use the original PNGs named to match the reference stems and set `CRISPEMBED_LIBRARY` to the compiled library. The runner enumerates reference filenames without reading their text. It uses one worker and one CPU thread across the panel. Install the weights as described in [Local OCR](LOCAL_OCR.md). The last layout argument is optional.

```sh
export CRISPEMBED_PADDLEOCR_VL_MMAP=1
nice -n 19 dart packages/folio_tools/tool/benchmark_page_ocr.dart \
  "$DREY/benchmark/refs" "$DREY/scans" /models/paddleocr-vl-1.8-f16.gguf \
  build/panel/paddle /models/layout-heron-f32.gguf
python3 tool/ocr_benchmark.py "$DREY/benchmark/refs" build/panel/paddle \
  --reflowed paddle --footnotes tool/drey_notes.json --layout-lines browser.ocr.json \
  --output build/panel/paddle-results.json
```

Use a separate directory for each configuration. Repeat the first command to resume. Each completed page has a text file and a JSON receipt with scan, weights, library and text digests, the engine output and elapsed milliseconds. Timing excludes hashing and includes model startup on the first page. Preserve empty outputs in the comparison. Omit `--layout-lines` for text-only scoring.

The optional layout comparison takes the OCR JSON exported from the browser line edition of the same scans. It checks matching image digests and dimensions. Each observed line is counted once if its centre lies inside a detection. The highest scoring enclosing detection supplies its candidate label. Footnotes use reference lines aligned with the browser text. Coverage measures how often a region encloses observed text. One large region can score high even if it merges paragraphs or confuses the body with notes.

On the eight Bern pages, Heron F32 at threshold 0.5 produced 116 boxes. Suppressing lower-scored boxes sharing a label with at least 0.85 intersection over union left 59. Regions covered 257 of 259 browser line centres. Of 82 matched note lines, 58 were labelled list items, 16 text and eight footnotes. Keep region labels as suggestions. The diplomatic line order remains the recognizer’s.

## Full-page recognition on the Bern panel

The two models below each processed the same eight scans through the native RGB API in CrispEmbed `2fb321e1`. The private Kaggle CPU run used one recognition thread, one persistent context per model, default prompts and no layout model. Times measure the recognition call after initialization. The scan, library, weight and prediction digests were checked for all 16 outputs. These timings apply only to that Linux CPU worker.

| Model | CER | WER | CER folding ſ to s | Punctuation error | Median seconds/page |
| --- | ---: | ---: | ---: | ---: | ---: |
| PaddleOCR-VL 1.8 F16 | 6.40% | 27.53% | 2.68% | 14.89% | 177 |
| MiniCPM-OCR 1.0 Q8_0 | 7.20% | 31.75% | 4.39% | 20.57% | 240 |

Both outputs contained zero of the 497 reference ſ characters. PaddleOCR also transcribed the Google digitization credit on six pages. The credit is visible on the scan of page 96 and excluded from the reference. The scores include those extra words. For diplomatic work on this edition, start with the Fraktur line recognizer. PaddleOCR may help check punctuation during review.

Both models joined physical lines into paragraphs. Use `--reflowed NAME` for each such run, where NAME is the last component of the prediction directory. This keeps whole-page metrics and sets alignment and footnote CER to null. The independent layout comparison can still use browser line boxes. Without this option, the line matcher marked all 82 note lines unmatched even though the models transcribed note text.

## Reviewing a full-page reading against physical lines

On desktop, configure the Fraktur line model with its segmenter as the first recognizer and PaddleOCR-VL as the comparison model. Select **Compare two recognizers** during local scan import. The proofreader keeps the original boxes and text. It shows an estimated excerpt from the second reading, with changes highlighted. The page annotation retains the full secondary transcript.

**Use punctuation as draft** is available only on an unchanged line when the two readings agree outside a small set of punctuation marks, allowing ſ and s to match. The draft keeps the first model’s letters, spaces and hyphens. Check the image before saving, particularly near line endings. Large or unrelated comparisons can remain unaligned.

For saved browser OCR exports or the native replay tool’s `run.json`, use the page runner’s prediction directory. The report checks scan and prediction digests and writes suggestions without changing the source files.

```sh
dart packages/folio_tools/tool/compare_page_ocr.dart browser.ocr.json build/panel/paddle > review.json
```

On the eight Bern pages, applying every proposed punctuation change in memory reduced browser CER from 3.19% to 3.06% and native replay CER from 3.59% to 3.52%. Of 18 browser suggestions, 16 reduced edit distance and two left it unchanged. Of 12 native suggestions, ten reduced edit distance and two left it unchanged. Both trials preserved every original ſ. These are exploratory results on the same panel used to develop the comparison.

## Drey 1819 validation on 50 other pages

The sample was fixed before recognition. It excludes the original eight Bern pages. Each consecutive group of 51 numbered pages contributes ten, including the three with the most note lines and both Greek-bearing pages where applicable. Remaining slots use ascending SHA-256 of UTF-8 `drey28-<page>`. The references are from the existing edited diplomatic transcription, which used other OCR models and editorial review. The scores measure agreement with that edition. Independent human transcripts are still needed to estimate absolute accuracy.

The 50 pages have 83,117 normalized characters, 1,619 nonblank lines, 394 note lines on 35 pages and 3,079 long ſ characters. Page numbers count as line one. The two line recognizers share the 1,670 boxes from Tesseract.js 7 under Node on Kaggle CPU. The native run used the same CrispEmbed revision and German Fraktur weights as the eight-page trial. The native crops use four pixels of padding. These runs do not measure browser or Mac performance.

| Reading | CER | WER | Note CER | Count of ſ |
| --- | ---: | ---: | ---: | ---: |
| Tesseract.js, fast deu_latf | 8.96% | 35.50% | 13.74% | 2,924 |
| With all proposed punctuation | 8.91% | 35.22% | 13.69% | 2,924 |
| CrispEmbed, best deu_latf | 10.67% | 40.27% | 17.04% | 2,898 |
| With all proposed punctuation | 10.64% | 40.08% | 17.02% | 2,898 |
| PaddleOCR-VL 1.8 F16 | 5.20% | 26.12% | unavailable | 333 |

The two simulated revisions retained all original letters. Of 41 Wasm proposals, 39 reduced page edit distance, one was neutral and one increased it. Of 28 native proposals, 27 reduced distance and one increased it. Native pages 54 and 148 could not be aligned and remain unchanged in the totals. Four full-page outputs had a single invalid UTF-8 byte each (23, 178, 233 and 251). Each counts as one replacement character. Preserve the raw file when checking a receipt.

**Review decisions**

* On 125 both models proposed a period in “Wiſſenſchaft, Künſte”. Keep the comma. On 28 deleting the mark after “wandeln” was neutral by edit distance. The scan calls for a period. Check each suggestion against the image.
* On 148 automatic segmentation reversed lines in a note. The order warning identifies the jump at OCR line 14. Tesseract single-block mode helped on that page but raised overall Wasm CER to 10.84% and native CER to 12.84%. Keep automatic segmentation as the starting point.
* The edited Greek readings are ευσεβεια (7) and βιβλια νοθα (94). Both German-only models missed them. Adding grc to every page produced 700 Greek letters on 48 pages against 18 on two pages in the edition and raised Wasm CER to 9.54%. Greek-only crops and PaddleOCR also missed at least part of each reading. Review both passages on the scan.

To evaluate a review JSON, supply the matching original line export. Keep the references and note ranges separate from the recognizers. The tool measures each proposal against the unchanged page, then scores all proposals together, including pages that could not be aligned.

```sh
python3 tool/score_ocr_review.py refs/ lines.json review.json --footnotes notes.json > scores.json
```
