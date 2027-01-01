# Compact Arabic lexical sources — AR-LEX-17/19

The separately downloadable sources are distributed under their own reviewed licences, not the application licence. The immutable [Hugging Face release](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/0b2ad5b01ab5dd178c84e247390c7f6e3467f865/lexical/v2) preserves the original notices and per-file SHA-256 manifests. The existing ordinary `arabic-chainbank` and CC BY-SA `arabic-wordnet` (OMW v2) article packs remain separate; this is not a relicensing of them.

| Compact source | Actual source terms | Snapshot | Pack size | Pack SHA-256 |
|---|---|---|---:|---|
| Arabic ChainBank 1.3 | [CC BY 4.0 data, MIT scripts](https://github.com/CAMeL-Lab/ArabicChainBank/blob/d41ab8a7bbb7b9573c3000c7aee7ecc177c6a5a5/README.md#license); data credited to Marzouk, Krouna and Habash, derived from Camel Morph MSA | `d41ab8a7bbb7b9573c3000c7aee7ecc177c6a5a5` | 11,431,578 | `081ac156a6a75f924384b8ab18acfe0ab773bb4cfcd5b331fe3e0904071a7018` |
| Arabic WordNet 4.1 | [CC BY 4.0](https://github.com/Salah-Sal/arabic-wordnet-v4/blob/3d244b30a0e4a8807bc7509cac32342ad5a4e86d/LICENSE); [NOTICE](https://github.com/Salah-Sal/arabic-wordnet-v4/blob/3d244b30a0e4a8807bc7509cac32342ad5a4e86d/NOTICE) plus complete OEWN and Princeton WordNet notices | `3d244b30a0e4a8807bc7509cac32342ad5a4e86d` | 85,847,961 | `aa980ebb005636c19c03fc5d4a814744e925ee1c90383381acc688f8ad8e11f1` |

Both are Tier A external downloads, not app-store-DRM bundles. ChainBank's 38,883 entries and 63,026 directed edges represent derivation, not an assertion that all roots/derivatives share a sense. WordNet's 184,238 senses and 120,630 synsets retain source IDs/ILI, and its AI-assisted definitions are unreviewed. 35,483 synthetic or translated examples were deliberately withheld from the attested example field.

## Desktop use

```sh
folio get arabic-chainbank-v1.3 arabic-wordnet-v4.1
folio compact-define غفر arabic-chainbank-v1.3 --field root --limit 20 --json
folio compact-define عقل arabic-wordnet-v4.1 --field lemma --limit 20 --json
```

Files are installed under `$FOLIO_HOME/lexical/v2/` (default `~/.crispfolio`). The installer stages and validates every file, including the source metadata and complete companion notices, before making the folder available. Lookup never downloads: it verifies the installed content, opens the file-backed compact reader, and returns source-scoped exact/folded matches. Root is a distinct field. WordNet does not supply root evidence.

## Verified receipts

- [One publication workflow](https://github.com/CrispStrobe/CrispFolio/actions/runs/52401911961) rebuilt the two packs and verified the downloaded remote bytes at the pinned dataset commit. 666 native C++ query comparisons and 192 additional Dart/native query comparisons (including seven-record paginated reassembly) passed.
- Both actual desktop `folio get` installations from HF succeeded; all 13 files were byte-identical to the independently reproduced local stage. Offline query of the installed ChainBank `استغفر` returned `ٱِسْتَغْفَر` and WordNet `عقل` returned seven senses.
- Normal local Dart suite: 476 core tests, seven lexical-asset/installer tests and six existing command/dictionary regression tests, all passed. No new runtime dependency or extra CI job.
- CrispNLP's [explicit maṣdar candidate lane](https://github.com/CrispStrobe/CrispNLP/commit/93c520b111c3b2fa18a267b4ab3527dc0f887796) checks exact vocalized parents, roots and actual class edges. It does not claim independent correctness or canonical maṣdars for every class-labelled noun.

## Reader release

Under **Dictionaries → On this device**, expand **Arabic dictionaries and examples**.
The Library filter also accepts source names such as ChainBank. Select an Arabic
word and expand **Arabic dictionaries and examples** for its forms and citations.
Use **Manage Arabic downloads** inside that section to install or remove sources.
Under **Customize study pane**, move the section, hide it, or keep it expanded.
It starts collapsed so a word selection can show the installed dictionary article
before a search for examples runs across the library.

Download ChainBank
for forms and roots, Arabic WordNet for modern senses, and either or both
Tatoeba languages for linked sentences. All four downloads are optional.
The lookup itself makes no network requests. Desktop installations using
the first compact release keep their original four-file ChainBank descriptor.

- Try **يستغفر** to reach the vocalized headword and see the evidence for
  **ٱِسْتِغْفَار**. Try **كُتُبٌ** for an exact plural that leads back to **كِتَاب**.
  Turn on **Exact spelling** to require the same sequence of characters,
  including vowel marks. Without it, the reader also checks a conservative
  folded index. Hamza seats, alif maqṣūra and tāʾ marbūṭa remain distinct.
- Try **الكتب** or **وَبِالْكُتُبِ**. Only after the written form and any
  edition lemmas fail, the reader tries **كتب**. It offers **كِتَاب** via
  the plural index and omits the homographic verb from these suggestions.
  The label distinguishes this inference from a supplied lemma. This rule
  handles one definite article with an optional conjunction and preposition.
  It requires at least three remaining Arabic letters. It never runs in
  exact or root mode. A source may have no nominal match.
- For an ambiguous spelling such as **علم**, use the numbered menu to switch
  among the current page’s readings and the arrows to change pages. Each
  source keeps its own selection. The first occurrence follows the primary
  dictionary. **More examples** expands the other passages and their credits.
  Examples always use the selected text’s original spelling or its folded
  equivalent, even when an entry was suggested from a different spelling.
- Tap an entry's root to browse its family. Use **Search as root** when
  entering a root directly. ChainBank supplies these relationships.
  With **غفر**, the 19 entries appear across five pages. WordNet entries
  remain independent of these relationships.
- **Source evidence** exposes entry identifiers, references and relevant
  derivation edges. Each source's copyright button opens its installed
  credits and notices. A dash means the table has no supported value.
  Read example passages as occurrences of a spelling. The lookup does
  not assign the selected dictionary sense to the quoted text.

### Learner display

The reader uses editorial preferences for 47 ambiguous pairs of vocalized
headword and root. For example, **قَرَأ** shows **قِرَاءَة**. **Source evidence**
retains the other derivation links. Every suggested spelling must occur among
that entry’s own qualifying noun targets. When no preference applies and both
ordinary and mīm candidates are present, the table shows ordinary candidates.
The mīm pattern can also denote a place or time. Some genuine mīm verbal nouns
will therefore appear only in the evidence. When those are the only links,
they remain visible in the table.

Checking all 11,320 verb IDs against the pinned files gives 5,668 with
suggestions before and after the change. The display changed for 380 IDs.
Counting each target spelling once per verb gives 8,236 choices before and
7,735 afterwards. All 8,239 source edges remain inspectable. These are counts
of evidence and presentation choices. They give no estimate of linguistic
accuracy.

A small hand-written check found the expected three inflections together for
16 of 16 verbs and the expected plural for 11 of 12 nouns in the generated
table. The reader now supplies the twelfth from independent evidence.
[Lane, Arabic-English Lexicon, طرق](https://www.laneslexicon.com/word/طريق/n26661)
attests **طَرِيق → طُرُقٌ** for a road. The reader associates this fact with
the road/way noun in ChainBank row 36131 only, checking the source digest,
entry ID, reference, vocalized lemma, root and word class. The broader
method/way entry in row 36132 and the adjective receive no inferred plural.
This is a regression sample after a targeted correction. The Camel Morph
table and its coverage counts have not changed.

All 256 headwords with numeric suffixes can be found by their written forms.
The reader checks the three possible ordinal suffixes against the pinned
lemma index, including groups with gaps. Source evidence preserves the
original numbered headword. Exact spelling still requires the vowel marks.

To repeat the full sweep, also set `FOLIO_CHAINBANK_LEX` to the absolute path
of the `chainbank.lex` produced by [CrispNLP’s importer](https://github.com/CrispStrobe/CrispNLP/blob/79e71c504c8f057e6dc34fb2c890e1d780b707e0/scripts/import-lexicon.py)
from the pinned CSV. Run the package tests below with all three ChainBank
variables set. The smaller fixture tests need no downloads.

### Generated forms

The [pinned table and notices](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/f6386aedea224dd6841c7654f9348eeb32c6523b/lexical/v2/arabic-chainbank-v1.3)
are a CC BY 4.0 adaptation of ChainBank 1.3 and
[Camel Morph MSA 1.0, NYU Abu Dhabi](https://huggingface.co/cstr/camel-morph-msa-v1.0/tree/d5364e04af7a40b0c9044ed127606e585be15272/proofing-bin).
Keep the original ChainBank credit, the adaptation statement and both Camel
Morph notices. The probability-free database's notice records the seed
lexicon provenance. No disambiguator, language model or audio is included.
The [exporter](https://github.com/CrispStrobe/CrispNLP/tree/706e7fe0342e3de8f2f759cd5d86c8438796a43b)
retains uncliticized lexical readings that match vocalized headword, part of
speech and root. 241 unglossed entries were excluded from generation.
Multiple senses can have the same key. Plural alternatives include both genders.

| Field | ChainBank IDs | Meaning |
|---|---:|---|
| Any generated form | 28,230 / 38,883 | One or more nonempty columns |
| Past | 9,017 / 11,320 verbs | Active, third person masculine singular |
| Present | 9,012 / 11,320 verbs | Active indicative, third person masculine singular |
| Imperative | 9,012 / 11,320 verbs | Active, second person masculine singular |
| All three inflections | 9,010 / 11,320 verbs | Complete generated verb sets |
| Possible maṣdar | 5,668 / 11,320 verbs | 8,239 direct noun edges of accepted classes with matching root |
| All three and a possible maṣdar | 5,050 / 11,320 verbs | Intersection of the two evidence sources |
| Noun plural | 12,880 / 17,675 nouns | Indefinite nominative |
| Adjective plural | 6,331 / 9,508 adjectives | Indefinite nominative |

The 57,851 generated field variants include 52,025 distinct surface strings.
Every variant was checked against the generator's own analyzer.
This checks consistency only. A derivational class can also contain
lexicalized concrete nouns. Independent review of senses, classical passages
and maṣdar choices remains open.

### Credited examples

[Tatoeba's licence statement](https://tatoeba.org/en/downloads) covers text
under CC BY 2.0 FR with a separately identified CC0 1.0 subset. The
[2026-12-26 snapshot](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/f6386aedea224dd6841c7654f9348eeb32c6523b/sources/tatoeba-2026-12-26)
preserves both sentence IDs, authors, texts, dates and terms for each direct
link. 20,000 English and 2,730 German pairs cover 21,796 distinct Arabic
sentences. Only five translations, all English, use CC0. The remaining
sentences use CC BY 2.0 FR. No machine translation is added. The reader
shows each contributor, sentence URL, applicable terms and licence URL.
It checks both directions of the recorded link and withholds incomplete
pairs. It searches up to five eligible local editions, preferring the open
text and the bilingual packs, and shows up to three distinct passages.
Missing examples can reflect search limits or limited coverage.

### Reproduce and verify

The [publication run](https://github.com/CrispStrobe/CrispFolio/actions/runs/52406547740)
rebuilt all nine assets and verified every downloaded byte. The publisher
refuses to replace existing paths with different content. The app verifies
the two compressed example pack digests before decompression. It also checks
the entire compact dictionary and its companion files before activation and
on first open in a new session. It stores 256 KiB chunks and cancels pending
downloads without exposing partial data.

Use Python 3.12 and Dart 3.14.5 to reproduce the archived payloads.
The Tatoeba publisher rotates export URLs. After rotation, use the two
archived TSV gzip files under the matching review/sources directory and
omit the first command. Keep the snapshot manifest with them. For the
integration tests, also place the original four ChainBank files from
the pinned release alongside the four generated files. To include the
WordNet paging test, place its dictionary, manifest, attribution and notices
in `review/lexical/v2/arabic-wordnet-v4.1/`. The test uses the reader's
verified installation path and a new storage adapter over the same files.
Tests without these environment variables use small local fixtures.

```sh
python3 tool/arabic_tatoeba.py exports review
dart run tool/arabic_tatoeba.dart review
python3 tool/build_arabic_forms.py --stage review --build
export FOLIO_ARABIC_REVIEW="$PWD/review"
export FOLIO_CHAINBANK_CLX="$FOLIO_ARABIC_REVIEW/lexical/v2/arabic-chainbank-v1.3/dictionary.clx"
export FOLIO_CHAINBANK_FORMS="$(dirname "$FOLIO_CHAINBANK_CLX")/forms.tsv"
dart test packages/folio_core/test/{arabic_article,arabic_morph,compact_lexical_pack}_test.dart
dart test packages/folio_import/test/tatoeba_test.dart
dart test packages/folio_tools/test/{arabic_principal,compact_lexical_examples,download}_test.dart
(cd app && flutter test test/{compact_dictionaries,arabic_dictionary,arabic,arabic_upgrade,words}_test.dart)
```

Browser checks in Chromium used a local HTTP mirror of the reviewed bytes
and the IndexedDB adapter. Both packs survived a fresh offline page load.
Cancellation and removal each left zero records. Physical Android and iOS
devices still need responsiveness and memory checks.

## Independent AI-sense evaluation (1 January 2027)

Audited the pinned upstream WN-LMF XML (`Salah-Sal/arabic-wordnet-v4@3d244b30a0e4a8807bc7509cac32342ad5a4e86d`, `output/awn4.xml.gz`, SHA-256 `bd24bee99026ecc773cf51f3dc58979d8424092a49dc80f90b938fb44d32a085`) with [`tool/audit_awn4_senses.py`](../tool/audit_awn4_senses.py); full structured receipt in [`docs/benchmarks/awn4-msa-sense-audit.json`](benchmarks/awn4-msa-sense-audit.json):

- **Full-file counts:** **136,041** lexical entries, **184,238** senses, **120,630** synsets (**117,414** linked to Collaborative Interlingual Index IDs), **120,630** Arabic definitions, and **35,483** synthetic/translated examples.
- **Unlabelled inline XML:** **0** individual `<Synset>` or `<Definition>` nodes carry inline AI/unreviewed attributes; the Gemini 3 Pro / Claude disclosure appears only in `<Lexicon dc:description>` and `NOTICE`. `packages/folio_import/lib/src/wordnet.dart` (`Wordnet.lexiconUnreviewed`) now propagates lexicon-level `dc:description` AI disclosures onto every imported definition (`[unreviewed]` / `definition_status: 'unreviewed'`).
- **20-term classical & MSA probe findings (`20/20` terms present):**
  - **English-morphology calques (`23` synsets corpus-wide):** e.g., `علم` (`awn4-06007902-n`, `i68332`) translates English *"-ology"* literally as `"كلمة غير رسمية (مستخلصة من الكلمات التي تنتهي بهذه اللاحقة) لأي فرع غير محدد من المعرفة"`.
  - **Translated Western-culture example leakage (`5/20` probed terms):** e.g., `قانون` (*"درس القانون في جامعة ييل"*), `مكتبة` (*"تناولوا البراندي في المكتبة"*), `صلاة` (*"جثا الكاهن على ركبتيه في صلاة"*), `وجود` (radon gas), and `قياس` (computer analogy) — confirming why CrispFolio's compact pack deliberately withholds all **35,483** synthetic examples from the attested example field.
  - **Unvocalized homograph conflation (`6/20` probed terms) & classical gaps:** e.g., `علم` conflates `عِلْم` ("knowledge") and `عَلَم` ("flag"); `عدل` conflates noun `عَدْل` and Form II verb `عَدَّلَ`; `نفس` puts MSA adjectival *"same"* ahead of classical `نَفْس` (*soul*); `قياس` omits classical Aristotelian syllogism / *uṣūl* juristic analogy.
- **Decision:** Retained strictly as an **optional Tier A Modern Standard Arabic semantic index** (`arabic-wordnet-v4.1`), with AI definitions explicitly flagged unreviewed, all synthetic examples withheld from attested examples, complete upstream notices (`Salah Abdo 2026`, `OEWN 2024`, `Princeton WordNet 3.0/3.1`, and `NOTICE`) preserved, and strict edition boundaries maintained separate from classical dictionaries (`Lane`, `Lisān al-ʿArab`, `Qāmūs`) and `ChainBank` roots.

