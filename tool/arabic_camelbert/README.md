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
CC BY-NC-SA 4.0 terms. The pilot labels use connected vowel and case endings.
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
across works. The optional classical ordering in prepared editions uses local
grammatical cues and operates independently of this frozen-encoder experiment.

## Expanded cross-genre evaluation

| Source slice | Source readings | Context-reviewed readings |
| --- | ---: | ---: |
| [Al-Māwardī, *Adab al-dunyā wa-al-dīn*, ClArTTS test split](https://huggingface.co/datasets/MBZUAI/ClArTTS/tree/2f6e820abba8b5168b346c43479a324d8d37e35a) | 300 | 293 |
| [*Ṣaḥīḥ al-Bukhārī*, CTAN hadith chapters 1, 5 and 27](https://ctan.org/pkg/hadith) | 250 | 248 |
| [*Muwaṭṭaʾ Mālik*, CTAN hadith chapters 1, 14 and 58](https://ctan.org/pkg/hadith) | 200 | 199 |
| [Imruʾ al-Qays, *Muʿallaqa*, Arabic Wikisource revision 532024](https://ar.wikisource.org/w/index.php?oldid=532024) | 115 | 173 |

The 865 imported targets were selected by a fixed digest of source, passage
reference and token offset. Selection required at least one mark and either a
word-final mark or a final long-vowel letter. It skipped passage edges and
words followed by sentence-ending punctuation. The complete unpointed passages
supply context. ClArTTS consists of human transcriptions of a single LibriVox
reader, with recordings split at pauses. Some transcribed fragments leave
written inflection unclear. The CTAN data use the source's orthography,
including the location of fatḥa on alif in certain words.

An AI reviewer checked the imported targets in their source contexts before
seeing analyzer output, recorded 22 proposed corrections, and excluded twelve
targets with unresolved readings. The reviewed verse set also includes 60 new
AI-annotated targets. The reviewed layer has **913 distinct targets**. Combined
with the 89 held-out pilot targets, it gives **1,002 held-out readings** with the
original 46 training labels. Review status and corrections are in
`reference_*_review.tsv` and `reference_qays_extra.tsv`. `reference_audit.tsv`
records the initial 20-per-source spot check. The model scores imported and
reviewed versions separately because the datasets overlap. Agreement with the editorial reading can vary by edition. Independent human
annotation would help quantify label uncertainty in poetry and in fragmentary
audiobook contexts.

ClArTTS is CC BY 4.0, credited to Ajinkya Kulkarni, Atharva Kulkarni, Sara
Abedalmon’em Mohammad Shatnawi and Hanan Aldarmaki (2023). The CTAN `.def` files
are marked public domain and credit [the Unlicense upstream](https://github.com/fawazahmed0/hadith-api).
The Wikisource revision credits its Arabic Wikisource contributors and is made
available under CC BY-SA 4.0. The selector strips marks and reformats excerpts
for evaluation. It keeps corrected labels separately. The source corpora are
local inputs to the research tooling.

Download the pinned inputs and generate the reference packs after preparing the
two pilot packs above. The ClArTTS extraction also needs `pyarrow` and reads
only the `file` and `text` columns.

```sh
curl -fL 'https://huggingface.co/datasets/MBZUAI/ClArTTS/resolve/2f6e820abba8b5168b346c43479a324d8d37e35a/data/test-00000-of-00001.parquet' -o clartts-test.parquet
curl -fL 'https://mirrors.ctan.org/macros/unicodetex/latex/hadith.zip' -o ctan-hadith.zip
curl -fL 'https://ar.wikisource.org/w/index.php?oldid=532024&action=raw' -o qays-wikisource.txt

for group in mawardi bukhari malik qays; do
  case "$group" in
    mawardi) source=clartts-test.parquet ;;
    qays) source=qays-wikisource.txt ;;
    *) source=ctan-hadith.zip ;;
  esac
  target="reference-$group"
  python3 tool/arabic_camelbert/prepare_references.py "$group" "$source" "$target" || exit
  dart run tool/arabic_camelbert/reference_pack.dart "$target/source.json" "$target/source.folio" || exit
  dart run packages/folio_tools/tool/arabic_camel.dart \
    "$camel_cli" "$database_manifest" "$ranking_manifest" "$target/source.folio" "$target/candidates.folio" --all-candidates || exit
  dart run tool/arabic_camelbert/export.dart "$target/candidates.folio" --all > "$target/candidates.json" || exit
done

python3 tool/arabic_camelbert/benchmark.py munqidh-candidates.json \
  tool/arabic_camelbert/munqidh_readings.tsv /path/to/camelbert-ca \
  --transfer hayy-candidates.json tool/arabic_camelbert/hayy_readings.tsv \
  --reference mawardi reference-mawardi/candidates.json reference-mawardi/imported.tsv \
  --reference bukhari reference-bukhari/candidates.json reference-bukhari/imported.tsv \
  --reference malik reference-malik/candidates.json reference-malik/imported.tsv \
  --reference qays reference-qays/candidates.json reference-qays/imported.tsv \
  --reviewed-reference mawardi reference-mawardi/candidates.json reference-mawardi/reviewed.tsv \
  --reviewed-reference bukhari reference-bukhari/candidates.json reference-bukhari/reviewed.tsv \
  --reviewed-reference malik reference-malik/candidates.json reference-malik/reviewed.tsv \
  --reviewed-reference qays reference-qays/candidates.json reference-qays/reviewed.tsv \
  > expanded-report.json
```

The selector verifies input digests before reading passages. If the CTAN mirror
has advanced to a new release, use the ZIP with SHA-256
`3e8588b67dcf1766b6648042e2625df83807ef4ac8f418e06bbdf050f065cd1d`.
The report groups imported and context-reviewed scores under separate fields.
The same 46 *al-Munqidh* readings fit each trainable ranker.

### Expanded results

These are exact first-reading counts from the full-list native CLI and
the frozen CAMeLBERT-CA checkpoint documented above.

| Reviewed set | Targets | Candidate coverage | CrispEmbed | Linear | Linear + CAMeLBERT-CA | Linear + native | Linear + native + CAMeLBERT-CA |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Al-Māwardī | 293 | 253 | 103 | 142 | 142 | 140 | 144 |
| Al-Bukhārī | 248 | 214 | 82 | 108 | 112 | 108 | 112 |
| Mālik | 199 | 173 | 58 | 75 | 77 | 79 | 83 |
| Imruʾ al-Qays | 173 | 150 | 50 | 71 | 68 | 69 | 76 |
| Expanded sets | 913 | 790 | 293 | 396 | 399 | 396 | 415 |
| Including both pilot test sets | 1,002 | 874 | 316 | 435 | 439 | 432 | 455 |

On the 913 reviewed expansion targets, CAMeLBERT-CA added three exact first
readings to the plain linear ranker and 19 when combined with the native
analyzer features. The plain contextual ranker regressed on the poetry slice.
All trainable rankers learned from the same small *al-Munqidh* pilot. The
comparison measures exact vocalized forms, including inflectional endings.
Root identification and dictionary senses require separate evaluation.

## Portable classical reading order

Run this on the full native-order research exports above. It invokes the
CrispOffice implementation (commit `d145bf7e1`) with the preceding word and
native rank groups, and uses the same normalization as the encoder experiment.
The comparison excludes the training split, including the opening example
صاحب النبوة. No model weights are needed for this comparison.

```sh
python3 tool/arabic_camelbert/compare_classical.py \
  ../CrispOffice/packages/quds_office_engine/tool/compare_arabic_readings.dart \
  --sample munqidh-candidates.json tool/arabic_camelbert/munqidh_readings.tsv \
  --sample hayy-candidates.json tool/arabic_camelbert/hayy_readings.tsv \
  --sample reference-mawardi/candidates.json reference-mawardi/reviewed.tsv \
  --sample reference-bukhari/candidates.json reference-bukhari/reviewed.tsv \
  --sample reference-malik/candidates.json reference-malik/reviewed.tsv \
  --sample reference-qays/candidates.json reference-qays/reviewed.tsv
```

| Held-out sample | Tokens | Native first | Classical first | Gains | Losses |
| --- | ---: | ---: | ---: | ---: | ---: |
| al-Munqidh | 49 | 14 | 22 | 8 | 0 |
| Ḥayy | 40 | 9 | 13 | 4 | 0 |
| al-Māwardī | 293 | 103 | 146 | 45 | 2 |
| al-Bukhārī | 248 | 82 | 97 | 15 | 0 |
| Mālik | 199 | 58 | 77 | 20 | 1 |
| Imruʾ al-Qays | 173 | 50 | 72 | 23 | 1 |
| Total | 1,002 | 316 | 427 | 115 | 4 |

The first reading agrees with the reference on 42.6% of targets with the
classical order and 31.5% with native order. A matching reading is available
for 874 targets. These figures measure the portable ranker on deduplicated
research exports. The production CLI orders analyses before deduplication.
The four losses and the 128 missing readings warrant review against editions.

## Optional reader suggestions

Use the native-order six-passage `munqidh-candidates.json` prepared above as
training input. Only its 46 training labels are used to fit the projection and
ranker. The target can be a complete local Arabic edition. For a small trial,
set `edition` to the six-passage `munqidh.folio` from the benchmark.

```sh
dart run packages/folio_tools/tool/arabic_camel.dart \
  "$camel_cli" "$database_manifest" "$ranking_manifest" "$edition" \
  target-research.folio --classical --all-candidates
dart run tool/arabic_camelbert/export.dart target-research.folio --all > target.json
FOLIO_CA_THREADS=1 OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 \
  python3 tool/arabic_camelbert/recommend.py munqidh-candidates.json target.json \
  /path/to/camelbert-ca suggestions.json
dart run tool/arabic_camelbert/annotate.dart target-research.folio suggestions.json target-ca.folio
```

Open the output edition, select a word, expand **CAMeL Morph readings** and
enable **CAMeLBERT-CA suggestion (experimental)** to try the suggested reading.
This per-selection preview preserves the original candidate order when disabled.
An explicit reading choice always takes priority. A suggestion must preserve
the source letters. Already pointed words are skipped. The reader runs no
encoder and receives only a flag on the suggested candidate. Research features
are dropped when building the output. The attachment tool checks the digest
of the full candidate export, all passage lengths and candidate indices.

This is a local research workflow. Keep the OpenITI credit and NC-SA terms
in mind before distributing any output. The figures above describe the
benchmark, before the reader's spelling filter. Evaluating the resulting pack
on its training passages would overstate performance.

### Check the reader against existing labels

From the repository root, run the following after resolving the Dart workspace
and downloading the [Munqidh reading pack](https://crispstrobe.github.io/CrispFolio/readings/v1/munqidh.folio.gz).

```sh
python3 tool/arabic_camelbert/compare_classical.py \
  packages/folio_tools/tool/export_arabic_preview.dart \
  --sample munqidh.folio.gz tool/arabic_camelbert/munqidh_readings.tsv
```

For this adapter the historical output key `native` denotes the first stored
reading in the supplied pack. The key `classical` denotes the first compatible
form shown by the reader. Both include missing predictions in the denominator.
The scorer excludes training rows and checks the passage, token offset and
source word. Use an unmodified pack because the preview honors reader choices.
The pilot split predates the current contextual rules. This same-book comparison
measures agreement on the 49 labelled test words and cannot establish transfer
to another work.

On the pack pinned by `check_arabic_readings.dart`, the stored forms match
22/49. The preview at `5e33e0ef` matches 30/49. The particle-aware preview
at `98787fdc` matches 31/49, including all 22 stored matches. One of the
49 items is also in the particle development replay. Treat the difference
as a regression check on this edition.

## Paired transfer check for the live CrispNLP helper

This experiment uses the standalone C++ model on unpointed text. It measures
the first selected vocalization, including case endings. The offline Munqidh
pack and Dart fallback receive no new POS tags from this experiment.

Use the CTAN archive described above, the [continued Arabic GGUF](https://huggingface.co/cstr/CrispNLP-GGUF/blob/534282385c96b41eda3925255e86c92f7f6634fc/followup/ar_v3_continued-q8_0.gguf)
and the [proofing-bin bundle](https://huggingface.co/cstr/camel-morph-msa-v1.0/tree/d5364e04/proofing-bin).
Build the standalone `crisp-ar` target from `tools/arabic_nlp` at CrispEmbed
[4d84959](https://github.com/CrispStrobe/CrispEmbed/commit/4d84959483d4963414eb81a7db5fc7dbf9cb51b3)
and [201ebc9](https://github.com/CrispStrobe/CrispEmbed/commit/201ebc983e07afe09ba9827e8d463f76b9d5fbef).
From the repository root, supply both binaries and the local data paths.

```sh
python3 tool/arabic_camelbert/transfer.py ctan-hadith.zip "$new" "$model" "$manifest" \
  --previous "$old" --details paired.json --audit replay.tsv
diff -u tool/arabic_camelbert/transfer_audit.tsv replay.tsv
```

The [token audit](transfer_audit.tsv) uses zero-based offsets within each quotation.
Its identifiers are collection, chapter, report and zero-based quotation index.
A coverage miss has no matching form in the candidates. A ranking miss has one.
Source credit goes to the CTAN hadith package derived from fawazahmed0/hadith-api.

Omit `--previous` to compare standard and classical mode in a single binary.
The scorer checks archive, sample, model and manifest digests, requires aligned
tokens and identical candidate lists, and counts abstentions as misses. It uses
the existing reading normalization and moves a misplaced fatḥa and optional
shadda from the alif of لا to its lām. It preserves final sukūn, case and hamza.
Differences in dagger alif and connected pronunciation can still count as misses.

The fixed sample takes 12 quoted passages per collection from chapters 2–6.
Each has 8–16 words with at least one mark on every word. SHA-256 of collection,
chapter, report number and quote index determines priority. Passages sharing
four consecutive unpointed words with an earlier selection are skipped.
All words count, including repeated words within a passage. The readings are
from the editions, reviewed by AI before scoring without human adjudication.
Muslim served for development. The two other collections were scored after the
rules were frozen. Shared formulas, source conventions and the single genre
limit the conclusions. Model training overlap is unknown.

| Collection | Words | Available | Standard | Earlier classical | Revised classical | Gains vs earlier | Losses vs earlier |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Muslim (development) | 145 | 121 | 38 | 55 | 70 | 15 | 0 |
| al-Tirmidhī | 123 | 87 | 19 | 35 | 39 | 4 | 0 |
| Abū Dāwūd | 133 | 110 | 44 | 57 | 62 | 5 | 0 |
| Reserved collections | 256 | 197 | 63 | 92 | 101 | 9 | 0 |

Seven of the 24 reserved quotations improved. Three gains are repetitions
of فَهِيَ in Abū Dāwūd 2/821. The prepositional case corrections include
فِي الأَرْضِ in al-Tirmidhī 4/527 and عَنِ الصَّلَاةِ in 2/158.
Two changed predictions still miss the edition. In 2/404 the isolated
لَقَدْ precedes a connecting hamza and the source reads لَقَدِ. In 4/490
the new reading has the correct genitive but retains جُمْعَة instead of
the source's جُمُعَة. Of 155 residual misses, 96 have an exact candidate
elsewhere in the list. The remaining 59 need an orthographic or lexical
coverage audit before interpreting them as ranking failures.

### Follow-up on prose and candidate coverage

The [prose sample](prose.tsv) contains three contiguous excerpts from the
[Hindawi / Hallberg corpus](https://doi.org/10.5878/7rbh-gy93), Andreas Hallberg,
*The Arabic E-Book Corpus* v1 (2024), Hindawi Foundation, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
The work identifiers refer to [Ibn Sīnā](https://www.hindawi.org/books/18403864/),
[al-Ghazālī](https://www.hindawi.org/books/51616319/) and
[Ibn Shaddād](https://www.hindawi.org/books/20851796/). Each excerpt occurs
once after removing marks from the corresponding CrispFolio edition at
dataset revision `76acb123673ed714576ae4ca84b9eb70591af9f9`.
AI supplied the vocalization before seeing predictions. Treat the readings
as provisional, especially connected pronunciation, personal names and case.
The sample is small and purposive. All three hadith collections now count
as development data.

Add `--include-prose` to the paired command above with fresh output paths.
For each strict coverage miss, the JSON field `inventory` reports whether a
possible spelling or liaison variant was selected, available elsewhere, or
unresolved. The comparison allows dagger alif, initial kasra on bare alif,
final sukūn on plural wāw's silent alif or on -hum/-him/-kum, and selected liaison
vowels before alif. These are diagnostic hypotheses. A spelling match alone
cannot establish the same morphological analysis. All three categories
remain strict misses.

The [first paired run](prose_audit.tsv) compares CrispEmbed `22f8725` with
`ec276f9`. The latter adds tagged vocatives, particles, prepositions and
temporal expressions. Of 59 strict coverage misses on al-Tirmidhī and
Abū Dāwūd in the baseline, 20 were possible variants already selected, 26 had
a variant elsewhere and 13 remained unresolved. The other 96 baseline
misses had exact candidates. The follow-up gained 14 strict matches in those
collections and two in Muslim. On the fresh prose it gained just one,
بِهِ in Ibn Shaddād. No strict matches were lost. The prose became development
data once these results were inspected.

The [second run](construct_audit.tsv) compares the same baseline with
[`e0eb153`](https://github.com/CrispStrobe/CrispEmbed/commit/e0eb15305ab2d337369ade35aa10ccdab5c6111b).
It adds genitive chains after prepositions. Reproduce either TSV by using
the indicated binaries with `--previous` and `--include-prose`.

| Sample | Tokens | Exact candidate | Baseline | First run | Second run |
| --- | ---: | ---: | ---: | ---: | ---: |
| Muslim | 145 | 121 | 70 | 72 | 72 |
| al-Tirmidhī | 123 | 87 | 39 | 46 | 46 |
| Abū Dāwūd | 133 | 110 | 62 | 69 | 69 |
| Ibn Sīnā | 41 | 36 | 15 | 15 | 15 |
| al-Ghazālī | 37 | 35 | 16 | 16 | 23 |
| Ibn Shaddād | 36 | 29 | 15 | 16 | 16 |

All seven additional gains occur in one excerpt used for development.
In two further places the case improved but the reader still selected
النَّفَسِ (breath) where the context calls for النَّفْسِ (soul).
A new independent sample is needed to assess generalization.

### Second, unseen passages

After freezing the C++ changes, we selected [three further excerpts](prose_check.tsv)
from the same credited editions and supplied AI readings before prediction.
These passages deliberately include prepositional constructions, so they
test the rule on new examples within the same works. They cannot estimate
accuracy across genres. Run the same command with `--prose-check-only`
instead of `--include-prose` to reproduce the [audit](check_audit.tsv).

Strict agreement rose from 37 to 44 of 81 words. Ibn Sīnā gained five
(8 to 13 of 23), Ibn Shaddād two (12 to 14 of 30) and al-Ghazālī stayed
at 17 of 28. No strict matches were lost. All gains came from the
genitive rule. One additional case change left the internal vowel
difference in الظُّلُمَاتِ unresolved. Seventy exact readings were available.
