# CES lexical residual: local corroboration on complete books and later passages

Offline ARI-06 method research; no reader integration. The independent
[human CES corpus](https://github.com/fyvo/TransReadAlignments/tree/12efc3bab7667da6a2757bf14d4025452a1bc31f/dat/novels), pinned at
`12efc3bab7667da6a2757bf14d4025452a1bc31f`, supplies previously annotated
English–French sentence alignment groups ([annotation and database licence CC BY-SA 4.0](https://github.com/fyvo/TransReadAlignments/blob/12efc3bab7667da6a2757bf14d4025452a1bc31f/dat/novels/README.md)).
We publish only fingerprints, aggregate counts and zero-based edge IDs, not
source text or a learned lexical table. See [the preceding parent experiment](ARI06_CES_LEXICAL_PARENT.md).

## Complete-book challenge to the previous rule

The previous density-based parent gate was frozen before scoring two new
positive complete works **for this lexical method**. Its original Proust
receipt was replayed independently in CPU JavaScript: all six case counts and
all exact changed-edge lists matched, including +60 compatible decisions and
zero new wrong, unknown or lost links. The training counts were reproduced
(860 usable groups, five excluded duplicates, 303 associations). The original
Python table digest is recorded separately, not claimed for the independent
port. All 30 UTF-8 files from ten works were checked against their pinned Git
blob IDs; annotation units were unique and completely covered.

| Complete new positive work | Compatible gold (six scenarios) | Surface baseline | Previous global gate | New wrong under global gate |
|---|---:|---:|---:|---:|
| Alice's Adventures in Wonderland (EN/FR 836/941 units) | 4,252 | 44 | 44 | 0 |
| Candide (1,524/1,346) | 6,672 | 280 | 470 | 8 |

Alice's 12 monotone anchors fell below the density requirement of 17. Candide's
71 anchors passed its requirement of 27 but failed the exact error gate.
Global parent identity does not ensure local passage identity. Alice's Henri
Bué edition is not new to the wider project; Candide is a separate pinned
edition witness, without an asserted translator attribution.

## Local gate

Keep the existing trained lexical evidence, strict full-roster reciprocal
winner and margin policy, normalized exact-duplicate veto, surface baseline,
and no-rematching semantics. Require the candidate to be strictly bracketed
by the closest preceding and following source-position surface anchors
within **the same candidate parent**. If source and target anchor distances
are \(d_s,d_t\), require \(d_s\le S\), \(1/R\le d_t/d_s\le R\), and the
absolute difference of fractional positions within the bracket no greater
than \(T\). No extrapolation, cross-parent bridging, cherry-picking anchors
or reranking. Reference labels are available only for scoring.

After observing the aggregate global-gate failures, choose among 24 policies
on earlier complete Emma, Les Travailleurs de la mer and Du côté de chez
Swann, using their existing held-out negative passages. Maximise distinct
compatible added edges, then scenario gains, then prefer smaller spans,
tolerance and ratio, subject to no newly wrong, newly unknown or lost
compatible edge. All 24 qualified on this development set. The selected
\((S,T,R)=(96,0.20,1.5)\) added 108 compatible scenario decisions (27
distinct edges); freeze it before scoring the later positive tails.
This is method selection on known material, not blind evidence.

## Frozen replay and positive-tail qualification

| Work | Gold | Baseline correct → local correct | Distinct gains | Baseline wrong → local wrong | New wrong / unknown / lost |
|---|---:|---:|---:|---:|---:|
| Alice (complete replay) | 4,252 | 44 → 68 (+24) | 8 | 8 → 8 | 0 / 0 / 0 |
| Candide (complete replay) | 6,672 | 280 → 466 (+186) | 47 | 4 → 4 | 0 / 0 / 0 |
| Zola, La Faute de l'abbé Mouret (tail) | 604 | 55 → 78 (+23) | 8 | 4 → 4 | 0 / 0 / 0 |
| Rousseau, Les Confessions (tail) | 956 | 40 → 44 (+4) | 1 | 4 → 4 | 0 / 0 / 0 |
| Cooper, The Last of the Mohicans (tail) | 512 | 51 → 64 (+13) | 4 | 0 → 0 | 0 / 0 / 0 |

Complete replays add 210 scenario decisions / 55 unique compatible edges.
Later positive tails add 40 scenario decisions / 13 unique compatible edges
(11 in intact pools), with unchanged existing wrong decisions. The tails
begin at unit 96 independently on each edition side; any partially clipped
group is unknown, not null or partial gold. Entirely absent and mixed candidate
pools include pinned Alice/Candide decoy slices. Cross-work matches count as
wrong even for clipped source units. Earlier positive prefixes and some
decoy passages of these three works were used before: these are fresh
positive passages, **not three unseen translators**. Alice and Candide are
replays after reviewing aggregate global-gate results, not a second blind
qualification. Complete new works to the lexical method should not be
conflated with new translators to E5.

Present results show a safer tradeoff, not universal superiority: vs the
global gate, the local guard foregoes four safe Candide decisions, ten Zola
and four Rousseau decisions, while eliminating the eight Candide and four
Cooper newly wrong decisions. Existing baseline wrong decisions are not
fixed. Scenario counts repeat intact, mixed and reverse decisions. Cartesian
compatibility with group annotations is not sure word alignment and the
one-to-one method does not recover full natural multi-unit groups.

## Reproduction / limits

[Exact receipt](benchmarks/ces-lexical-local-bracket.json) includes the complete
policy grid, original failures, exact changed-edge IDs, source pin hashes,
and qualification results. No embeddings, paid model calls or CI changes
are required. The measurements were run via an independent CPU JavaScript
port because the local execution volume/shell was unavailable. The Python
driver deliberately reuses the established lexical scorer and verifies the
prior table hash, selection grid and exact changed edges against the receipt;
it still needs a Python execution of the full corpus here.

With the pinned ten corpus directories in a local directory, install
`tool/requirements-benchmarks.txt` in your existing environment:

```sh
PYTHONPATH=tool python -m unittest discover -s tool -p test_confirm_ces_lexical_local.py
python tool/confirm_ces_lexical_local.py /path/to/LIMSI --verify
```

No automatic corpus download, workflow change, or reader-facing threshold.
Keep offline until renewed blind positive evidence on completely unseen
translators and short historical natural-boundary constituents shows gains
under the same zero-new-wrong/unknown/lost gate.
