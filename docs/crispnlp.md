# Reading with CrispNLP

Open a passage and select **Predict word classes with CrispNLP** or use **Dictionaries → On this device → Analyse text without a book**. Choose the appropriate language and approve the model download. Predictions belong to the passage you supplied. The reader keeps the edition, its vowel marks and its existing annotations intact.

For the desktop helper and all five CLI examples see [setup](../README.md). In the terminal, run `folio get nlp-ar-v3` once, then pipe text to `folio nlp ar`. Use `folio inspect ar 'وَالْكِتَابُ'` for local word inspection. To explore alternative readings in an annotated work use `folio word BOOK REF --readings=classical`. For Greek or Latin verse use `folio metre BOOK REF`.

## How much to trust a tag

| Model | Held-out test | POS | Exact span and POS F1 |
| --- | --- | ---: | ---: |
| nlp-ar-v3 | PADT | 85.58% | 85.55% |
| nlp-grc-v3 | Perseus | 85.25% | 85.20% |
| nlp-he-v3 | IAHLT Knesset | 90.62% | 89.74% |
| nlp-fa-v3 | PerDT | 92.46% | 92.38% |
| nlp-la-v3 | ITTB | 95.72% | 95.18% |

These [Q8 results](https://github.com/CrispStrobe/CrispEmbed/blob/42f26f1c8/docs/validation/nlp/v3/README.md) measure two different tasks. POS uses supplied boundaries and includes punctuation. The raw comparison requires both the correct text span and tag. Only Latin exceeds 95% here. Review unfamiliar names and ambiguous grammatical splits, especially in historical prose. Parliamentary Hebrew does not validate biblical readings, and ITTB does not cover the full range of Latin authors.

## Improving the collections

Keep source readings separate from predictions. Review disagreements in Quranic and hadith passages, Arabic philosophy and theology, Greek particles, Hebrew affixes and Persian names. Group parallel editions, quotations and repeated narrations before splitting works. Keep less permissive material for allowed independent cross-checks. The [source plan](https://github.com/CrispStrobe/CrispEmbed/blob/42f26f1c8/docs/nlp-source-priorities.md) records specific candidate editions and exclusions.

## Verification

The hosted Linux checks passed six Dart tests and thirteen Flutter tests including localization. [Desktop replay](https://github.com/CrispStrobe/CrispEmbed/blob/42f26f1c8/tools/nlp/check_apps.py) compared all five languages against CrispEmbed and CrispOffice. Folio uses UTF-8 byte ranges and the Office editor uses UTF-16 code units. All 37 sample tokens agreed after conversion. This checks integration independently of the accuracy table.
