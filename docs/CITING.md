# Citing a passage and its analysis

Cite the edition used for the reading, then the software and inputs used to obtain the result. A link to the reader alone cannot identify a private import, an annotation layer or a changed catalogue revision.

## Worked example

After importing the [Latin sample](RESEARCH.md#try-a-complete-study), run

```sh
folio version
folio citation lab-target A.1
folio search lab-target 'lemma:puer'
```

A concise methods note for this run might read as follows.

> CrispFolio example, *Demo target*, A.1 and B.1, CC0-1.0, [target.conllu](research/target.conllu). CrispFolio 0.3.0+3, local edition `lab-target`. The query `lemma:puer` retrieved two occurrences in two passages. References use the sentence identifiers in the file.

The citation command labels A.1 as synthetic segmentation. It supplies no verified printed page. In a historical edition give canonical passage, folio, image sequence or verified page as appropriate. Retain the full revision digest from the command with your research files.

## Publication checklist

- **Primary evidence.** Name author or attribution, editor, translator, title, edition, source repository, stable identifier, revision, licence and precise location. Distinguish an image number from a printed page.
- **Analysis.** Record the release or source commit, query, scope, denominator, missing annotations, exclusions, sampling seed and [recipe](RESEARCH.md). Cite the source of each overlay.
- **Predictions.** Identify the [model card](MODELS.md), checkpoint, upstream authors, conversion and corrections. For font-based readings give the [font](FONTS.md), version and unaltered input.
- **Availability.** Link to shareable inputs or acquisition instructions, scripts and derived tables. Explain any withheld material. Check the [source terms](SOURCES.md) independently of the [software licence](../LICENSE).
