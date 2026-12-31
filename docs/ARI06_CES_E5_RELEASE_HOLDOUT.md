# ARI-06 E5 replay on new English–French witnesses

This run applied the existing [natural-boundary rejection policies](ARI06_NATURAL_BOUNDARY_OMISSIONS.md)
to three further human-annotated TransRead pairs. No thresholds were selected
using these results. The three pairs were outside the E5 policy's development
and earlier qualification sets. They had been used in separate lexical
experiments. Encoder pretraining exposure is unknown.

| Query pair | Translation witness | Focused wrong-work candidate | Closed groups | Of these split or merged | Explicit omission groups |
|---|---|---|---:|---:|---:|
| Zola, *La Faute de l'abbé Mouret* | Ernest Alfred Vizetelly, [Gutenberg 14200](https://www.gutenberg.org/ebooks/14200), 96/96 English sentences matched | *Jane Eyre*, social and religious fiction | 82 | 15 | 0 |
| Rousseau, *Les Confessions* | [Gutenberg 3913](https://www.gutenberg.org/ebooks/3913), 94/96 English sentences matched. The Gutenberg record leaves the translator unnamed. | Proust, *Du côté de chez Swann*, retrospective first-person prose | 58 | 31 | 2 |
| Cooper, *The Last of the Mohicans* | A.-J.-B. Defauconpret, [Gutenberg 16236](https://www.gutenberg.org/ebooks/16236), 92/96 French sentences matched | Verne, *Voyage au centre de la Terre*, adventure fiction | 85 | 13 | 1 |

Edition checks matched sampled CES sentences against the named edition after
case, punctuation, diacritic and whitespace normalization. The source of
the labels is [Xu and Yvon's TransRead corpus](https://github.com/fyvo/TransReadAlignments/tree/12efc3bab7667da6a2757bf14d4025452a1bc31f/dat/novels),
with [CC BY-SA 4.0 annotations and database rights](https://github.com/fyvo/TransReadAlignments/blob/12efc3bab7667da6a2757bf14d4025452a1bc31f/dat/novels/README.md).
The benchmark uses the first 96 CES sentences on each side, cut
independently. A clipped group remains unknown. Each direction searches
both the correct work and its focused decoy, then the decoy alone.

| Decisions across the two directions | Nearest | Parent-only | Parent + neighbour or reciprocal margin |
|---|---:|---:|---:|
| Compatible with the independent group | 476 | 476 | 476 |
| Cross-work offers with a corresponding work present | 45 | 0 | 0 |
| Offers with only the focused decoy present | 576 | 0 | 0 |
| Wrong boundary inside the correct parent | 21 | 21 | 7 |
| Offered a link for a natural omission | 6 | 6 | 1 |
| Accepted with a clipped, unknown reference | 28 | 28 | 5 |

The neighbour-only variant dropped one compatible Rousseau decision.
The best-performing frozen variant still offered one link for an explicit
omission and seven wrong boundaries. Keep this threshold research-only.
Its apparent precision applies to these long, paired English–French windows.
A link compatible with a group does not establish a complete many-to-many
alignment or any exact word correspondence.

The [receipt](benchmarks/ces-e5-release-holdout.json) preserves input,
witness, policy and vector hashes. An initial encoding pass encountered a
sentence longer than the encoder's 256-token context before scoring. The
completed pass took a uniform first 96 whitespace-delimited words per
sentence while retaining the full CES units for evaluation. This shortened
37 inputs, including 29 in the Proust decoy. All 1,145 unique vectors passed
the normal provenance and nontruncation checks. Only code and the aggregate
receipt are stored in Git.

```sh
python tool/benchmark_ces_e5_holdout.py /local/TransReadAlignments/dat/novels /local/holdout
dart tool/encode_tatoeba_retrieval.dart /local/holdout/inputs.json /local/e5.gguf /local/holdout/vectors.jsonl --passage
OPENBLAS_NUM_THREADS=1 python tool/benchmark_ces_e5_holdout.py /local/TransReadAlignments/dat/novels /local/holdout --score
```
