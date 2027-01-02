# Diplomatic and normalized Latin

The layout-repaired Munich 1520 pack has two synchronized layers across
all 14,090 passages. The diplomatic `text` layer carries the printed
readings of the OCR draft and its reviewed repairs. The `edition`
layer regularizes long s and common ligatures, expands e caudata, and
applies a conservative [volume-specific register](normalization.tsv) of
whole-token expansions and selected spellings. Both layers share the
same line references and page markers.

At `23.46`, `aīam ſuā cupidam` reads `animam suam cupidam` in the
normalized layer. At `23.45`, `vinoꝝ` expands to the print's
`vinorum`. At `81.0`, `Poſtꝗ̄` expands to `Postquam` after the
image comparison across Munich, Bamberg and Regensburg.

The layer is a provisional normalization of the 1520 print. It keeps
ambiguous contractions, unresolved OCR and physical line breaks
available for review. The normalized reading still has 13,908
abbreviation-mark findings under the mechanical screen. The count
includes signs that need contextual or visual adjudication. There is
no independent whole-volume CER measurement.

Use **Edition text** in the reader options to switch between readings.
The native pack carries both layers. The portable TEI encodes spelling
changes as `orig/reg` and abbreviation expansions as `abbr/expan`.
The change ledger records each affected token, its source reference,
both forms and the rule used.

```sh
folio diplomatic maimonides-dux-1520-munich-layout-repaired --ref=23.46 --summary=yes
folio export maimonides-dux-1520-munich-layout-repaired --edition=yes --out=normalized.txt
```

The `diplomatic_sync` MCP tool returns both readings and their offset
mapping. [Verification receipt](normalization-verification.json).

## Replay

Use the original layout-repaired diplomatic pack from the
[initial release](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/de0008f92414e4a9fc438cd5949863b2fd1650af/authors/maimonides/dux-neutrorum/maimonides-dux-1520-munich-layout-repaired).

```sh
dart run tool/dux_1520/normalize_volume.dart \
  SOURCE.folio d674e7c3ebc2d05f60777949c620325ff374f124c243f8208882cd0992e41451 \
  docs/benchmarks/dux-1520-munich-volume/normalization.tsv \
  LAYERED.folio normalization-changes.jsonl
folio import LAYERED.folio
folio export maimonides-dux-1520-munich-layout-repaired --format=tei-ms --out=edition.raw.tei.xml
python3 tool/dux_1520/normalize_tei_choices.py \
  edition.raw.tei.xml normalization-changes.jsonl edition.tei.xml
```
