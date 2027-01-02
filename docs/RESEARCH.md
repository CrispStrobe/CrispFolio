# Reproducible corpus studies

See the [independent validation report (2027-01-01)](research/validation-report.md)
for executed independent comparisons, historical scale measurements, and their limitations.

Use **Statistics → Research recipes** to assemble an analysis, or supply its JSON to
`folio research`. Both interfaces call the same read-only command. The editor accepts data
and a fixed set of analysis steps. Opening a file never runs it. No recipe can launch a
process, install a model, edit an edition or promote a quotation.

Start with the [Latin case study](CASE_STUDIES.md#3-voice-and-recurring-wording-in-latin) to see the question, expected evidence and limits of the example below. For an assistant client use the [MCP exchange](MCP_EXAMPLES.md).

## Try a complete study

The [target](research/target.conllu) and [reference](research/reference.conllu) contain four
short Latin sentences written for this demonstration, with illustrative basic UD annotations.
The [sample recipe](research/study.json) runs all the operations that need no models.

From the repository root with the CLI installed, run

```sh
folio import conllu docs/research/target.conllu --id=lab-target --language=la \
  --title="Demo target" --attribution="CrispFolio example" --licence=CC0-1.0
folio import conllu docs/research/reference.conllu --id=lab-reference --language=la \
  --title="Demo reference" --attribution="CrispFolio example" --licence=CC0-1.0
folio research --recipe=@docs/research/study.json > run.json
folio research --recipe=@docs/research/study.json --table=pos > pos.csv
folio research --recipe=@docs/research/study.json --format=methods > methods.txt
folio research --recipe=@docs/research/study.json --format=recipe > pinned.json
folio research --recipe=@docs/research/study.json --format=verify
folio research --recipe=@docs/research/study.json --table=checks > checks.csv
```

In the GUI import the same two files as CoNLL-U with language Latin. Open Statistics for the
target, select **Research recipes**, then **Open JSON** and choose the sample recipe.
If the app assigned different IDs, set `text` and `reference` to the installed IDs before running.
You can find the target ID in its initial recipe and reference IDs in the **Text reuse**
reference picker. Press **Run recipe** and use **Table** to switch results.

| Question | Table | What to check |
| --- | --- | --- |
| Which recorded verb forms are passive? | `voice` | One passive and one active in A. One active in B. |
| Where is a passive followed immediately by the preposition *a*? | `kwic` | A.1, *Amatur a*. Inspect the context. |
| How frequent is passive voice compared with the reference? | `keyness` | 1 of 3 versus 0 of 3 recorded voice values. These tiny totals only demonstrate the calculation. |
| Which wording recurs across the two texts? | `reuse` | A.1 and R.1 share *puer qui historias narrat*. Both files lack citation markup, so the target evidence reads `unknown`. |

Open the target and possible source in the reader. Choose **shared source** as an exercise,
add a note, then save the run. Opening that run in the editor loads its recipe and decisions.
A rerun joins each decision back to the same pair of spans. A decision is a human judgment.
In this example we constructed the overlap ourselves.

Try a second route through the same evidence. In `keyness`, select the count of **1**
next to **Pass**. The Console runs a pinned `examples` step for the exact value `Pass`
of `morph:Voice`. Select the passage link for A.1 to read the sentence. The same shortcut
on a reference count uses the reference editions and their filters. These links cover
nonzero whole-text counts for simple POS, XPOS, dependency and UD attribute values.
The concordance keeps `Case=Acc,Nom` distinct from `Case=Acc`. Editions without the
selected annotation contribute no hits, just as in the frequency table.
Edit the generated command to change the 100-hit preview limit. In tables grouped by
passage, select the reference to read the passage directly.

### Interpreting the voice table

In part A the two rows for active and passive each report one observation among two recorded voice values. The eight token rows include punctuation and words for which verb voice is inapplicable. The coverage column is therefore 2/8, while each rate is 1/2 × 10,000. In part B a single active observation gives 10,000 per 10,000. Retain the counts alongside the rates. See [study design](METHODOLOGY.md).

## Verify expected results

The sample ends with a `checks` table. It exercises twelve independently specified
expectations about these four illustrative sentences. Select a check to inspect its
source table and **View checks** to return. For example, A.1 has three nouns and a
single passive. Among tokens with recorded voice, the target has one passive and
two active forms. The reference has zero passive and three active forms. The resulting
2×2 likelihood-ratio statistic is about 1.5876495. The direction is positive for
passive voice and negative for active voice. This tests the arithmetic on a tiny
example. It does not estimate annotation accuracy or establish a significant finding.

To try a failure, change the expected `passive-count` from 1 to 2 in a copy and
rerun it. The Reader shows 11/12 and lists both numbers. The regular JSON run still
contains every result and a `check_summary`. `--format=verify` prints the summary
on success and returns exit code 2 for missing checks, invalid recipes or failed
expectations. Use the regular run or `--table=checks` to inspect all failures.

Choose **Add row check** on an analysis table to enter an expected total. The
editor adds it to the recipe. For a conditional count or a particular cell, edit
the top-level `checks` array. This fragment uses the sample's table names.

```json
{
  "checks": [
    {"id": "passive", "table": "keyness", "where": {"value": "Pass"}, "column": "count", "equals": 1},
    {"id": "no-closing-match", "table": "reuse", "where": {"target_ref": "B.1"}, "rows": 0}
  ]
}
```

- Give each check a unique simple ID and an existing table name. Supply 1–256
  checks or omit the array. Only recipes with checks reserve the table name `checks`.
- `where` compares all supplied fields exactly. `rows` counts matching returned rows,
  after filtering, sampling and limits. It cannot establish absence outside those
  results. For an empty table only an unfiltered count can pass.
- `column` and `equals` require exactly one matching row. Missing or ambiguous
  matches fail even when the expected value is null. An optional nonnegative
  absolute `tolerance` applies to numbers before display rounding. Reviewer
  `status` and `note` fields are excluded because they can change after retrieval.
- Choose expected values from a separate annotation or calculation. Copying a
  result back into the recipe only tests for change. Preserve pinned inputs, the
  checks and the exact build with the study. A methods export includes the totals.

### Replay the stored retrieval benchmark

Run `python3 tool/research_rankings.py` from the repository root. This offline
diagnostic re-scores the [saved rankings](benchmarks/passage-reuse.json) from
`tool/benchmark_reuse.py` using only the Python standard library. It records
the input digest. Each probe counts once, including repeated origins. The first
acceptable source contributes its reciprocal rank, with zero for a miss at five.

| Selected probes | Retrieval | Hits at 1 | Hits at 5 | MRR at 5 |
| --- | --- | ---: | ---: | ---: |
| Latin excerpts | Lexical | 5/7 | 6/7 | 0.743 |
| Latin excerpts | Semantic | 6/7 | 6/7 | 0.857 |
| Latin excerpts | Hybrid | 6/7 | 7/7 | 0.905 |
| Constructed paraphrases | Lexical | 0/5 | 0/5 | 0.000 |
| Constructed paraphrases | Semantic | 1/5 | 2/5 | 0.300 |
| Constructed paraphrases | Hybrid | 1/5 | 2/5 | 0.300 |

All three channels suggested candidates on both controls. These are stored
prototype results. No new retrieval, model inference or attribution assessment
takes place. Keep the smaller author-specific shortlist separate. Use independent
held-out works for a new accuracy comparison.

### Run the built-in reproducible benchmark suite (`folio study-benchmark`)

Run the shared expected-vs-observed parity suite identically from the CLI, MCP
(`run_study_benchmark`), or **Statistics → Benchmark suite** in the Reader App:

```sh
folio study-benchmark                                               # built-in synthetic parity suite
folio study-benchmark --format=markdown > benchmark_report.md       # full Markdown table + timings
folio study-benchmark --format=failures > failures.json             # machine-readable failures only
folio study-benchmark --manifest=@docs/benchmarks/study_benchmark_v1.json --format=json
folio study-benchmark --manifest=@docs/benchmarks/study_benchmark_v1.json --format=verify
```

After importing both `lab-target` and `lab-reference` above, the starter must show
six passing checks: three verb hits (A.1 twice, B.1 once), zero absent-lemma hits,
A.1 ↔ R.1 present, B.1 ↔ R.1 and B.1 ↔ R.2 absent, and a clean synthetic split
audit. In the Reader choose **Statistics → Benchmark suite → Open benchmark JSON**
and select the same manifest. Installed IDs must match the manifest; edit the IDs
in a local copy if your imports were assigned different ones. MCP accepts the
manifest JSON as the `manifest` argument of `run_study_benchmark`.

The CLI verification format prints the full JSON and returns 2 if a check fails.
To exercise a failure, change `latin_starter_verbs`'s `expected_hits` to 4 in a
copy, then open that copy in the Reader or pass its path to the CLI. The expected
and observed values, case ID and passage references should agree. For inline MCP
JSON, save the supplied manifest as `manifest.json` before using its replay command
(or supply `manifest_path`). These are constructed development passages, not
independent held-out evidence.

The built-in suite is explicitly flagged `syntheticRegression` (verifying CQP,
AntConc, Sketch Engine, `quanteda`, CoNLL-2018 UD evaluation, stratified reuse
Recall@K / token-span IoU / hard-negative FP rates, HNSW ANN vs. exact cosine
parity, split-hygiene leakage detection, and cold/warm `1x` vs. `4x` timings)
so synthetic regression checks remain strictly separate from real held-out
empirical accuracy claims. Custom v1 synthetic manifests remain replayable; v1 cannot claim independent
evaluation.

### Pin a v2 evaluation manifest

Set `schema_version: 2` and an explicit suite/version. Add `pack_sha256` (full
lowercase SHA-256 keyed by every installed scored and development pack ID),
`licences` keyed by those same IDs, `preprocessing` (nonempty string array),
optional `model_sha256` (full digests of applicable external models), and
`thresholds: {"reuse_min_tokens":3,"near_duplicate_jaccard":0.70}`.
The v2 runner supports only these pinned thresholds; it does not run external
models. For every passage of every pinned pack, supply a split record with
`pack_id`, `passage_ref`, `sample_text` (exact installed passage text),
`work_id`, `author`, `edition_id`, `language`, and the usual stratum fields.
Choose `train`, `dev`, `test`, or `held_out`; a whole work stays in one split.
For each query case, `case_splits` maps its case ID to all its pack's passage
record IDs; for a reuse case it maps to both passage IDs. Explicitly label reuse
cases with `case_id` and `is_hard_negative`. For each scored case,
`reference_outputs` maps its ID to an object containing `tool`, `version`,
`receipt` (a reproducible reference-output identifier), and numeric `expected`.
For a reuse expectation use 0 (negative) or 1 (positive).

For each query check, you can optionally add `expected_spans` (an array of
`{"ref": "<passage_ref>", "start": <int>, "end": <int>}` objects using
pack-global half-open `[start, end)` token offsets) with length equal to
`expected_hits`. When present, the verifier checks both the hit count and exact
passage/offset parity, emitting a separate `<case_id>:spans` failure if any hit
shifts even when total hits remain unchanged.

You can also add declarative `stat_checks` and `ud_checks` arrays inside a
benchmark manifest:

- **`stat_checks`**: verifies corpus statistics against pinned external values
  within `abs_tolerance` across four kinds:
  - `frequency` (`pack_ids`, `unit`: `word|lemma`, `term`, metrics
    `total_tokens`, `term_count`, `relative_per_10k`, `type_count`)
  - `collocation` (`pack_ids`, `query`, `term`, `window`, `unit`: `word|lemma`,
    metrics `node_freq`, `cooccurrence`, `collocate_freq`, `log_dice`, `mi`,
    `mi3`, `t_score`, `log_likelihood`)
  - `keyness` (`target_pack_ids`, `reference_pack_ids`, `unit`: `word|lemma`,
    `term`, metrics `target_tokens`, `reference_tokens`, `row_count`,
    `target_count`, `reference_count`, `signed_g2`, `log_ratio`, `pct_diff`,
    `bic` — `signed_g2` uses the full 2×2 uncorrected likelihood ratio matching
    `quanteda::textstat_keyness(measure = "lr", correction = "none")` and
    preserves direction sign)
  - `dfm_cell` (`pack_ids`, `pack_id`, `term`, `unit`: `word|lemma`,
    `weighting`: `raw|per10k|tfidf`, metrics `cell_value`, `doc_tokens`,
    `feature_count`, `non_zero`)
- **`ud_checks`**: verifies per-treebank Universal Dependencies grammar metrics
  (`treebank`, `language`, `predicted_pack_id`, `gold_pack_id`, `alignment`:
  `pretokenized|raw_text`, `metric`: `token_alignment_f1`,
  `sentence_alignment_f1`, `upos`, `lemma`, `feats`, `morph_f1`, `uas`, `las`,
  `evaluated_tokens`, `gold_tokens`, `morph_gold_features`,
  `morph_predicted_features`, `morph_correct_features`).

> **Token-denominator convention (`word` vs. `lemma`):** When importing CoNLL-U
> files, `unit: "word"` excludes punctuation tokens (equivalent to `quanteda`
> with `remove_punct = TRUE`), whereas `unit: "lemma"` retains CoNLL-U `PUNCT`
> lemmas (equivalent to `quanteda` with `remove_punct = FALSE`). Record the
> chosen unit and preprocessing rule in `preprocessing` so external scripts use
> identical denominators.

Before scoring, v2 checks checksums and licences against installed packs,
checks the record text and language against the actual passage, requires complete
coverage and verifies case links and reference expectations. `realEvaluation`
additionally requires installed author/edition metadata, a clean train/dev versus
held-out work, author, edition and character-5-gram audit, and exclusively
held-out scored records. Curators still need to attest canonical work identities,
reference-output origin and external model independence; matching a receipt does
not independently authenticate the external reference run. Invalid inputs are
rejected rather than reported as zero observations, and unsupported `kind` or
`metric` names report `unsupported_operation`.

#### Replay the frozen Latin and Ancient Greek baseline

The repository ships a constructed CC0 Latin and Ancient Greek v2 regression
manifest (`docs/benchmarks/study12_latin_greek_baseline_v2.json`), seven frozen
CoNLL-U files under `docs/benchmarks/study12/`, and an independent pure-Python
reference verifier (`tool/verify_study12_baseline.py`). The 43 assertions use
invented passages, synthetic split identities and deliberately altered predictions.
Version 2.0.1 identifies this as `syntheticRegression`; the original scores and
pack pins are unchanged. The Python verifier is not an executed CQP, Sketch
Engine, quanteda or official CoNLL scorer run. Executed independent Stanza/UD
comparisons on licensed Latin, Sanskrit and Ancient Greek released test samples
are in [the grammar pilot](research/study12-ud.md); the R/quanteda synthetic
comparison is in [the keyness reconciliation](research/study12-keyness.md).
Historical-corpus query parity and independently adjudicated reuse remain open. Replay the constructed suite:


```sh
# 1. Independently verify all manifest spans, statistics, and UD metrics in Python (zero Dart runtime)
python3 tool/verify_study12_baseline.py --check docs/benchmarks/study12_latin_greek_baseline_v2.json

# 2. Replay the full corpus + grammar baseline in CrispFolio CLI (exits 0 on pass, 2 on failure)
folio study-benchmark --manifest=@docs/benchmarks/study12_latin_greek_baseline_v2.json --format=verify

# 3. Replay only the multi-treebank grammar checks (Latin + Ancient Greek) via eval-ud
folio eval-ud --manifest=@docs/benchmarks/study12_latin_greek_baseline_v2.json --format=markdown
folio eval-ud --manifest=@docs/benchmarks/study12_latin_greek_baseline_v2.json --format=verify
```

### Measure scale, cancellation parity, and run-to-run diffs

Run the multi-scale benchmark across distinct works (default `10k` and `100k`, or
`100k` and `1M` tokens, or `--scales=installed`) to record cold/warm indexing,
index size, Dart VM peak RSS, separate **first-visible-hit** vs. **full-query**
median and 95th-percentile latencies, hardware/sample counts, and mid-flight
cancellation + clean restart parity for tables and review keys:

```sh
folio study-scale --scales=100000,1000000 --samples=9 --seed=42 --check_cancel=yes --format=markdown
folio study-scale --scales=installed --text=all --samples=9 --format=json > installed_scale.json
```

Baseline receipt measured on `linux` (4 CPUs, Dart 3.14.0, 9 samples, `pos=VERB & feat.Tense=Past`,
seed 42; saved in [`docs/benchmarks/study14_scale_baseline.json`](benchmarks/study14_scale_baseline.json)):

| Scale | Distinct works | Cold idx (ms) | Warm idx (ms) | First hit p50/p95 (ms) | Full query p50/p95 (ms) | Hits | Index (B) | Peak RSS (MiB) | Cancel/restart parity |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| 100k tokens | 6 (verified) | 564.47 | 196.35 | 1.83 / 29.38 | 4.64 / 38.11 | 9,700 | 501,961 | 1,025.5 | PASS (3,233/9,700 cancelled) |
| 1M tokens | 10 (verified) | 4,212.44 | 1,894.04 | 22.26 / 138.90 | 54.91 / 218.69 | 96,260 | 4,912,819 | 1,201.9 | PASS (32,086/96,260 cancelled) |

Compare any two pinned `study-benchmark`, `study-scale`, or `corpus_research`
JSON runs in the CLI, MCP (`study_diff`), or **Statistics → Benchmark suite → Compare runs**
in the Reader App. Diffs inspect regressions, improvements, metric shifts, timing
deltas, and `review_key` status changes while strictly stripping private notes and
restricted passage text (recording a `sanitization` proof count in every export):

```sh
folio study-diff --baseline=@run_v1.json --candidate=@run_v2.json --changed_only=yes --format=markdown
folio study-diff --baseline=@run_v1.json --candidate=@run_v2.json --format=verify   # exit code 2 on regressions
```

### Fixed-review-budget reuse evaluation across strata

Compare **lexical**, **exact-cosine semantic**, **indexed-HNSW semantic** (on the exact same vectors), **hybrid (RRF)**, and any pinned external baseline (such as a Passim export) on the same adjudicated cases across **Latin direct quotations**, **OCR noise**, **paraphrase**, **translated pairs**, **boilerplate**, **topical overlap**, and **shared sources**. Open **Text reuse → Fixed-Budget Reuse Evaluation** in the Reader App or run:

```sh
folio reuse-budget --dataset=@docs/benchmarks/study13_reuse_budget_v1.json \
  --external=@docs/benchmarks/study13_passim_baseline_v1.json --budget=10 --format=markdown
folio reuse-budget --dataset=@docs/benchmarks/study13_reuse_budget_v1.json \
  --external=@docs/benchmarks/study13_passim_baseline_v1.json --budget=10 --format=misses
```

The bundled reuse-budget panel uses invented CC0 texts, hand-specified vectors and
a **Passim-format fixture**, not an executed Passim run or unseen historical
adjudication. It checks the evaluator and import contract. An empirical reuse
claim needs a separately sourced and adjudicated dataset and the actual pinned
external run receipts.

Every report publishes global and per-stratum Recall@1/5/10 with 95% Wilson CIs, judged precision at the fixed budget (keeping unjudged rows and `shared_source` pairs strictly separate from hard-negative false positives), token-span IoU (marked `null` when offsets are absent), HNSW vs. exact cosine agreement on identical vectors, and a **side-by-side misses & competing sources** table. Attribution always remains a human scholarly decision.

### Evaluate the same ranked reuse candidates

Select **Directed ranking** in the Text reuse Reader, run the scan, and choose
**Copy ranking JSON**. Use **Copy Gold JSON** in the adjudication dialog for the
versioned adjudication bundle (private notes are excluded). Choose **Evaluate test gold
JSON** to score the saved visible ordering, or replay the identical ranking in CLI:

```sh
folio reuse source,target --directed=yes --ranking=yes --mode=all --json > rankings.json
folio eval-reuse --rankings=@rankings.json --gold=@gold.json --split=test --format=json
```

Saving a Reader ranking omits passage text. Direction, pack digests, ranking order,
token offsets and missing semantic-index IDs are retained. The evaluator selects
the explicit judgment split, rejects edition drift and train/dev work reuse, and
treats confirmed, allusion and paraphrase as positive; falsePositive and rejected
as explicit negatives; shared-source or other ambiguous labels are excluded.
Unjudged candidate rows remain separate, not false positives. Macro recall at
1/5/10 and reciprocal rank are calculated per target passage. The global review
budget is reported separately. Span IoU averages the best overlap per matched
annotated span, includes zero overlap, and is unavailable without offsets on both
sides. Missing semantic vectors make a ranking incomplete. Legacy gold CSV
evaluation remains a diagnostic, not equivalent to the adjudicated protocol.

### Evaluate grammar alignment

```sh
folio eval-ud --predicted_conllu=@prediction.conllu --gold_conllu=@gold.conllu --alignment=pretokenized --json
folio eval-ud --predicted_conllu=@prediction.conllu --gold_conllu=@gold.conllu --alignment=raw_text --json
folio eval-ud --manifest=@docs/benchmarks/study12_latin_greek_baseline_v2.json --format=verify
```

Pretokenized mode rejects the first differing sentence boundary or form. Raw-text
mode compares concatenated basic token forms and aligns exact character ranges,
reporting token/sentence coverage separately from annotation scores. If character
streams differ, grammar scores are unavailable. This limited alignment is not the
official CoNLL-2018 multiword-token scorer. Missing gold annotations are not scored;
missing predictions for scored gold count as errors, and root HEAD is distinguished
from missing HEAD in new CoNLL-U imports. UAS/LAS denominators and morphology
feature-level micro-F1 counts are exported, with unavailable metrics marked null.
When passed `--manifest=@file.json`, `folio eval-ud` validates v2 provenance and
evaluates every treebank declared under `ud_checks`, returning exit code `0` when
all assertions pass or `2` when any assertion fails under `--format=verify`.

For the external Latin and Sanskrit pretokenized Stanza comparison against the
official CoNLL-2018 scorer, see the [independent grammar pilot](research/study12-ud.md),
pinned sample manifest, replay workflow and scorer-comparison receipts.

## Take a table into the Workbench Console

Select **Open in Console** under Results. Review the generated command, then run it.
It contains the resolved recipe, including pack checksums and review notes. It reruns
the whole study, selecting one table for the pipeline. Append `| sort count desc | take 5`
to the `pos` command or `| count by=status` to the `reuse` command. Reuse rows link to
both readings. Check the command for private notes before sharing a script.

The same language works in `folio shell` and `folio run`. For example, after importing
the two packs above, try this short script in the Console or shell.

```text
$pos = research --recipe='{"version":1,"text":"lab-target","steps":[{"op":"features","layer":"pos"}]}' --table=features
$pos | sort count desc | take 5
```

The GUI's generated command also pins inputs. The example uses installed IDs for brevity.
Use `@file` from the regular CLI for large recipes. For sparse Matrix Market output,
document variables, TF-IDF and model templates, see `folio matrix`. The `features` table
and scripts below add coverage-aware counts and rates at passage granularity.

## A practical workflow

1. **Prepare the texts.** Import raw or annotated files, or choose installed packs. Use
   [UD CoNLL-U](https://universaldependencies.org/format.html) to bring in lemmas, POS, features
   and basic dependencies from a treebank. CrispFolio uses basic integer token rows. Keep
   original files if you need multiword-token ranges, empty nodes or enhanced graphs.
2. **Check coverage.** Look for absent or sparse layers before querying them. A present tag
   can still be wrong. Inspect a sample of each edition and language against expert annotation.
   Select comparable genres, periods and annotation conventions for the reference.
3. **Explore and script.** Add a step using the form. Edit any parameters directly in the JSON.
   Repeating an operation requires a distinct table ID. A query launched from Statistics can
   prefill a concordance. Scope settings belong to individual steps, so check the JSON before
   comparing tables. A change to the editor clears the previous output.
4. **Inspect the evidence.** Look at individual concordance lines and the actual texts behind a
   reuse score. Review candidates before drawing conclusions. A source may be a contemporary,
   a later translation or one of several witnesses to an older tradition.
5. **Keep the run and analyze the data.** Save a portable recipe for reuse on other corpora,
   a full JSON run for reproducibility, a methods summary or a CSV for the selected table.
   The GUI pages through ten rows at a time. CSV includes every returned row, including those
   beyond the current page. Retrieval limits still apply. The exported text can contain
   quotations and private notes. Review permissions before sharing and import CSV fields as
   data in spreadsheets.

### Optional offline neural annotation

The CLI can pipe the current tokens to a local process. The optional
[Stanza adapter](../tool/research_stanza.py) uses pretokenized input, treats each passage as a
sentence and checks that every predicted word still lines up with its input. Use a
sentence-segmented pack. Establish a separate environment with the chosen language model
before going offline. A typical one-time setup for Latin is

```sh
python3 -m pip install stanza
python3 -c "import stanza; stanza.download('la', processors='tokenize,pos,lemma,depparse')"
```

Keep the Stanza version, model packages and resource revision with the study. See the upstream
[model instructions](https://stanfordnlp.github.io/stanza/download_models.html) and
[pretokenized input documentation](https://stanfordnlp.github.io/stanza/tokenize.html).

```sh
# Produce a separate file for import into the GUI or CLI.
python3 tool/research_stanza.py la docs/research/target.conllu > predicted.conllu

# Alternatively update a working copy already in the CLI library.
folio tag-external working-copy --backend=stanza --cmd="python3 tool/research_stanza.py la"
```

The second command **writes the working pack**. It runs outside recipes. The existing external
bridge has a five-minute timeout. For large jobs, run the adapter on files and import the
output. It rejects changed tokenization, multiword-token ranges, empty nodes and malformed
basic trees. Enhanced dependencies and MISC remain as supplied and may need separate review.
The Flutter app can import the result without access to Python. To check a model on
held-out, independently annotated text, import the predictions and gold data as separate
editions with matching tokenization and run `folio eval-ud --predicted=pred --gold=gold`.
Report token mismatches alongside the accuracy and attachment scores. The four demo
sentences only exercise the workflow.

## Optional lexical candidate exclusions

Use `exclude_terms` on lexical `features` / `keyness` (surface or lemma),
`collocations` and `ngrams` steps. For example, an English collocation step:

```json
{"op":"collocations","query":"wisdom","layer":"form","exclude_terms":["the","of","and"],"window":5}
```

The Research recipe editor offers an editable, language-specific starter list
for supported languages. The exact list is saved in the resolved recipe and
methods appendix. Matching uses the pack’s normal search folding (case,
diacritics and language-specific orthography), but **does not merge counted
categories or delete tokens**. Filters apply before ranking limits, and rates,
keyness contingency-table margins, collocation windows and original token
positions do not change. N-grams are hidden only if *every* selected member
is excluded; a phrase such as `in the beginning` can still be counted.
A report with every observed category excluded returns no candidate rows;
use `coverage` or the unfiltered recipe for complete evidence. Comparisons
with exclusions need a shared folding convention. Grammatical counts,
lexical richness, concordances and stylometry do not accept this option.

This follows the distinction between configurable word selection in
[AntConc](https://antconc-manual.readthedocs.io/en/latest/word_list.html) and
[Sketch Engine](https://www.sketchengine.eu/quick-start-guide/word-list-lesson/),
and positional versus feature selection in
[quanteda](https://quanteda.io/reference/tokens_select.html). The preset is
an exploratory convenience, not a historically validated stoplist. Review
it for genre, era and language, especially negation and technical terms.

### Standalone Statistics, CLI and MCP

The standalone Statistics page has the same optional editable exclusion list.
Apply it to frequency/characteristic/near-word results, keyword and collocation
candidates, n-grams, and word/lemma matrix columns. Nonlexical matrix/keyness
units, richness, grammar, stylometry and concordances are not filtered.
Copy the JSON receipt alongside CSV data for the exact settings.

```sh
folio keyness demo --reference=reference --unit=word --exclude_terms=the,and
folio textometry demo --query=wisdom --exclude_terms=the,and
folio ngrams demo --n=3 --exclude_terms=the,and
folio matrix demo --unit=word --exclude_terms=the,and --min_docs=2 --max_docs=8
```

Matrix document-frequency bounds count distinct matrix rows containing a
feature, not occurrences. They are inclusive; with `by_part=yes`, parts
are rows. Removing columns leaves empty rows, document lengths, retained
raw counts, per-10k rates and TF-IDF cells intact. JSON receipts give the
requested bounds, document count, selected vocabulary and exact exclusion
list when filtering is in use. No automatic stoplist is inferred from
judgments or held-out corpora.

Topic modelling is a different operation: it *does* select modelling
vocabulary. Language-scoped default lists and independently editable custom
terms are folded per pack language. The JSON preprocessing receipt records
effective terms per language, unsupported defaults, requested/effective
document-frequency bounds and tokens before/after preprocessing. The
conservative defaults retain negators as stopwords are concerned, but
length, POS and document-frequency conditions still apply. The model
vocabulary intentionally changes relative to the prior multilingual union;
the old union is not a comparable scientific baseline. Use the same
parameters, inputs and model version for reproducibility.

### Portable lexical candidate profiles (version 1)

The research recipe editor can copy and paste an operation-specific lexical
candidate profile. Choose the corresponding analysis, layer and unit first,
then paste the JSON and add the step. The same profile can be embedded as
`lexical_profile` in a CLI/MCP research recipe:

```json
{
  "schema": "folio.lexical-candidate-profile",
  "version": 1,
  "normalization": "pack-search-fold-v1",
  "selection": "candidate-only-v1",
  "language": "en",
  "operation": "features",
  "layer": "surface",
  "document_unit": "pack",
  "exclude_terms": ["and", "the"]
}
```

This profile freezes the exact candidate selection, language, lexical layer
and analysis unit. It rejects incompatible or unknown versions; if a recipe
also gives `exclude_terms`, the canonical lists must agree. Old recipes
without a profile retain their original unfiltered/explicit-list behavior.
Profiles do not delete corpus tokens, fit topic models or impose text-reuse
anchor rules. Those policies use their own configuration/receipts and are
not silently translated into candidate profiles. Full replay also requires
the enclosing recipe's query/analysis parameters, input pins and engine
version.

## Recipe reference

```json
{
  "version": 1,
  "text": "lab-target",
  "reference": "lab-reference",
  "steps": [
    {"op": "coverage"},
    {"op": "features", "id": "voices", "layer": "morph:Voice", "unit": "passage"},
    {"op": "kwic", "query": "[pos=\"VERB\" & morph=\"Voice=Pass\"] [pos=\"ADP\" & lemma=\"a\"]"},
    {"op": "reuse", "feature": "surface", "marking": "unmarked_or_unknown"}
  ]
}
```

`text` selects the target, and `reference` selects comparison texts or potential sources.
Each accepts installed IDs separated by commas, `scope:NAME` or `all`. Target and reference
must be disjoint. A single recipe has 1–32 steps in order. Each `op` supplies the default
table ID. Override it with `id`, beginning with a letter and using letters, digits,
underscores and hyphens. Unknown settings are errors. The MCP tool `corpus_research` takes
a JSON string as `recipe`. The `@file` shorthand is a CLI feature of the named option.

| Operation | Settings and result |
| --- | --- |
| `coverage` | Per-pack presence of surface, lemma, POS, XPOS, relation, morphology and heads. A root relation counts as an annotated head. |
| `features` | Required `layer`. Use `unit` of `pack` (default), `part` (first reference component) or `passage`. Returns a complete long frequency table. |
| `examples` | Required `layer` and `value`. Show exact feature matches in text order. `window` defaults to 5 and `limit` to 100. Use 0 for all hits. `total_hits` counts matches before the limit. |
| `keyness` | Required `layer` and top-level `reference`. Pools counts on each side. Includes values found only in the reference. |
| `richness` | Per-pack tokens, types, hapaxes, TTR and moving-average TTR. `window` defaults to 50 and shrinks for shorter texts. |
| `kwic` | Required `query`. `window` 1–20, default 5. Sort by `document`, `node`, `left1` through `left3` or `right1` through `right3`. `limit` defaults to 0 for all hits. |
| `collocations` | Required `query`. `window` 1–20, default 5. `min_freq` defaults to 2. Rank by `metric` of `logDice`, `mi`, `mi3`, `tScore` or `logLikelihood`. One count per distinct neighbor per matched window. |
| `sketch` | Required `word`. Returns dependency partners or labeled positional neighbors per pack. `limit` defaults to 15 per relation. |
| `ngrams` | `n` 2–6, default 3. `skip` 0–3, default 0. `min_freq` defaults to 2. Includes range and joint PMI. |
| `reuse` | Directed lexical candidates from a reference. Options below. |
| `semantic` | One target and one or more sources, using existing compatible meaning indexes. Options below. |
| `graph_search` | Required `query` (`GraphQuery` template). Optional `features` (comma-separated columns), `fmt` (`otext` display format), `offset` (default 0), and `limit` (1–10,000, default 100). Automatically merges attached `.folio-layer` overlays and includes `total_matches`. |
| `graph_aggregate` | Required `query` and `group_by` (feature name, `@ref`, `@section`, or `@type`). Optional `cross_by` for tidy 2D cross-tabulations, `node_index` (default 0), and `cross_node_index` (defaults to `node_index`). |

`coverage`, `features`, `examples`, `richness`, `keyness` and `kwic` accept a TEI `structure` such as
`quote` or `-quote` and a `graph_node` selector for embedded graphs. KWIC retains spans
overlapping the selection and shows surrounding context. `keyness` can separately set
`reference_structure` and `reference_graph_node`. Unspecified sides use whole packs.
The [query examples](DH_WORKBENCH.md) show conjunctions, alternatives, wildcards, and
bounded repetition. This syntax supports a subset of CQP. A missing queried layer is an error.

`features` and `keyness` take `surface` (literal text), `lemma`, `pos`, `xpos`, `relation`,
`morph` (whole bundle) or `morph:Name` (case-sensitive attribute such as `morph:Case`).
Multiple values in one attribute remain one category. The lexical operations
`richness`, `collocations` and `ngrams` take `form` (default folded form) or `lemma` (indexed
lemmas required). `collocations`, `ngrams`, `reuse` and `semantic` default to `limit` 100,
with an allowed range of 1–10,000.

### Denominators and modeling

Each feature row includes total selected tokens, observed tokens, missing tokens and the
coverage fraction. `per_10k` uses observed tokens. A voice comparison therefore estimates
the distribution of **recorded voices**. Tokens without Voice can be grammatically inapplicable,
unannotated or ambiguous. They do not automatically count as active. A unit containing tokens
but no observed values has a null category and rate. A slice without selected tokens can
have no passage rows.

Signed G² uses the four cells of the value/other by target/reference table, without smoothing.
A positive sign indicates a higher target proportion. The log ratio is base 2. If either hit
count is zero, add 0.5 to all cells for the ratio alone. Both statistics are null if either
side has no observations. Pooled scores are exploratory. Correlated observations, multiple
comparisons and document imbalance require separate treatment.

```sh
python3 tool/research_matrix.py pos.csv > counts.csv
Rscript tool/research_matrix.R --per-10k pos.csv > rates.csv
```

Each converter uses only its standard library. Feed it one complete `features` table.
It keeps pack, unit, reference, layer and denominators, and names columns such as `pos=VERB`.
An absent category gets zero within an observed unit. An unobserved unit gets `NA`.
For very large vocabularies, keep the long CSV and use sparse tools instead of densifying it.

```r
source("tool/research_matrix.R")
x <- research_matrix("pos.csv", per_10k = TRUE)
tapply(x[["pos=VERB"]], x$pack, median, na.rm = TRUE)
```

```python
import pandas as pd
x = pd.read_csv("counts.csv", dtype={"pack": "string", "ref": "string"},
                keep_default_na=False, na_values={})
values = x.filter(regex=r"^pos=").replace("NA", float("nan")).astype(float)
rates = values.div(x["observed"].replace(0, float("nan")), axis=0) * 10_000
print(rates.groupby(x["pack"]).median())
```

For regression or diachronic analysis, join reviewed metadata by pack and reference. Model
counts with an appropriate exposure term and account for repeated samples from the same
work. The demonstration is too small to fit a meaningful model.

## Directed reuse review

Use `text` for the work in which you are looking for reuse. Use `reference` for one or more
possible sources. These roles express a hypothesis. Check dates, intermediaries and independent
witnesses before proposing direction. Include likely common sources as additional references.

**Lexical search** uses `mode` of `verbatim` (winnowed token shingles and local alignment),
`allusion` (rare shared vocabulary and proximity), or `hybrid` (default). For aligned
passages, `feature` can be `surface`, `spelling`, `lemma`, `domain`, `char` or `auto` (indexed lemma
when available, otherwise spelling). Explicit lemma or domain requests require that layer.
The allusion engine uses automatic lexical features for `domain`. Automatic choices can
differ between editions. Prefer a shared explicit setting when testing a hypothesis.

| Setting | Default | Meaning |
| --- | ---: | --- |
| `shingle_size` | 3 | Tokens per seed |
| `char_shingle_size` | 5 | Characters per seed for `char`, from 2 to 32 |
| `band_width` | 48 | Half-band for aligning long windows, from 1 to 512 |
| `gap_extend` | -1 | Score for extending a gap, from -10 to 0 |
| `common_source_ids` | [] | Array of IDs also included in `reference`, used to flag competing sources |
| `winnow_window` | 2 | Fingerprint selection window |
| `max_shingle_freq` | 120 | Frequent-seed cutoff to reduce boilerplate |
| `min_tokens` | 4 | Matched tokens in alignments or shared items in allusions |
| `min_identity` | 0.55 | Minimum fraction matched under the chosen normalization and OCR tolerance for aligned candidates |
| `ocr_tolerance` | 1 | Character edits tolerated in aligned words of at least four characters |

Local alignment is order-sensitive. Heavy reordering and corruption can defeat seeding.
The banded affine-gap alignment caps windows at 4,000 tokens per side. Inspect longer
parallels in the reader. The cluster numbers describe groups of overlapping spans among
the retained hits. `cluster_density` is the proportion of possible links present in the
group. A weak link between groups can remain unclustered and is still available for
review. Use the stable review key for joins across runs. Hybrid rank combines
different scoring heuristics. Scores and OCR-tolerant identity are unsuitable as probabilities.
`idf_distinctiveness` summarizes the inverse frequency of aligned wording. It is not a
significance test. A `common_source` hint can come from overlap on just one side of the
pair. Inspect all three passages before recording a shared source. `is_attributed` reports
the engine's half-span rule for explicit citations when markup exists. The `marking`
filter below uses any overlap and covers additional forms of evidence.

**Semantic search** can compare languages. First prepare both editions with one model,
using **Search by meaning** in the app or the commands below. Wait for preparation to
finish and repeat the preparation command as needed. The recipe itself uses only stored
directions. Use a model covering both languages.

```sh
folio prepare sblgnt --model=meaning
folio prepare vulgata --model=meaning
```

```json
{
  "version": 1,
  "text": "sblgnt",
  "reference": "vulgata",
  "steps": [
    {"op": "semantic", "model": "meaning", "offset": 0, "count": 20,
     "neighbors": 3, "min_cosine": 0.72, "limit": 50, "marking": "all"}
  ]
}
```

This example looks for parallels between known editions. It cannot determine which text
borrowed from another. The target range uses zero-based passage positions, including short
passages. `count` is capped at 1,000 per step. The meaning index skips passages with fewer
than three tokens. Each edition needs at least two indexed pieces for centering. Each
usable target direction queries source indexes by centered cosine. Only the best piece
of each source passage is considered. The best `neighbors` (1–50) survive across all
references per target passage. The markup filter precedes the final global `limit`.
This is exact retrieval over prepared vectors and can be slow for large references.
Tune thresholds on labeled examples in each language pair. Topic matches are common.

**Evidence and decisions** are shared across both channels.

- `marked` indicates recognized citation or quotation markup overlapping the target span.
  Evidence includes TEI `cit`, `quote`, `q`, `bibl`, selected citation types of `ref` and
  recorded quotation or fontes annotations. A marker can refer to a different source.
- `unmarked` requires a target containing at least one recognized marker elsewhere and no
  marker on this span. `unknown` indicates no recognized markers in the edition.
  Use `unmarked_or_unknown` to examine both groups. The default `all` keeps every group.
- Offsets are zero-based tokens in each pack. The end is exclusive. A reference identifies
  the first passage of the match. Semantic candidates have null alignment length and identity.
- Status begins as `candidate`. Choose `possible`, `supported`, `shared_source` or `rejected`
  and record evidence in a note. CLI users can add an entry to the recipe's `reviews` object
  under the returned `review_key`, for example `{"status":"possible","note":"Compare R.2"}`.
  The editor updates matching pairs in all tables. Save before closing. A revised span or a
  tighter filter may leave unmatched reviews, which the run lists separately.
- To evaluate a retrieval setting, freeze independently annotated positives and hard
  negatives, including the same topic without reuse and texts sharing a third source.
  Compare recall at a fixed review budget, precision among reviewed hits, and span overlap.
  Hold out whole works and report offsets, thresholds, language pair and OCR conditions.
  Treat unreviewed examples as unknown.

## Running large studies in the background (`folio study-job`)

For multi-edition corpora or recipes combining several analysis steps (coverage, feature tables, lexical diversity, concordances, and text reuse), use **`folio study-job`** (MCP tool `manage_study_jobs`, or **Run in background** in **Statistics → Research recipes**). Both the command line and the Reader share the same deterministic job ID (`study-<hash>` derived from the recipe, pack SHA-256 digests, recorded NLP/model provenance, and execution options) and store atomic `.folio-job.json` checkpoints under `<FOLIO_HOME>/jobs/` (or IndexedDB in browser builds).

### Quick workflow

```sh
# 1. Start a large multi-step study with an explicit working-set memory budget
folio study-job --action=run --recipe=@study.json --memory_budget_mb=128

# 2. Or execute in bounded chunks (pausing cleanly after 2 steps)
folio study-job --action=run --recipe=@study.json --batch_size=4 --max_steps=2

# 3. Inspect progress, phase, and staleness from any terminal or the Reader
folio study-job --action=list
folio study-job --action=status --job_id=study-a1b2c3d4e5f6

# 4. Resume after an interruption, cancellation, or restart without redoing finished steps
folio study-job --action=resume --job_id=study-a1b2c3d4e5f6

# 5. Export the completed result as JSON, a single CSV table, or a methods report
folio study-job --action=result --job_id=study-a1b2c3d4e5f6 --table=pos > pos.csv
folio study-job --action=result --job_id=study-a1b2c3d4e5f6 --format=methods
```

### Parameters (`folio study-job` / MCP `manage_study_jobs`)

| Parameter | Default | Description |
| --- | --- | --- |
| `--action` | `list` | One of `list`, `run`, `start`, `status`, `resume`, `retry`, `cancel`, `result`, or `delete`. |
| `--job_id` | *(auto)* | Explicit job ID, or omit on `run`/`start` to derive the shared deterministic `study-<12-hex>` ID automatically from recipe + pack digests + model provenance. |
| `--recipe` | — | Version 1 research recipe JSON (`@file` or inline). Required for `run`/`start`; optional for `resume`/`retry`. |
| `--table` | — | Print one named result table as UTF-8 CSV when returning results. |
| `--format` | `run` | Output format for completed results: `run` (full JSON), `recipe` (pinned recipe), `methods` (plain-text report), or `verify` (fail if any recipe check fails). |
| `--memory_budget_mb` | `128` | Soft working-set memory budget in MB (`16–4096`) used to size pack batches automatically. |
| `--batch_size` | `0` | Packs per atomic batch for pack-separable steps (`coverage`, `features`, `richness`, `sketch`, `graph_search`, `graph_aggregate`). `0` selects automatically from `--memory_budget_mb`. |
| `--max_steps` | `0` | Pause cleanly after completing at most N steps (`0` runs to completion). |
| `--force_restart` | `no` | Set `yes` to discard prior or stale checkpoints and restart from step 1. |

### Reliability guarantees

- **Atomic batch & step checkpointing:** Pack-separable steps (`coverage`, `features`, `richness`, `sketch`, `graph_search`, `graph_aggregate`) checkpoint every pack batch atomically; cross-pack steps (`keyness`, `kwic`, `collocations`, `ngrams`, `reuse`, `semantic`) checkpoint atomically on completion and warm persistent `.folio-ridx` sidecar indexes before lexical reuse scans.
- **Exact parity across interruptions:** Resuming a paused, cancelled, or restarted job reproduces the exact same tables, `review_key` identifiers, `unmatched_reviews`, and check summaries as an uninterrupted `folio research` run.
- **Automatic stale-result invalidation:** Whenever an installed edition’s bytes, recorded NLP/model provenance, recipe steps, or execution options change, `status` flags the job `stale` with explicit reasons (such as `input_changed:<id>` or `model_changed:<id>`) and `result` refuses to return outdated tables until you run `--action=retry` or `--force_restart=yes`.
- **In the Reader:** Open **Statistics → Research recipes**, pick a memory budget (`64–512 MB`), and click **Run in background** to track live phase progress, copy the shared CLI job ID, **Cancel** cleanly without losing finished checkpoints, or open **Background jobs** to resume, retry, inspect, or delete saved runs.

## Reproduction and limits

`--format=recipe` resolves scopes to actual IDs, fills defaults and pins all pack bytes by
SHA-256. A changed input causes replay to stop. Save the original before removing `pins`
for a deliberately new study. A full run includes this recipe, input metadata, engine
version, result tables and unmatched decisions. The methods export omits the quotation
snippets and individual review notes. Preserve the exact build, model files and prepared
directions separately. A pack checksum alone cannot identify external models.

The recipe editor and background job runner are designed for local studies on your machine or
browser storage. Try a small text or named scope first when tuning queries, then switch to
`folio study-job` (or **Run in background**) with an appropriate `--memory_budget_mb` for
multi-edition corpora. CrispFolio does not provide distributed cluster indexing,
general-purpose shell execution, a full CQP grammar, or automatic attribution decisions.

### Design references

- [Stata's Do-file Editor](https://www.stata.com/features/overview/do-file-editor/) and
  [CQP](https://cwb.sourceforge.io/files/CQP_Tutorial/) illustrate repeatable analyses
  and layered corpus queries.
- [Sketch Engine](https://www.sketchengine.eu/documentation/cql-word-sketches/) connects
  grammatical relations to concordances. [quanteda](https://quanteda.io/reference/dfm.html)
  supports the document-by-feature representation used in statistical analysis.
- [Passim](https://github.com/dasmiq/passim) and
  [TextPAIR](https://artfl-project.uchicago.edu/text-pair) separate retrieval and alignment.
  The candidate review here adds explicit target markup coverage and human decisions.
