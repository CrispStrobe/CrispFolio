# Salamanca models on the 1520 Dux print

The Salamanca ByT5 checkpoint expands abbreviations in diplomatic text. The CANINE checkpoint classifies the boundary between two recognized lines. Both models are CC BY 4.0. The ByT5 card reports 95.54% exact expansion across 1,459 spans from held-out Salamanca documents. The results below come from a separate 1520 *Dux* development panel. [ByT5 model card](https://huggingface.co/mpilhlt/byt5-salamanca-abbr) · [CANINE model card](https://huggingface.co/mpilhlt/canine-salamanca-boundary-classifier) · [Upstream pipeline](https://github.com/digicademy/svsal-poco)

## Colab T4 development results

The [frozen panel](benchmarks/dux-salamanca-development.json) uses the Bamberg scan 214 diplomatic reference and a directly checked excerpt on scan 21. The reference has one image review. The examples were selected to diagnose abbreviations and include six unmarked control lines. The boundary test covers all 47 adjacent body-line pairs on scan 214. [Scan 21](https://www.digitale-sammlungen.de/en/view/bsb11396763?page=21) · [Scan 214](https://www.digitale-sammlungen.de/en/view/bsb11396763?page=214)

| Test | Result |
|---|---:|
| CrispFolio reviewed abbreviation rules, preserving typography | 14/27 exact, 12 missed, 1 incorrect |
| ByT5 exact abbreviation spans | 25/27 (92.6%) |
| ByT5 CER within annotated spans | 3/174 edits (1.72%) |
| ByT5 CER across the selected input lines | 4/1,769 edits (0.23%) |
| ByT5 changed tokens outside the annotated spans | 1/258 |
| Printed mark alone | 15/28 true joins, 0 false joins |
| CrispFolio reading v2, from its four-copy boundary map | 23/28 true joins, 0 false joins |
| CANINE with the published threshold | 28/28 true joins, 2 false joins |
| CANINE on originally unmarked boundaries | 13/13 true joins, 2 false joins |

ByT5 recovered `aīam → animam` and `vinoꝝ → vinorum`. It supplied `hominim` for `hoīm` and `quan¬dam` for `q̄¬dam`. It also modernized the written diphthong in `ſcientię` outside the annotated spans. CANINE proposed joining `cum | radice` and `patrui | ſui`. Its published threshold is a decision threshold on shifted logits. In this sample even the score near 1.0 for the second false join did not justify the edit.

The pilot used Transformers 5.5.0. Before inference it checked the encoder embeddings, decoder embeddings, and output head against their separate safetensors entries. The CANINE input used the final 40 codepoints of the first line and the first 40 of the second, joined by `↵`. Printed division marks were withheld from the classifier to measure what the text model can recover. [Pinned models and results](benchmarks/dux-salamanca-development-results.json)

In the CrispEmbed port check, Transformers and native ByT5 both produced `aiudam` from the shorter phrase `videt homo aīam ſuã cupidam` with decomposed combining marks. The development panel used a longer NFC window and got `animam`. The two trials differed in context and Unicode composition. Preserve the source text and retain the exact model-input normalization in the receipt. [Native ByT5 parity receipt](https://github.com/CrispStrobe/CrispEmbed/blob/ed7d10de39ee53e2a0e7998796508aa77c88894d/docs/validation/byt5-salamanca/salamanca-f32.json) · [CANINE CPU port](https://github.com/CrispStrobe/CrispEmbed/pull/467)

A follow-up crossed both window lengths with both Unicode forms. Transformers and the full GGML graph produced `animam` for both NFC variants and `aiudam` for both decomposed variants. On a separate abbreviation pair, both runtimes produced `vinous et metallous`. Apply NFC to the model input and keep the original witness representation available for review. The paired-window result does not qualify unrestricted abbreviation changes. [GGML parity replay](https://github.com/CrispStrobe/CrispEmbed/pull/468)

## Reproduce the comparison

Run on an existing Colab GPU session or a remote CPU with sufficient memory. Install `torch` and `transformers==5.5.0`. The inputs are short UTF-8 e-text snippets and labels.

```sh
python tool/dux_1520/salamanca_infer.py docs/benchmarks/dux-salamanca-development.json salamanca-results
dart run tool/dux_1520/salamanca_rules.dart docs/benchmarks/dux-salamanca-development.json salamanca-results/rules.json
python tool/dux_1520/salamanca_score.py docs/benchmarks/dux-salamanca-development.json salamanca-results --rules salamanca-results/rules.json
```

The outputs contain the original prediction for every line, scores for every boundary, and a model and panel receipt. Exact expansions use NFC and preserve print orthography and boundary notation.

## Run with CrispEmbed GGUFs

Build the two standalone targets from CrispEmbed [PR #478](https://github.com/CrispStrobe/CrispEmbed/pull/478) or a later revision. Run the models on a CPU worker with the local GGUFs. The review CLI accepts the published F16 and Q8_0 versions and verifies each file against its pinned SHA-256. [ByT5 GGUFs](https://huggingface.co/cstr/byt5-salamanca-abbr-GGUF/tree/bba4a9d1986f81b1b2adc12ccd17f11bc1ac2573) · [CANINE GGUFs](https://huggingface.co/cstr/canine-salamanca-boundary-GGUF/tree/a621f799ee21871350a775666eac6e54e84235ae)

```sh
python tool/dux_1520/salamanca_infer.py docs/benchmarks/dux-salamanca-development.json native-results \
  --backend crispembed \
  --byt5-binary /path/to/crispembed-byt5 --byt5-model /path/to/byt5-salamanca-abbr-Q8_0.gguf \
  --canine-binary /path/to/crispembed-salamanca-canine --canine-model /path/to/canine-salamanca-boundary-Q8_0.gguf
python tool/dux_1520/salamanca_score.py docs/benchmarks/dux-salamanca-development.json native-results
```

The native backend uses Python's standard library. It writes the same scorer inputs and records the model and executable digests, the panel digest, and the CANINE batch and padding settings. CANINE processes the panel in one invocation with batch size two and compact padding. Use `--canine-fixed-padding` to compare against fixed padding at the same batch size.

For a boundary-only review, supply an empty `abbreviations` array and the `boundaries` rows with their IDs and diplomatic left and right text. For an abbreviation-only review, use an empty `boundaries` array and provide the text windows in `abbreviations`. ByT5 runs once per window and accepts up to 511 UTF-8 bytes after NFC normalization. The scorer uses the reviewed labels and spans for each stage.

### Native replay of the Bamberg panel

The published Q8_0 models reproduced the earlier Transformers scores
on all 21 text windows and all 47 boundaries. ByT5 expanded 25 of 27
annotated spans exactly and changed one ordinary token. CANINE found
all 28 annotated joins and made the same two false joins as before.

Three fixed-padding and three compact-padding boundary passes returned
byte-identical prediction files. On Colab CPU, the median boundary-only
CLI time fell from 18.74 to 14.92 seconds with the same batch size.
The complete two-model run took 149.54 seconds. Expansion currently
starts a native ByT5 process for each selected text window.
[Native replay receipt](benchmarks/dux-salamanca-native-results.json)

## Integrate as evidence for review

Feed CANINE only same-zone adjacent lines. Keep verified explicit print marks and ask the classifier for candidates on the remaining boundaries. Check joined and separate forms against the learned vocabulary, corresponding lines from other copies, and Latin morphology. Log rejected joins and change rates. Use ByT5 to propose an expansion on the resulting diplomatic window. Persist the abbreviation, full form, evidence, and review status against the source span. The print reading stays grounded in the image. A critical emendation belongs in the manuscript apparatus.

For `aīam`, the existing forms and agreement with `suam cupidam` support `animam`. TEI can retain the omitted letters explicitly.

```xml
<choice>
  <abbr>aīam</abbr>
  <expan>a<ex>n</ex>i<ex>m</ex>am</expan>
</choice>
```

Use the existing diplomatic and normalized offset mapping for search and editioning. A scholarly bracketed display should be derived from the recorded expansion, including the `<ex>` letters where available.

Before adapting a model, compare the existing CrispFolio reading engine, the reviewed expansion rules, raw Salamanca predictions, and Salamanca predictions with contextual validation. Freeze independent pages from Books I, II, and III. Keep all copies of a typeset page in the same split. Report expansion precision and recall, changes outside marked spans, join precision and recall, strict CER, and the number of cases sent to review. Training examples should identify the verified source form and retain historically attested spelling. Add Dux-specific fine-tuning only where the held-out comparison shows a repeatable gain.

## Held-out 1520 editioning pilot

The [pilot receipts](benchmarks/dux-1520-pilot/README.md) cover 12 typeset
pages across Books I–III, with the supplied Munich PDF as the image
reference. The native run used the resident ByT5 JSONL CLI and packed
CANINE Q8_0. The independent image reads cover the first five body rows
per page. Use the continuous reading draft and keep machine candidates in
the separate editing copy until review. The provisional line sample does
not establish whole-page CER or qualify a fine-tune.

The [layout follow-up](benchmarks/dux-1520-layout-followup/README.md)
restores two image-checked body lines in the 12-page derived edition and
identifies 38 more confirmed layout omissions for transcription review
in the Munich volume. A lexical priority rule improved the development
joins but did not recover extra splits on the agreed holdout. CANINE
additions remain editorial proposals.
