# Planning a corpus study

## Define the unit before counting

State which editions, sections and languages belong to the comparison. Give the inclusion rule for translations, embedded quotations, uncertain dates, repeated passages and derivative editions. Two transcriptions of one witness provide two editorial observations of the same witness.

| Question | Unit and denominator | Check |
|---|---|---|
| How common is a spelling? | Occurrences per eligible written word | Case, combining marks, punctuation and clitic segmentation |
| How widespread is a lemma? | Passages or works with at least one match per eligible passage or work | Annotation coverage and differences in passage length |
| How often is a passive recorded? | Passive observations per recorded voice value | Which forms carry the feature and which analyses are missing |
| How often does a method recover known parallels? | Known pairs retrieved within a fixed rank cutoff per eligible known pair | Duplicate sources, unjudged items and the exact boundary rule |

In [the Latin demonstration](CASE_STUDIES.md#3-voice-and-recurring-wording-in-latin), one passive among three observed voice values gives 3,333.33 per 10,000 observations. The source has eleven token rows including punctuation. Dividing by eleven answers another question. Always publish the raw counts.

## Compare like with like

1. Inspect coverage by work. Mark an absent layer as unavailable. A search that finds nothing in an annotated work is a separate outcome.
2. Read a concordance before choosing a cutoff. Record the query, treatment of spelling, sample seed and context width. If you change them after seeing results, record that decision.
3. For [keyness](dh/KEYNESS.md), distinguish effect size from evidence against a null model. Report both corpus totals, the smoothing convention and any correction for multiple comparisons. Check whether a single chapter accounts for the contrast.
4. Repeat with a defensible alternative, such as excluding quoted text or matching genre. Explain changes in direction or ranking. Overlapping windows, duplicate witnesses and passages from one author are dependent observations.
5. For [retrieval](dh/TEXT_REUSE.md), keep tuning examples separate from evaluation. Review plausible alternatives and identify which pairs were never judged. Distinguish shared wording, translation and historical dependence.

## Leave a reproducible record

Save the [resolved recipe](RESEARCH.md), inputs or permitted identifiers, exported table, methods report and any exclusions. Include a positive control and an expected absence. Preserve disagreements before adjudication. Explain which conclusions survive alternative settings and which rely on a particular edition. See [validation](VALIDATION.md) and [citation](CITING.md).
