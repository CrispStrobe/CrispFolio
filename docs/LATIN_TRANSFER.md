# Testing Latin alternatives across works

Keep Folio’s existing first choice. In the word panel, **More readings**
now includes additional Whitaker’s WORDS analyses from the shared engine.
For example, opening *aliquod* can reveal *aliqui* alongside the existing
headword. The reader keeps these additions out of sentence ranking, dictionary
order, stored choices and macron previews. An explicit edition lemma, word
class or analysis constrains the panel. The extra list is for unannotated or
estimated tokens.

## Ranking test

The [plan](../PLAN.md) fixed the baseline at `af6e6709` before scoring.
For each sentence, the reader used the normal offline order followed by
CrispNLP ranking on aligned words. Misaligned sentences retained offline
order. We scored the folded lemma and the complete set of tracked grammatical
features in one reading, using the [existing definition](LATIN_AUTHORS.md).
This metric does not score part of speech, dictionary sense or vowel length.

* **Shared first** tries the first shared dictionary form where available.
* **Model restricted** tries the first compatible shared form only when the
  model predicts a class missing from a nonempty reader list and all matching
  shared forms agree on one folded lemma. Auxiliary verbs count as verbs,
  determiners accept adjectives or pronouns and adjectives accept participles.

A gain corrects an incorrect first reading. A loss displaces a correct one.
Both policies failed the predeclared requirement of an improvement on
every sample with zero losses.

| Sample | Scored words | Reader correct | Shared first gains / losses | Model restricted gains / losses |
| --- | ---: | ---: | ---: | ---: |
| Querolus | 7,509 | 3,935 | 485 / 550 | 2 / 3 |
| Sabellicus | 6,401 | 3,201 | 488 / 649 | 1 / 7 |
| Ennius, tragedy | 1,421 | 585 | 117 / 136 | 0 / 0 |
| Ennius, Annales | 2,084 | 942 | 162 / 256 | 0 / 2 |
| Total | 17,415 | 8,663 | 1,252 / 1,591 | 3 / 12 |

## What transfers

The six development files had 455 unresolved tokens representing 153
distinct combinations of folded spelling, folded lemma, reference word
class and tracked features. Twenty combinations recurred across 65 tokens
in the four samples. The other 133 did not recur. No word-class discrepancy
recurred under this definition.

The shared dictionary included a matching candidate for all 65 repeated
tokens. The model-restricted rule selected none of those matches. This is
why we offer alternatives separately. An additional possible reading
provides no evidence that it is the intended reading in a particular sentence.

## Extra readings and ambiguity

The additional-readings filter supplied a matching candidate for all 455
development cases. On the four evaluation samples it recovered 127 more
strict matches, including all 65 recurrences. The reader alone had 50
matches absent from the shared engine. Source annotations were withheld
for this comparison.

| Candidate source | Cumulative strict matches out of 17,415 |
| --- | ---: |
| Reader with existing fallback | 12,135 |
| Including grouped gender options | 13,172 |
| Including additional shared readings | 13,299 |

This added 9,559 candidate bundles across 5,006 words before display
grouping. A single reference analysis cannot establish which of the
other possibilities are valid in another context. The high number of
alternatives is a cost for readers. They stay collapsed by default.
None are used for first-choice ranking or to alter the book.

## Reproduction and limits

Use the [screened author inputs](LATIN_AUTHORS.md#reproduce) and the filtered
Ennius [tragedy](LATIN_CANDIDATES.md) and [Annales](LATIN_GENDER.md) files.
These samples exclude earlier material under the linked screens and have
been used for previous evaluations. Prior exposure in model training is
possible. They provide a transfer check outside the six development files.
Keep texts, annotations and model output local under the terms documented
in those source notes. Only [aggregate scores](benchmarks/latin-transfer.json)
and digests are retained.

With the pinned runtime built and the Latin v3 model available, run

```sh
python3 tool/latin_transfer.py "$AUTHORS" "$UD214" "$GOLD" "$CIRCSE214" \
  "$CIRCSE218" "$VULGATE" "$work/filtered.conllu" "$work/annales.conllu" \
  "$MODEL" > "$work/transfer.json"
diff -u docs/benchmarks/latin-transfer.json "$work/transfer.json"
```

The runner checks the source, runtime and model digests. It sends only
space-separated words to the model. The scorer checks identical text,
token count, surfaces and UTF-8 ranges. A reference label is used for
scoring only.
