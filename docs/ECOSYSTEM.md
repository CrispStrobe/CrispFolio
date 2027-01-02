# How the projects fit together

A printed line can give rise to several distinct records. Keep track of which component produced each when describing a method.

| Stage | What contributes | What to preserve |
|---|---|---|
| Transcription | [CrispEmbed](https://github.com/CrispStrobe/CrispEmbed) runs supported native recognizers. Browser print OCR uses [Tesseract.js](WEB_OCR.md). | Image reference, line coordinates, model and corrections |
| Reading | [Crisp Diacritics](https://github.com/CrispStrobe/crisp-diacritics) supplies OpenType fonts and Arabic metre tools. | Original characters, optional shaping settings and any exported marked reading |
| Linguistic analysis | [CrispNLP](https://github.com/CrispStrobe/CrispNLP) builds on CrispEmbed's NLP pipeline. The reader also supports [other analysis paths](crispnlp.md). | Input segmentation, model variant, predicted features and reviewed corrections |
| Comparison | CrispFolio can use Dart inference or native acceleration for supported alignment and retrieval models. [CrispASR](https://github.com/CrispStrobe/CrispASR) supports native MADLAD translation. | Edition pair, model, direction, confidence evidence and manual links |
| Analysis and publication | [CrispFolio](../README.md) connects indexed packs, annotation layers, the reader, CLI and MCP tools. | Edition IDs, recipe, exported tables, apparatus and attribution |

The [cstr model collection](https://huggingface.co/cstr) includes original checkpoints and conversions of other researchers’ work. The [source dataset](https://huggingface.co/datasets/cstr/crispfolio-sources) distributes selected packs and assets. Use the [model guide](MODELS.md) to identify the relevant card, then credit the upstream model, conversion and edition as appropriate.

For example, the Greek exercise runs against annotations included with the edition. Selecting a word there does not establish that CrispNLP generated its lemma. In the Arabic exercise the reader explicitly downloads a model and proposes a new analysis. Record that distinction in a [citation or methods note](CITING.md).
