# Latin agreement in sentence study

In *omnis terra*, the nominative adjective *omnis* has common gender.
Sentence study preserves that analysis and adds “Possible agreement with
terra (feminine)” under the first reading. Choosing a different reading
recomputes the hint. A hint never changes dictionary order, source
annotations, macrons or stored text.

## What the counts mean

The [candidate audit](LATIN_CANDIDATES.md) found 5,936 tokens on the six
development corpora where gender was the only remaining discrepancy after
the aspect comparison. The [expanded audit](benchmarks/latin-gender.json)
divides these into three groups.

| Evidence in a reading matching the other features | Tokens |
|---|---:|
| Gender unspecified | 2,989 |
| Common gender with a masculine or feminine reference | 2,417 |
| Remaining conflicts | 530 |

Common gender can be compatible with a specific reference without
identifying the gender of this occurrence. The strict benchmark still
requires exact matches. None of the counts above are added to its score.

## How hints work

The reader considers only adjectives and participles with case and
number specified. An explicit gender stays untouched. Common gender
permits masculine and feminine. A missing gender also permits neuter.

Offline, the adjacent word must have a noun as its first dictionary
reading. One noun reading must support both case and number. All matching
noun readings must agree on one specific gender. The hint is withheld
across punctuation and passage boundaries, when two neighboring nouns
qualify, or when either word has an edition analysis. A manual selection
on the noun also suppresses the automatic hint.

With CrispNLP active, the modifier must have an `amod` link to an adjacent
`NOUN`. Both words must align to the displayed text by exact UTF-8 ranges.
A model can resolve which neighbor to consider. The same case, number and
gender checks apply.

## Evaluation

| Sample | Hints | With specific gender label | Gender matches | Matching lemma and selected features with hint | Matching noun head |
|---|---:|---:|---:|---:|---:|
| Six development corpora, offline | 952 | 882 | 800 | 659 | 701 |
| Ennius, *Annales*, offline | 46 | 46 | 43 | 32 | unavailable |
| ITTB and Perseus, syntax replay | 94 | 94 | 90 | 83 | 86 |

The evaluator computes the hint before reading the reference labels.
For the fourth numeric column it checks the first reading's folded lemma
and strict features with the suggested gender. A correct gender can
coincide with a wrong head. Head agreement compares the proposed noun's
token ID with the annotated head, independent of the relation label.

The reserved [CIRCSE *Annales* fragments](https://github.com/CIRCSE/QuintusEnniusOperaOmnia/tree/1ad7f23be861a5b29807fe6fbf8e8fcd202368cd)
are credited to Passarotti, Iurescia and Moretti, CC BY-NC-SA 4.0.
The converter drops the final LiLa link column and retains 455 of 459
word-bearing blocks after checking the [previous sources](LATIN_CANDIDATES.md#separate-evaluation)
and the tragedy fragments. Earlier scansion work included Ennius. This
small sample has no dependency labels and cannot validate the noun links.

The syntax replay uses stored predictions with text verification. It
excludes 78 ITTB sentences where the token boundaries differ. The app
can still use individual aligned tokens in such sentences. The syntax
sample covers different words from the offline evaluation, so the two
rates do not measure a paired improvement.

## Reproduction

Use the local inputs from [candidate coverage](LATIN_CANDIDATES.md#reproduction).
Keep source data and predictions local. The report includes SHA-256 digests
for the original development files, screened *Annales* and stored predictions.

```sh
curl -fsSL https://raw.githubusercontent.com/CIRCSE/QuintusEnniusOperaOmnia/1ad7f23be861a5b29807fe6fbf8e8fcd202368cd/conllu_documents/Annales.conllu -o "$work/raw.conllu"
python3 tool/latin_fragments.py "$work/tragedy.conllu" "$UD214" "$GOLD" "$CIRCSE214" "$CIRCSE218" "$AUTHORS" "$VULGATE" --annales "$work/raw.conllu" > "$work/annales.conllu"
dart tool/latin_gender.dart "$UD214"/*-test.conllu "$CIRCSE214" "$work/annales.conllu"
for name in ittb perseus
do
  cp "$UD214/la_${name}-ud-test.conllu" "$work/$name.conllu"
  node tool/latin_predict.mjs "$work/$name.conllu" "$MODEL" > "$work/$name.conllu.jsonl"
done
dart tool/latin_gender.dart --syntax "$work/ittb.conllu" "$work/perseus.conllu"
```
