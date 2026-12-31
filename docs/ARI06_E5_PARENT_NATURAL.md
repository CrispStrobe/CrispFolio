# ARI-06 · E5 parent corroboration on natural boundaries

Research only. **Greek–English parent-local recovery passed; Arabic–Latin
did not qualify.** No production default or general CI change. Eight focused
gate/projection tests and a synthetic integration smoke passed locally; the
separate [one-time CPU run](https://github.com/CrispStrobe/CrispFolio/actions/runs/52813669798)
also passed the focused tests, compiled the original Dart encoder and generated
434 genuine hash-bound 384-dimensional E5 vectors with no truncation.

## Frozen qualification

| Pair | Cases | Reference edges | Raw correct | Mass correct | Original interval correct | Revised interval correct | Parent-local correct | Wrong (all methods) | Parent-local unknown |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Greek–English | 48 | 917 | 322 | 353 | 360 | 360 | 362 | 202 | 0 |
| Arabic–Latin | 14 | 186 | 32 | 47 | 79 | 88 | 90 | 19 | 6 |

The global parent veto exactly reproduces the revised interval result in
both pairs. Parent-local adds two correct edges beyond revised interval
per pair, with **zero new confirmed wrong and zero lost correct**. Greek
also adds zero unknown; the two gains are distinct natural split edges
in the Crito mixed pools, one per direction (split correct 70 → 72).
Intact cases are unchanged relative to revised interval. Arabic adds
one unknown beyond revised interval and six beyond mass/raw; these six cases
repeat the same unmarked section-202 continuation edge. The two correct
gains are in the forward mixed pool. The original, not revised, interval
rule stays at 79/186 with zero unknown or new wrong. Do not treat unknown
as a true negative or silently relabel it from the model's output.

Absolute errors are not small: the 12 Greek absent-work cases contain
86 existing wrong edges, and **every absent-work Greek parent meets the
three-anchor threshold**; one Greek decoy parent also passes in a mixed
case. None supplies new wrong edges in this experiment, but the anchor
count is not a reliable stand-alone parent classifier. Arabic's two
absent-work cases have six existing wrong edges; neither decoy passes.
All views share the same encoder. The small Greek gain meets the frozen
incremental criterion, not a general production precision requirement.
No threshold or label was changed after scoring. Further new Arabic–Latin
works and stricter independent parent evidence are needed.

The complete [case-level receipt](benchmarks/e5-parent-natural.json)
preserves every addition/loss identity and reference status, audit hashes
and support counts. Its 62 scenarios reuse the original passages;
the totals are repeated edge decisions, not 62 independent samples.
The uploaded ZIP was retrieved and SHA-256 verified
(`8f88b5bc93f2d208deb2c607eb72d6dda69010ef1bc78576692986f0e9d4b89c`);
the committed JSON contains its complete decoded receipt.

## Approach

Retain the frozen raw split baseline, then measure the existing two-vote
chain, relative-parent, mass/position, and original and revised interval
extensions on identical pools. Use the CES lexical parent rule's unchanged
threshold: at least max(3, ceil(.02 × min(source-parent units, target-parent
units))) strict monotone anchors. The anchor set here is the original raw
baseline intersected with strict reciprocal balanced CSLS on the entire pool.
Crossing anchors, ties, additions, and local reranking cannot supply support.
This is semantic parent corroboration, not an independent second model.

Compare two frozen, exploratory variants:

- Global parent veto: retain all raw links; require support for each connected
  extension component from the revised interval method. Reject components
  touching more than one parent pair.
- Parent-local recovery: rerun the same semantic extension in each supported
  parent pair, with local interval coordinates. Import only extensions beyond
  the local raw method whose edge is also a unique global winner in the same
  direction in at least two of the three E5 views. Apply the same veto to
  the combined proposals; retain the immutable global raw baseline.

These are deliberately conservative: they can withhold real edges. Compare
exact additions and losses against raw, mass and revised interval methods.
For each language separately, qualification requires positive correct gain
over raw, no new wrong or unknown edges or lost correct edges in **any** case
against all three comparators, and improvement over revised interval (additional
correct or removed wrong). Failure or no improvement means no promotion.
The cases repeat underlying passages and are not independent discoveries.

## Natural holdouts and limitations

- [Ugarit Alignment Gold Standards](https://github.com/UgaritAlignment/Alignment-Gold-Standards/tree/71ecd92479ae7025a6d3a3b340edf14ffe148281),
  Greek–English, 42 newly selected annotation rows over *Iliad*, *Crito* and
  *Cyropaedia*. The pinned prior retrieval rosters exclude 90 row IDs;
  exact normalized source and target row repeats are rejected too.
  Rows are kept in corpus order within each parent (some original rows are
  skipped), then split only on existing punctuation, not fixed length.
  The gold projection is an edge if a human sure word link intersects both
  segments. Any same-row edge not supported by a sure word link is unknown
  (including possible-only annotations), and cross-row links are mismatches
  according to the corpus pairing. This is not exhaustive semantic span
  adjudication, nor a claim that the source corpus is new to ARI-06 or E5.
- [Arabic and Latin Corpus v0.4.0](https://doi.org/10.5281/zenodo.21065898),
  Alhazen's *Configuration of the World*, solar-orbit section: Arabic
  body paragraphs 80–94 and Latin 22–26, zero-based; 15:5 natural
  paragraphs, 16 section-overlap proxy edges derived from the edition
  milestones (sections 186–209; the Latin witness lacks a marker for 187).
  Latin paragraph 24 starts with unmarked continuation of section 202;
  the possible edge for that continuation is unknown rather than wrong.
  This is a new passage in the same work as the recently committed interval
  study (which used Arabic 5–18 and Latin 0–5), **not a fresh author/work**.
  Scholarly section markers are a structural proxy, not exhaustive human
  sentence alignments. Five original paragraphs of Theodosius'
  *On Habitations* on each side act only as same-domain cross-work negatives,
  with no claim about their within-work pairing.
- Both directions, intact, competing parents, explicit cross-work negatives,
  and fixed deletion/swap stress cases (not additional natural observations).
  Original punctuation/paragraph units are never artificially split for
  gold; their E5 inputs use existing 24-word windows. No labels or original
  row IDs are supplied to predictors. No source text, model, or embeddings
  are stored in the repository.

## Reproduce with the existing E5-small checkpoint

Install the existing benchmark requirements, resolve the Dart workspace
and compile the normal encoder. Source downloads are pinned by bytes and
SHA-256 before preparation. The evaluator validates exact encoding/cache
identity, prompt, nontruncation, vector dimensions and normalization.

~~~sh
python -m pip install -r tool/requirements-benchmarks.txt
dart pub get
dart compile exe tool/encode_tatoeba_retrieval.dart -o /tmp/e5-encode
python tool/prepare_e5_parent_natural.py "$SOURCES" "$FRESH" --fetch
/tmp/e5-encode "$FRESH/encoding.json" "$E5_SMALL" "$FRESH/vectors.jsonl"
OPENBLAS_NUM_THREADS=1 python tool/benchmark_e5_parent_natural.py "$FRESH" "$FRESH/vectors.jsonl" > "$FRESH/receipt.json"
PYTHONPATH=tool python -m unittest discover -s tool -p 'test_*parent*.py'
PYTHONPATH=tool python -m unittest discover -s tool -p test_prepare_e5_parent_natural.py
~~~

Use the reader's multilingual-e5-small Q8_0 GGUF (MIT, revision
178420da727e544c2689e89b6648b205ad176eda, SHA-256
0a34067a40f25d3149b36885faa62bee0e5284d0f9edc102acfc00e115d953e8).
The receipt includes case-level reference edge deltas, support/threshold
counts, source hashes and separate qualification flags, with no text/vectors.

Follow-up: the [ordered reciprocal parent challenge](ARI06_ORDERED_PARENT_CHALLENGE.md) tests reject-only parent validation against the skip-path method over two further passage-disjoint rosters, separating additive recovery and dual-window failure modes.
