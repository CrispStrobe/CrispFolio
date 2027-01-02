# Keyness and lexical distributions

[Handbook](README.md) · [Methods](../METHODOLOGY.md) · [Command index](../COMMAND_INDEX.md)

**Does one passive make the target distinctive?** Read the voice table in the [Latin study](../RESEARCH.md#try-a-complete-study). The target has one passive among three voice values and the reference has none among three. The signed statistic changes direction if you exchange the corpora. Report the two denominators alongside it. With these totals a claim about authorial preference would be premature.

For this task the main CLI command is `folio keyness` and the corresponding MCP tool is `corpus_keyness`. Check [prerequisites and example IDs](README.md) before running the examples.

## Keyness, Textometry, Vocab Growth, Trends, N-Grams & Stylometry

```sh
# Dispersion-aware keywords (Dunning G², Log Ratio, %DIFF, BIC, Range %, Gries DP, Welch's t)
folio keyness aug --reference=scope:chronicles --unit=morph --sort=welcht --limit=30

# Lexical richness (TTR, MATTR, hapax), 5-metric collocations, dispersion & 2D Correspondence Analysis
folio textometry scope:patristics --structure=quote --query='lemma:deus' --metric=logdice --ca=yes

# Cumulative Vocabulary Growth Curve V(N), hapax V1(N), Heaps's Law (K, β) & Zipf α
folio vocab-growth scope:patristics --steps=20 --format=csv > growth.csv

# Multi-word frequency trajectories with Mann–Kendall τ, Spearman ρ, OLS slope/R², and Pettitt change-point shift
folio trends aug deus,gratia,fides --segments=10

# Contiguous n-grams and k-skip lexical bundles
folio ngrams scope:patristics --n=3 --skip=1 --min_freq=3 --format=csv > bundles.csv

# Burrows's Delta authorship attribution (cosine, classic, or quadratic) + Newick tree
folio stylometry scope:patristics --target=aug --metric=cosine --mfw=100 --format=newick
```

Keyness uses the signed, **uncorrected full 2×2 likelihood-ratio statistic**
(term and all other features across both corpora). To compare to quanteda,
select `measure = "lr", correction = "none"`, not its default Williams
correction. This supersedes the earlier occurrence-only calculation:
historical G², BIC and rankings can differ, even with unchanged counts.
The log-ratio smoothing rule is unchanged. The bundled keyness synthetic fixture
now checks exact signed G² and log ratio, both corpus sizes and term counts;
`tool/study12_quanteda_keyness.R` independently evaluates the same fixture
in both corpus orientations using pinned quanteda source revisions. It compares
all raw (unrounded) CrispFolio observations after independently matching
the fixture's Latin v-to-u normalization with the independently calculated
four-cell statistic and log ratio, and the quanteda result with its documented
numerical convention. The pinned quanteda implementation adds 1e-9 inside its
logarithms even with `correction = "none"`; the exact statistic does not. Its
numerical difference is bounded by 2e-9 times the combined token count (plus
roundoff). Equal-rate and zero-frequency cases are included; a zero column
margin yields no finite quanteda G² and is reported as unsupported rather than
silently mapped to a score. These are synthetic regression checks, not a
held-out corpus benchmark. See the [reconciliation notes](../research/study12-keyness.md).
