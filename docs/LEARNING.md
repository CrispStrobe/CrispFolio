# Corpus-based learning (LEARN-01–09)
 
Learn uses editions installed on the current device. The private profile stays in local storage, separate from reading plans and exported texts. The command line and MCP accept and return an explicit JSON profile without changing the app profile.

## Scheduling and attribution

The adaptive ease calculation and 1/3/30-day intervals are adapted from the owner's [scheduling implementation](https://github.com/CrispStrobe/WordUniverse/tree/1a22b8effbd65f4093481159ee28d970c6f4527c/lib) with express permission to use that code in CrispFolio under its [current software licence](../LICENSE). This permission covers only the owner’s code. Third-party assets, dependency code and vocabulary data remain under their original licences.

CrispFolio retains five qualifying distinct UTC days: only the first answer of a day advances the streak/easiness, lapses reset it and reduce ease, assisted/self-assessed answers do not increment the streak. The adapted scheduler uses 1 day, 3 days, then a rounded-ease interval capped at 30 days; failures and hints revisit after 10 minutes. Old records lacking ease start at 2.5. This is not FSRS or a validated prediction of forgetting. UTC prevents timezone changes from manufacturing a study day. Due reviews precede fresh cards, with lower ease breaking tied due dates. Contextual evidence includes edition/local reference/token offset, supplied form and answer. Old unqualified lexical keys and old contextual IDs remain in profile exports but are not automatically promoted to new scoped records; safe migration needs explicit identity evidence.

## How to use
- Choose **Learn** and an installed text (or use **Learn vocabulary** in the reader menu, **Learn this word** in word details).
- Choose one text or an explicit collection of installed annotated editions, source scope, new-card pace, recognition or production, typing or multiple choice. Collections count each edition once and combine exact supplied single Strong IDs only; unqualified lemma IDs are edition/POS-scoped. Homographs remain excluded from ambiguous bare vocabulary prompts. Glosses must come from the supplied edition layers, not a generated answer key. Texts without glosses can use CrispFolio's existing word-meaning tools; unresolved or ambiguous cards are not scored.
- A vocabulary card uses the most frequent supplied gloss for the selected lexical identity, breaking ties alphabetically. The edition and reference point to a token carrying that gloss. Choose **Show answer** and **Open source occurrence** to inspect it. You can also tap an example in a word’s details. If the installed passage or its analysis has changed, rebuild the deck before following the reference.
- Review completion and per-edition coverage separate tested mastery, declarations, learning and missing analysis. Readiness is running-token recognition, not ability to understand a passage. Separate skills do not inflate recognition coverage.
- Enable the vocabulary overlay from the reader menu; search/selected/differing-word highlights take priority, alignment confidence still uses the separate foreground. Interlinear word layout also shows vocabulary background and a semantic status label; multi-token units display the least certain status, while search and selection retain priority.
- A private JSON export contains one profile. A copied summary omits notes. See the [Anki bridge](LEARNING-ANKI.md) for identity-preserving TSV and optional desktop schedule transfer through an isolated Anki collection.
- Open a word to inspect roots, cited relationships and private memory aids. Use **Device pronunciation** to select a matching local synthetic voice. [Speech platform notes](LEARNING-SPEECH.md) describe offline restrictions and the distinction between synthetic and historical pronunciation.

```sh
folio learn-deck sblgnt --limit=50
folio learn-coverage sblgnt --profile=@crispfolio-learning.json
folio learn-review sblgnt --profile=@crispfolio-learning.json --skill=recognition
folio learn-sections sblgnt --ref='John 1-3; John 4:1-5' --depth=2
folio learn-deck sblgnt --ref='John 1:1-5; John 2'
folio learn-review sblgnt --skill=principalParts --multiple=yes
folio learn-review sblgnt --profile=@crispfolio-learning.json --saved-only=yes
folio learn-tsv sblgnt
```

The relevant MCP tools are `learning_deck`, `learning_coverage`, `learning_sections`, `learning_preferences`, `learning_review`, `learning_answer` and `learning_tsv`. The review result contains the answer key for a caller to conduct the exercises; do not expose it before a learner's answer. The CLI answer command supports contextual exercises via the exact `--context` ID from the review result. Add other installed editions via `--editions=ID1,ID2`; coverage includes each edition separately. The GUI independently scores contextual exercises.

## Guided practice and delayed recall

[Focused verification](https://github.com/CrispStrobe/CrispFolio/actions/runs/52469300279) passed 26 learning-core tests and 22 Flutter tests including the menu, accessible prompt, recovery and speech adapters. Screen-reader and audio checks on physical devices remain open.

Open the **Learn** menu after selecting an annotated text, then choose **Guided practice**.
The vocabulary sequence moves from recognition to production, spelling in context and diacritics.
The grammar sequence starts with parsing and moves to inflection, principal parts and syntax.
Only steps with playable due or new cards appear. Saved-word filters, selected passages and
the new-card limit still apply. Choosing a step starts a review without changing the default skill.

Five review boxes show all scheduled cards in the default skill across the active learner's
editions. The mapping adapts [WordUniverse SriService](https://github.com/CrispStrobe/WordUniverse/blob/1a22b8effbd65f4093481159ee28d970c6f4527c/lib/core/services/sri_service.dart).
Box one covers a zero streak, boxes two and three cover one and two successful days, box four
covers three or four, and box five requires measured mastery. They do not reschedule cards.

Delayed recall counts a due review at least 24 hours after the last attempt. The numerator
counts unaided correct responses. The denominator also includes wrong and revealed answers.
First encounters, early reviews, short retries and self-assessments are excluded. The profile
stores two counters per card without a response log. Older profiles start with no observations.
The CLI and MCP report them as `delayed_correct` and `delayed_attempts` in the per-skill summary.

The [copy benchmark](../tool/benchmark_profile_copy.dart) compares nine copies of a synthetic
10,000-card profile after checking serialized equality. On this Linux host with Dart 3.14.5 AOT,
median copy time was 81.8 ms through JSON and 1.0 ms using typed copies. This excludes saving,
rendering and device-specific delays. Imported JSON still undergoes full validation.

## Study scopes and practice

**Study a passage** accepts the reader's references, including books, chapters and ranges. Separate multiple selections with a semicolon or newline. Overlapping passages count once. An unresolved reference leaves the existing selection intact. **Compare sections** groups the current selection by one, two or three dot-separated reference components. Tap a group to study it. The numbers represent book and chapter only for editions using that reference scheme.

**Study a collection** offers author selection for installed, annotated editions with the same reviewed Wikidata identity. The [edition map](../packages/folio_core/lib/src/learning_progress.dart) covers eight [Plato](https://www.wikidata.org/wiki/Q859), three [Epictetus](https://www.wikidata.org/wiki/Q183144) and three [Rouse](https://www.wikidata.org/wiki/Q7945630) witnesses. Matching display names alone cannot trigger author selection. Other annotated editions remain individually selectable. **Save word** adds an exact identity to a private list, independently of enrolment and mastery. Use **Saved words only** to restrict both the visible vocabulary and new or due exercises. Search the vocabulary by lemma or meaning to reach entries beyond the first 50.

Readiness ranks by the sum of tested mastery and declared knowledge over **all** selected tokens. The measured percentage includes only mastered tokens. No analysis yields an unavailable score. **Study next** lists frequent unmastered, undeclared lemmas. Overlap counts identical lexical IDs and the tokens covered on each side. The same spelling alone cannot establish identity across editions.

The form drills adapt WordUniverse’s `buildConjugationChallenges` under the same owner permission as scheduling. Options come from forms attested in the requested slot. A competing form for the same lemma and slot suppresses the question. Showing the lemma must not reveal the answer. The source spelling stays intact and canonically equivalent input is accepted. Principal parts use selected first-person singular Robinson forms in Greek and explicitly tagged Latin forms, including the present infinitive and accusative supine. These are partial paradigms. No missing form is reconstructed.

Syntax questions ask for the edition's relation label with the governor shown or the exact subject form from a single local MACULA pointer. Multiple subjects, self-links and cross-passage pointers are skipped. The subject must also be within 20 tokens. The CLI reports `task` to distinguish the two questions.

**Word relationships** link to 31 individually cited analyses in [learning_relations.dart](../packages/folio_core/lib/src/learning_relations.dart). There are 16 derivations, seven compound components and eight cross-language cognates. The underlying entries are identified by Strong numbers or Wiktionary entries. These are selected factual references to consult, with no imported dictionary definitions. A match requires the same language and exact canonically composed lemma. A link does not assert a token sense, change a score or transfer progress.

### Reproduce the full-text check

```sh
curl -fL 'https://raw.githubusercontent.com/Clear-Bible/macula-greek/8423afe47b9e8f24b7772e808af45c7159a6fe7e/SBLGNT/tsv/macula-greek-SBLGNT.tsv' -o /tmp/macula-SBLGNT.tsv
dart run tool/benchmark_learning.dart /tmp/macula-SBLGNT.tsv
```

The benchmark verifies the SHA-256 before using the existing MACULA importer. Its column allowlist omits restricted semantic-domain data. This run on Linux with Dart 3.14.5 counted 137,741 tokens in 7,939 passages, 260 chapters and 27 books. The 28 most frequent of 5,580 lexical identities accounted for 61,953 tokens (44.98%). This simulation only declared them known. Measured mastery remained zero. John and Mark shared 680 IDs covering 14,745 of 15,625 tokens in John and 10,049 of 11,286 in Mark.

The same run generated 15,347 inflection, 287 principal-part and 3,345 syntax prompts. Building the deck took 1.02 s, grouping by book and chapter took 2.44 s combined, and the full post-import check took 4.61 s. Peak process RSS including import was 249,753,600 bytes. Timings depend on the machine, Dart build and concurrent load. Exercise counts measure available prompts, without a claim of independent instructor validation.

## Source and rights register (LEARN-08)

| Edition / witness | Evidence and status |
|---|---|
| SBLGNT + MACULA Greek | Existing reader catalogue records CC BY 4.0 with source attribution. Generate frequencies independently; no Metzger compilation required. |
| Alexander Souter, *A Pocket Lexicon*, Clarendon 1916 | [1916 catalogue record](https://openlibrary.org/books/OL14523509M/A_pocket_lexicon_to_the_Greek_New_Testament); [1929 historical edition labeled public domain](https://www.gospelstudies.org.uk/biblicalstudies/book_pocket-greek-lexicon_souter.html). Distinguish the editions. Original print promising; no verified structured e-text of the 1916 edition or digitization grant yet. Hold acquisition until a quality transcription and its source licence can be verified. |
| Moss, *A First Greek Reader*, Exocortex witness | [Pinned transcription](https://github.com/exocortex-ancientgreek/exocortex-greek-readers/blob/39dfc14a1d9f89698accaf2d3d3659a5d6bcf2f4/readers/moss-first-greek-reader/index.html) and [repository licence](https://github.com/exocortex-ancientgreek/exocortex-greek-readers#licence): CC BY-NC 4.0 digital layer, **Tier B only**. Headings and 2,060 source-numbered lines across 145 sections extracted; 191,045 bytes of TSV, SHA-256 `2da604c635f890ad91bb1dc54245ebc7d669370de1eaa71f2e1b62010bff7811`. Linked scan [IA](https://archive.org/details/firstgreekreader00mossrich) is catalogued Boston, J. Allyn, 1886 (copyright notice 1885), not the assumed 1893 edition. The upstream transcription does not identify its exact impression beyond that scan reference; do not silently relabel as 1893. Digital witness contains readings, not original notes and vocabulary. Upstream describes double OCR with manual collation and warns about residual errors: not critical-editing or independent diacritic gold. |
| Nunn, *Short Syntax*, Cambridge 1920 | [1912](https://openlibrary.org/books/OL24178135M/A_short_syntax_of_New_Testament_Greek) and [1924 fourth edition](https://openlibrary.org/show-records/ia%3Ashortsyntaxofnew0000nunn_m9o0) are distinct. 1920 commercial electronic edition is not a reusable grant. [Death notice](https://www.thegazette.co.uk/London/issue/42912/page/1159/data.pdf) gives 5 January 1962. Withhold under the [UK life plus 70 term](https://www.gov.uk/copyright/how-long-copyright-lasts) through 2032 absent an independent permission. Check exact impression, appendix and digitization rights separately. |
| Blass, *Grammar of New Testament Greek*, trans. H. St John Thackeray, Macmillan 1898 | [Wikimedia historical scan labeled PD](https://commons.wikimedia.org/wiki/File:Grammar_of_New_Testament_Greek_(IA_grammarofnewtest00blasrich).pdf); author/editor and translation dates are given. A [second catalogue record](https://archive.org/details/grammarofnewtest00blas) also gives London, Macmillan, 1898. It does not independently confirm the translator or validate Greek OCR. No checked e-text or exact table extraction yet. Hold until transcription and verb-table references verified. |
| Metzger, *Lexical Aids*, Princeton 1946 | [Original publication record](https://doi.org/10.1093/jaarel/XV.3.189-b). The author’s later edition carries copyright notices including 1946. Do not equate public-domain claim in the US with worldwide clearance; later editions prohibited. Hold pending specific rights evidence; use independent frequency/gloss data. |
| Greek Learner Texts Project | [Source inventory](https://greek-learner-texts.org/texts/) identifies pedagogical readers, early Christian corpus and annotated Susanna. Review individual repo and base edition/transcription grants; do not infer openness from the project description or incorrectly promote NC/SA text. |

Publication verified: the single source workflow [52389799897](https://github.com/CrispStrobe/CrispFolio/actions/runs/52389799897) completed successfully, and an independent connector read checked the exact TSV and metadata at [immutable HF revision f307b714](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/f307b7141fc9544b30aa4a0b83b2613ecd8e5ab0/learning/tier-b/moss-first-greek-reader). The optional Tier B reader catalogue pins that revision and rejects any differing SHA-256. Headings and provenance are adjacent files. Test the importer locally by setting `MOSS_READER_TSV` to the verified TSV. Direct HF write was denied; the bounded job used the existing HF secret. Reuse its publication script with the reviewed source file for validation. No copyrighted audio or unresolved source is published.

## Validation and follow-up
- Focused Dart tests cover accent separation, absent annotation denominator, scope deduplication, declarations, exercise evidence, independent skills, five-day mastery, assisted answers, lapses, due ordering, profile round-trips, multi-edition isolation/aggregation and adaptive ease.
- 22 core learning tests, seven CLI learning tests and the broader 74-test command suite passed locally. The Anki bridge passed ten tests with the optional official backend. Fifteen Flutter engine tests passed locally after the dialog lifetime fix, including German and French at 360 px, restarting the in-memory shelf, reader overlay semantics and five voice checks. See the [Anki verification limits](LEARNING-ANKI.md).
- IndexedDB persistence passed across three separate Chromium launches using `tool/verify_learning_web.py`. Historical speech, on-device validation and a curated pedagogical sequence remain open. Local learner profiles separate settings and progress. They provide no access controls against people sharing a device.

## GLTP supplement and lexical sources

The [supplement register](../tool/learning_gltp_supplement.json) records the source commit, licence, author or translator, print evidence, per-file digest and caveats for each of 16 additional Tier B witnesses. The 47 source files have 19,233 physical lines and yield 18,524 reading or vocabulary records. The importer keeps source line order even when printed references repeat.

- Eight Burnet Plato texts and the three Enchiridion witnesses (Schenkl Greek, Long English, Higginson English) have per-edition Perseus licence links and separate GLTP transcription evidence. The first volume's header dates differ between upstream witnesses. The Enchiridion versions have different segmentation. Do not equate sentence numbers across translations.
- Rouse 1909, Colson 1908 (stories 1–28 and 30), Edwards 1913 and Stoffel’s Greek reader and vocabulary retain their individual edition caveats. [Edwards](https://openlibrary.org/authors/OL5868788A/G._M._Edwards?mode=all) lived 1857–1924. The adaptation includes the preface and introduction. The Stoffel list has 2,497 headwords. One blank English gloss remains blank. Use the complete supplied entry for drills.
- [Dodson XML](../tool/learning_dodson.json) is a separate **Tier A** CC0 compilation. Its 5,410 entries preserve full forms, brief glosses, definitions and repeated numbers 0030 and 0518. It cites Souter 1917. It cannot stand in for a transcription of Souter 1916. The CSV's additional crosswalk is excluded.

The reader pins [16 additional GLTP editions](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/e8c3e85f8b1ee0cd5bb822e2aa1a3f9c8557d5bf/learning/tier-b/gltp) and [Dodson](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/b7d73c0eb3aa74f38e58e0106227c2fc009a7053/learning/tier-a/dodson-greek-lexicon) after readback. The [GLTP receipt](../tool/learning_gltp_supplement_receipt.json) and [Dodson receipt](../tool/learning_dodson_receipt.json) cover 84 files including 48 source payloads. Downloads retain byte-length and SHA-256 checks.

## GLTP edition publication and verification (2026-12-28)

[HF 66a42196](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/66a42196eb9a4911fad56a3f22ddbbc9df1e4715/learning/tier-b/gltp) contains 19 individually reviewed CC BY-SA 4.0 reading witnesses, optional Tier B only: Chambers (1906), Morice (1883), Farnell (1895), Greek Heyden/Ruland (1556, modern edited transcription plus supplement), and all 15 corrected Open Apostolic Fathers texts based on Lake's 1912–1913 edition. The [publication job](https://github.com/CrispStrobe/CrispFolio/actions/runs/52402138598) read back every byte at that revision. Independent HF path and Git blob checks verified 58 files, including 20 exact reading payloads (1,451,451 bytes; 3,534 source rows), 19 source metadata files and 19 upstream READMEs. The registry `tool/learning_gltp_sources.json` records each exact edition, contributor, licence source, upstream commit, source blob, SHA-256, byte length and rows; `tool/learning_gltp_receipt.json` records this publication. No source was vendored in the app.

The reader preserves source reference order, text and punctuation, including duplicate printed references (stable suffixes), mixed-language headings/segments and editorial apparatus. Trailing spaces remain in the stored layers even though the reader trims them for display. These are reading witnesses, not a curated syllabus or independent gold annotations. No source glosses, grammar labels or vocabulary lists are implied.

Withheld: Beresford/Douglas 1902 (Douglas died 1957; later territory-specific rights clearance required), Young (author term/edition unresolved), Susanna annotations (no explicit licence found), and the Latin Heyden witness (HAB transcription / third-party scope unresolved). Souter, Nunn, Blass and Metzger remain as above.

Local Dart 3.14.5: learning core and CLI/MCP integration tests 10/10 passed on the updated main learning code; learning core/CLI analyzer clean. The GLTP importer and digest rejection tests 2/2 passed with all 3,534 lines reconstructed from the pack layers. Flutter/device tests are not covered by this local Dart run; the earlier full CI failed, and the repaired PR was merged without a fresh full green run.

### Identity-preserving Anki text interchange

In Learn, choose **Export Anki TSV with stable identity and rights**, or `folio learn-tsv --text <id> --identity stable`. Create an Anki note type with **CrispFolio ID** as its first field; map Lemma, Gloss, Edition, Reference, Licence, and Attribution to additional fields and use Lemma/Gloss in the card template. Per the [Anki text import manual](https://docs.ankiweb.net/importing/text-files.html#guid-column), the first field is the custom identifier, not Anki's own GUID. The same source lexical ID remains stable across repeat exports; separate senses/editions cannot silently overwrite one another. The legacy simple export remains available. Re-enrollment requires exact ID, lemma and attested gloss; corrupted IDs or changed glosses never transfer mastery. This is note-level interoperability, not an Anki collection scheduling import. CrispFolio private profile JSON remains the lossless schedule interchange within CrispFolio. Rights metadata accompanies each selected gloss attestation; redistribution must follow those terms.

Local Dart tests: 12/12 learning-core + CLI/MCP tests, analyzer clean; 2/2 GLTP exact-source importer tests, plus a separate compile-time store-build catalogue check excluded Tier B sources.

### Attested inflections and reviewed sense identities

The vocabulary index retains every distinct exact form/POS/morphology combination, its running-token frequency and a source attestation, even when the six general examples are already full. The app displays an expandable, linked form list (first 20); `learn-deck` returns the complete index, and morphology exercises now use one attestation per tagged form/parse instead of only the first six tokens. Absent tags are not generated; a table of attested forms is not a complete inflectional paradigm or a curated principal-parts lesson.

A curator may supply a token-level `learningSense` layer with a namespace-qualified identifier, e.g. `reviewed:example-1`. Record the mapping's independent source, review method and licence in edition provenance. It overrides a Strong number only when explicitly supplied and syntactically valid; the exact language and NFC lemma remain part of the key. Unqualified or malformed supplied IDs stay edition-local rather than silently falling back to Strong. Free-text `sense` glosses are never used as cross-edition IDs. This is a contract for independently reviewed mappings, not evidence that any mapping has yet been curated or licensed; existing legacy progress is not automatically transferred.


### Resume an interrupted review

[Regression run](https://github.com/CrispStrobe/CrispFolio/actions/runs/52465109658) passed 16 Flutter tests, static analysis and three separate Chromium 159 launches.

Open **Learn → Resume review** to return to the next unanswered question. Each
learner has one local session. Starting another nonempty session replaces it.
**Discard review** drops the pending queue and keeps grades already recorded.
Switching learners preserves both queues. Replacing a profile clears its queue.

The app commits the grade, score and cursor in the same profile write. It saves
the reveal flag before displaying an answer, so that card still counts as
assisted after a restart. Unsubmitted input is discarded. The checkpoint stores
edition IDs, selected references, exercise settings and ordered card digests.
It is excluded from profile exports. The reader rebuilds questions from installed
editions and checks the prompts, answers, options and source identities. When
these change or an edition is missing, restore the original edition or start a
new review. No grades are applied during reconstruction.

### Private review preferences

Review skill, new-card quota (0 for due reviews only, or 3/5/8/12) and multiple-choice preference persist in the existing version-1 private JSON profile. Older exported profiles load with defaults; malformed preferences fail closed rather than changing progress. The Flutter page reads and writes settings through the same profile store. CLI/MCP `learn-preferences` updates an explicit profile JSON without mutating the library, and `learn-review` (and `learn-answer` skill default) use the saved preferences unless overridden. Choose **Switch learner** to create or open a named local profile. The original slot keeps its v1 file. A separate local index stores names, active slot and overlay preferences. Export transfers only the active learner's profile and never the index. The app displays the next local review time after grading. A correct answer on an already due same-day retry removes the card until midnight UTC without awarding distinct-day evidence. Clock rollback fails closed.

## Five additional teaching editions

[HF files](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/6ddf0c138650867e0f6bc6dcecba6fe0a94c5f9e/learning/tier-b)
and [edition register](../tool/learning_readers.json). The [readback receipt](../tool/learning_readers_receipt.json) covers all 15 files. These are optional noncommercial
transcriptions by [Exocortex](https://github.com/exocortex-ancientgreek/exocortex-greek-readers/blob/39dfc14a1d9f89698accaf2d3d3659a5d6bcf2f4/README.md#licence)
under [CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/). The linked scans
date from 1872–1909 and the named editors died by 1950. Each digital page independently
states its licence and names a scan. The dates below describe those scans. The extraction
includes reading lines and headings only. It preserves visible hyphens and gaps in line
numbers. OCR with manual collation can contain errors. No lemmata or translations were inferred.

| Editor | Linked scan | Sections | Digital lines |
|---|---|---:|---:|
| Edward Gustin Coy (d. 1904) | [First Greek Reader: easy selections adapted from Xenophon and Thucydides (1882)](https://archive.org/details/firstgreekreade00coygoog) | 163 | 2270 |
| John Eyton Bickersteth Mayor (d. 1910) | [First Greek Reader, with Notes and Vocabulary (1873)](https://archive.org/details/firstgreekreade00mayogoog) | 180 | 4691 |
| William Henry Denham Rouse (d. 1950) | [A Greek Boy at Home: a story written in Greek (1909)](https://archive.org/details/greekboyathomest01rousuoft) | 105 | 4067 |
| William Henry Denham Rouse (d. 1950) | [A Greek Reader (1907)](https://archive.org/details/greekreader00rousuoft) | 620 | 3717 |
| William Smith (d. 1893) | [A First Greek Reading Book: tales, anecdotes, fables, mythology, Grecian history (1872)](https://archive.org/details/firstgreekreadin00smituoft) | 89 | 2612 |

Rebuild with `python tool/build_learning_readers.py /tmp/readers`. From `packages/folio_import`
run `TEACHING_READERS=/tmp/readers dart test test/teaching_readers_test.dart`. The app checks
each TSV length, digest and reference order before installation. Store builds exclude the set.

### Four more teaching readers

The [supplement readback](../tool/learning_readers_supplement_receipt.json) covers all 27
files at [HF 5105033a](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/5105033aac2295a3fb24b79516295a1d3d70c324/learning/tier-b).
The original five remain pinned to their first verified revision. The four new editions
add 6,290 lines across 449 sections. The digital licence is CC BY-NC 4.0 for each
transcription. See the [register](../tool/learning_readers.json) for the individual
scan, credit, rights evidence, source blob and output digests.

| Editor | Linked scan | Sections | Lines |
|---|---|---:|---:|
| [Gerald Maclean Edwards](https://openlibrary.org/authors/OL5868788A/G._M._Edwards?mode=all) (d. 1924) | [Salamis in Easy Attic Greek (1913)](https://archive.org/details/salamisineasyatt00edwa) | 22 | 782 |
| [George Stanley Farnell](https://en.wikipedia.org/wiki/George_Stanley_Farnell) (d. 1895) | [Tales from Herodotus (1892)](https://archive.org/details/talesfromherodot00hero) | 63 | 1390 |
| [Karl Schenkl](https://archive.org/details/afirstgreekcour00schegoog) (d. 1900) | [A First Greek Course (1877)](https://archive.org/details/afirstgreekcour00schegoog) | 100 | 940 |
| [Francis David Morice](https://en.wikisource.org/wiki/Author:Francis_David_Morice) (d. 1926) | [Stories in Attic Greek (1883)](https://archive.org/details/storiesinatticg00unkngoog) | 264 | 3178 |

The earlier Morice audit missed 51 decimal labels. All 3,178 readings have distinct
section and line combinations. Preserve `62.62.1` and `62.62.10` as different strings.
The two occurrences of line 1560 are `132.1560` and `137.1560`. These are digital IDs,
and the order comes from the source page. The GLTP Morice edition remains independent.

Hold the Exocortex Colson copy because its linked scan describes a 1965 edition and
the credit differs from the catalogue. Do not equate it with the 1908 GLTP edition.

### Independent Rouse comparison

The two witnesses of *A Greek Boy at Home* share the 1909 scan reference. Their digital
licences, line references and editorial choices remain separate. The [comparison tool](../tool/check_learning_rouse.py)
takes GLTP `rouse_text.txt` and Exocortex `readings.tsv` and checks both digests. It counts
five-word Greek sequences occurring once per witness, preserving accents and case after NFC
composition and ignoring punctuation. Windows never cross source rows.

The 9,444 shared windows support 2,944 candidate row pairs across 2,929 Exocortex lines and
1,461 GLTP rows. Of those pairs, 2,907 share a section number. The separate GLTP appendix
heading accounts for 36 shifted pairs in Exocortex sections 86–88. The isolated section 83 to 75
match was rejected after contextual review. These counts describe textual overlap. They do not measure OCR accuracy
or establish interchangeable row identifiers. No mixed-licence text is produced.

### Comparing the four parallel teaching texts

Run `python tool/check_learning_rouse.py --edition morice GLTP_DIRECTORY readings.tsv --links`
with the two unpacked sources. The default edition is `rouse`. Edwards requires all three
GLTP files in the same directory. The tool verifies each digest and reproduces the reader's
duplicate suffixes before counting text matches. Leading zeros are ignored solely when
comparing section numbers. Original references retain their spelling.

| Edition | Shared unique five-word windows | Candidate line-to-row links | Competing lines | Single-window lines |
|---|---:|---:|---:|---:|
| Rouse | 9,444 | 2,386 | 15 | 528 |
| Edwards | 1,943 | 606 | 0 | 81 |
| Morice | 10,471 | 2,548 | 1 | 270 |
| Farnell | 3,690 | 951 | 0 | 138 |

The optional output contains reference pairs for manual review only. Each candidate
has at least two matching windows and exactly one target row. Windows may overlap.
Several digital lines may belong to one paragraph. The reference number is never
used as evidence of agreement. In particular 28 Farnell candidates lead to suffixed
GLTP rows. No reader text or cross-edition mastery data is exported.

### Full-line review of the four teaching texts

Add `--review` to the comparison command for counts, and `--links` for the
individual decisions. The default comparison remains unchanged. The review
checks whether all unique anchors imply the same word offset, then compares
every Greek token on the digital line at that offset. A match can extend into
one immediately adjacent GLTP row within the same section. No intervening
row may be skipped. An exact match reports `target_span` as starting and
ending [reference, token offset] pairs, zero-based and end-exclusive.
Offsets count Greek tokens only. Punctuation and non-Greek text are ignored.

| Edition | Exact in one row | Exact across two | Marks only | Other token differences | Unresolved boundary | Conflicting offsets |
|---|---:|---:|---:|---:|---:|---:|
| Rouse | 1,571 | 373 | 156 | 218 | 67 | 1 |
| Edwards | 581 | 0 | 19 | 6 | 0 | 0 |
| Morice | 2,131 | 0 | 333 | 83 | 0 | 1 |
| Farnell | 697 | 0 | 81 | 173 | 0 | 0 |
| Total | 4,980 | 373 | 589 | 480 | 67 | 2 |

The four digest-verified comparisons yielded 5,353 exact lines out of 6,491
candidates. No spans crossed or overlapped in source order. The order check
uses the matched anchor extent for unresolved lines and flags both sides of
a conflict. Removing combining marks is diagnostic only. The 1,138 remaining
lines require editorial review. No link establishes a lexical sense or transfers
mastery. The counts measure agreement between transcriptions, not accuracy
against print.

Inspection of the two offset conflicts found a repeated noun in GLTP Rouse
9.1.2.text relative to line 9.162 and an extra article in Morice line
214.2463 relative to GLTP 123.00.213. Neither reading was corrected.
The isolated Rouse 83.3029 → 75.1.1.text window is a false match outside
the candidate set. The surrounding lines describe a horse race in section
83, while section 75 describes a hunt. The repeated phrase has an accent
variant in GLTP 83.1.1.text.

### Rechecking the original 6,491 locations

Run `python tool/check_learning_rouse.py --edition rouse GLTP_DIRECTORY readings.tsv --manual`
for the unresolved references. Use `--reconcile --links` for all decisions. The default
and `--review` retain the historical comparison above. The new pass treats U+00B5
as Greek mu in the comparison text only. It occurs 708 times in GLTP Rouse and
458 times in Farnell. The original tokenizer treated it as a word boundary.
Neither edition nor its references are edited.

| Edition | Baseline | Exact after repair | Proposed variant location | Manual |
|---|---:|---:|---:|---:|
| Rouse | 2,386 | 2,076 | 274 | 36 |
| Edwards | 606 | 581 | 25 | 0 |
| Morice | 2,548 | 2,131 | 409 | 8 |
| Farnell | 951 | 821 | 123 | 7 |
| Total | 6,491 | 5,609 | 831 | 51 |

Of the 1,138 initially unresolved, 259 now match exactly, 829 have proposed
locations and 50 remain open. Three former exact matches changed in Rouse.
Lines 82.2941 and 82.2995 end in partial words, and 82.3006 lost unique support.
The new queue includes that last line. An additional 444 pairs outside the
baseline were excluded. For example, 6.118 matches a vegetable list in
17.7.1.text, but the adjacent lines put the list at 6.2.9.text.

The 831 proposals include 638 differences in combining marks, 28 involving case,
108 single-letter edits in words of at least four letters after mark removal,
32 explicitly hyphenated lines, 11 gaps bounded by exact adjacent lines and
14 gaps bounded by four matching tokens on each side. A shared split word uses
zero-based character offsets within the first or last token. The end offset
is exclusive. Overlapping or reversed proposals go to manual review.
These are provisional locations. A changed reading may be significant even
when its location is secure. No variant is substituted in the reader or SRS.

To verify the [decision hashes](../tool/learning_review_receipt.json), put the
pinned GLTP files and corresponding readings.tsv together in one directory per
edition (rouse, edwards, morice, farnell) under a local root. Run
`LEARNING_WITNESSES=/path/to/root python -m unittest discover -s tool -p test_learning_readers.py`.
The receipt contains aggregate counts and hashes only.

### Numbered Greek authorities and sense checks

The 31 manually cited relationships remain available. A further 1,000
derivations require a matching Greek lemma and a four-digit Strong ID at the
queried end. Both ends are indexed. Each result links to the XML line where
Strong's entry starts. A bare spelling, a different ID or a reviewed sense
does not receive these additional suggestions. No profile keys change.

Regenerate with `python tool/build_learning_authorities.py strongsgreek.xml dodson.xml macula.tsv`.
Compare stdout to [learning_authorities.dart](../packages/folio_core/lib/src/learning_authorities.dart).
Inputs are digest-checked. The lexical facts come from
[Strong's Greek Dictionary, XML by Ulrik Sandborg-Petersen, CC0](https://github.com/morphgnt/strongs-dictionary-xml/tree/dd6758b82f46b620804a8ea677d715844679eea1).
Only unqualified single Greek derivations are eligible. Both entries must agree
with [Dodson, Sandborg-Petersen and Biblical Humanities, CC0](../tool/learning_dodson.json)
and the pinned SBLGNT/MACULA Greek witness above (SBL and Logos, Biblica, CC BY 4.0).
The latter supplies only a lemma and number check. Duplicate dictionary numbers,
competing lemma or number assignments and six already cited edges are excluded.
The historical dictionary's analysis remains attributable to its author.

For a separate local check, run `python tool/check_learning_senses.py macula.tsv MORPHGNT_DIRECTORY`
using [J. K. Tauber, ed., MorphGNT SBLGNT](https://github.com/morphgnt/sblgnt/tree/aaed91e57c8e4a8dc9a2383e129ca5e75fe6393d).
MorphGNT lists CC BY-SA 3.0 for annotation and separate terms for the underlying text.
The comparison outputs counts and MACULA references only. It uses no restricted
semantic columns. For 67 MACULA lemmas with multiple IDs, 36,026 tokens agree on
the lemma, 411 disagree, and 6,503 lack identical complete verse token sequences.
The two analyses share a base text. Agreement alone cannot identify a sense.
For example, John 4:30 token 6 has conflicting lemma evidence. Mark 10:42 and
Romans 15:12 have a different grammatical context. Keep the token analyses
separate and do not infer a single mapping from the Strong number.

### Sustained reviews and local outcome measurement

Run `dart --old_gen_heap_size=256 tool/benchmark_learning.dart macula.tsv --sustain`.
This VM test uses a disposable profile, mixed synthetic answers, a flushed temporary
file and rename per answer, and a complete JSON round-trip after each simulated day.
The VM old-generation setting does not cap total process memory. On this Linux host,
60 simulated days produced 1,190 writes and 60 identical profile reloads. Median
selection time changed from 43.3 to 11.9 ms after caching unambiguous deck membership.
The second run measured 21.4 ms p95 selection, 13.5 ms p95 answer and save, and
17.4 ms p95 reload. Host load varied. These runs do not establish device performance,
frame latency, OS eviction behavior or human recall.

For each consenting learner, capture one local `learn-coverage` JSON snapshot before
and one after the same observation period. Use the same profile without restoring
or merging schedules. Counters cover the full profile across editions. Run
`python tool/learning_outcomes.py --pair a0.json a1.json --pair b0.json b1.json`.
Keep snapshots private. The report gives per-skill means across observed learners
and pooled proportions across attempts. It reports people without observations
separately. It cannot verify participant identity or attribute gains to teaching.

### Parallel navigation in the four Greek teaching readers

Install both optional Tier B readings of Rouse, Edwards, Morice or Farnell and
compare passages. The counterpart chooser prioritizes the other edition. A
line crossing a paragraph break offers both passages. Starting at a GLTP
paragraph lists the matching Exocortex lines in reading order. Synchronized
scrolling follows a single passage suggestion only. An explicit saved link
has precedence. These suggestions never establish a word link or transfer
knowledge, grades or schedules.

| Work | Lines with suggestions | Of which span two paragraphs | Distinct GLTP passages |
|---|---:|---:|---:|
| Rouse | 2,518 | 638 | 1,427 |
| Edwards | 636 | 0 | 62 |
| Morice | 2,175 | 0 | 263 |
| Farnell | 1,007 | 0 | 134 |
| Total | 6,336 | 638 | 1,886 |

The [context check](../tool/check_learning_context.py) excludes every anchor
inside the candidate line before choosing the nearest unique five-word window
on each side. Each must lie within 32 intervening Greek tokens. The offsets
of the two windows and all candidate anchors must agree within two tokens.
Only an exact whole-line match under the Greek tokenizer and mu repair is
eligible. Case and diacritics matter. The line can occupy one row or two
adjacent rows in the same section. Conflicting extents are withheld.

| Source of candidates | Lines | Supported by context | Used in navigation |
|---|---:|---:|---:|
| Earlier exact matches | 5,609 | 5,540 | 5,540 |
| Earlier provisional variants | 831 | 824 | 0 |
| Earlier unresolved locations | 51 | 46 | 1 |
| Additional pairs after mu repair | 444 | 442 | 386 |
| Single shared window after repair | 902 | 874 | 391 |
| Competing targets outside the baseline | 21 | 19 | 18 |

The last two groups are counted by digital line after removing the baseline.
One internal window alone remains insufficient. For competing targets every
hit must project to the same start across the break. This recovers Rouse
85.3500 across 85.6.14.text and 85.6.15.text. Rouse 6.118 and 83.3029
remain unlinked. Context support can locate a textual difference without
settling the reading. Of the original 51 cases, 45 have contextual support
without an exact span and five lack stable evidence. Of the additional 444,
56 have contextual support without an exact span and two lack stable evidence.

The [generated index](../packages/folio_tools/lib/src/teaching_pairs.g.dart)
contains hashes and packed positions only. The reader verifies both ordered
reference and passage-text sequences. A changed text or omitted line disables
the map and positional guesses for that pair. The index is disabled in store
builds. Source licences and credits remain those of the separate GLTP and
Exocortex catalogue entries.

With the same local witness layout as above, reproduce the
[receipt](../tool/learning_context_receipt.json) and index from the repository root.

```sh
python tool/check_learning_context.py "$LEARNING_WITNESSES" --controls
python tool/build_learning_navigation.py "$LEARNING_WITNESSES" | diff - packages/folio_tools/lib/src/teaching_pairs.g.dart
python -m unittest discover -s tool -p test_learning_context.py
dart test packages/folio_tools/test/teaching_navigation_test.dart
```

Add `--links` to the context command to inspect individual reference decisions.
The negative control swaps equal-length accepted lines picked at every fourth
source position, preserving wording and window frequencies. None of the 1,602
displaced lines retained navigation. This tests displacement only. It cannot
establish accuracy against print or supply an independent editorial review.
