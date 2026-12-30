# ARI-06: explicit cross-edition ranges and corroboration diagnostics

Research only. No reader promotion, no new model dependencies, no new CI
workflows. The old pooled qualification was already inspected; its replay is
not a new holdout. The local workspace was restored from the actual current
GitHub source. Corpus text and model weights are not committed.

## Explicit edition references

Read 34 TEI witnesses (17 paired works) from the pinned Arabic and Latin
Corpus v0.4.0 registry, CC BY-SA 4.0, Tier B. Verify the SHA-256, byte count and
edition licence before reading the work. The tool resolves an `edRef` to a
secondary bibliography and verifies the opposite primary bibliography. Exact
normalized bibliography equality discovers three schemes. Two narrowly
reviewed bibliographic variants (Madkour's Arabic printed volume and Bos's
Latin printed article) require the respective title, editor/publication and
page-range anchors in both references. All five are explicit cross-edition
references, not an assumption that equal labels in arbitrary editions align.
Other references, including manuscripts and unreviewed same-edition section
schemes, remain unpromoted.

| Work | Referenced edition units | Citing boundaries | Closed ranges | Withheld adjacent intervals |
| --- | --- | ---: | ---: | ---: |
| Alexander, *De sensu et sensato* | Théry Latin page/line | 59 | 58 | 0 |
| al-Fārābī, *De intellectu* | Bouyges Arabic paragraph | 39 | 30 | 8 |
| al-Ǧūzǧānī, Avicenna's prologue | Madkour Arabic page/line | 6 | 5 | 0 |
| Averroes, Middle Commentary on *De interpretatione* | Qassem/Butterworth/Harīdī Arabic page | 69 | 68 | 0 |
| Ibn al-Jazzār, *On Forgetfulness* | Bos Latin paragraph | 18 | 17 | 0 |
| **Total** | | **191** | **178** | **8** |

The 178 ranges include the 17 already reported Bos intervals; the 161
additional range records include 68 intervals derived from the previously
reviewed Averroes page-break evidence. Do not equate these records with new
reader links or semantic model successes. In particular, al-Fārābī's Arabic
witness has duplicated paragraph `2`, missing numbered paragraphs, an
unnumbered paragraph inside the 38–41 range, and a special unresolved citation
`35,3`. Eight adjacent candidate intervals consequently abstain. No interval
is constructed by jumping over an unresolved marker. Nonmonotone resolved
references cannot authorize overlapping ranges. For page-line schemas,
numbering is page-local and physical order must agree. All coordinates are
one-based **marker ordinals**, half-open, in the two pinned streams; these
are not app reader refs and cannot be converted to word offsets by interpolation.
Unclosed prefixes and suffixes remain unknown.

The bibliography gate was tested on all five reviewed schemes against all 17
opposite-language editions: five intended edition matches, **80 real wrong-work
controls rejected**, zero accepted wrong editions. This is a gate test, not
an independently human-annotated passage precision estimate; the sources
provide the positive ranges. Bidirectional queries return a *whole* closed
interval, never a fine alignment. A matched range does not imply absence of
extra or omitted words within it.

## Roster-stability replay, not an independent encoder

A rescue edge must be new (not a baseline edge) in its own scenario and every
eligible distinct recomputed roster, with at least two other eligible rosters.
A roster without either endpoint provides no evidence. Retain every baseline
edge; competing new edges abstain. This tests whether the pooled scorer
remains stable under changes to its competitors, using the prior committed
casewise decisions for exact reproducibility. It does not re-encode text or
establish independent semantic corroboration.

| Profile | Previously examined development, correct | Added errors | Previously examined medical/span panel, correct | Added errors |
| --- | ---: | ---: | ---: | ---: |
| Full | 42 → 56 | 0 | 21 → 21 | 0 |
| Partial | 56 → 91 | 0 | 14 → 14 | 0 |
| Short | 0 → 7 | 0 | 7 → 7 | 0 |
| Span | 76 → 76 | 0 | 30 → 30 | 3 |

56 correct repeated development decisions recovered, no new wrong/lost
correct links there. In the inspected medical/span panel, no new true
positives survive, and three wrong span additions persist. Baseline wrong
edges remain unchanged except for those three added wrong span edges; the
add-only guard is not a sanitizer. No profile qualifies. Do not deploy the
recipe simply because it is conservative on an old panel.

## New real-text context test without a model download

As a separate, inexpensive corroboration diagnostic, use the actual text
between explicit boundaries, retaining only local reading counts. Normalize
log word counts and character counts within each observed roster. Compare
both direct counts and relative neighboring lengths; require reciprocal
unique winners with absolute/relative thresholds and agreement between the
two complementary, correlated count views. A baseline uses only reciprocal
word-length distance. Gold labels are only used to construct the editorial
segmentation and score the candidate decisions; no equal-index score or
reference identifier is a feature. Counts and texts are not committed.

Select the 36 fixed add-only policies on 115 ranges (al-Fārābī, Ibn al-Jazzār,
Averroes); only after freezing the decision evaluate 63 ranges in Alexander
and al-Ǧūzǧānī. These works are separate from this method's development, not
newly discovered editions in the broader project. All 178 ranges have
nonempty readings on both sides. Each work has complete, source-deletion,
target-deletion and disjoint scenarios. Deletions are synthetic, not natural
omission annotations. Source positions refer to the segmented units, not free
passage matching. This is a model-free comparison, **not an E5 improvement**.
No policy offers positive exact-safe recall on development, so the baseline
is retained without evaluating unfrozen policies on the new panel. Baseline
correct/wrong are 6/8 of 267 reference opportunities on development and 4/2
of 145 on the separate panel. No promotion.

## Next

The direct-reference path is an independent source of high-quality, scoped
links. Before reader publication, map these marker ranges through the actual
TEI importer and verify against the exact pack digests and reader passage
addresses. Extend the discovery audit to long paired witnesses and alternate
translations, preserving ambiguity. For independent semantic corroboration,
re-encode a new translator-isolated roster with the existing E5 and a
separately trained permissive multilingual checkpoint, freeze exact-safe
addition policies on development, and qualify on genuine fine spans with
independent omission annotations. The length diagnostic and roster replay
are negative results, not candidate defaults.

## Reproduction

```sh
python tool/alcorpus_cited_ranges.py /path/to/verified-editions > /tmp/ari06-cited-ranges.json
python tool/benchmark_roster_corroboration.py docs/benchmarks > /tmp/ari06-roster-stability-replay.json
OPENBLAS_NUM_THREADS=1 python tool/benchmark_cited_context.py /path/to/verified-editions > /tmp/ari06-cited-context.json
ALCORPUS_CITATION_SNAPSHOT=/path/to/verified-editions PYTHONPATH=tool python -B -m unittest test_ari06_corroboration
```

[Range and bibliography audit](benchmarks/ari06-cited-ranges.json) ·
[Stability replay](benchmarks/ari06-roster-stability-replay.json) ·
[Context diagnostic](benchmarks/ari06-cited-context.json).
