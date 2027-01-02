# Stylometry and clustering

[Handbook](README.md) · [Methods](../METHODOLOGY.md) · [Command index](../COMMAND_INDEX.md)

**Does grouping follow authorship or vocabulary shared by a genre?** Start with several independent works per author. Compare a model based on frequent forms with one excluding names and quotations. Save both sets of coordinates. Treat overlapping windows as correlated observations. Check a surprising shift against chapter boundaries and changes of speaker.

For this task the main CLI command is `folio stylometry` and the corresponding MCP tool is `corpus_stylometry`. Check [prerequisites and example IDs](README.md) before running the examples.

## PCA, Document Clustering & Rolling Stylometry (`folio cluster`, `folio rolling-style`)
Run multivariate modeling directly on any corpus Document-Feature Matrix without leaving CrispFolio:

| Command | Key Parameters | What It Computes |
|---|---|---|
| `folio cluster` | `text*`, `--method=ward\|average\|complete\|kmeans\|pca`, `--k=3`, `--unit=auto`, `--weighting=tfidf`, `--by_part=no`, `--max_features=250`, `--seed=42`, `--format=text\|json\|csv\|newick` | Principal Component Analysis (coordinates, explained variance %, top positive/negative feature loadings), K-Means++ or hierarchical clustering (`ward`, `average`, `complete`), Silhouette quality score, distinctive features per cluster, and Newick dendrogram |
| `folio rolling-style` | `target*`, `--references*`, `--window=500`, `--step=250`, `--mfw=100`, `--metric=cosine\|classic\|quadratic`, `--format=text\|json\|csv` | R `stylo`-style sliding-window authorship attribution across a long target text, reporting per-window closest reference, runner-up margin, attribution share %, and detected stylistic/authorship shift breakpoints |

```sh
# Hierarchical Ward clustering + Silhouette score + Newick dendrogram
folio cluster scope:patristics --method=ward --k=3 --weighting=tfidf --format=newick

# PCA coordinates & feature loadings for plotting
folio cluster scope:patristics --method=pca --format=csv > pca_coords.csv

# Sliding-window rolling attribution to detect composite sections or interpolations
folio rolling-style pseudo_aristotle --references=aristotle,alexander,proclus --window=400 --step=200 --format=csv > rolling.csv
```
