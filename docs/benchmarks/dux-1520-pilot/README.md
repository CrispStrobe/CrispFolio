# Dux 1520 held-out editioning pilot

Twelve typeset page groups were frozen before inference. Four are drawn
from each book. Bamberg scan numbers identify the groups. The PDF used
for image review identifies itself as the Munich copy, Bayerische
Staatsbibliothek **2 A.hebr. 180**, MDZ `bsb10140241`. Treat a PDF page as
a Munich locator and retain the other copies as distinct witnesses.
The [split](split.json) lists scan coordinates, image hashes, earlier training and
model-selection exclusions, and grouped aliases. Two Paris aliases
remain reserved by offset and were excluded from line consensus until
visually checked. Model training exposure before the recorded local
fine-tune remains unknown. [Munich source](https://www.digitale-sammlungen.de/en/view/bsb10140241)

## Sampled quality and editorial workload

Two independent image readers transcribed the first five body rows of
each page. Their provisional references are preserved separately.
The first reader used a different convention for long s and some
abbreviation signs. Exact NFC diplomatic comparison on the scorable
matched rows measured 9.92% CER for reviewer A (501 edits across 5,049
characters) and 3.31% for reviewer B (145 edits across 4,383 characters).
Folding long s gives 6.73% and 3.31%. Uncertain rows and two verified
layout omissions are recorded separately. These small, partly
differently encoded samples do not establish whole-page CER under 10%.

| Join comparison | v2 true / false / missed | CANINE true / false / missed |
| --- | ---: | ---: |
| Reviewer A | 14 / 1 / 7 | 20 / 7 / 1 |
| Reviewer B | 11 / 0 / 6 | 17 / 2 / 0 |
| 33 boundaries with an agreed label | 10 / 0 / 4 | 14 / 2 / 0 |

The body-to-body alignments found no glyph substitution with sufficient
agreement across independent recognizer families. The three MDZ runs
share the PP-OCRv6 recognizer family. Treating them as three independent
votes would overstate agreement. The character consensus arm therefore
retains the Munich text in this run. Eight scored reference rows contain
an expansion annotation, but none of those exact literal abbreviation
anchors survived the convention differences into the model input. This
sample supplies no valid held-out expansion accuracy estimate.

The hosted replay processed 642 source body lines, 630 same-page
boundaries and 108 expansion windows in 754.9 seconds on two Kaggle CPU
threads. The ByT5 model stayed resident. Its 12-window comparison with
the existing standalone invocation matched byte for byte. The
ByT5 expansion accounted for about 703 of the 755 seconds. The
editorial ledger queues 183 lines with one or more machine proposals,
including 111 boundary disagreements, 175 centre-line expansion edits,
and 8 centre-line unmarked edits. Another 153 edits fell outside the
centre line and were withheld. These are counts of proposals, not counts
of verified corrections or elapsed editor time.

Image inspection confirmed two Munich first-body lines recorded outside
MainZone at scans 47 and 227. An exploratory geometry check finds those
two candidates in these 12 pages. The editor sees them linked to the
first existing source passage, with the original OCR region and box.
The check is diagnostic on this panel and needs evaluation on other
folios before using it as a default layout rule.

[Reviewer A](reviewer-a.json) · [Reviewer B](reviewer-b.json) · [Scoring summaries](summary.json) · [Native receipt](native-receipt.json) · [Kaggle replay](https://www.kaggle.com/code/chr1s4/dux-heldout-editioning)

## Reproduction and reader workflow

[Download the pilot e-texts and review ledger](https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/a87fa78a97d1f1028b15cef70af1bec10000cff7/audit/dux-1520-heldout-v1/dux-1520-pilot-etexts.tar.gz). The dataset audit path contains the review and continuous TEI files, source credits, and benchmark receipts. All 12 uploaded files passed anonymous SHA-256 readback. The normal reader catalogue continues to use the registered witness editions.

1. Run `pilot.py prepare` on the frozen split, compressed Munich pack,
   matching v2 boundary map and archived witness OCR. The pack digest
   must match the v2 receipt. The command writes a model panel and an
   exact witness-line ledger. Use the pinned published source packs.
2. Run `salamanca_infer.py` with the pinned Q8_0 GGUFs, `--backend crispembed`
   and `--byt5-jsonl` on the resident CLI build. The
   [Kaggle entry point](kaggle_replay.py) stages immutable source and
   model inputs without the reference labels or facsimiles.
3. Run `pilot.py interpret` and `pilot.py layout` to assemble the review
   candidates and layout diagnostic. Run `pilot.py score` separately
   with each provisional reference. `pilot_reference.py` registers
   fresh first-line reads, including explicit layout omissions.
4. Run `pilot_review.py --continuous PANEL OUTPUT`. Open the review
   XML in CrispFolio and choose **Proofread & OCR correction**. The
   continuous XML renders the established v2 boundaries with original
   witness line links. The review XML retains all 642 source references,
   twelve page markers, low-certainty inline apparatus, and notes for
   joins or uncertain word anchors. Use the JSON ledger when applying
   cross-line changes. Keep the diplomatic witness intact.

On deployed GitHub Pages a fresh browser imported the real review TEI,
opened Munich `33.1`, saved `tū → tum` in the proofread editor, advanced to
`33.2`, and verified the edited `33.1` after reload. The CLI imported the
review and continuous files, retained 12 page markers in each export,
and found 144 low-certainty apparatus entries on 84 passages. See the
[editor receipt](editor-receipt.json) and [browser smoke](browser_smoke.mjs).
The test edit belonged to the temporary browser library. The published
review copy carries the unreviewed proposal.

The vision retry in `pilot_vision.py` sent image-only requests to the
existing provider. The configured account rejected the two models for
insufficient credits, so they supplied no whole-page reference. No
facsimiles are included in these receipts.
