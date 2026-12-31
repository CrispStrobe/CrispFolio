# Munich Anatoli review packet

The first campaign prepares Hebrew literary bookhand data for a small PP-OCRv6 fine-tune. Keep the two development examples outside the campaign, namely Cod. hebr. 106 f. 32v and Cod. hebr. 64 f. 129r. The Cod. hebr. 106 catalogue describes a collection of Averroes's commentaries translated by Anatoli. The selected canvases sample the codex around the active ingestion case. A reviewer should record changes of hand and check the inferred leaf labels against the scan. [Cod. hebr. 106 catalogue](https://opacplus.bsb-muenchen.de/title/BV040215341) · [Earlier two-witness pilot](https://github.com/CrispStrobe/CrispFolio/pull/377)

| Split | Witness | IIIF canvases | Pages | Review |
| --- | --- | --- | ---: | --- |
| Training | Cod. hebr. 106 | 73–92 | 20 | Correct the draft against the scan. |
| Validation | Cod. hebr. 106 | 95–99 | 5 | Correct the draft against the scan. Use this split for model selection. |
| Same-witness test | Cod. hebr. 106 | 103–107 | 5 | Transcribe independently from the scans. |
| Transfer test | Cod. hebr. 64 | 264–269 | 6 | Transcribe independently from the scans. Check for parallel text when reporting transfer. |

Each row is pinned to a distinct IIIF canvas and a downloaded image hash. Both source manifests mark their images as public domain. The working images request a height near 2,600 pixels. Use the scan receipt for the exact dimensions and download URLs. The transfer witness has an independently identified parallel passage starting at f. 129r. [Scan receipt](benchmarks/anatoli-review-scans.json) · [Cod. hebr. 106 manifest](https://api.digitale-sammlungen.de/iiif/presentation/v2/bsb00095513/manifest) · [Cod. hebr. 64 manifest](https://api.digitale-sammlungen.de/iiif/presentation/v2/bsb00095509/manifest) · [Cod. hebr. 64 f. 129r](https://www.digitale-sammlungen.de/en/view/bsb00095509?page=263)

On development f. 34r, the existing CrispEmbed BLLA build detected 62 lines in 13.9 seconds on two Mac CPU threads. Kraken detected 64 lines on the same scan and started with the right column when configured for Hebrew. The native build started with the left column. Keep the Kraken RTL layout for this review packet. Use f. 34r to qualify any native reading-order change, alongside glosses and marginalia. [Native layout probe](benchmarks/anatoli-review-scans.json)

The completed VPS batch produced 1,525 draft lines on the 25 development folios and flagged 982 lines for review. Kraken reported invalid geometry on f. 39r, including after two layout-size retries. For that page, CrispEmbed recovered 62 line polygons. We ordered the detected columns right-to-left and recorded the resulting PAGE layout as a pinned override before running both Kraken recognizers. Verify that page's columns and marginalia during review. [Batch receipt](benchmarks/anatoli-review-scans.json)

## Review the pages

- Upload the development images to eScriptorium, then import the matching draft PAGE XML with the XML/ZIP option. Give the imported transcription a draft name. Move or redraw baselines and line polygons where a model split, merged, or missed lines. Set both region and line reading order on Hebrew pages. [eScriptorium import](https://escriptorium.readthedocs.io/en/latest/import/) · [eScriptorium segmentation](https://escriptorium.readthedocs.io/en/latest/segment/)
- Give the testing scans to readers without draft transcriptions. Ask a second reader to check the diplomatic test text against the image and adjudicate contested readings. Record page and hand changes during review.
- Keep the manuscript's spelling, abbreviation marks, punctuation, and visible diacritics. Transcribe the text in logical Unicode order. Record uncertain readings and exclusions in the review notes. Keep normalized readings and supplied expansions in the separate reading text.
- Export the reviewed transcription as PAGE XML and unzip the export. Keep the original image names and checked baselines. The review manifest starts with pending status for every page. The `review` command matches the export to the scan by filename, checks the geometry, and pins the exact XML a reader approved. Changing the XML requires review of that version. [eScriptorium export](https://escriptorium.readthedocs.io/en/latest/export/)

```sh
python3 tool/htr_training_bundle.py review "$review_dir/review.json" munich-106-34r \
  --reviewer "reviewer name" --xml-dir "$review_dir/reader-export"
python3 tool/htr_training_bundle.py freeze "$review_dir/review.json" \
  --out "$review_dir/frozen"
```

Record multiple page IDs in one review command after checking them. The freezer accepts only the pages explicitly marked reviewed in its input manifest. It verifies both files' SHA-256 hashes, duplicate folios and canvases, and the PAGE filenames, dimensions, text, and line geometry. It keeps transfer witnesses out of the other splits.

## Train and evaluate

Use the frozen `train.txt` and `validation.txt` from the bundle root. Put those two manifests and their matching `pages/train` and `pages/validation` directories in the Colab runtime. Keep the test data on the evaluation machine until the model is selected. Use the same image geometry and `--base-dir R --normalization NFD` when comparing the original and fine-tuned checkpoints. [Training recipe](MANUSCRIPT_HTR_REFERENCES.md#first-colab-run)

```sh
ketos -d cuda:0 -s 42 train -f page --load small.safetensors \
  -t train.txt -e validation.txt --base-dir R --normalization NFD \
  --quit fixed --epochs 5 --batch-size 4 --optimizer AdamW --lrate 0.0001 --output run
```

On the evaluation machine, run `ketos test -f page` on `test.txt` and `transfer.txt` with both checkpoints. Also run the folio worker on the original scans and score line omissions, mergers, reading order, and corrections separately from the recognition error. The same package validator can build PAGE sets for Latin, Greek, and Arabic using their own witness splits and editorial policies.
