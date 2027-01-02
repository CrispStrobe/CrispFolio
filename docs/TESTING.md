# Testing CrispFolio with research material

A useful report identifies one observation that another reader can reproduce. A disputed interpretation is welcome even if the application behaved consistently.

## A short browser check

Follow the [browser exercises](TRY_IT.md) with the English labels or their local equivalents. Record the build from **About** if available. The comparison below refers to the public reader on 2 January 2027.

| Check | Observation to compare | If it differs |
|---|---|---|
| Toggle Crisp Tashkeel Prose twice in *Al-Siyāsa*, passage 2 | Additional signs appear, then the initial display returns | Record the font, case-ending setting and whether the font finished loading. |
| Select الرحمن in passage 1 and expand Syntax after prediction | The continued Arabic model links token 3 to token 2 | Record the full sentence, checkpoint, token numbers and alternative analysis. |
| Search SBLGNT for `lemma:λόγος` | Matthew 5:32 includes λόγου. The whole edition returned 330 occurrences in 318 passages. | Check the edition, annotation source, search scope and any excluded texts. |
| Repeat with `text=λόγος` | Matthew 5:37 remains. The whole edition returned 67 occurrences in 64 passages. | Preserve the exact accents, case and query operator. |

The counts are observations for one edition. A different edition or revised annotation may legitimately give another answer. A dependency prediction can be reproducible and philologically questionable.

## Test a question from your own work

Choose a passage with a reading you can check independently. Keep the edition fixed while changing one variable, such as a search operator, font or model. Include a second passage where you would expect the behaviour to differ. For OCR, distinguish a missing line from a misread character. For text reuse, distinguish a missed known parallel from a plausible new candidate.

## Send a report

Search [existing issues](https://github.com/CrispStrobe/CrispFolio/issues) first. If appropriate, [open an issue](https://github.com/CrispStrobe/CrispFolio/issues/new) using the outline below. Issues are public. Omit keys, private notes, local paths and material you cannot share. A shelfmark, reference or short invented example may suffice.

```text
Question or short title
Interface, build, operating system, browser and language
Edition ID, revision, reference and relevant annotations
Font or model, including version and settings
Minimal steps and exact query or input
Observed result
Expected result or proposed alternative, with evidence
Does it recur after reopening the passage?
```

For scripted studies, include a shareable [recipe](RESEARCH.md) and indicate whether the difference concerns counts, ranking or presentation. Contributors can also run the [local software checks](../README.md#local-verification).
