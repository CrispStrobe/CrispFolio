# Latin candidate coverage

A correct reading must exist before the ranker can choose it. On the six
development corpora the share of tagged words with a complete matching
candidate rose from **47,318 to 49,556 of 71,261** (66.4% to 69.5%).
The offline first-reading score rose from 31,312 to 32,929. These gains
measure more complete feature labels. They do not imply that the reader
learned thousands of new words or changed its ranking model.

## What changed

The WORDS generator now derives grammatical person for personal and
reflexive pronouns. It uses the paradigm and, for shared plural paradigm
5.3, the stem. The reader applies the resulting metadata after deriving
compound lemmas. Intensives retain the person of their personal base,
while *idem* can borrow endings from *is* without inheriting person.
The reader leaves unspecified number and gender alone.

A separate correction handles postposed *cum*. A direct dictionary match
formerly prevented the reader from trying the ablative pronoun. The two
paths now coexist and the pronoun reading retains the full surface form.
For example, *secum* can offer both the reflexive analysis and a noun.

## Before choosing a reading

| Development corpus | Tagged | Matching candidate before | Matching candidate now | Offline first now |
|---|---:|---:|---:|---:|
| ITTB | 16,537 | 13,467 | 13,723 | 9,385 |
| LLCT | 15,689 | 6,483 | 7,737 | 4,779 |
| Perseus | 6,889 | 4,745 | 4,969 | 3,207 |
| PROIEL | 9,834 | 6,330 | 6,495 | 4,606 |
| UDante | 7,308 | 4,964 | 5,045 | 3,534 |
| CIRCSE | 15,004 | 11,329 | 11,587 | 7,418 |

The [diagnostic](../tool/latin_candidate_gaps.dart) applies the same
[strict feature subset](LATIN_PIPELINE.md#measurements) to each candidate.
It never combines features from two readings. The [counts by work](benchmarks/latin-candidate-gaps.json)
use the following mutually exclusive categories, in order.

* **Strict** covers every requested feature with one reading of the folded lemma.
* **No reading** (5,629) and **different lemma** (3,228) separate missing
  candidates from unmatched headwords. Spelling hypotheses stay separate.
* **Aspect** (3,190) means that explicit aspect resolves a past-tense
  convention. These matches stay outside the strict score.
* The remaining comparisons use the same explicit aspect mapping.
  A candidate one field away can lack the field or give a different value.
  Multiple equally close explanations are counted as ambiguous. With no
  single-field explanation the gap involves multiple fields.

The person-only omissions fell from 2,492 to 254. The remaining single-field
gender gaps include 2,989 missing fields and 2,947 differing values. Some
were previously hidden by a second missing field. A common-gender label
and an editor's contextual gender can differ. These counts alone cannot
distinguish a missing inflection from an editorial convention.

The [gender audit](LATIN_GENDER.md) separates common forms from the remaining
conflicts and evaluates tentative agreement hints in sentence study.

## Separate evaluation

We reserved the tragic fragments in CIRCSE’s [*Quintus Ennius opera omnia*](https://github.com/CIRCSE/QuintusEnniusOperaOmnia/tree/1ad7f23be861a5b29807fe6fbf8e8fcd202368cd)
for this comparison. Credit to Passarotti, Iurescia and Moretti, CC BY-NC-SA
4.0. The converter removes the LiLa link column. All 253 nonempty blocks
passed the prior-text and Vulgate overlap screen. Both versions matched
917 of 1,421 tagged words. No pronoun in this sample carries a person
label, so this is a regression check only. Earlier verse work included
Ennius in a separate scansion evaluation.

We also replayed the [previously evaluated prose](LATIN_AUTHORS.md).
In the Sabellicus collection, strict candidate matches rose from 4,303 to
4,579, offline first matches from 2,798 to 2,924 and first matches with
CrispNLP from 2,973 to 3,188. *Querolus* stayed at 5,249, 3,742 and 3,922
respectively. This replay is a development comparison.

## Reproduction

The [earlier holdout](LATIN_HOLDOUT.md#reproduction) and [two-work comparison](LATIN_AUTHORS.md#reproduce)
describe the pinned local inputs. Use the latter's temporary directory as
`AUTHORS`. The two WORDS files are pinned by the [generator](LATIN_WORDS.md).
For the earlier measurements run the current diagnostic with the
`folio_core` library from `befa66ed`. Keep all corpus files outside the repository.

```sh
python3 tool/latin_verbs.py "$DICTLINE" "$INFLECTS"
work=$(mktemp -d)
curl -fsSL https://raw.githubusercontent.com/CIRCSE/QuintusEnniusOperaOmnia/1ad7f23be861a5b29807fe6fbf8e8fcd202368cd/conllu_documents/Tragoediarum_Fragmenta.conllu -o "$work/tragedy.conllu"
python3 tool/latin_fragments.py "$work/tragedy.conllu" "$UD214" "$GOLD" "$CIRCSE214" "$CIRCSE218" "$AUTHORS" "$VULGATE" > "$work/filtered.conllu"
dart tool/latin_candidate_gaps.dart "$UD214"/*-test.conllu "$CIRCSE214" "$work/filtered.conllu"
dart tool/latin_diagnostic.dart "$UD214"/*-test.conllu "$CIRCSE214"
```
