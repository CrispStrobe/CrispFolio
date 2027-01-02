# ARI-06 recovering links from either global path

The experimental extension to [consensus](ARI06_CONSENSUS.md) reached **80.27%** on the mixed development suite. The nine additional Arabic–Latin works reached **62.19%** across repeated scenarios. Wide natural boundaries remain difficult. Reader defaults stay unchanged.

## Measurements

Each row compares the final rule with consensus. Counts represent passage links, including repeated variants. Every row below had zero new wrong links and zero lost correct links. Existing errors persist because this step only adds links.

| Evaluation | Cases | Correct before → after | References | Wrong remaining |
|---|---:|---:|---:|---:|
| [Main development](benchmarks/rescue.json) | 571 | 5,744 → 6,091 | 7,588 | 308 |
| [Previous five works](benchmarks/rescue-regression.json) | 93 | 399 → 413 | 468 | 57 |
| [Four new works after revision](benchmarks/natural-rescue.json) | 62 | 207 → 224 | 377 | 37 |
| [Three more after revision](benchmarks/rescue-confirmation.json) | 55 | 334 → 335 | 380 | 28 |
| [Final two unseen works](benchmarks/rescue-final.json) | 46 | 246 → 260 | 560 | 8 |

Main split/merge recall rose from 3,458 to 3,608 of 4,844 (74.48%). Shift, boundary, middle and separated omissions gained 1, 13, 6 and 9 correct links respectively. Topical mismatches were unchanged.

Across the nine new works, 31 of 32 gains involved natural split/merge links. Single omissions gained 27 links. These categories overlap. Intact forward excerpts rose from 49 to 52 of 85. The final two works gained 14 correct links, all on the Book of Causes, including 12 in omissions. The Book of Causes still recovered only 60 of 360 repeated links while the other work recovered 200 of 200. The 80% target remains open for natural transfer.

## Method and failure analysis

Candidate links come from either best path. Each model must assign a marginal of at least 0.20. Strong anchors are shared path links with both marginals at least 0.80. All decisions use the same prior and anchors. Recovery requires one of four patterns in [semantic_rescue.py](../tool/semantic_rescue.py).

* Dense anchors, reciprocal base windows and a best match in one direction for every window on that side.
* Two anchors on each side, sufficient anchor coverage, a strong small-model peak and near-best base matches.
* Low displacement, path agreement and multiple reciprocal base matches with a high peak and small-model support.
* Two previously unmatched passages between anchors with strong mean centered base similarity.

Thresholds were selected by searching short combinations on development and regression data. The [first run](benchmarks/rescue-first.json) added 16 errors. Fifteen involved a singleton Arabic passage. The remaining omission had no reciprocal small-model match. We disabled singleton recovery and required small-model support for the peak rule. The [next run](benchmarks/rescue-challenge.json) added two errors after omissions, both outside flanking anchors. Such candidates now require both marginals ≥0.60 and a reciprocal small-model match. The first seven works therefore count as development data. Only the last two were unseen for this final rule. Their translator credits overlap earlier material.

## Source and evaluation protocol

I assigned provisional correspondences from the pinned TEI before scoring each group. They lack independent bilingual review. The [runner](../tool/benchmark_natural_rescue.py) records zero-based body paragraph IDs. It tests original order, reverse direction, all single omissions leaving each side nonempty and directed mismatches within each group. Mismatches assume no corresponding passages. Source text stays local.

| Work | Latin credit | Arabic / Latin paragraphs | Boundary evidence |
|---|---|---|---|
| kindi-int | Probably Dominicus Gundisalvi | 0–7 / 0–7 | Opening divides into three, sensation and intellect overlap |
| gazali-maqasid | Dominicus Gundisalvi | 116–121 / 8–11 | Definition of being, substance, accident and matter |
| theod-habit | Gerard of Cremona | 0–4 / 0–4 | Polar statement and example merge, equatorial propositions split |
| juzjani-prol | Avendauth | 0 / 0–5 | Translator preface unmatched, five Latin paragraphs share one Arabic parent |
| albu-intro | Hermann of Carinthia | 36–41 / 20–22 | Midwives and physicians, shepherd passage 40 unmatched |
| kindi-som | Gerard of Cremona | 3–10 / 3–8 | Definitions of sleep, imagination and waking perception |
| alcab-intro | John of Seville | 2–11 / 1–10 | Prologue and zodiac divisions in order |
| ps-aris-caus | Gerard of Cremona | 1–2 / 18–35 | Eternity and the soul span eight and ten Latin paragraphs |
| albu-coni | Anonymous, attributed to John of Seville | 1–10 / 1–10 | Contents and opening arguments in order |

Avendauth, Hermann and Dominicus were absent from the earlier named credits. Anonymous translators may overlap. Retire these nine works from future blind evaluation.

## Reproduction

Use the [encoder setup](ARI06_GLOBAL_ENCODERS.md#reproduction) and pinned alcorpus- files. The receipts for earlier failed versions are historical. The commands below run the final version.

```sh
export OPENBLAS_NUM_THREADS=1
python -m unittest discover -s tool -p 'test_*.py'
python tool/benchmark_overlap.py "$FRESH" "$RELATIVE" "$WIDE" "$PREVIOUS" --workers 5 --rescue
python tool/benchmark_transfer_recall.py "$SOURCE" "$ENCODER" "$SMALL_GGUF" "$BASE_GGUF" --rescue
for group in "" "--confirmation" "--final"; do
  python tool/benchmark_natural_rescue.py "$SOURCE" "$ENCODER" "$SMALL_GGUF" "$BASE_GGUF" $group
done
```
