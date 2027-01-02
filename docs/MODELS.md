# Choosing and documenting a language model

Start with the evidence you need. Searching the MACULA lemmas in the SBL Greek New Testament uses an existing annotation. Predicting a dependency for Arabic prose produces a new hypothesis. The [browser exercises](TRY_IT.md) illustrate both cases.

## Passage analysis

[CrispNLP](https://github.com/CrispStrobe/CrispNLP) uses the linguistic pipeline developed in [CrispEmbed](https://github.com/CrispStrobe/CrispEmbed). The reader can run selected checkpoints in a browser worker. The desktop helper and the separate CrispNLP distribution have additional options.

These are the CrispNLP identifiers accepted by the [browser catalogue](../app/lib/data/model_catalogue.dart). A build selects particular variants from the [model definitions](../packages/folio_tools/lib/src/models.dart), so the menu may show only one per language. Sizes are approximate.

| Language | Browser-compatible checkpoint | MB |
|---|---|---:|
| Arabic | `nlp-ar-v3-continued` | 13 |
| Arabic | `nlp-ar-v3-distilled` | 13 |
| Arabic | `nlp-ar-v3` | 10 |
| Ancient Greek | `nlp-grc-v3-expanded` | 7 |
| Ancient Greek | `nlp-grc-v3` | 6 |
| Latin | `nlp-la-v3-distilled` | 6 |
| Latin | `nlp-la-v3` | 6 |

The browser accepts non-empty passages of up to 64 KiB in UTF-8. For longer texts, split at sentence boundaries and record the context retained. Only the Arabic continued checkpoint was used in the [worked example](TRY_IT.md#2-arabic-syntax).

For Persian, general or Biblical Hebrew, and specialist Qurʾanic Arabic checkpoints, consult the [desktop model and target table](crispnlp.md). This restriction concerns **CrispNLP passage prediction**. Reading Hebrew, looking up words or using a pointing font are independent operations.

On desktop, install the helper described in [the NLP guide](crispnlp.md), then check the available IDs with `folio get`. For a build offering the continued Arabic model, a short comparison is possible with

```sh
folio get nlp-ar-v3-continued
printf '%s\n' 'بسم الله الرحمن الرحيم' | folio nlp ar
```

The short input omits the rest of the passage and its original marks. A changed prediction may reflect the change of context. Record the model selected for `ar` before comparing runs.

## Other tasks and model cards

| Research task | Relevant resources | Interpretive limit |
|---|---|---|
| Word classes, segments and dependencies | [CrispNLP checkpoints and evaluations](https://huggingface.co/cstr/CrispNLP-GGUF) | Check the treebank, tag inventory and token boundaries for the specific checkpoint. |
| Restore diacritics | [Greek accents](https://huggingface.co/cstr/ancient-greek-accents-GGUF), [rabbinic Hebrew](https://huggingface.co/cstr/rabbinic-hebrew-points-GGUF), [Nakdimon](https://huggingface.co/cstr/nakdimon-GGUF), [experimental CrispTashkeel](https://huggingface.co/cstr/CrispTashkeel-GGUF) | A prediction can differ from a corpus-based reading or a [font suggestion](FONTS.md). Distinguish Rabbinic and Biblical Hebrew. |
| Align Greek with Latin or English | [PhilBerta GGUF](https://huggingface.co/cstr/philberta-word-alignment-GGUF), a conversion of the GLAUx model | Review omissions, many-to-one links and idioms against both editions. |
| Find semantically similar passages | `folio prepare` and `folio meaning`, with [distributed assets](https://huggingface.co/datasets/cstr/crispfolio-sources) (`meaning`, `meaning-large`, and `meaning-semitic`, MIT Q8_0) | Similarity alone cannot establish borrowing or its direction. |
| Transcribe scans | [Browser print OCR](WEB_OCR.md), [native recognition](LOCAL_OCR.md), including [Lector](https://huggingface.co/cstr/lector-2b-v1-GGUF) | Check line order, punctuation, abbreviations and uncertain characters against the scan. |

CrispEmbed supplies native inference for supported models, including OCR and alignment. CrispFolio also runs some models directly in Dart. Native MADLAD translation uses CrispASR. A model card documents weights and their provenance. Check the application's catalogue before assuming a published conversion can run on a particular device.

## Compare cross-language passage rankings

Does a translation of Matthew 5:3 point to the same passage as a search for related material? Choose a source edition containing `MAT.5.3` and a target edition in another language. Use [`list_texts` in MCP](MCP_EXAMPLES.md) to identify the installed packs. Both editions need a complete index for the same multilingual model. If necessary, run `folio prepare PACK_ID --model=meaning` for each edition and check that preparation has finished.

Replace `SOURCE_ID` and `TARGET_ID` with the two pack IDs. Adjust the reference to match the source edition.

```sh
folio related-passages SOURCE_ID MAT.5.3 --targets=TARGET_ID --model=meaning --mode=all --limit=5 --format=json
```

The equivalent [MCP tool](MCP_SERVER.md) is `related_passages`. Its arguments are

```json
{"text":"SOURCE_ID","ref":"MAT.5.3","targets":"TARGET_ID","model":"meaning","mode":"all","limit":5,"format":"json"}
```

For each entry in `results`, record the proposed `counterpart`, if any. Compare the first five references in `semantic`, `contextual` and `related`. The `hits` field repeats the related ranking in this mode. Read a passage that changes rank alongside its neighbours. Does the resemblance depend on a shared phrase, the order of the sayings or a translator’s choice of words?

If the target is absent, inspect `skipped` for a language or index mismatch. An unavailable comparison supplies no evidence about the texts. For a second run with `meaning-semitic`, prepare both indexes with that model and keep the editions, reference and limit fixed. Report the two rankings separately. See [methods for studying reception](INTERTEXT_RECEPTION.md) for further checks on historical dependence.

## Compare six proposed readings

The following small exercise separates an observation about a model from a claim about a text. It uses the CLI and the model IDs listed by `folio get`. Use a separate library if you wish to exclude the influence of installed donor texts. These six downloads total about 63 MB. You can install just the IDs needed for one language.

```sh
folio get marks-tashkeel marks-arabic
folio marks --model=marks-tashkeel --language=ar --words='ذهب الولد إلى المدرسة'
folio marks --model=marks-arabic --language=ar --words='ذهب الولد إلى المدرسة'

folio get marks-greek
folio marks --model=marks-greek --language=grc --words='εν αρχη ην ο λογος'

folio get marks-hebrew marks-older-hebrew marks-rabbinic-hebrew
folio marks --model=marks-hebrew --language=he --words='שלום עולם'
folio marks --model=marks-older-hebrew --language=hbo --words='בראשית ברא אלהים'
folio marks --model=marks-rabbinic-hebrew --language=he --words='רבי יהודה אומר'
```

The following observations come from CrispFolio 0.3.0+3 with the [catalogued weights](https://github.com/CrispStrobe/CrispFolio/blob/bf66a1ee573d01b0cf9f0ea2ed1d3fc09b2f1100/packages/folio_tools/lib/src/marks.dart) and no donor editions. The table quotes selected words from the first proposed reading. The program also reports alternatives.

| Checkpoint | Observation | Question for review |
|---|---|---|
| [CrispTashkeel](https://huggingface.co/cstr/CrispTashkeel-GGUF) | ذَهَبِ appeared first, with ذَهَبَ among the alternatives. | Which vowel fits the verb “went”? The alternatives have no calibrated confidence. |
| [Ichkil](https://huggingface.co/cstr/ichkil-GGUF) | ذَهَبَ appeared first on the same input. | Compare the first vowel of المدرسة as a separate decision. |
| [Ancient Greek accents](https://huggingface.co/cstr/ancient-greek-accents-GGUF) | ἐν ἀρχῇ ἦν ὁ λόγος, with ἦν and λόγος flagged. | Which accent and breathing choices can you verify in your edition? |
| [Nakdimon](https://huggingface.co/cstr/nakdimon-GGUF) | שְׁלוֹם appeared before שָׁלוֹם. | What grammatical construction would support each reading? |
| [Older Hebrew](https://huggingface.co/cstr/older-hebrew-points-GGUF) | בָּרָא was selected and flagged for review. | Which alternatives are compatible with the following word? |
| [Rabbinic Hebrew](https://huggingface.co/cstr/rabbinic-hebrew-points-GGUF) | רִבִּי appeared before רַבִּי and רְבִּי. | Which tradition does the edition follow? Compare the [font and rule options](FONTS.md). |

To investigate the effect of corpus transfer, repeat a query with a suitable pointed edition installed. Record any cited donor passage and keep the original spelling. These short examples illustrate uncertainty. Accuracy comparisons require a common evaluation set and a declared scoring rule.

## Word alignment and page recognition

In **Word by word**, choose a compatible translation and use **Choose word aligner**. The CLI IDs are `links` for [PhilBerta](https://huggingface.co/cstr/philberta-word-alignment-GGUF) and `links-ugarit` for [Ugarit](https://huggingface.co/cstr/ugarit-grc-alignment-GGUF). Inspect an omitted article and a phrase translated by several words. Record the direction and check the [alignment evaluations](ALIGNMENT_BENCHMARKS.md) before comparing scores.

For historical print, the [native guide](LOCAL_OCR.md) describes the setup for [Lector 2B](https://huggingface.co/cstr/lector-2b-v1-GGUF), [Lector 4B](https://huggingface.co/cstr/lector-4b-v2-GGUF) and [PaddleOCR-VL](https://huggingface.co/cstr/paddleocr-vl-1.8-GGUF). The [browser practice page](WEB_OCR.md#practice-with-a-known-transcription) gives a known transcription and uses a separate Tesseract.js worker.

## What to report in a study

Record the edition and passage boundaries, source spelling, any removal of marks, checkpoint ID and revision, software build, and any manual corrections. For converted weights, credit the upstream model and the conversion separately. Cite the applicable licences.

For an evaluation, state the corpus, the unit scored and the treatment of missing analyses. A correct part-of-speech tag does not establish that the lemma or governor is correct. See [evaluation and annotation workflows](DH_WORKBENCH.md) and the [validation report](research/validation-report.md).
