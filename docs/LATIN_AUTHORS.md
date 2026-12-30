# Latin morphology on two additional works

We froze the reader before evaluating these works. Neither supplied rules
or training labels for this comparison. Both improved with offline context
and again with the optional CrispNLP ranking. The [aggregate results](benchmarks/latin-authors.json)
retain strict and aspect-mapped scores and digests. Source text, predictions
and annotations stay local.

| Work | Tagged words | Dictionary | Earlier phrase rules | General rules | With learned case | With CrispNLP |
|---|---:|---:|---:|---:|---:|---:|
| *Querolus* | 7,509 | 3,700 | 3,717 | 3,740 | 3,742 | 3,922 |
| Sabellicus collection | 6,401 | 2,750 | 2,759 | 2,796 | 2,798 | 2,973 |
| Total | 13,910 | 6,450 | 6,476 | 6,536 | 6,540 | 6,895 |

A strict first-reading match requires the folded reference lemma and all
reported values for case, gender, number, person, mood, voice and tense.
Each scored word has a lemma and at least one such feature. Words with
no candidates remain in the denominator. This measures morphology and
candidate order. The texts do not establish which dictionary sense to use.

* Offline context gained 68 matches and lost four relative to the earlier
  phrase rules. The learned case component contributed four net matches.
* Syntax gained 621 matches and lost 266 relative to offline context.
  Strict agreement rose from 47.0% to 49.6%. With explicit past aspect
  mapped to WORDS tense conventions the final score was 7,404 of 13,910.
* Dictionary order put 3,102 strict matches below first place. Another
  3,251 words had the reference lemma without a strict feature match,
  and 1,107 lacked the expected lemma. Ranking alone cannot resolve the
  last two groups. Separate spelling proposals contained 67 correct lemmas
  and 47 strict matches among 90 proposals. They received no credit in the table.

## Sources and exclusions

* [CIRCSE, *Querolus*](https://github.com/CIRCSE/Querolus/tree/b36ee1445be0da8acb7f1c1ec3073c26d76a50c8)
  is an anonymous late Latin comedy from digilibLT with manual annotations
  credited to Federica Gamba (2020), CC BY-NC-SA 4.0. We retained 683 of 692 sentences.
* [CIRCSE, *De Latinae Linguae Reparatione*](https://github.com/CIRCSE/Sabellicus/tree/3e5d90601aed690fc7ef19fe00bd19d6c4dcec77)
  uses ALIM’s text based on G. Bottari’s 1999 edition, annotated by Federica
  Gamba and edited by Flavio Massimiliano Cecchini. Its 244 retained sentences
  out of 246 include letters and a dissertation alongside the Renaissance
  dialogue. An earlier version appeared in EvaLatin 2022. The pinned checkout
  has no explicit redistribution licence. Keep the files local.

The [previous evaluation screen](LATIN_HOLDOUT.md) excluded eleven sentences
matching earlier material. We included all 15 UD r2.14 files, the CIRCSE
r2.18 test split, and the four sixth-century samples. The same whole-sentence
or eight-word screen found no further matches in the 14 Vulgate training books.

The [Latin expansion receipt](https://huggingface.co/cstr/CrispNLP-GGUF/blob/934d40a24a42e39d5a577bf756dae58f9e01f211/credits/la.expand.jsonl.receipt.json)
links by digest to the [distillation record](https://huggingface.co/cstr/CrispNLP-GGUF/blob/934d40a24a42e39d5a577bf756dae58f9e01f211/distilled/distillation.json).
All 87 listed CLTK source entries passed their SHA-256 checks. No evaluation
sentence shared eight consecutive normalized words with those full files.
This cannot exclude shorter passages, tokenization variants, or exposure in
Stanza’s upstream components or the earlier syntax weights. Treat this as
a transfer test with documented exclusions. Reserve other texts for future
blind validation.

CrispNLP received space-separated surface forms only. The evaluator rejects
a wrong sentence and keeps offline order for an entire sentence if token
boundaries differ. One *Querolus* sentence required this fallback.

The [pronoun update](LATIN_CANDIDATES.md) subsequently improved the
Sabellicus results. This table records the original comparison.

## Reproduce

Use revision `9fb67a83` for the original scores.

Use the [previous pinned inputs](LATIN_HOLDOUT.md#reproduction), the
two CoNLL-U files linked above and the receipts at the specified revision.
Place these additional files in a temporary directory as follows.

```sh
work=$(mktemp -d)
base=https://raw.githubusercontent.com/CIRCSE
curl -fsSL "$base/Querolus/b36ee1445be0da8acb7f1c1ec3073c26d76a50c8/Querolus.conllu" -o "$work/Querolus.conllu"
curl -fsSL "$base/Sabellicus/3e5d90601aed690fc7ef19fe00bd19d6c4dcec77/Sabellicus_DeLatinaeLinguaeReparatione.conllu" -o "$work/Sabellicus.conllu"
base=https://huggingface.co/cstr/CrispNLP-GGUF/resolve/934d40a24a42e39d5a577bf756dae58f9e01f211
curl -fsSL "$base/credits/la.expand.jsonl.receipt.json" -o "$work/la.expand.jsonl.receipt.json"
curl -fsSL "$base/distilled/distillation.json" -o "$work/distillation.json"
curl -fsSL https://codeload.github.com/cltk/lat_text_latin_library/zip/76229acaf02efd1964ac32009408a90b6f279758 -o "$work/latin.zip"
python3 tool/web_crispnlp.py "$work/runtime"
python3 tool/latin_authors.py "$work" "$UD214" "$GOLD" "$CIRCSE214" "$CIRCSE218" "$VULGATE" "$MODEL" > "$work/report.json"
diff -u docs/benchmarks/latin-authors.json "$work/report.json"
```
