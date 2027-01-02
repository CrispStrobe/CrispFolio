# Witness relationships

[Handbook](README.md) · [Methods](../METHODOLOGY.md) · [Command index](../COMMAND_INDEX.md)

**Which groupings depend on a single reading?** Inspect shared coverage and agreement before inferring a tree. Repeat the analysis with uncertain sites excluded. Record the root, character coding and number of bootstrap replicates. A well-supported cluster may still reflect a shared exemplar, contamination or editorial normalisation.

For this task the main CLI command is `folio stemma` and the corresponding MCP tool is `witness_stemma`. Check [prerequisites and example IDs](README.md) before running the examples.

## Phylogenetic stemmatology, PAUP* diagnostics & CBGM (`folio stemma`, `folio stemma-diagnostics`, `folio family`)
Complement editorial **CBGM** (`folio family`, `folio arose`) with Neighbor-Joining/UPGMA trees, outgroup or midpoint rooting, bootstrap clade support, NJ-vs-UPGMA Robinson–Foulds topology distance, PAUP* per-site & ensemble Consistency Index (`CI`) and Retention Index (`RI`) homoplasy detection, Bandelt–Dress **Split Decomposition**, and standalone publication-grade vector **SVG** stemma rendering:

```sh
folio stemma my-apparatus --method=splits --bootstrap=100
folio stemma wit-a,wit-b,wit-c,wit-d --export=nexus > witnesses.nex
folio stemma wit-a,wit-b,wit-c,wit-d --export=splits-nexus > splits.nex
folio stemma --graphml="$(cat external.graphml)" --method=nj --export=newick

# Root at an outgroup (or midpoint), inspect PAUP* CI/RI homoplasy, and render a vector SVG stemma
folio stemma-diagnostics my-apparatus --root=midpoint --bootstrap=100 --format=svg > stemma.svg
folio stemma-diagnostics my-apparatus --root=CodexA --format=csv > site_ci_ri.csv
```

In the Reader App, open **Family of the witnesses** and toggle **Phylogeny & splits** to switch rooting (**Midpoint**, **Unrooted**, or any **Outgroup** witness), view the phylogram canvas, Fitch parsimony score, PAUP* `CI`/`RI` & homoplastic site counts, NJ↔UPGMA Robinson–Foulds distance, bootstrap support, contamination metrics, and one-click **Copy Stemma SVG**, Newick, NEXUS, SplitsTree, and Agreement CSV buttons.
