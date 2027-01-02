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
| Find semantically similar passages | `folio prepare` and `folio meaning`, with [distributed assets](https://huggingface.co/datasets/cstr/crispfolio-sources) where available | Similarity alone cannot establish borrowing or its direction. |
| Transcribe scans | [Browser print OCR](WEB_OCR.md), [native recognition](LOCAL_OCR.md), including [Lector](https://huggingface.co/cstr/lector-2b-v1-GGUF) | Check line order, punctuation, abbreviations and uncertain characters against the scan. |

CrispEmbed supplies native inference for supported models, including OCR and alignment. CrispFolio also runs some models directly in Dart. Native MADLAD translation uses CrispASR. A model card documents weights and their provenance. Check the application's catalogue before assuming a published conversion can run on a particular device.

## What to report in a study

Record the edition and passage boundaries, source spelling, any removal of marks, checkpoint ID and revision, software build, and any manual corrections. For converted weights, credit the upstream model and the conversion separately. Cite the applicable licences.

For an evaluation, state the corpus, the unit scored and the treatment of missing analyses. A correct part-of-speech tag does not establish that the lemma or governor is correct. See [evaluation and annotation workflows](DH_WORKBENCH.md) and the [validation report](research/validation-report.md).
