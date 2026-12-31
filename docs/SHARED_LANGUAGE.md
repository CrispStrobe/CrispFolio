# Latin analysis across CrispNLP, Folio and Office

The supplier lives in [CrispEmbed](https://github.com/CrispStrobe/CrispEmbed/tree/main/packages/crisp_language).
Folio and Office vendor version 0.2.1 for offline builds. The exact supplier
tree and per-file digests are recorded in
[UPSTREAM.json](../packages/crisp_language/UPSTREAM.json). From the supplier
package, run `python3 tool/sync.py PATH_TO_CLIENT` and repeat with `--check`.
Regenerate the 37,928 records and 373 inflection banks only at the supplier.
The [WORDS notice](../packages/crisp_language/tool/words_NOTICE.md) covers
the source data. Review the three table digests and notice in
`tool/licence_check.dart` on each update.

## Where the results appear

- Run `folio inspect la "creavit legit"` for all portable readings. The JSON
  analysis includes byte and UTF-16 ranges, citation forms, alternatives and
  grammatical evidence. The first verb is third-person singular perfect
  active indicative of *creo*. The second permits both present and perfect.
- The reader uses shared case and agreement rules and fills empty word,
  sentence, preview and dictionary queries with direct WORDS candidates.
  Existing ranked candidates, supplied analysis, biblical names, edition
  vocabulary, specialized metre and saved choices retain priority.
- In Office use `nlp latin` or `nlp inflect`. The Word dialog supports
  token review and explicit macron application in one undo step. Predicted
  vowel lengths are optional. Quantity coverage and stress are partial.
  A heavy syllable alone provides no evidence for a long vowel.
- Arabic, Persian, Greek and Hebrew prediction documents preserve token
  metadata. The tests for these four languages use fixtures. No new
  language-specific models or trained font are included.

## Competing readings

[The transfer test](LATIN_TRANSFER.md) found losses from both automatic
ranking policies. Word study now offers additional analyses in **More
readings** for unannotated or estimated words. This accounts for a further
455 development matches beyond the gender comparison below. Preferred
readings and dictionary queries stay unchanged.

## Reproducing the evaluation

With the browser runtime built in `build/crispnlp`, playwright-core available,
and the shared Chromium executable configured, run
`node tool/latin_parity.mjs PATH_TO_CRISP_AR PATH_TO_LATIN_V3_GGUF`.
The probe compares Genesis 1:1 across native and WASM predictions and
runs the same Dart analysis on the VM and compiled JavaScript in Chromium.
The actual model is pinned by SHA-256 in `tool/latin_predict.mjs`.

Run `dart tool/latin_candidate_gaps.dart --shared FILES...` on the ITTB,
LLCT, Perseus, PROIEL and UDante test files and the CIRCSE development
sample used for LAT-10. The command emits per-file hashes and aggregate
counts. This is diagnostic data used during development.

| Strict matching candidate | Tokens |
| --- | ---: |
| Both engines | 49,395 |
| Folio alone | 161 |
| Shared alone, Folio had no reading | 158 |
| Shared alone, Folio had another reading | 4,905 |
| Neither | 16,642 |
| Total | 71,261 |

A match requires the folded lemma and all compared features in a single
candidate. This metric ignores ranking and extra features. The fallback
therefore recovers 158 strict matches. The remaining competing readings are evaluated separately below.

## Gender alternatives in word study

Open *eius* and expand **More readings**. The genitive singular pronoun
can refer to any of three genders. The reader groups these alternatives
on one line. For common gender it permits masculine and feminine only.
A shared form must match the lemma, word class and every other supplied
feature of that candidate. The comparison tolerates an omitted positive
degree or pronoun subclass. Concrete gender, supplied grammar and saved
choices retain priority.

Running the same six files with `--shared` now reports `genderAlternatives`.
Across 6,619 affected tokens the study helper grouped 37,748 gender options
into 13,966 groups before display deduplication. No first choice changed.
The additional possibilities gave a strict match for 4,450 of the 4,905
tokens with competing readings. Of those, 2,716 lacked a gender, 1,215
had a gender conflict and 519 had multiple possible mismatch categories.

The total with a matching candidate rose from 49,714 to 54,164 of 71,261
(69.8% to 76.0%). This measures candidate availability in standalone
lookup. It gives no estimate of the precision of gender disambiguation
in context. Of the 455 remaining cases, 261 lack the matching lemma in Folio,
75 have that lemma under a different word class and 119 share the lemma
and class but differ in their inflectional analysis. The audit reports
these as `remaining` with the original mismatch reason. Validate each
category on independent sentences before changing the default ranking.

Of 1,450 single-field case conflicts, 493 had ablative/dative candidates
against accusative, 356 had ablative/nominative/vocative against accusative,
and 143 had accusative against ablative. This classifies observed patterns.
Inspect sentence context and annotation conventions before treating a
disagreement as a missing inflection.
