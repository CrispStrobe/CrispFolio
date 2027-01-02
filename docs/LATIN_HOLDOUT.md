# Latin evaluation on additional works

The offline ranking rules and [expanded spelling search](LATIN_HYPOTHESES.md)
were fixed before scoring these samples. The sources are local evaluation
inputs only. No passages, annotations or predictions ship with the reader.
These works are now known evaluation material. Reserve other texts for
future blind tests.

## Sentence analysis

[Anna Chiara Clementelli’s sixth-century collection](https://github.com/annachiaraclementelli/6th-century-gold-standard-UD/tree/6c3d7028a921bf4e1e38a0e0fda94976ed12bd30)
provides the four files under `gold`. These files supply part of speech
and dependency labels. They lack the inflection features needed for the
reader's strict morphology benchmark. The pinned checkout has no separate
licence file. Keep all source data local.

Of 159 sentences, four matched earlier material under the screen below.
Two more had different token boundaries in the distilled CrispNLP v3
browser runtime. The remaining 153 yielded 2,293 aligned non-punctuation
tokens. The model received surface forms joined with spaces and sentence
boundaries. It received no reference tags or trees.

| Work | Scored words | Correct part of speech | Correct head | Correct head and relation |
|---|---:|---:|---:|---:|
| Benedict, *Regula* | 563 | 496 | 374 | 218 |
| Eugippius, *Vita sancti Severini* | 580 | 494 | 308 | 163 |
| Cassiodorus, *Variae* | 581 | 518 | 343 | 167 |
| Gregory, *Regula pastoralis* | 569 | 514 | 351 | 167 |
| Total | 2,293 | 2,022 (88.2%) | 1,376 (60.0%) | 715 (31.2%) |

Relations require an exact label including subtypes. The runtime represents
a root by a self-link. The scorer converts it to head zero and other heads
to one-based indices. The low labeled attachment score warrants caution
when interpreting individual dependency links. Upstream model training
exclusions remain unverified.

## Morphology

The [CIRCSE r2.18 test split](https://github.com/UniversalDependencies/UD_Latin-CIRCSE/tree/r2.18)
(CC BY-SA 4.0) includes *Oedipus* and *Phoenissae*. The earlier r2.14
sample included two other plays by Seneca. This tests transfer between works
by a known author. The offline comparison uses the [same definition of a
strict match](LATIN_PIPELINE.md#measurements) as the development run.

Two of 339 sentences were excluded for overlap. The remaining sentences
gave the following strict first-reading counts.

| Work | Tagged | Dictionary | Previous phrase rules | General rules added | Learned case added |
|---|---:|---:|---:|---:|---:|
| *Oedipus* | 1,935 | 872 | 891 | 898 | 897 |
| *Phoenissae* | 1,321 | 631 | 642 | 644 | 644 |
| Total | 3,256 | 1,503 | 1,533 | 1,542 | 1,541 |

Compared with the previous phrase rules the full ranker gained ten
matches and lost two. Learned preferences cost one match relative to
the general rules alone. The spelling fallback proposed readings for
eight tokens. Three included the correct lemma and one also matched the
features. This is too little evidence to estimate spelling precision.
An additional 944 tokens had a strict match below the first dictionary
reading, making candidate ordering a substantial remaining problem.

## Reproduction

Use revision `4e3a97a6` for the scores before the [pronoun update](LATIN_CANDIDATES.md).

Use the GitHub revisions above, the 14 r2.14 CoNLL-U files from ITTB,
Perseus, PROIEL, LLCT and UDante, the r2.14 CIRCSE test file, the pinned
latVUC archive and the distilled Latin v3 model. From the repository root run

```sh
python3 tool/web_crispnlp.py /tmp/crispnlp-runtime
python3 tool/latin_holdout.py "$GOLD" "$UD214" "$CIRCSE214" "$VULGATE" "$MODEL" "$CIRCSE218" > /tmp/latin.json
diff -u docs/benchmarks/latin-holdout.json /tmp/latin.json
```

The script verifies input hashes and excludes an entire sentence if it
matches a prior UD sentence or training verse, or if they share eight
consecutive normalized words. It ignores case, marks and punctuation,
expands æ and œ and folds j/i and v/u. The comparison uses integer token
IDs and the first 14 Vulgate books. It cannot rule out shorter quotations,
rewordings or differently segmented passages. The report retains aggregate
counts and digests only.
