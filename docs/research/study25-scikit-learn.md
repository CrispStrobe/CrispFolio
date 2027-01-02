# STUDY-25 independent scikit-learn DFM reference

The four pinned multilingual UD FORM panels in
[STUDY-19](study19-multilingual.json) are evaluated by the existing quanteda
reference workflow. This adds a second independent implementation using
[scikit-learn 1.8.0](https://pypi.org/project/scikit-learn/1.8.0/) (BSD-3-Clause).
It uses the same fixed input selection, not a second held-out corpus: the
comparison increases implementation independence, not dataset independence.

The reference recomputes lexical eligibility and documented Unicode-language
folding from the original FORM strings. It calls `CountVectorizer` with a
pretokenized callable analyzer and no default English preprocessing, learns
its own vocabulary and document frequencies, then applies the four registered
selection policies. It checks every matrix cell, row ID, document length,
feature, document frequency and policy against Dart's unrounded observations.

`TfidfTransformer(norm=None, smooth_idf=True, sublinear_tf=False)` computes
raw-count smoothed IDF weights, which are then divided by the **full**
pre-selection token count for each document. This matches the declared
CrispFolio definition, rather than silently comparing sklearn's default
L2-normalized vector with a different statistic. Document frequencies and
document lengths are frozen before exclusions. Raw counts must match exactly;
absolute tolerance for weighted cells is 1e-8 with no relative tolerance.

The reference environment is pinned: Python 3.12, sklearn 1.8.0, NumPy 2.3.5,
SciPy 1.17.0, joblib 1.5.3 and threadpoolctl 3.6.0. Unit tests cover independently
hand-counted document frequencies, normalization, zero cells and rejection of
forged matrix values/denominators. The ordinary Python tool suite runs the
normalization test without requiring sklearn; the dedicated reference job
installs the full environment and requires every test.

```sh
python tool/study19_multilingual_prepare.py input.json --cache source-cache
dart run tool/study19_multilingual_selection.dart input.json observations.json
python tool/study25_sklearn_dfm.py input.json observations.json sklearn-receipt.json
```

In the quanteda workflow the reference runs immediately after the existing
multilingual quanteda comparison, using the same pinned inputs and observed
outputs. This keeps both references on one runner and automatically brings the
comparison into any scheduled orchestrator calling that workflow.
The receipt records exact input/observation SHA-256s, tool versions, source
revision/licence/sample digest, the number of cells checked and maximum
absolute errors per policy. It publishes only these aggregates; raw texts and
matrix observations remain in CI scratch.

This checks count and weighting correctness, not model quality, retrieval
precision, topic coherence or the optimality of the stopword presets. Extend
to independent topic-model, document clustering and retrieval protocols in
separate preregistered studies. In particular, stochastic topic models require
multiple seeds, permutation-invariant measures and held-out comparisons;
exact topic-number equality to another implementation is not a valid test.
