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
- Direct `textometry` cannot yet constrain its collocation, dispersion or
  correspondence-analysis helper by a TEI/graph selector. A scoped analysis
  can return richness, but rejects combinations that would otherwise return
  full-pack values under a scoped label. Similarly, a scoped word sketch does
  not silently export an unscoped collocation network. Separate validation
  is needed before implementing genuinely scoped window geometry and
  denominators.

No global lexical filtering is added to stylometry, trends or concordance,
and no existing raw export columns are changed.
