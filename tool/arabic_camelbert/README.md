# Classical Arabic candidate ranking

This offline experiment compares candidate rankers using the same CAMeL Morph
analyses as the reader. The five conditions are the existing CrispEmbed
ordering, a pairwise linear ranker, and the linear ranker with CAMeLBERT-CA
context, native analyzer features, or both. The native features preserve the
analyzer’s tied rank groups, scores, and clitic fields. The context features
come from a frozen CAMeLBERT-CA encoder applied to unvocalized sentences.
Candidate features retain their own spelling, vocalization and morphological
categories. The projection and feature vocabulary are fitted on training tokens.

## Editions and scoring

| Edition | Passages | Labels |
| --- | --- | --- |
| [Al-Ghazālī, *al-Munqidh*](https://raw.githubusercontent.com/OpenITI/0525AH/54df944932a726b19c9fc93da4d68ce044a70bb6/data/0505Ghazali/0505Ghazali.Munqidh/0505Ghazali.Munqidh.Shamela0009246-ara1) | 1.1–1.3, followed separately by 2.1–2.3 | 46 training and 49 within-work held-out readings |
| [Ibn Ṭufayl, *Ḥayy ibn Yaqẓān*](https://raw.githubusercontent.com/OpenITI/0600AH/b9d1ba7f5ebe8250b4a3df6f4e54d51eb2806b1f/data/0581IbnTufayl/0581IbnTufayl.HayyIbnYaqzan/0581IbnTufayl.HayyIbnYaqzan.Shamela0009734-ara1) | 1.1–1.3 | 40 transfer readings, annotated from the text before viewing the candidates |

The source editions and the source-derived benchmark tables are under OpenITI’s
CC BY-NC-SA 4.0 terms. The readers’ labels use connected vowel and case endings.
Matching equates optional internal sukūn, alif waṣla, and alternate tanwīn
placement on alif. It preserves final sukūn, hamza, shadda and inflectional
endings. The benchmark reports candidate coverage, top-one accuracy, and mean
reciprocal rank both over analyses and over distinct vocalized readings.
Identically vocalized forms can still differ by root, segmentation or analysis.

The transfer work is excluded from fitting the ranker and annotation was
independent of its candidate lists. Both sources are OpenITI editions.
[CAMeLBERT-CA was pretrained on OpenITI v1.2](https://arxiv.org/html/2103.06678v2#S3.SS1),
so this split isolates supervised training and cannot establish independence
from encoder pretraining. The same-work readings were selected for a pilot and
are not a random sample of tokens.

## Reproduce

Use the [local CAMeL workflow](../../README.md#arabic-morphology-and-dictionaries)
to build CrispEmbed’s `crispembed-ar-morph` executable and obtain the verified
CrispOffice database and ranking model manifests. Download the two pinned source
files linked above as `munqidh.txt` and `hayy.txt`. From the workspace root:

```sh
dart run packages/folio_tools/tool/arabic_benchmark_source.dart munqidh munqidh.txt munqidh.folio
dart run packages/folio_tools/tool/arabic_benchmark_source.dart hayy hayy.txt hayy.folio

dart run packages/folio_tools/tool/arabic_camel.dart \
  "$camel_cli" "$database_manifest" "$ranking_manifest" munqidh.folio munqidh-candidates.folio --all-candidates
dart run packages/folio_tools/tool/arabic_camel.dart \
  "$camel_cli" "$database_manifest" "$ranking_manifest" hayy.folio hayy-candidates.folio --all-candidates

dart run tool/arabic_camelbert/export.dart munqidh-candidates.folio \
  1.1 1.2 1.3 2.1 2.2 2.3 > munqidh-candidates.json
dart run tool/arabic_camelbert/export.dart hayy-candidates.folio \
  1.1 1.2 1.3 > hayy-candidates.json

python3 tool/arabic_camelbert/benchmark.py munqidh-candidates.json \
  tool/arabic_camelbert/munqidh_readings.tsv /path/to/camelbert-ca \
  --transfer hayy-candidates.json tool/arabic_camelbert/hayy_readings.tsv \
  --compare-cutoff 6 > report.json
```

Set `camel_cli`, `database_manifest` and `ranking_manifest` to local paths
before running the commands. Python needs NumPy, PyTorch and Transformers. The
model directory is a local copy of the Apache-2.0 CAMeLBERT-CA base checkpoint
at revision [`fee5a451`](https://huggingface.co/CAMeL-Lab/bert-base-arabic-camelbert-ca/tree/fee5a451663e9504180bf17d5fbc6770cd6c3e88),
containing configuration, tokenizer files and `pytorch_model.bin`. The latter
has SHA-256 `8c4f14f11b596eda81eae5f5dc42840a8965bb44228bdc6cb236444527a4c729`.
Inference is local. The JSON report records inputs and model file digests plus
library versions. With `--compare-cutoff 6` it separately measures capping both
training and evaluation, and training with a cap but evaluating all candidates.

## Results

These are counts of correct first readings. Both columns use the full offline
candidate lists and use only the *al-Munqidh* training readings for fitting.

| Ranker | *Al-Munqidh*, 49 held-out tokens | *Ḥayy ibn Yaqẓān*, 40 transfer tokens |
| --- | ---: | ---: |
| Current CrispEmbed ordering | 14 | 9 |
| Linear | 30 | 9 |
| Linear + CAMeLBERT-CA | 31 | 9 |
| Linear + native analyzer features | 28 | 8 |
| Linear + native analyzer features + CAMeLBERT-CA | 30 | 10 |

Candidate coverage rose from **38 to 49** on *al-Munqidh* and from **22 to 35**
on *Ḥayy ibn Yaqẓān* when we moved from the first six entries to the full lists.
With six entries in training and full lists in evaluation, the plain linear
ranker scored 26/49 and 9/40. Using full lists for training as well raised
its within-work score to 30/49. The contextual encoder changed five
within-work verdicts (three wins and two losses). The plain and contextual
linear rankers agreed on all 40 transfer correctness verdicts.

The expected `النُّبُوَّةِ` in the opening of *al-Munqidh* is seventh in the list. This is a training
example. The genitive is tied in the native ranker with
other definite-article readings, so taking six candidates breaks that tie
at the cutoff. On the full lists, the expected reading is in the top native
rank group for 25/49 within-work tokens and 14/40 transfer tokens. The
five transfer readings absent even from the full list are
`الْمَسْعُودِيُّ`, `تَبَرْهَنَ`, `لِتَكَوُّنِ`, `أَجْسَامًا`, and
`أُخَرَ`. They need candidate or orthographic coverage work before ranking
can help.

These samples support testing larger offline candidate lists in more works.
They provide little evidence that CAMeLBERT-CA improves the first reading
across works. The reader keeps its current ranking.
