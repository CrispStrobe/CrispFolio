# Greek commentary print checks (VN-01, VN-09, VN-11)

## What changed in Alexander

The two pinned VN Greek witnesses of Alexander of Aphrodisias on *De sensu*
differ at **one breathing in the entire TEI body**, including its markup.
[Wendland, p. 44 line 7](https://archive.org/details/p1commentariainari03bero/page/44/mode/1up)
shows **αὑτοῖς** with rough breathing, as in the paired release
(`section-93410`, lemma 17). Compare the same type in καθ᾽ αὑτὴν on
line 3 and the smooth breathing of ἐν immediately before αὑτοῖς.
First1K and the earlier VN mirror read αὐτοῖς. The new reader witness
therefore follows the printed reading at the changed point. The earlier
edition stays independently identifiable. This targeted check is separate
from the eight samples below.

## Image-first comparison, 29 December 2026

The [sample file](../tool/vn_greek_print_samples.json) records eight
AI readings made directly from enlarged images of Greek print, before
collation with the digital witnesses. It retains the original draft and
lists subsequent image checks by line and token. These are comparison
fixtures. They contain transcription mistakes and must stay out of reader
offers, training sets and reference translations.

| Historical Greek print | Printed pages | Digital witness | Sample words | First-pass differences, polytonic | First-pass differences, marks removed | Polytonic differences after checking images again |
|---|---|---|---:|---:|---:|---:|
| Proclus, *In Cratylum*, Pasquali 1908 | 9, 31, 60, 81 | VN Greek | 648 | 7 | 5 | 0 |
| Alexander, *De sensu*, Wendland 1901 | 2, 24, 53, 109 | VN Greek, paired release | 828 | 2 | 1 | 0 |
| Same Alexander sample | Same | VN Greek, earlier release | 828 | 2 | 1 | 0 |
| Same Alexander sample | Same | First1K Greek | 828 | 10 | 4 | 8 |

Each count is a minimum number of unit-cost word edits over fixed spans,
summed over the four pages of that work. There are **1,476 distinct sample
word positions**. All nine initial disagreements with VN led to magnified
image checks. These support the VN readings in the sampled passages. For
example, Pasquali 60.19–20 has μετα- at the line break and διώκων below.
The first pass expanded it incorrectly. The rechecks were informed by the
comparison and cannot serve as independent accuracy estimates. The small
convenience sample, shared historical print and exact endpoint requirement
also limit generalization. First1K differences include word segmentation
and diacritics. None of the counts measures translation quality.

## Sources and scope

- [Pasquali, Leipzig 1908](https://archive.org/details/proclidiadochii00pasqgoog),
  [editor dates 1885–1952](https://www.treccani.it/enciclopedia/giorgio-pasquali/).
  The pinned VN Greek transcription carries CC BY 4.0. This check uses
  no English composite or Dodds Greek material.
- [Wendland, Berlin 1901](https://archive.org/details/p1commentariainari03bero),
  [editor dates 1864–1915](https://personen.niedersaechsische-bibliographie.de/person/1043253661/).
  The item metadata gives the series date 1882. PDF page 7 gives the
  actual volume title, editor and year MCMI. The
  [First1K transcription](https://github.com/OpenGreekAndLatin/First1KGreek/blob/7d1ceb0a8849a07f79705836bd573917432bd173/data/tlg0732/tlg007/tlg0732.tlg007.1st1K-grc1.xml)
  by the University of Leipzig and Digital Divide Data and both VN
  derivatives stay CC BY-SA 4.0, Tier B. The two VN editions share this
  lineage. First1K is a baseline for corrections, not independent evidence
  for its own derivatives.

The new sample readings use only ancient Greek body text from historical
print. The repository receives no PDF, scan image, OCR output, apparatus
or digital edition payload. There is no change in rights or tier and no
claim of a new complete Tier A witness.

## Reproduction

From the repository root, using Python and a private cache directory,

```sh
python tool/verify_vn_greek_print.py ../vn-print-cache --fetch
python tool/verify_vn_greek_print.py ../vn-print-cache
python -m unittest discover -s tool -p test_vn_greek_print.py -v
```

The first command checks byte counts and SHA-256 for four immutable TEIs
and both historical PDFs. The second runs offline. The verifier checks the
TEI licence targets, reads Greek paragraph text with inline markup while
excluding headings and notes, and compares against the
[receipt](../tool/vn_greek_print_report.json). It does not derive readings
from PDF text layers. To review a printed line, open the one-based PDF
page specified in the sample and compare the main text at high zoom.

The tokenizer uses NFD lowercase Greek letters, merges the two sigmas,
maps ϑ to θ and preserves combining marks including iota subscript for
the polytonic pass. Punctuation, elision marks and non-Greek citations
do not count. The second pass drops all combining marks. Both passes
use the same spans, fixed by unique mark-insensitive five-word anchors
at each end. Missing, reversed, repeated or overlapping anchors fail.
Offsets in the receipt are zero-based, end exclusive. VN section IDs
refer to the actual imported Greek witnesses.
