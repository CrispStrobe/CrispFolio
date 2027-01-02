# Finding resources by language

Start with the edition and the period of the text. A dictionary, a font, an OCR language and an annotated edition are separate resources. The following are starting points for investigation. Check the [catalogue](SOURCES.md) for attribution and availability in your build.

| Language | Reading and lexical sources | Linguistic work | Browser print OCR |
|---|---|---|---|
| Ancient Greek | [Greek New Testament](TRY_IT.md#3-greek-lemma-search), LSJ, Pape | [Greek models](ANCIENT_GREEK_MODELS.md), Polytonic Gentium, Greek–Latin and Greek–English [word alignment](ALIGNMENT_BENCHMARKS.md) | `grc` |
| Latin | [Latin authors](LATIN_AUTHORS.md), Lewis & Short, Forcellini | [Word analysis](LATIN_WORDS.md), [hexameter](HEXAMETER.md), [Latin teaching corpus](RESEARCH.md#try-a-complete-study) | `la` |
| Hebrew | [Biblical coverage](BIBLICAL_COVERAGE.md), BDB, Gesenius–Buhl, Jastrow | Niqqud Noto, [Biblical and general Hebrew models](crispnlp.md), [manuscript recognition](HEBREW_MANUSCRIPT_HTR.md) | `he` |
| Arabic | [Arabic collections](ARABIC-COVERAGE.md), [Lane and other dictionaries](ARABIC-LEXICAL-SOURCES.md) | [Syntax exercise](TRY_IT.md#2-arabic-syntax), [vocalized sources](ARABIC_VOCALIZED.md), [verse and prose fonts](FONTS.md) | `ar` |
| Persian | [Lexical sources](LEXICON_SOURCES.md), Steingass and Vullers | [Desktop CrispNLP](crispnlp.md), comparison of forms across editions | `fa` |
| Syriac | [Lexical sources](LEXICON_SOURCES.md), Payne Smith | Compare dictionary citations and the spelling of an installed text | `syr` |
| Sanskrit | [Indic material](INDIC_CORPUS_ACQUISITION.md), Monier-Williams | Import an annotated [CoNLL-U corpus](dh/TREEBANKING.md) where permitted | No Sanskrit model in the documented web list |
| German | [Historical texts](MEDIEVAL_SOURCES.md), Grimm | Compare historical spelling before and after normalisation | `de` or `de-Latf` for Fraktur |

For translation, inspect the source and target direction in the installed model list. A translation, a word alignment and a multilingual similarity score answer different questions. For parallel scripture, check [verse numbering](SCRIPTURE_PARITY.md) before treating a gap as an omission.

For other languages, see [browser OCR languages](WEB_OCR.md), the [lexicon matrix](LEXICON_MATRIX.md) and [platform limits](PLATFORMS.md).
