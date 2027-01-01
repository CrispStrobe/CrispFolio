# STUDY-12: independent grammar pilot

This is the first reproducible **external grammar comparison**, not a
completed benchmark or a claim that CrispFolio has trained a better model.
The [pinned manifest](study12-ud.json) freezes a small held-out,
cross-treebank sample and the external tool/model inputs before inference.

| Gold (release 2.17 test set) | Frozen sample | External Stanza package |
|---|---:|---|
| Latin LLCT | 32 sentences, 1,027 basic words | Latin ITTB (v1.10.0) |
| Sanskrit UFAL | 24 sentences, 143 basic words | Sanskrit Vedic (v1.10.0) |
| Ancient Greek PTNK | 32 sentences, 863 basic words | Ancient Greek Perseus (v1.10.0) |

These are different named training and gold treebanks; training-data overlap
has not been exhaustively audited. The Sanskrit pilot addresses a DH-07
language. The deterministic order is a cheap cross-check, not a random,
representative, or statistically powered sample.

## Frozen evidence and licences

* **Latin:** [UD Latin LLCT](https://github.com/UniversalDependencies/UD_Latin-LLCT/tree/df63d06c5a7788b457f50bf37526146e9225c27d),
  test split, CC BY-SA 4.0. Late Latin Charter Treebank, by Flavio
  Massimiliano Cecchini, Timo Korkiakangas, Marco Passarotti and contributors;
  see the pinned upstream README for the annotation and conversion credits.
* **Sanskrit:** [UD Sanskrit UFAL](https://github.com/UniversalDependencies/UD_Sanskrit-UFAL/tree/dfb6802fca96a447032a8b5743ab42d7507c4fec),
  test split, CC BY-SA 4.0. Panchatantra data and UD annotations by
  Puneet Dwivedi, Daniel Zeman, Erica Biagetti and contributors; see
  the pinned upstream README for text sources and annotation credits.
* **Ancient Greek:** [UD Ancient Greek PTNK](https://github.com/UniversalDependencies/UD_Ancient_Greek-PTNK/tree/df0b550c9c6b52a568a0184bfcf190279ffe501a),
  test split, CC BY-SA 4.0. Septuagint Genesis, Codex Alexandrinus, treebank
  by Daniel Swanson and contributors, with morphological annotations
  credited to John Barach and initial syntactic relations projected from
  parallel Hebrew; see the pinned upstream README. The frozen 32 eligible
  verse-sized units are Genesis 19:1–32 (863 basic words), from a test
  split of Genesis 19–30. Unlike the differently licensed Perseus and
  PROIEL gold treebanks, this sample is distributable under CC BY-SA 4.0.
  It is a projected/edited annotation baseline, not a fully independent
  manual adjudication. Perseus training sources are classical literary
  texts rather than Septuagint Genesis; the complete pretraining and model
  training provenance has not been exhaustively audited.
* The source and derived gold/prediction files are distributed under their
  respective [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/)
  terms. The repository does not need to vendor the full treebanks.
* **Reference scorer:** [UFAL CoNLL-2018 evaluator](https://github.com/ufal/conll2018/blob/f2bc4dd16326d149d68bb53b427d3266fbe6a00a/evaluation_script/conll18_ud_eval.py),
  MPL-2.0; use the upstream file without local modifications.
* **External models:** [Stanza Latin](https://huggingface.co/stanfordnlp/stanza-la/tree/3047a913665d621be10f53ea66e89c4287b5f68b)
  [Stanza Sanskrit](https://huggingface.co/stanfordnlp/stanza-sa/tree/5bec5f27b4c99cebfc8b9efad273786fd5e3fde3)
  and [Stanza Ancient Greek](https://huggingface.co/stanfordnlp/stanza-grc/tree/8ba93e62a79b67636fe8cd6a2ddd296dc19444b9),
  upstream model-card licence Apache-2.0; the model files are not redistributed
  in the receipts.

The manifest records source and selected-sample SHA-256 digests, exact
sentence IDs, counts, eligibility exclusions, immutable repository revisions,
Stanza's model-file MD5 pins and file lengths. The runner calculates and
records a full SHA-256 for each downloaded model and reference output.

## Method

Select the first eligible items in the released test order, before seeing
predictions. Reject sentences with multiword-token ranges, empty nodes,
non-consecutive IDs, missing gold lemma/UPOS/HEAD/DEPREL, whitespace within
forms, or more than 80 basic words. Source-level counts and the selected
sample hash must match exactly.

Only sentence IDs and basic token IDs/forms are supplied to Stanza. All
annotation fields, enhanced edges, comments other than the ID, and MISC
are removed before inference. The model cannot change the token or sentence
boundaries. Consequently, 100% token and sentence alignment is a
**pretokenized protocol check**, not evidence of raw-text tokenizer quality.

The same predictions are evaluated by the official scorer and
`folio eval-ud --alignment=pretokenized`. Compare exact denominators and
aligned accuracies for UPOS, lemma, UAS and LAS. Compare feature-pair
micro-F1 and its three integer counts to independent Python set counts.
Official UFeats bundle accuracy is also retained, but is a different
metric and is **not** equated with feature-pair micro-F1. Numeric agreement
uses a tolerance of 0.0051 percentage points to allow the CLI's two-decimal
rounding. Any discrepancy fails the comparison and records both values.

## Replay

Use the [GitHub Actions workflow](../../.github/workflows/study12-ud-baseline.yml)
(pinned Ubuntu 24.04 runner) or run from the repository root with Python
3.11.11, Flutter 3.50.4/Dart,
CPU PyTorch 2.5.1 and Stanza 1.10.1 installed:

```sh
dart pub get
python -m pip install --index-url https://download.pytorch.org/whl/cpu torch==2.5.1
python -m pip install stanza==1.10.1 numpy==1.26.4
python -m unittest discover -s tool -p test_study12_ud_baseline.py
python tool/study12_ud_baseline.py --language la --output /tmp/study12/la
python tool/study12_ud_baseline.py --language sa --output /tmp/study12/sa
python tool/study12_ud_baseline.py --language grc --output /tmp/study12/grc
```

The runner emits the gold and masked CoNLL-U, predicted CoNLL-U, official
scorer output, the complete CLI JSON and a machine-readable receipt. On
GitHub, each language uploads these files and the Python environment for
review, including when a numeric comparison fails. The full model
downloads are excluded from artifacts.

## Pilot results (executed)

[Workflow run 53158656015](https://github.com/CrispStrobe/CrispFolio/actions/runs/53158656015) succeeded on both
languages using PR head `72e98024d56d4cef8445d202185a2c08557a7663`. All 23 checks per language passed.
The [machine-readable comparison summary](study12-ud-results.json) preserves
the values printed in the successful jobs; full receipts remain available
in the [Latin artifact](https://github.com/CrispStrobe/CrispFolio/actions/runs/53158656015/artifacts/18409795622) and
[Sanskrit artifact](https://github.com/CrispStrobe/CrispFolio/actions/runs/53158656015/artifacts/18410180039) (subject to Actions retention).

| Gold / model | Words | UPOS | Lemma | Morphology feature micro-F1 | UAS | LAS |
|---|---:|---:|---:|---:|---:|---:|
| Latin LLCT / ITTB | 1,027 | 80.14% | 72.54% | 69.88% | 58.03% | 45.28% |
| Sanskrit UFAL / Vedic | 143 | 10.49% | 12.59% | 19.31% | 16.78% | 6.29% |
| Ancient Greek PTNK / Perseus | 863 | 87.02% | 87.95% | 79.45% | 70.57% | 56.89% |

All basic words and sentences aligned under the forced pretokenization
protocol. Latin reference morphology counts: 2,808 gold feature pairs,
3,643 predicted, 2,254 correct. Sanskrit: 395 gold, 247 predicted, 62
correct. All counts and aligned UPOS/lemma/UAS/LAS denominators were exact.
The low Sanskrit transfer scores are observed model performance on this
small cross-treebank sample, not a harness failure. These measures assess
agreement of evaluators on external predictions, not the general accuracy
of a CrispFolio-trained model.

## Ancient Greek extension

The Greek input pins, released source Git blob and deterministic sample
were independently verified before inference (405 eligible of 410 test
units; five nonbasic-row exclusions). The official scorer's self-alignment
recognized all 863 basic words. [Workflow run 53163903071](https://github.com/CrispStrobe/CrispFolio/actions/runs/53163903071)
executed the Greek Stanza Perseus predictions and all 23 independent
comparison checks passed, including 863 aligned words and 32 aligned
verse-sized units. Greek feature-pair morphology counts: 2,476 gold,
2,025 predicted, 1,788 correct. The [machine-readable Greek summary](study12-ud-grc-results.json)
records all observed and expected values, with the
[full artifact](https://github.com/CrispStrobe/CrispFolio/actions/runs/53163903071/artifacts/18411507988) containing the frozen gold,
masked input, predictions, reports and receipts. These are external model
scores on a small projected/edited gold sample under forced tokenization,
not the accuracy of CrispFolio's own Greek models or its raw-text tokenizer.

## What remains

The source/sample pins and harness tests can also be checked without a model. Raw text, multiword-token alignment and corpus-level
independence still need dedicated validation. The separate CQP and
R/quanteda query/statistics comparisons are also outstanding.
