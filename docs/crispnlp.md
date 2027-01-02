# Offline NLP, Diacritics & Verse Scansion

CrispFolio provides offline morphological analysis, dependency syntax, named-entity recognition, vocalization/diacritics restoration, and poetic metre scanning across the **Reader App** and **CLI (`folio`)**. Automatic predictions never alter your underlying edition text and are always kept visibly separate from editorial annotations.

---

## 1. Predicting Word Classes & Syntax with CrispNLP

### In the Reader App (Web & Desktop)
See the [tested Arabic example](TRY_IT.md#2-arabic-syntax) and [browser checkpoint list](MODELS.md#passage-analysis). The browser supports selected Arabic, Greek and Latin models. Hebrew, Persian and specialist tafsīr checkpoints in the table below require desktop support. For display-only suggestions see [Fonts](FONTS.md).

1. Open a supported passage and select **Predict word classes with CrispNLP** in the study pane (or open **Dictionaries → On this device → Analyse text without a book** to paste arbitrary text).
2. Choose the language and specialized model variant if applicable (for example, **Classical/General Arabic**, **Qurʾanic Arabic**, **General Hebrew**, or **Biblical Hebrew**).
3. Approve the one-time checksum-verified model download. Subsequent analyses run completely offline on your device.
4. Expand **Syntax** to inspect dependency arrows pointing to each word’s governor, or **CAMeL Morph readings** (when configured on desktop for Arabic) to compare classical vs. modern vocalization, lemma, and root candidates.

### On the Command Line (`folio nlp`)
Build or install the optional `crisp-ar` desktop helper (`native/build.sh nlp <linux|macos|windows>`) and set `CRISPNLP_EXECUTABLE` if it is not bundled beside `folio`.

```sh
# 1. Download a model once
folio get nlp-ar-v3-continued

# 2. Pipe UTF-8 text (up to 64 KiB) to get JSON tokens, POS, dependencies, segments & byte offsets
printf '%s\n' 'سافر محمد من دمشق إلى بغداد.' | folio nlp ar

# Optional for vocalized Arabic: predict on unpointed text while keeping original UTF-8 byte offsets
printf '%s\n' 'إِذَا جَآءَ نَصْرُ ٱللَّهِ' | folio nlp ar --without-vowels
```

With a helper that supports literal Arabic component POS, the Reader shows each clitic with its predicted tag. The CLI pairs `segment_pos` with `segments` in order. The token's `start` and `end` still cover the written word in UTF-8 bytes. The paired tags apply when the pieces reproduce that word exactly. [Shared Arabic fixture and benchmark](https://github.com/CrispStrobe/CrispEmbed/blob/main/docs/validation/nlp/arabic-joint-review/README.md)

### Available CrispNLP Models

| Language / Domain | Download ID (`folio get <id>`) | CLI Target (`folio nlp <target>`) | Best For |
|---|---|---|---|
| **Arabic (General / Classical)** | `nlp-ar-v3-continued` | `ar` | Classical & modern Arabic POS, syntax, and NER |
| **Qurʾanic Arabic (Contextual)** | `nlp-ar-v3-tafsir-encoder` | `ar-tafsir-encoder` | Vocalized Qurʾanic prose & tafsīr |
| **Qurʾanic Arabic (Standard)** | `nlp-ar-v3-tafsir` | `ar-tafsir` | Earlier Qurʾanic checkpoint |
| **Hebrew (General)** | `nlp-he-v3-distilled` | `he` | Modern & pointed rabbinic/general Hebrew (preserves niqqud) |
| **Biblical Hebrew (Clitics)** | `nlp-he-v3-biblical-clitics` | `he-biblical-clitics` | Segment-level clitic splits + `segment_pos` |
| **Biblical Hebrew (Expanded POS)** | `nlp-he-v3-biblical-expanded` | `he-biblical-expanded` | Expanded tagset including particles, participles & names |
| **Biblical Hebrew (31 books + names)** | `nlp-he-v3-biblical-library-names` | `he-biblical-library-names` | 31-book model with STEPBible proper-name lexicon |
| **Biblical Hebrew (31 books)** | `nlp-he-v3-biblical-library` | `he-biblical-library` | 31-book model with vowel-mark embeddings |
| **Biblical Hebrew (Broader / Base)** | `nlp-he-v3-biblical-broader`, `nlp-he-v3-biblical` | `he-biblical-broader`, `he-biblical` | Compact 9 MB Biblical Hebrew checkpoints |
| **Ancient Greek, Persian, Latin** | Run `folio get` to list available `nlp-*` IDs | `grc`, `fa`, `la` | Offline POS & dependency syntax |

---

## 2. Tagging Whole Books (`folio analyse`, `folio lemmas`, `folio tag-external`)

- **Built-in pure-Dart taggers:** Tag an entire installed book locally (or copy verified annotations from another edition of the same work):
  ```sh
  folio analyse my-latin                        # run installed local model (LatinCy, odyCy, spaCy, greCy)
  folio analyse perseus-plato --from=glaux-plato # transfer morphology from an analysed edition of the same work
  folio lemmas my-greek                         # assign dictionary forms (lemmas) only
  folio meanings sblgnt --for=en                # attach contextual UBS senses and semantic domains
  ```
- **External CoNLL-U pipelines:** Pipe any pack through **UDPipe**, **Stanza**, **spaCy**, **CLTK**, **TreeTagger**, **COMBO**, or any custom command, saving either directly or as a non-destructive `.folio-layer` overlay:
  ```sh
  folio tag-external my-latin --backend=udpipe --model=latin-perseus.udpipe --as-overlay
  folio eval-ud --predicted=my-latin --gold=gold-latin --format=markdown
  ```

---

## 3. Restoring Vocalization & Accents (`folio marks`, `folio add-marks`, `folio choose-reading`)

Add Hebrew niqqud, Arabic vowel signs, or Greek accents to unpointed text using corpus transfer from installed vocalized editions plus optional local models — while leaving the base letters untouched:

```sh
# Mark a short phrase or single passage
folio marks --words="בראשית ברא אלהים" --language=hbo
folio marks --text=ar-bare --ref=1.1 --case_endings=yes

# Store marks alongside a whole text without modifying base characters
folio add-marks ar-bare --model=marks-tashkeel
folio read ar-bare 1.1 --marks=yes --case_endings=no

# Inspect and override doubtful vocalization readings
folio choose-reading ar-bare 1.1
folio choose-reading ar-bare 1.1 --reading="الْكِتَابُ" --everywhere=yes

# Audit mark & case-ending provenance across an edition
folio marks-evidence --text=ar-bare
```

---

## 4. Offline Word Inspection & Verse Scansion (`folio inspect`, `folio metre`, `folio arud`)

```sh
# Inspect folding, transliteration, possible Arabic roots, or Greek/Latin hexameter offline (no pack needed)
folio inspect ar 'وَالْكِتَابُ'
folio inspect la 'Arma virumque cano, Troiae qui primus ab oris'

# Scan Greek or Latin hexameter in an installed edition
folio metre aeneid 1.1-5

# Scan vowelled classical Arabic poetry metre (requires optional crisp-arud on PATH or $CRISP_ARUD_EXECUTABLE)
printf '%s\n' 'قِفَا نَبْكِ مِنْ ذِكْرَى حَبِيبٍ وَمَنْزِلِ' | folio arud
```

For historical benchmark numbers and model release evaluations, see [HISTORY.md](HISTORY.md) and the upstream [CrispEmbed validation reports](https://github.com/CrispStrobe/CrispEmbed).

## Optional classical Arabic morphology on desktop

For the standalone `crisp-ar` helper, configure these variables before starting
the desktop reader or CLI. Point them to an existing local [proofing-bin
bundle](https://huggingface.co/cstr/camel-morph-msa-v1.0/tree/d5364e04af7a40b0c9044ed127606e585be15272/proofing-bin).
The Arabic CrispNLP model is still required.

```sh
export CRISPNLP_CLASSICAL=1 CRISPEMBED_AR_MORPH=1
export CRISPNLP_AR_MANIFEST=/absolute/path/to/proofing-bin/manifest.json
export CRISPNLP_AR_SHA256=357540af897af5dd2a0f7fc84518cc875c4481e3e566c30ca0a5043a52290f71
# Optional hint for selecting among analyses
export CRISPNLP_AR_ICHKIL=/absolute/path/to/ichkil-q8_0.gguf
```

The optional file is [Ichkil 0.3 Q8](https://huggingface.co/cstr/ichkil-GGUF/blob/e34a516ccb4105939ac611bb1b665117f8563358/ichkil-q8_0.gguf),
the same weights as `marks-arabic`. The app checks its SHA-256 before launching
the helper. An invalid configured path or digest stops the request. Unset
`CRISPNLP_AR_ICHKIL` to disable the hints. These settings have no effect on
browser models or the separate full `crispnlp` executable.

The neural POS applies to the written token. The CAMeL line shows the
candidate lemma, stem category and vocalized form. Clitics can make the two
categories differ. Vowel hints influence candidate choice without replacing
the edition text or the neural tag. See the [contrast test](ARABIC-RESOURCE-REVIEW.md#paired-context-check).
