# How often does the Latin heading wording recur?

Only **one of ten** sampled Arabic occurrences had the exact Latin wording predicted by the [heading index](alcorpus-terms.md). Seven passages used different wording and two were uncertain. The exact match was الحق with *veritas* in II.4. In III.9 the same Arabic spelling modifies a noun and the translation uses *verae*.

This is a test of literal reuse. A reader searching for *entis* alone would miss the first comparison in III.2, where the Latin uses *esse*. Even expanding the query to *ens* risks selecting a later comparison on the same line of argument. Show the surrounding passage and keep the heading phrase as a search suggestion.

## Selection and scoring

The [frozen index](https://github.com/CrispStrobe/CrispFolio/blob/4cc3b2a95b8616abd7de4a4786bf727325616ec5/docs/alcorpus-chapters.json) contains twelve candidate pairs from al-Fārābī and book I of Ibn Sīnā’s *Metaphysics*. The test covers all four chapters of book II and ten of book III of the latter work. None supplied the original candidates. The same reviewer selected and assessed the passages.

1. In each Arabic chapter, read body paragraphs in order. Exclude headings, notes and editorial corrections, retaining the original reading. Collapse whitespace and remove U+064B–U+0652 and U+0670 for matching only.
2. Take the first occurrence of each candidate per chapter between Unicode letter boundaries, allowing one initial و or ف. Use no stemming or other clitic stripping. Only three of twelve phrases occurred. The other nine have no score.
3. Locate the corresponding assertion in the Latin chapter by context. Compare the predicted phrase against its rendering, ignoring case, whitespace variation and line-end hyphenation. An occurrence elsewhere in the chapter earns no credit. Record doubtful correspondences separately.
4. Count exact matches over all selected occurrences (1/10) and over determinate cases (1/8). Neither figure estimates lexical accuracy across authors. A second reader should assess the senses without seeing these judgments. Reserve fresh chapters for any revised matching rules.

## Evidence

Locations give printed page.line and chapter-local TEI paragraph. The Latin column quotes a short cue around the relevant wording. The [concordance data](alcorpus-chapters.json) records the source digests, credits, chapter ranges and individual checks under `screen`.

| Chapter | Arabic | Predicted Latin | Arabic location | Latin location | Latin cue | Result |
| --- | --- | --- | --- | --- | --- | --- |
| II.1 | الموجود | entis | 45.9 ¶2 | 65.9 ¶2 | esse duobus modis | different |
| II.4 | الحق | veritas | 65.3 ¶3 | 95.81 ¶3 | veritas sit in una | exact |
| III.1 | موضوع هذا العلم | subiectum huius scientiae | 73.13 ¶10 | 107.68 ¶6 | subiectum istius scientiae | different |
| III.2 | الموجود | entis | 79.3 ¶20 | 114.17 ¶10 | parificatur ad esse | different |
| III.3 | الموجود | entis | 84.4 ¶16 | 121.57 ¶4 | cuius esse acquisitum | uncertain |
| III.4 | الموجود | entis | 86.1 ¶4 | 124.17 ¶2 | condicio eius quod est | different |
| III.6 | الموجود | entis | 100.9 ¶14 | 146.40 ¶6 | propinqua ad esse | uncertain |
| III.6 | الحق | veritas | 97.17 ¶7 | 142.61 ¶3 | Verum est autem impossibile | different |
| III.8 | الموجود | entis | 107.15 ¶2 | 158.52 ¶1 | in signatis est | different |
| III.9 | الحق | veritas | 114.1 ¶13 | 168.33 ¶8 | verae sententiae | different |

Both uncertain cases concern الموجود. In III.3 the Latin clause combines several Arabic modifiers. In III.6 the passage on daily revolutions includes editorial alternatives. Neither provides a secure word boundary for the proposed correspondence. The other III.6 entry concerns privation and possession.

## Sources

- [Avic_Met_ar.xml](https://huggingface.co/datasets/cstr/crispfolio-sources/blob/367369bf22532f512d5437ff9c759f08babc27b6/authors/alcorpus-avic-794c5d4118/works/alcorpus-avic-met/alcorpus-v040-ar/ar-tei.xml)
- [Avic_Met_la.xml](https://huggingface.co/datasets/cstr/crispfolio-sources/blob/367369bf22532f512d5437ff9c759f08babc27b6/authors/alcorpus-avic-794c5d4118/works/alcorpus-avic-met/alcorpus-v040-la/la-tei.xml)

[Arabic and Latin Corpus v0.4.0](https://doi.org/10.5281/zenodo.21065898), University of Würzburg. See the [edition credits](alcorpus-terms.md#attribution). The extracts and annotations are shared under [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/) as optional Tier B material.
