# Direct statistical command receipts

JSON results for standalone textometry, keyness, DFM/matrix, n-grams, vocabulary
growth, concordance, stylometry, trends, sketch and sketch-diff now carry a
`methods_receipt` with schema `folio.statistics-receipt`, version 1. It records
the release/build/commit label, exact operation/options, normalization and
lexical selection policy, explicit exclusions, resolved input roles and
edition SHA-256 digests, token counts, passage counts and layer inventories.
The matrix receipt includes effective document-frequency selection and a
digest of its literal exported CSV/TSV/Matrix Market/script when requested.
Several other raw exports carry their matching digest as well.

Use the command's normal raw format for interoperability, or the CLI global
`--json` flag to retain a machine-readable envelope containing both the raw
output and the receipt. MCP and Workbench command JSON return the same
receipt. Raw CSV/TSV formats are deliberately not prefixed with metadata rows:
this would break standard readers. Retain the JSON companion with the table
for reproducibility; a raw CSV on its own does not pin the input provenance.
Reader-specific local exports and the remaining specialist commands require
their own follow-up receipt coverage.

Two correctness safeguards:

- A keyness run with implicit reference `all` and no structural selector must
  exclude target packs. If no independent reference remains, fail rather
  than silently comparing the corpus to itself. For explicitly overlapping
  or same-edition structural comparisons, the receipt discloses overlapping
  pack IDs and both actual input roles; overlap is not independent evidence.
- Direct `textometry` constrains collocations, dispersion and correspondence
  analysis by an exact passage/part, TEI selector or CorpusGraph selector
  (combined by intersection). The receipt records the retained original-token
  count for every pack. Query spans must be wholly retained; collocation
  windows end at the first unselected token or passage boundary. There is no
  artificial adjacency across removed spans. Dispersion uses eligible part
  sizes; correspondence analysis uses only selected features and nonempty
  rows. Scoped sketch relations require retained endpoints and bridge tokens;
  every hop of the optional lexical graph uses the same scoped windows.
  KWIC retains full-document context and original offsets intentionally, but
  counts only wholly selected nodes and uses selected-token dispersion
  denominators (reported separately from barcode document length).
  MATTR describes the retained token sequence, not original window geometry.

Direct textometry now defaults to `opportunity=token-context`. All selected
lexical positions except the union of retained query-node positions are the
population. Context is the union of the original contiguous windows; each
position belongs to near or far exactly once. The result exports query-match,
excluded-node, context and background counts and one four-cell table per
candidate. The signed likelihood ratio is positive for enrichment, negative
for depletion and zero with a degenerate margin. LogDice, MI, MI³ and t-score
use the context-token and term marginals, not the traditional hit-window
population. These are descriptive statistics; individual spatially dependent
corpus tokens are not independent trials. Stopword exclusions only hide
candidate rows and never change the contingency margins.

For old results, explicitly select `opportunity=legacy-window`. The legacy
method counts a word type once per query window but uses corpus token
frequency as the marginal. Overlaps can share occurrences, so it is only a
ranking heuristic, not a proper disjoint contingency table. The library's
existing `collocationsFor` default preserves legacy replay; use
`collocationContextAnalysis` for the table or explicitly select
`CollocationOpportunity.uniqueTokenContext`. The undirected lexical network
retains its legacy convention (labeled as such); grammatical word-sketch
relations are separate. Reader collocation tables use the new context ranking
and the supplied search hits rather than executing the query again; Reader
collocations, hit dispersion, brushed KWIC, and Word Sketch enforce the same
original-token part and TEI structure scope and share the
`folio.statistics-receipt` v1 provenance builder (`surface: "reader"`) with CLI
and MCP commands.

### Correspondence analysis

Direct textometry and Reader use the same scoped original-token table: per
part for one pack, per pack for multiple packs, normalized lemma or word
(form fallback). The JSON result includes population metadata (source row
count before row cap, selected/excluded row labels, selected features, and
input/retained lexical-token counts after row/column selection). A row with
no mass in the selected columns is removed, not placed at the origin.
Rank-zero/one-margin tables have no plotted axes. Percent inertia is already
a percentage, not a fraction. Both CLI and Reader JSON receipts export
unrounded coordinates for all selected features and exact total inertia;
human display rounds its values.

The Reader intentionally uses first 24 nonempty part rows and top 60 terms.
Replay this with `ca=yes ca_max_rows=24 ca_max_columns=60` and the same
part or TEI selection (also prefilled by the Workbench Console button).
The CLI default remains all nonempty rows and the top 100 features; the
feature limit is explicit. Changing the feature population changes CA itself,
unlike candidate-only term exclusion in collocations. No automatic stopword
exclusions are applied.

### Reader GUI receipts

`StatisticsPage` (`Copy statistics JSON receipt`, `Copy collocation JSON receipt`,
`Copy CA JSON receipt`, `Copy DFM JSON receipt`, `Copy keyness JSON receipt`,
`Copy n-gram JSON receipt`) and `WordSketchPage` (`Copy Word Sketch JSON receipt`)
emit `folio.statistics-receipt` v1 envelopes via `buildStatisticsReceipt` with
`surface: "reader"`, engine version, input pack SHA-256 byte digests, active
part/TEI `effective_selection` token counts, `exclude_terms`, settings, and
`output_sha256`.

No global lexical filtering is added to stylometry, trends or concordance,
and no existing raw export columns are changed.

### Reader supplied-hit statistics

The Reader's part and TEI selectors intersect the original token positions.
Collocations, dispersion and KWIC use only the supplied spans fully inside
that intersection; KWIC can still display surrounding document context.
An incomplete search result remains incomplete. The scope summary shows
retained and supplied match counts and the selected token denominator.

**Copy hit statistics JSON** returns `folio.reader-hit-textometry` version 1:
the pack identity and SHA-256, engine version, query label, source match
count, scope, metric, window, minimum count, candidate limit and exclusions,
exact retained passages and half-open original offsets, the unrounded
context population/contingencies and the dispersion population and part
rows. This represents the actual supplied hit subset, not a reconstruction
of it from the query string. Offsets and the pack digest must be checked
together. The console command reproduces the scope and settings but runs a
fresh query and may therefore return a larger hit population.

The CLI supports `min_freq` (default 2); the Reader uses 1 and a limit of 25.
CLI token-context and dispersion JSON use unrounded numeric statistics;
only human-readable output rounds them. `dispersion.part_rows` includes
each part's eligible-token denominator, match count and per-10k rate.
Candidate exclusions remain explicit and do not alter the denominators.
