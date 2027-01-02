# Intertextuality and networks

[Handbook](README.md) · [Methods](../METHODOLOGY.md) · [Command index](../COMMAND_INDEX.md)

**Could two passages share an earlier source?** Choose a proposed pair and a plausible common source. Examine the full contexts and chronology before assigning direction. Export one network with reviewed links only and one with candidates. Identify any central node whose prominence depends on unreviewed edges.

For this task the main CLI command is `folio intertext-network` and the corresponding MCP tool is `corpus_intertext_network`. Check [prerequisites and example IDs](README.md) before running the examples.

## Multi-Evidence Intertextuality Network (`folio intertext-network`)
Combine explicit TEI citations / *apparatus fontium*, candidate lexical reuse, literary/conceptual allusions, cross-lingual semantic paraphrases, and human-reviewed adjudications into one filterable directed network while keeping every evidence channel strictly distinct:

| Parameter | Default | Description |
|---|---|---|
| `text` *(required)* | — | Text ID(s), `all`, or `scope:<name>` |
| `--evidence` | `all` | Comma-separated evidence channels to retain: `all`, `explicitCitation`, `lexical`, `allusive`, `semantic`, `reviewed` |
| `--mode` | `hybrid` | Reuse detection mode (`hybrid`, `verbatim`, `allusion`, `tesserae`, or `all`) |
| `--common_source` | *(none)* | Optional comma-separated canonical anchor IDs (e.g., `vulgata,sblgnt`) to flag competing common sources |
| `--reviews` | *(none)* | Optional reviewer/adjudication decisions file (`@file` supported) to incorporate `reviewed` links |
| `--min_weight` | `0.0` | Minimum edge weight/score filter |
| `--uncertain_only` | `no` | `yes`: keep only edges with uncertain, contemporary, or reversed chronological direction |
| `--include_unmatched` | `yes` | `yes`: surface external cited works/passages not installed in your library as unmatched bridges |
| `--format` | `text` | `text`, `json`, `csv` (with `# filter=...` metadata), `graphml` (for Gephi/Cytoscape), or color-coded `dot` |

```sh
# Build a full multi-evidence network (explicit + lexical + allusive + reviewed) and export GraphML
folio intertext-network vul,aug,thom --mode=hybrid --common_source=vul --reviews=@adjudicated.csv --format=graphml > intertext.graphml

# Export only human-reviewed and explicit citations to CSV (preserving filter metadata)
folio intertext-network vul,aug,thom --evidence=reviewed,explicitCitation --reviews=@adjudicated.csv --format=csv > reviewed_edges.csv
```

In the Reader App, open **Text reuse** from Statistics or Phrases to toggle **All languages**, **Unattributed only**, **Common-source anchor** chips, `tesserae` allusion mode, inline color-coded **word alignment diffs**, Passim **Consensus MSA** multi-witness views with **Copy MSA** in the Clusters tab, the interactive section-by-section **Heatmap** tab (with **Copy Heatmap SVG** and **Copy Heatmap CSV**), the multi-evidence **Network** tab (filtering Explicit, Lexical, Allusive, Semantic, and Reviewed links separately, flagging competing common sources, uncertain/reversed chronology, and unmatched external bridges, jumping straight to side-by-side aligned readings, and copying filter-preserving CSV/GraphML), the toolbar **Blinded Review & Adjudication** dialog (one-tap blinded JSONL export, paste-to-merge IAA calculator with Cohen’s $\kappa$ / Fleiss’s $\kappa$ / Krippendorff’s $\alpha$ / edition-drift alerts, conflict-preserving adjudication chips, and held-out gold CSV export), the toolbar **Corpus Sidecar Indexes** dialog, licence-guarded **AI triage prompt** / **AI blocked** controls, automatic **OCR uncertainty** banners when provisional OCR packs are included, **Record fontium** / batch **Record all fontium** / **False positive** triage actions, and one-click CSV or GraphML export.
