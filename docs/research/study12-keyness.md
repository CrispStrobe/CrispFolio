# STUDY-12: keyness numerical reconciliation

The original [external quanteda run 53159359078](https://github.com/CrispStrobe/CrispFolio/actions/runs/53159359078)
installed the pinned packages successfully but failed the numerical comparison.
The target/reference counts of `in` were 2/17 and 1/8, and the independent
exact signed G² was −0.0027680409272292372. Quanteda printed −0.002768091
(with the sign reversed for the other orientation). The log ratio matched
to the printed precision. [Original artifact](https://github.com/CrispStrobe/CrispFolio/actions/runs/53159359078/artifacts/18410610164).

The discrepancy is not a missing contingency cell or random floating-point
noise. The pinned [quanteda.textstats implementation](https://github.com/quanteda/quanteda.textstats/blob/9fc27080decb093d45aeb018255c1528da9780a4/src/keyness.cpp)
adds epsilon = 1e-9 inside every logarithm, even with `correction = "none"`.
CrispFolio computes the exact non-corrected statistic, omitting zero
observations from the sum. For each positive observed cell O and expected
cell E, the unsigned difference contributed by the extra term is
2 O log(1 + epsilon E/O), bounded by 2 epsilon E. Hence the total difference
is bounded by 2 epsilon N, where N is the combined corpus token count.
For the 25-token fixture this is 5e-8 before floating-point roundoff.
Equal-rate rows can receive a tiny negative quanteda value; CrispFolio
reports exact zero. A zero column margin produces NaN in the pinned
quanteda implementation; record this as an unsupported comparison, not
an accuracy pass.

The first expanded [comparison run 53163575293](https://github.com/CrispStrobe/CrispFolio/actions/runs/53163575293)
then caught a distinct preprocessing discrepancy: the raw Latin forms
`creavit` and `verbum` appear as `creauit` and `uerbum` in the production
word layer. The [raw observations](https://github.com/CrispStrobe/CrispFolio/actions/runs/53163575293/artifacts/18411586188)
contained all 56 rows, but those four directed row identities differed.
The fixture now explicitly pins the ASCII lowercase Latin v-to-u rule;
R independently applies it before constructing the DFM. This is not a
claim of equivalence for all Latin orthographic normalization. The
comparison still rejects any unmatched or extra normalized feature.

## Replay

The shared [fixture](../../tool/study12_keyness_fixture.json) has the original
two token lists and separate equal-rate and all-present cases. The workflow
exports unrounded numbers directly from production `corpusKeyness` and
compares every vocabulary term and both orientations with independently
counted sparse DFM cells and R's exact contingency formula. It calculates
the exact smoothed log ratio from counts, not from quanteda's G² column.
The exact CrispFolio comparison remains at 1e-10 absolute tolerance; the
pinned quanteda result must match its epsilon-aware reference to the same
tolerance and stay within the derived difference bound. Sign reversals
on non-ties, missing/duplicate rows and wrong counts are failures.

Run the [workflow](../../.github/workflows/study12-quanteda-keyness.yml)
or install its pinned Dart/Flutter and R dependencies and replay:

```sh
mkdir -p study12-quanteda-output
dart pub get
dart run tool/study12_keyness_fixture.dart tool/study12_keyness_fixture.json study12-quanteda-output/crispfolio.json
Rscript tool/study12_quanteda_keyness.R tool/study12_keyness_fixture.json study12-quanteda-output/crispfolio.json study12-quanteda-output
```

Receipts include raw CrispFolio rows, per-term exact and epsilon-aware
references, quanteda output, per-case sparse DFM cells and R session info.
This is a deterministic synthetic regression, not evidence of corpus-level
accuracy. The held-out Latin/Greek CQP and statistics comparison remains
outstanding.

## Executed reconciliation

[Run 53164398563](https://github.com/CrispStrobe/CrispFolio/actions/runs/53164398563)
completed successfully after normalizing the fixture forms: all 54 finite
quanteda comparisons and all 56 exact CrispFolio rows passed. The two
zero-column-margin rows were explicitly classified as unsupported by quanteda,
not scored. The [full receipt](https://github.com/CrispStrobe/CrispFolio/actions/runs/53164398563/artifacts/18412180779)
contains the raw production observations, independent references and R session.
