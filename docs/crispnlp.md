# Reading with CrispNLP

Open a passage and select **Predict word classes with CrispNLP** or use **Dictionaries → On this device → Analyse text without a book**. Choose the appropriate language and approve the model download. Predictions belong to the passage you supplied. The reader keeps the edition, its vowel marks and its existing annotations intact.

## Arabic on the web

Open [al-Munqidh 1.8](https://crispstrobe.github.io/CrispFolio/#/read/munqidh,munqidh-en-machine/1.8) in **Word by word** view and select تلقينات. **CAMeL Morph readings** shows the suggested vocalization, lemma, root and grammatical features where available. Expand the readings to compare alternatives. The displayed case is one candidate.

Choose **Download CrispNLP v3 continued training (Arabic) (13 MB) and predict syntax** once. Subsequent visits offer **Predict sentence syntax with CrispNLP**. The browser checks the model digest and analyzes the passage locally. The selected word is identified by its UTF-8 byte range. Expand **Syntax** to compare it with the rest of the passage. Arrows point to predicted governors. If the word boundaries differ, the reader shows the passage without assigning a prediction to the wrong word. **Study current passage → Words** also opens the passage analysis.

**Study this sentence** works before downloading a model. It uses punctuation in the edition, including the Arabic question mark, and shows up to twelve words at a time. Select a word to inspect that occurrence. Where CAMeL readings preserving the edition’s letters and printed marks agree, the reader suggests a lemma or root. After prediction, the same view adds word classes and dependency links for exactly matched words.

On the web, requesting syntax also runs the [classical Arabic ranker](https://github.com/CrispStrobe/CrispEmbed/releases/tag/crispnlp-wasm-v3-classical-arabic) on the edition’s CAMeL readings in the same worker. Word and sentence previews use its suggestions. In the word panel, turn off **Classical Arabic** to compare modern order when available. A chosen reading takes precedence. The experimental CAMeLBERT-CA switch remains a separate opt-in comparison in the word panel.

The worker uses only unpointed words with exact edition boundaries and splits context at punctuation and missing matches. No new vowel marks are saved. If the edition lacks candidate lists, syntax still works. Older packs can lack state and clitic features needed for some rules, including multiword genitive chains. The selected reading is provisional.

The reader remembers the latest Arabic passage prediction in memory while you move between words in that edition. Hiding the result, changing the model or restarting the app clears it. Pasted text is excluded.

The original, distilled and continued Arabic Q8 models work in the browser. The specialized tafsīr models still need the desktop helper. The predictions can be wrong, especially on classical prose.

On the independent Arabic passage audit, the continued Q8 assigns the expected POS to 73.31% of matched classical written spans and 81.98% of matched modern written spans after overlap screening. Literal Arabic clitic output matches more reference spans. [Hadith, jurisprudence and modern passage results](https://github.com/CrispStrobe/CrispEmbed/blob/main/docs/validation/nlp/arabic-morph-rerank/README.md#independent-classical-and-modern-passage-audit)

For the desktop helper and all five CLI examples see [setup](../README.md). In the terminal, run `folio get nlp-ar-v3-continued` once, then pipe text to `folio nlp ar`. Use `folio inspect ar 'وَالْكِتَابُ'` for local word inspection. To explore alternative readings in an annotated work use `folio word BOOK REF --readings=classical`. For Greek or Latin verse use `folio metre BOOK REF`.

## General Hebrew with vowel points

Select **Hebrew** in **Analyse text without a book**. The updated helper uses bare spelling internally and returns the original spelling, including niqqud and cantillation. The CLI and desktop use the same model file. [Linux NLP preview 11](https://github.com/CrispStrobe/CrispFolio/releases/tag/nlp-linux-preview-11) · [Benchmark](https://github.com/CrispStrobe/CrispEmbed/blob/main/docs/validation/nlp/hebrew-clitics/README.md#pointed-input-in-general-hebrew)

```sh
bin/folio get nlp-he-v3-distilled
printf '%s\n' 'הַשַּׁעַר הָרִאשׁוֹן בְּבֵאוּר הַתְּשׁוּבָה' | bin/folio nlp he
```

## Biblical Hebrew

In a Hebrew passage or in **Analyse text without a book**, open **Choose prediction model** and select **CrispNLP v3 (Biblical Hebrew)**. Approve its separate 9 MB download. The reader keeps the edition's original spelling and reports suggested word classes alongside the text. Standard Hebrew remains available in the same menu.

From the Linux preview directory, try

```sh
bin/folio get nlp-he-v3-biblical
printf '%s\n' 'וַיְהִי דְבַר יְהוָה אֶל יוֹנָה' | bin/folio nlp he-biblical
```

The [Biblical Hebrew evaluation](https://github.com/CrispStrobe/CrispEmbed/blob/main/docs/validation/nlp/hebrew-biblical/README.md) measured limited stem-tag agreement on pointed Jonah. The model remains experimental. Try the same checkpoint in the [browser demo](https://crispstrobe.github.io/CrispEmbed/nlp/#he-biblical).

### Biblical Hebrew clitics

Choose **CrispNLP v3 (Biblical Hebrew, clitics)** in Linux preview 10 or a newer build with support for this checkpoint. The analysis displays the literal pieces of a written word with their predicted parts of speech. The JSON field `segment_pos` corresponds to `segments` in order. Other token fields describe the complete written word. [Training, held-out benchmark and credits](https://github.com/CrispStrobe/CrispEmbed/blob/main/docs/validation/nlp/hebrew-clitics/README.md)

```sh
bin/folio get nlp-he-v3-biblical-clitics
printf '%s\n' 'וַיְהִ֗י וְלֹא שָׁמַע אֶל דְּבַר יְהוָה' | bin/folio nlp he-biblical-clitics
```

### Expanded Biblical Hebrew POS

Choose **CrispNLP v3 (Biblical Hebrew, expanded POS)** in Linux preview 9 or a newer build with support for this checkpoint. The model learns from the same 31 books and adds 37,829 labels, including particles and participles. It includes the proper-name dictionary credited below. [Training, evaluation and corpus credits](https://github.com/CrispStrobe/CrispEmbed/blob/main/docs/validation/nlp/hebrew-expanded/README.md)

```sh
bin/folio get nlp-he-v3-biblical-expanded
printf '%s\n' 'וְלֹא שָׁמַע אֶל דְּבַר יְהוָה' | bin/folio nlp he-biblical-expanded
```

### 31 books with a proper-name dictionary

Choose **CrispNLP v3 (Biblical Hebrew, 31 books, names)** in Linux preview 8 or a newer build with dictionary support. This 11 MB option combines the 31-book model with headwords from STEPBible.org and Tyndale House Cambridge under CC BY 4.0. CrispNLP uses the written forms and grammatical labels, omitting definitions and verse references. The download has its own file and checksum. [Benchmark and data credits](https://github.com/CrispStrobe/CrispEmbed/blob/main/docs/validation/nlp/hebrew-names/README.md)

```sh
bin/folio get nlp-he-v3-biblical-library-names
printf '%s\n' 'וַיְהִי דְבַר יְהוָה אֶל יוֹנָה' | bin/folio nlp he-biblical-library-names
```

### 31 books

For biblical passages choose **CrispNLP v3 (Biblical Hebrew, 31 books)**. This 11 MB option learns from 31 books and uses separate embeddings for additional vowel marks. The [training report](https://github.com/CrispStrobe/CrispEmbed/blob/main/docs/validation/nlp/hebrew-library/README.md) compares both spelling views in five reserved books and documents the MACULA Hebrew and Open Scriptures credits. Its scores cover selected stem classes on supplied words. The previous downloads keep their own cache entries.

```sh
bin/folio get nlp-he-v3-biblical-library
printf '%s\n' 'וַיְהִי דְבַר יְהוָה אֶל יוֹנָה' | bin/folio nlp he-biblical-library
```

### Broader books

Select **CrispNLP v3 (Biblical Hebrew, broader books)** to try the separate 9 MB model trained with Genesis, Exodus and 1 Samuel. For the command line, use a build with `he-biblical-broader` in its model catalogue.

```sh
bin/folio get nlp-he-v3-biblical-broader
printf '%s\n' 'וַיְהִי דְבַר יְהוָה אֶל יוֹנָה' | bin/folio nlp he-biblical-broader
```

In the [held-out comparison](https://github.com/CrispStrobe/CrispEmbed/blob/main/docs/validation/nlp/hebrew-broader-books/README.md), coarse agreement rose from 64.38% to 75.59% on pointed Jonah and from 62.85% to 70.62% on pointed Esther. These figures cover selected stem classes on supplied words. Use the general Hebrew checkpoint for modern writing.

## Qurʾanic Arabic

Choose **CrispNLP v3 (Qurʾanic Arabic, contextual)** from the Arabic model picker in the reader or in **Analyse text without a book**, then approve its 14 MB download. The contextual release was validated with the runtime bundled in the Linux preview. For general Arabic, choose the standard Arabic model.

```sh
folio get nlp-ar-v3-tafsir-encoder
printf '%s\n' 'إِذَا جَآءَ نَصْرُ ٱللَّهِ وَٱلْفَتْحُ' | folio nlp ar-tafsir-encoder
```

The [contextual model release](https://github.com/CrispStrobe/CrispEmbed/releases/tag/crispnlp-v3-tafsir-encoder) reports 87.79% coarse nominal and finite-verb agreement on 8,560 pointed targets across 22 reserved surahs. The earlier Tafsir model scored 77.10% on those targets.

The earlier **CrispNLP v3 (Qurʾanic Arabic)** remains available in the picker and through `folio get nlp-ar-v3-tafsir` and `folio nlp ar-tafsir`. See the [earlier Tafsir Center evaluation](https://github.com/CrispStrobe/CrispEmbed/blob/main/docs/validation/nlp/arabic-tafsir/README.md).

## Linux preview

The [Linux x64 preview](https://github.com/CrispStrobe/CrispFolio/releases/tag/nlp-linux-preview-5) includes the command line, graphical app, neural parser and Arabic verse scanner. Use an Ubuntu 24.04 x86-64 system with AVX2, GTK 3, and libsecret. Compare the archive with the published SHA-256 before extraction. It is unsigned. Keep the unpacked tree intact. Launch the GUI with `bin/crispfolio-desktop` and the CLI with `bin/folio`. Both launchers use the included helpers unless an administrator has configured other paths. Models are downloaded separately.

This preview includes [updated Arabic name recognition](https://github.com/CrispStrobe/CrispEmbed/tree/crispnlp-wasm-v3/docs/validation/nlp/arabic-registers). Try “سافر محمد من دمشق إلى بغداد.” in the reader or run the commands below from the extracted directory. The [downloadable installation guide](https://github.com/CrispStrobe/CrispFolio/releases/download/nlp-linux-preview-5/crispnlp-linux.md) includes package verification and startup commands.

```sh
bin/folio get nlp-ar-v3-continued
printf '%s\n' 'سافر محمد من دمشق إلى بغداد.' | bin/folio nlp ar
```

Look for محمد as a person and دمشق and بغداد as places. The CLI reports UTF-8 byte offsets. Unset `CRISPNLP_EXECUTABLE` if it points to an older helper. The updated helper finds more names and makes more false positive predictions. On modern Arabic IAHLT text, entity token F1 rose from 80.03% to 81.61% while precision fell from 86.91% to 83.66%. Review suggested names in historical prose separately.

The [new dependency decoder](https://github.com/CrispStrobe/CrispEmbed/blob/639e6d40d/docs/validation/nlp/trees/README.md) picks a complete tree for the predicted root. Hebrew name suggestions recover more named tokens, with more false positives. Set `CRISPEMBED_NLP_LEGACY_DECODE=1` before launch to reproduce the previous decoder. The POS models are unchanged. Keep suggestions separate from the source text.

## Choose a model and check a reading

Open **Choose prediction model** beside the prediction button. The menu shows
the model ID, size and download status. A choice applies to that language in the
reader and pasted text and survives a restart. Changing it clears the current
prediction. Download and removal apply only to the selected file.

Arabic **Predict without vowel marks** runs on a temporary copy. It omits
attached vowel signs, shadda, sukun and superscript alif, while retaining
hamza, madda and the original letters. In the CLI, append `--without-vowels`
to `folio nlp ar`. JSON records the model ID and, when changed, the input mode
and each token’s `modelText`. The `text`, `start` and `end` fields always refer
to the original UTF-8 bytes.

Use **Compare with edition tags** when the edition supplies word classes or
morphology. Each row covers one complete written word. A plus sign separates
the edition’s segments. The two tag sets can use different conventions.
Partial matches and incomplete segment labels are omitted. See the
[Arabic sample](READING_BENCHMARKS.md#arabic-passage-predictions) for the limits of this comparison.

Saved menu choices override the environment defaults for their language.

## Default models

The CLI and desktop select the same five Q8 models by default. Existing installations may need a one-time download of the selected files. The new [Arabic file](https://huggingface.co/cstr/CrispNLP-GGUF/tree/534282385c96b41eda3925255e86c92f7f6634fc/followup) is a separate download from the previous distilled Arabic model. In a terminal with the standalone `crisp-ar` helper configured, install the five active models and analyze a short sentence.

```sh
folio get nlp-ar-v3-continued nlp-he-v3-distilled nlp-fa-v3-distilled nlp-la-v3-distilled nlp-grc-v3-expanded
printf 'وقال الفيلسوف إن العقل جوهر.' | folio nlp ar
```

| Language | Default file | Supplied-token POS | Raw span and POS F1 |
| --- | --- | ---: | ---: |
| Arabic | `ar_v3_continued-q8_0.gguf` | 94.79% | 94.75% |
| Ancient Greek | `grc_v3_expanded-q8_0.gguf` | 87.50% | 87.44% |
| Hebrew | `he_v3_distilled-q8_0.gguf` | 91.81% | 90.82% |
| Persian | `fa_v3_distilled-q8_0.gguf` | 93.10% | 93.04% |
| Latin | `la_v3_distilled-q8_0.gguf` | 96.07% | 95.50% |

[Continued training](https://github.com/CrispStrobe/CrispEmbed/releases/tag/crispnlp-v3-continued) improved Arabic POS by 0.82 points on PADT. The Persian follow-up was inconclusive. Greek keeps the expanded model because the new candidate regressed. The improvement over the previous Hebrew variant is uncertain. Only Latin clears 95% here. Review unfamiliar genres separately. See the [paired measurements](https://github.com/CrispStrobe/CrispEmbed/blob/crispnlp-v3-distilled/docs/validation/nlp/distilled/README.md) for the earlier comparison. Run CrispEmbed's `check_apps.py` with the selected files to compare desktop CLI output against native inference.

Model selection is shared by the desktop and CLI. Restart after changing the setting. Older downloads remain available and no analysis starts a download.

| `CRISPNLP_REFINED` | Selection |
| --- | --- |
| Unset | Continued Arabic, expanded Greek and distilled Hebrew, Persian and Latin |
| `2` | Distilled Arabic, Hebrew, Persian and Latin with expanded Greek |
| `1` | Expanded Greek, component Hebrew and the original Arabic, Persian and Latin |
| `0` | Original compact models for all five languages |

Set `CRISPEMBED_ARABIC_NLP=0` to disable the local document pipeline entirely.

## Original compact comparison (setting 0)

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

## Earlier Greek and Hebrew variants

Set `CRISPNLP_REFINED=1` before starting the desktop app or CLI. Then use the usual model download action. The [separate files](https://huggingface.co/cstr/CrispNLP-GGUF/tree/b077e72a6a20e0814ed8a4982213e0e1cd4d6127/refinement) preserve the original downloads. Set `CRISPNLP_REFINED=0` to return to the original models. Arabic, Persian and Latin are unchanged.

Expanded Greek Q8 scored 87.50% POS on Perseus, up from 85.25%. Hebrew with component supervision scored 91.27% on Knesset, up from 90.62%. The Hebrew improvement remains uncertain. Both are below 95%. See [the paired comparison](https://github.com/CrispStrobe/CrispEmbed/blob/feature/crisp-arabic/docs/validation/nlp/refinement/README.md).

```sh
export CRISPNLP_REFINED=1
folio get nlp-grc-v3-expanded nlp-he-v3-components
printf 'Ὁ παῖς γράφει.' | folio nlp grc
printf 'הכנסת דנה בהצעה.' | folio nlp he
```

On hosted Linux the compiled commands matched standalone C++ on all 37 sample tokens across five languages with each setting. To repeat the [comparison](https://github.com/CrispStrobe/CrispEmbed/blob/feature/crisp-arabic/tools/nlp/check_apps.py), put the five original Q8 files and both experimental Q8 files in the same model directory. Run the following from the CrispEmbed feature checkout, then repeat with `--original`.

```sh
python tools/nlp/check_apps.py /path/to/crisp-ar /path/to/models /path/to/folio /path/to/crispoffice --refined
```

## Verification

The hosted Linux checks passed six Dart tests and thirteen Flutter tests including localization. [Desktop replay](https://github.com/CrispStrobe/CrispEmbed/blob/feature/crisp-arabic/tools/nlp/check_apps.py) compared all five languages against CrispEmbed and CrispOffice. Folio uses UTF-8 byte ranges and the Office editor uses UTF-16 code units. All 37 sample tokens agreed after conversion. This checks integration independently of the accuracy table.

Run these tests explicitly from the repository root. Set `FOLIO_HOME` to
the CLI library containing the five language models and `meaning`. Set
`CRISPNLP_EXECUTABLE` to the absolute path of `crisp-ar` and
`CRISPEMBED_LIBRARY` to the native shared library. Make sure its runtime
dependencies are available to the loader.

```sh
dart test -j 1 packages/folio_tools/test/crisp_nlp_live.dart
dart test -j 1 packages/folio_tools/test/crisp_embed_live.dart
```

The first test validates UTF-8 spans and exercises a CLI pipe. Run it again
with `CRISPNLP_REFINED=1` after installing the two optional weights.
The second checks native encoder selection, a temporary index and retrieval
from a two-verse range. These checks do not download data or change books.

See the [independent review procedure](nlp-review-panels.md) for additional evaluation-only passages and blind annotation sheets.

### Reading Arabic in context

The reader and CLI (`word --readings=classical`) use local cues to rank existing CAMeL readings. For example, in وفي تمييز الحق the definite genitive supports وَفِي تَمْيِيزِ الحَقِّ. In فقلت في نفسي the first-person expression favors فَقُلْتُ over فَقَلَّتْ. These preferences stop at punctuation and passage boundaries. An explicit choice takes priority. The modern ordering and stored edition remain available.

For supported prepositions with a third-person suffix, a specific CAMeL reading can explain both parts. In مِنْهَا, مِنْ is a preposition and هَا is a feminine singular pronoun in genitive position. This describes grammatical agreement, without identifying its referent. CrispNLP can assign one class to the entire token. The reader keeps that prediction separate.

The same word and sentence views show first- and third-person pronouns
on أَنَّ, إِنَّ and لَكِنَّ in accusative position. In وَأَنَّنَا the
reader separates وَ, أَنَّ and نَا. In أَنِّي the kasra stays on the
host and the suffix is ي. This requires a matching vocalized form, lemma
and part of speech. The reader leaves ambiguous second-person gender
unsplit. The classical order can prefer أَنَّهُ following a reporting
verb in يزعم أنه الناجي while retaining the imperative أَنْهِ in
other contexts. The 43 particle examples in the development replay
check the selected form and the pronoun analysis.

A further 33 development phrases check three consecutive readings together,
including the type and case of the demonstrative and the ending on the noun.
For example, فِي تِلْكَ العُلُومِ takes a genitive noun even though the
demonstrative intervenes. The candidate must support agreement, including
feminine singular agreement with nonhuman plurals. The stored features do
not independently identify animacy. With ذلك and تلك the reader accepts
an unspecified case when CAMeL provides no genitive analysis. For ambiguous
من it requires preceding context and a following agreeing definite noun,
and leaves direct questions such as مَنْ هَذَا؟ alone.

The clause checks score spelling, lemma and part of speech together.
The identical surface مَنْ can be interrogative or relative. A preceding
quantifier as in كل من, a partitive such as ومنهم من, or a supported
governing expression followed by a verb can favor the relative reading.
The reader checks for short questions after على and إلى. It leaves bare
مَنْ before a verb undecided. In يُضِلُّ مَنْ يَشَاءُ the relative object
helps distinguish the causative from يَضِلُّ. These verb preferences
require matching roots and specific following verbs. In وَإِنْ كَانَ and
وَإِنْ لَمْ followed by a verb, the reader favors the ungeminated
conjunction. The development replay includes 47 clause targets, four
of which preserve the stored interrogative or emphatic reading.

In فِي كُلِّ صِنَاعَةٍ, the preposition governs كُلِّ and the construct
governs صِنَاعَةٍ. In أَنَّ كُلَّ إِنْسَانٍ only the head changes case.
The reader also checks غَيْر with adjectival complements and distinguishes
relative مَا and مَنْ after a quantifier. In an unpunctuated phrase such
as وكل كتاب من الكتب, the singular and definite genitive plural must
share a lemma to support the partitive reading. The stored preposition
is مِنْ in isolation. In فِي كُلِّ أَلْفِ سَنَةٍ, both the numeral and the
singular unit of time must have suitable genitive readings.

In عَنْ عَقِيدَةِ كُلِّ فِرْقَةٍ, both عَقِيدَةِ and كُلِّ govern a genitive
complement. The reader checks the outer noun for genitive case and a
separate or attached preposition before removing tanwin. A following
adjective can take the genitive when it agrees with the indefinite
singular complement in gender and number.

In sections 26.9 and 26.10, the stored analysis treats القبلة as a
proper name. Nearby prayer vocabulary and expressions such as جهة القبلة
support قِبْلَة (direction of prayer). The reader keeps the stored case
and leaves a selected قُبْلَة (kiss) intact. These cues are heuristic.
The 28 quantified phrases and six occurrences of القبلة come from the
same edition. One occurrence appears in both sets.

### Arabic particles and verb mood

Classical ranking checks adjacent CAMeL candidates together. In لم يحصل and أن يحصل the same verb can be read as يَحْصُلْ (jussive) and يَحْصُلَ (subjunctive), respectively. Before a noun, as in أن العلم, this rule leaves أَنَّ alone. By default, mood selection preserves the lemma, root, voice, gender and number. A short list of constructions can favor another stem or voice within the same root. For example, اطّلع على الخبر suggests learning of the news, while طلع على الجبل can describe climbing a mountain. The rule for understanding a reported statement can look back across one Arabic comma immediately before لم. No rule crosses a passage boundary or a full stop. These preferences can still be wrong. The word summary omits gender when the same vocalized verb supports both masculine and feminine readings. Individual analyses remain visible. The stored feature subset does not reliably distinguish perfect from indicative, so only explicit jussive and subjunctive labels are shown.

To replay the selected examples against the [original Munqidh pack](https://raw.githubusercontent.com/CrispStrobe/CrispFolio/692d450cd77402ffeea468ece470f76bd35ca7ac/readings/v1/munqidh.folio.gz), run from the project root using the downloaded file.

```sh
dart run packages/folio_tools/tool/check_arabic_readings.dart munqidh.folio.gz
```

The check pins the decompressed bytes before using token positions. Of 21 deliberately selected development examples, 2 matched the stored first analysis and 21 matched the classical preference. Both counts require matching vocalization, word class and, for verbs, mood. These cases test known problems and two unchanged controls. Measuring general accuracy requires independently annotated passages.

A second set samples words beginning with an imperfect prefix after لم or أن (including conjunctions) from token 5800 onwards. Of 24 sampled contexts, two were nouns and one had uncertain word division (يقربها). The replay keeps the other 21 verbs, including the five cases initially missed by the mood rules. The intended vocalization and mood exist in every candidate list. Stored ranking matches 3 of 21 on both criteria and the initial mood rules matched 16 of 21 after tuning the إلى أن construction. The stem and voice preferences were then developed using the remaining five errors. The replay now checks those readings and eight related examples separately from the original 21 development cases. Counting vocalization alone gives the stored ranking one more match, since يَأْلَفُوهُ is identical in the subjunctive and jussive. Review the printed mismatches before changing the underlying stem or voice. These judgments are provisional and this sample is now part of development.

A further 20 development targets check case and spelling after أَنَّ and إِنَّ,
including conjunctions. The classical order prefers an attested accusative for
an immediately following definite nominative noun when the particle analysis
already supports the doubled consonant. Conditional إِنْ and infinitival أَنْ
do not trigger it. A matching singular definite adjective can follow the same
case before هو or هي. The case rule preserves the existing lexeme. Four additional
examples check a separate sense preference for العالم. The astronomy and
eternity contexts favor عَالَم, while the learned person described as راسخ
or taking his knowledge as a provision favors عَالِم. Ambiguous contexts
such as في العالم alone do not trigger this sense preference.

The construct-state replay covers 22 noun endings. In بِحَقَائِقِ الأُمُورِ
the genitive diptote takes kasra in construct. In مِنْ طَلَبِ حَقِيقَةِ العِلْمِ
the first two nouns both need kasra without tanwin. The reader requires
a definite genitive at the end and matching CAMeL readings for the same
stems and inflections. For three nouns it also requires a separate
preposition and checks both inner choices. A bare من with a relative
or interrogative analysis is insufficient outside لا بد من. Attached
prepositions are inferred from the vocalized prefix and genitive case,
so this remains a heuristic. A prefix matching the lemma's initial
letter is insufficient by itself. This avoids mistaking the ل in لِجَام
for an attached preposition.

Eleven additional lexical checks cover the four words of the complete
opening invocation, ذِكْر in references to God or the religious law, and
حُكْم in بحكم الحال and بحكم النطق. These preferences require the
corresponding vocalized readings in the pack.

Adverbial phrases are checked as pairs. In بَعْدَ الفَرَاغِ CAMeL supplies
an accusative noun used adverbially and a genitive complement. The same
case change can also affect the vowel of a possessive suffix, as in
بَعْدَ فَهْمِهِ. Both readings must be present. The reader looks for
additional context for بين and قبل because they can also be verbs. In
الخلاف بين الخلق the context favors الخَلْق (people) over الخُلْق
(character). The opening أَمَّا بَعْدُ followed by a colon is treated
separately. CAMeL labels بَعْدُ with its surface case feature even though
the vowel in this formula is fixed. These checks use selected passages
from the same edition as the other development examples.

## Shared classical Arabic rankings

The [CrispNLP C++ pass](https://github.com/CrispStrobe/CrispEmbed/blob/main/docs/classical-arabic.md)
accepts existing CAMeL candidates. To prepare an offline edition with a
recent standalone helper, run the following from the workspace root.

```sh
dart run packages/folio_tools/tool/precompute_classical.dart "$helper" input.folio.gz ranked.folio.gz
dart run packages/folio_tools/tool/check_arabic_readings.dart input.folio.gz ranked.folio.gz
```

Use an absolute helper path and a new output file. For Munqidh use the original pack linked above as input. To verify the [published ranking](https://crispstrobe.github.io/CrispFolio/readings/v1/munqidh.folio.gz), download it as `ranked.folio.gz` and run just the second command. The second command
checks the Munqidh development examples and applies only to that edition.
The optional `crispNlpClassical1` layer stores indices, candidate features,
rule identifiers and a local context fingerprint. CLI and GUI readers
including the web reader can use it without running a model. A selected
reading takes priority. Modern ordering ignores the layer. The Dart rules
continue to handle old packs, changed context and native abstentions.
Rebuild the layer when replacing analyses. Compare against an original
pack when measuring agreement with Dart.

The [published Munqidh layer](https://github.com/CrispStrobe/CrispFolio/commit/090cf56)
contains 1,574 native suggestions. Replay against the original pack reproduced
all 1,574 candidate indices and found no changes made only by Dart. This checks
implementation agreement on one edition. On the 49 labelled words the reader
matched 31, including all 22 matches of the stored order. Existing installations
can select **Download classical Arabic rankings** in the word pane. The upgrade
retains annotations and manually chosen readings.

For standalone native text analysis with an Arabic GGUF, set
`CRISPNLP_CLASSICAL=1`, `CRISPNLP_AR_MANIFEST` to a local morphology
manifest, `CRISPNLP_AR_SHA256` to its lowercase digest and
`CRISPEMBED_AR_MORPH=1`. This requires an updated `crisp-ar`.
The full `crispnlp analyze` command retains its own options.


## Ancient Greek in the browser

Open [Luke 24:32](https://crispstrobe.github.io/CrispFolio/#/read/tcgnt,kjv/LUK.24.32) and select the verse number. Under **Choose analysis model**, select the original (6 MB) or expanded (7 MB) model. Press **Download CrispNLP v3** to install and run it. **Show word classes** runs an installed model. Open the information button next to the results for dependency labels, head indices and UTF-8 byte ranges.

To check both models with Node 22 or later, stage the browser runtime with `python3 tool/web_crispnlp.py app/web/crispnlp`. Place the two pinned weights in a folder as `nlp-grc-v3.gguf` and `nlp-grc-v3-expanded.gguf`. Run `node tool/check_greek_worker.mjs FOLDER` to verify the checksums, Greek token offsets and dependency indices.

## Checking the Arabic browser worker

From the repository root, stage the pinned runtime and use Node 22 or later with the [continued Arabic model](https://huggingface.co/cstr/CrispNLP-GGUF/blob/534282385c96b41eda3925255e86c92f7f6634fc/followup/ar_v3_continued-q8_0.gguf).

```sh
python3 tool/web_crispnlp.py app/web/crispnlp
node tool/check_arabic_worker.mjs "$model"
```

This checks a real prediction, an offset mismatch and malformed candidates. A separate replay of the published *Munqidh* 1.8 edition with the continued model returned 37 suggestions among 180 model tokens, including punctuation. Of these, 36 agreed with the existing preview. Edition token 505 changed from لِو to conditional لَوْ. This is a wiring check on one passage. It does not measure overall linguistic accuracy.
