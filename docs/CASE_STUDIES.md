# Case studies in textual research

The first three studies have checkable observations. The remaining projects are research designs. Their conclusions depend on the editions selected and the judgement of the investigator.

## 1. Greek inflection and orthography

Follow [the SBLGNT comparison](TRY_IT.md#3-greek-lemma-search). Make two columns for Matthew 5:32 and 5:37 and enter the printed forms before searching. Then add a row for each of `lemma:λόγος` and `text=λόγος`. A lemma search retrieves both λόγου and λόγος. An exact query for the latter retains 5:37. Report occurrences separately from passages. Repeat with a capitalised form before estimating the contribution of inflection alone.

## 2. A dependency in Arabic prose

In [the opening formula of Al-Siyāsa](TRY_IT.md#2-arabic-syntax), draw two analyses of the epithets الرحمن and الرحيم. In one, both depend on الله. In the other, the second depends on the first. Compare the continued Arabic model’s proposal with your analysis and record the token numbers. Toggle the [prose font](FONTS.md) and note which evidence is supplied by the edition. Report the grammatical disagreement separately from any disagreement about vowels.

## 3. Voice and recurring wording in Latin

Use the [target](research/target.conllu), [reference](research/reference.conllu) and [recipe](research/study.json). The sentences were constructed for the exercise. [Import them under the prescribed IDs](RESEARCH.md#try-a-complete-study) before running the following commands.

```sh
folio search lab-target 'lemma:puer'
folio search lab-target 'text=puer'
folio concordance lab-target lemma:puer --format=csv
folio research --recipe=@docs/research/study.json --table=voice
folio research --recipe=@docs/research/study.json --format=verify
```

| Evidence | Observation | Interpretation |
|---|---|---|
| A.1 and B.1 | Two lemma matches, one exact lowercase match | Sentence-initial *Puer* accounts for the difference. |
| A.1 | *Amatur* is passive and *narrat* is active | The sentence contains two predicates. Counting sentences would change the denominator. |
| A.1 and R.1 | Both include *puer qui historias narrat* | The repeated words are observable. The files give no quotation markup or historical direction. |
| Recipe | 12 checks passed in the documented run | The assertions concern these files and settings. |

Check the subject of *narrat* in the dependency annotation. The immediately preceding *historias* is its object. Explain why a window of neighbouring words and a grammatical sketch give different evidence. [Reproduce the search via MCP](MCP_EXAMPLES.md).

## Further research designs

| Question | Material and procedure | Evidence to retain |
|---|---|---|
| How does a philosophical term travel between languages? | Start with `folio terms "active intellect"`. Locate a Greek and an Arabic passage in the [terminology guide](SCHOLARLY_TOOLS.md). Read the translation and check whether an apparent equivalent has the same argumentative function. | Original wording, reference, translator and a comment on any omitted qualification |
| Which biblical quotations can be recovered in Augustine? | Choose a TEI edition with editorial citations. Reserve a set of known parallels before adjusting [reuse parameters](dh/TEXT_REUSE.md). Read unmatched passages as well as successful pairs. | Matched spans, known misses, unjudged candidates and possible common sources |
| Where do Hebrew and Greek witnesses divide a passage differently? | Select a passage with divergent numbering. Compare editions by wording and consult the [biblical coverage notes](BIBLICAL_COVERAGE.md). Check a boundary on either side. | Both reference systems and a reason for each one-to-many correspondence |
| Can metre distinguish two vocalizations? | Transcribe both readings of a line, keeping the hemistich division constant. Apply [Arabic scansion](crispnlp.md) and compare the resulting feet manually. | Base text, supplied vowels, segmentation and permissible metrical variation |
| How does transcription affect collation? | Select a legible page from each of three witnesses. [Proofread the lines](LOCAL_OCR.md), then [collate](dh/COLLATION.md) before and after expanding abbreviations. | Page coordinates, expansion rules and variants affected by them |
| Does a disputed work resemble a known author's prose? | Reserve one whole known work as a control. Compare matched genres and periods with the [authorship procedures](dh/AUTHORSHIP.md). | Controls, candidate pool, exclusions and erroneous assignments |
| Does a new tagger improve a historical treebank? | Pair predicted and adjudicated files with the same segmentation. [Score them](dh/TREEBANKING.md) and inspect disagreements involving clitics. | Alignment failures, coverage and separate scores for labels and attachments |

See [methods](METHODOLOGY.md) for study design and [citation](CITING.md) for reporting editions and software.
