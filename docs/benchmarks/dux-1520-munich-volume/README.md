# Munich 1520 layout-repaired volume

[Download the dual-layer CrispFolio pack](https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/2284056edc39f9729aaf358c3049138fdca9e711/authors/maimonides/dux-neutrorum/maimonides-dux-1520-munich-layout-repaired/normalization-v1/maimonides-dux-1520-munich-layout-repaired.folio.zip). [Download the dual-layer TEI](https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/2284056edc39f9729aaf358c3049138fdca9e711/authors/maimonides/dux-neutrorum/maimonides-dux-1520-munich-layout-repaired/normalization-v1/edition.tei.xml.gz).

This e-text is the Munich copy of *Dux neutrorum* printed in Paris in 1520
and held by the Bayerische Staatsbibliothek, 2 A.hebr. 180. It contains
14,090 passages. The repair adds 42 image-reviewed prose lines and
three numbered rows, and verifies all 14,045 original passage references
and texts against the source pack. The full TEI has the same passages
and 245 page markers. The witness is a provisional OCR transcription
with targeted layout repairs.

The edition preserves line endings and abbreviation marks. The first
new lines on scans 18 and 81 use `18.00` and `81.00` so they can precede
the `.0` references established by the earlier review. On scan 230
the three restored list rows have separate number and citation metadata
at `230.0.25`, `230.0.26`, and `230.0.27`. Affected running-title
notes retain the original OCR in their provenance fields.

A comparison of Munich, Bamberg and Regensburg confirms the crossed q
and overbar in `Poſtꝗ̄` at `81.0`. The point after `creata` at `35.0`
is visible, and the raised strokes recur across copies. Their exact
punctuation remains unresolved. [Image comparison and source links](cross-copy-marks.json).
Facsimile links point to MDZ. The release includes e-text and textual
evidence under No Copyright – Non-Commercial Use Only 1.0.

## Review a passage

See [Diplomatic and normalized Latin](normalization.md) for the reader toggle and the normalization register.

Open the `.folio.zip` in CrispFolio using **Open files**. For the CLI,
import the same archive and read a source or restored reference.

```sh
folio import maimonides-dux-1520-munich-layout-repaired.folio.zip
folio read maimonides-dux-1520-munich-layout-repaired 81.0 --json
```

The [verification receipt](verification.json) records the source-pack
comparison, CLI and MCP reads, and a live import and proofread session
in deployed CrispFolio. The native pack retains line metadata and
provenance. The portable TEI was checked against every native passage.

## Replay the layout review

Use `pilot_layout_inventory.py --consecutive` with the positional OCR
folder, the earlier image classifications, original pack and v2
boundary map. It searches consecutive lines above the first packed
body line. Across 246 scans it found eight additional candidates beyond
the original 54. Image review classified four as running headings,
two as prose and two as numbered rows. The third numbered row was in
the original inventory. The [candidate record](consecutive-layout-review.json)
stores the source positions and image digests. A separately annotated
sample will be needed to estimate volume-wide layout recall or CER.

Build the native pack with the checked
[restoration manifest](restorations.json) and the original Munich pack.

```sh
dart run tool/dux_1520/restore_volume.dart \
  maimonides-dux-1520-munich.folio.gz \
  docs/benchmarks/dux-1520-munich-volume/restorations.json \
  maimonides-dux-1520-munich-layout-repaired.folio
```
