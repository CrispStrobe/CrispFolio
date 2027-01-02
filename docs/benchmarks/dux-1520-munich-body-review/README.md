# Munich 1520 body-line review

[Download the editable TEI and text-only receipts](https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/669dca2c032e6f59d691e76089792bf3f85b352c/audit/dux-1520-munich-body-review-v1/dux-1520-munich-body-review-etexts.tar.gz).

This editable TEI extract covers the 38 remaining prose lines from the
[Munich layout inventory](../dux-1520-layout-followup/volume-layout-inventory.json).
It adds `scan.0` in the extract and shows the original `scan.1` immediately
after it for context. The extract preserves page markers and source
links. The [earlier pilot extract](../dux-1520-layout-followup/README.md)
contains the restorations at `47.0` and `227.0`.

The readings are provisional transcriptions by agents working from the
images. A second agent read the first batch of 13 lines, and the extract
uses that diplomatic read. The two unresolved marks on scans 35 and 81
are identified in both the TEI notes and the JSON ledger. The extract
keeps long s, abbreviation marks, and line fragments. Original
OCR, source line IDs, bounding boxes, and image digests accompany each
decision. The source text is the 1520 print held at Bayerische
Staatsbibliothek, 2 A.hebr. 180, digitized by MDZ under NoC-NC 1.0.
The archive contains e-text and receipts. Scan URLs point to the source
institution.

The earlier geometry pass found only the line immediately before
the first packed reference. On [scan 18](https://www.digitale-sammlungen.de/de/view/bsb10140241?page=18)
and [scan 81](https://www.digitale-sammlungen.de/de/view/bsb10140241?page=81),
a second prose line sits above the candidate. Their
[separate image-confirmed records](additional-omissions.json) preserve
the exact source positions and OCR for the next layout pass. The
`.0` extracts on those two pages start at the reviewed line. Layout
recall across the volume and transcription accuracy still require
a separately annotated sample.

The CLI resolved all 76 passages and the copied neighbors matched the
original pack after NFC normalization. The deployed reader imported the
TEI, opened restored references on three scans, and saved an edit at
`4.0` in a fresh browser profile. See the [verification receipt](verification.json).

## Import and replay

Import the TEI using **Open files** in the reader, or use the CLI.

```sh
folio import maimonides-dux-1520-munich-body-review.xml
folio read maimonides-dux-1520-munich-body-review 81.0 --json
```

Generate the export with the pinned Munich positional OCR folder,
original `.folio.gz` pack, and v2 boundaries JSON. The exporter
checks the reviewed OCR, geometry, and first packed reference before
assigning a derived reference.

```sh
python3 tool/dux_1520/munich_body_review.py \
  docs/benchmarks/dux-1520-layout-followup/volume-layout-inventory.json \
  docs/benchmarks/dux-1520-munich-body-review/transcriptions.json \
  MUNICH_RAW MUNICH_PACK V2_BOUNDARIES OUT
```

The crop digests in [transcriptions.json](transcriptions.json) use
one-based scan numbers from the supplied Munich PDF. The rendering
command was `pdftoppm -f SCAN -l SCAN -scale-to 2300 -y 50 -H 550 -jpeg -singlefile PDF PREFIX`.
MDZ retains the source images.
