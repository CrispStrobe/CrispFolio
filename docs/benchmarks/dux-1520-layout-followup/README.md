# Dux 1520 layout restorations and join triage

[Download both TEI drafts and the review inventory](https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/36afc54b8bf13a230790481484ba275d5877db8b/audit/dux-1520-layout-followup/dux-1520-layout-followup-etexts.tar.gz). The audit contains text and receipts. Source institutions continue to host the facsimiles.

The revised pilot restores two image-checked Munich body lines at XXIIIr
and CXIIIr, scans 47 and 227. Each is placed before the existing first
body reference. The derived references `47.0` and `227.0` point to the
facsimiles because the original text has no body passage at those
positions. All 642 previously existing references still resolve. The
review copy now has 644 editable passages. The continuous draft has 31
blocks, with 644 source-linked segments and 12 page markers. The
[restoration receipt](restorations.json) pins the old OCR line ID and
reading, image digest, location, and checked diplomatic transcription.
The CLI imported both TEIs. A fresh browser on deployed CrispFolio opened
both restored references and confirmed their respective `.1` neighbors.

## Munich layout inventory

The reviewer examined all 54 geometry flags across the 246 published
Munich scan positions against the matching supplied PDF images.

| Image-confirmed role | Lines |
| --- | ---: |
| Prose body | 40 |
| Running title | 9 |
| Chapter heading | 1 |
| Numbered list row | 4 |

The [inventory](volume-layout-inventory.json) pairs every flag with the
existing first body reference, original OCR, coordinates, scan URL, and
image-check record. Two prose lines have a diplomatic restoration in
this pilot. The remaining 38 prose lines have verified placement and
candidate OCR for transcription review. The verified chapter heading
and four list entries need their own structure. The candidate-only
review cannot measure layout recall across unflagged pages and does not
constitute a new full-volume edition.

## CANINE evidence

The fixed triage rule prioritizes a CANINE addition when the source has
an explicit OCR division sign, or when the concatenated word is attested
in the interior of lines on at least two non-held-out Bamberg pages
and the two fragments are not both similarly attested. It uses no
model-score threshold fitted to the held-out decisions. Each candidate
stays visible with its reason and attestation counts. A reviewer still
has to check the image. No additional join was applied to the reading.

| Panel | Current v2 true / false / missed | CANINE true / false / missed | v2 plus priority true / false / missed |
| --- | ---: | ---: | ---: |
| 47 development boundaries | 23 / 0 / 5 | 28 / 2 / 0 | 27 / 0 / 1 |
| 33 agreed held-out boundaries | 10 / 0 / 4 | 14 / 2 / 0 | 10 / 0 / 4 |

Eight additional CANINE joins were prioritized across the full pilot.
The rule yielded no recall gain on the agreed held-out sample. It has a
useful review role and is insufficient for automatic acceptance.
[Join measurements](join-triage-summary.json)

## Replay

Use `pilot_restore.py PANEL restorations.json OUTPUT` with the original
pilot panel that contains the layout candidate ledger. Export the
result with `pilot_review.py --continuous` and give the two derivatives
their distinct layout-review and layout-reading edition IDs.
`pilot_layout_inventory.py` reconciles the complete Munich positional OCR
folder with the [image classification](volume-image-review.json). Pass
`--pack` and `--v2` together to bind the jump references to the original
packed edition. `pilot_join.py` replays the development and held-out
boundary comparisons and emits the same panel with review priorities.
The source attribution and NoC-NC 1.0 terms travel with the derivatives.
