# Corpus-based learning (LEARN-01–09)
 
The Learn workspace is a first implementation, based on the installed edition, not a clone of Tertius. Its profile stays in local storage, separate from reading plans and exported texts. The command-line/MCP functions accept an explicit JSON profile and return new JSON; they do not secretly modify the GUI profile.

## Comparison with WordUniverse

WordUniverse's `SriService` (AGPL-3.0) implements skill-specific SM-2-style grades, easiness, due dates, failures, assisted answers, session expiry, and detailed competence statistics. Its versioned lexical identity distinguishes senses and contextual IDs. Its review builder omits unplayable/ambiguous exercises and avoids promoting a different skill than was assessed. Its daily session combines review, focus, context and its TTS wrapper supports native device voices for German and English. Those are useful conceptual precedents, but no AGPL source, game assets or vocabulary packs are imported into MIT CrispFolio.

Here the independent scheduler requires five qualifying distinct UTC days; only the first answer of a day can advance the streak, lapses reset it, review dates grow from 1 to 64 days, and assisted/self-assessed answers do not increment the streak. This is not FSRS, not a copy of WordUniverse's scheduler, and not a prediction of forgetting. UTC is used so moving between timezones cannot manufacture a new study day. Evidence is split by skill and, for contextual exercises, by edition/local reference/token offset.

## How to use
- Choose **Learn** and an installed text (or use **Learn vocabulary** in the reader menu, **Learn this word** in word details).
- Choose source scope, new-card pace, recognition or production, typing or multiple choice. Glosses must come from the supplied edition layers, not a generated answer key. Texts without glosses can use CrispFolio's existing word-meaning tools; unresolved or ambiguous cards are not scored.
- Review completion and per-edition coverage separate tested mastery, declarations, learning and missing analysis. Readiness is running-token recognition, not ability to understand a passage. Separate skills do not inflate recognition coverage.
- Enable the vocabulary overlay from the reader menu; search/selected/differing-word highlights take priority, alignment confidence still uses the separate foreground. Interlinear word layout currently does not use this overlay.
- Import/export private JSON or enroll exact unambiguous lemma/gloss matches from a user TSV. Export Anki-compatible TSV and copy a summary without exporting the profile. Full native Anki scheduling/collection round-trip is still open.
- Root groups only use supplied root layers, not invented etymologies. Add private mnemonics yourself. Greek/Latin derivational networks, cognate data and historical gloss families still need licensed evidence.
- Diacritic cloze and tag exercises use representative exact edition forms. They test reproduction of the supplied text/tag, not all grammatically valid alternatives. Curated principal-part/grammar syllabi and robust distractor validation remain open.
- Browser pronunciation uses only a matching device voice advertised as local; Greek/Hebrew device voice is modern where mapped, not reconstructed historical pronunciation. No audio from Tertius or other commercial sources is reused. Native TTS and independently licensed historical pronunciation assets remain open.

```sh
folio learn-deck sblgnt --limit=50
folio learn-coverage sblgnt --profile=@crispfolio-learning.json
folio learn-review sblgnt --profile=@crispfolio-learning.json --skill=recognition
folio learn-tsv sblgnt
```

The relevant MCP tools are `learning_deck`, `learning_coverage`, `learning_review`, `learning_answer` and `learning_tsv`. The review result contains the answer key for a caller to conduct the exercises; do not expose it before a learner's answer. The current CLI answer command supports vocabulary skills. The GUI independently scores contextual exercises.

## Source and rights register (LEARN-08)

| Edition / witness | Evidence and status |
|---|---|
| SBLGNT + MACULA Greek | Existing reader catalogue records CC BY 4.0 with source attribution. Generate frequencies independently; no Metzger compilation required. |
| Alexander Souter, *A Pocket Lexicon*, Clarendon 1916 | [1916 catalogue record](https://openlibrary.org/books/OL14523509M/A_pocket_lexicon_to_the_Greek_New_Testament); [1929 historical edition labeled public domain](https://www.gospelstudies.org.uk/biblicalstudies/book_pocket-greek-lexicon_souter.html). Distinguish the editions. Original print promising; no verified structured e-text of the 1916 edition or digitization grant yet. Hold acquisition until a quality transcription and its source licence can be verified; do not use Logos/Tertius text. |
| Moss, *A First Greek Reader*, Exocortex witness | [Pinned transcription](https://github.com/exocortex-ancientgreek/exocortex-greek-readers/blob/39dfc14a1d9f89698accaf2d3d3659a5d6bcf2f4/readers/moss-first-greek-reader/index.html) and [repository licence](https://github.com/exocortex-ancientgreek/exocortex-greek-readers#licence): CC BY-NC 4.0 digital layer, **Tier B only**. Headings and 2,060 source-numbered lines across 145 sections extracted; 191,045 bytes of TSV, SHA-256 `2da604c635f890ad91bb1dc54245ebc7d669370de1eaa71f2e1b62010bff7811`. Linked scan [IA](https://archive.org/details/firstgreekreader00mossrich) is catalogued Boston, J. Allyn, 1886 (copyright notice 1885), not the assumed 1893 edition. The upstream transcription does not identify its exact impression beyond that scan reference; do not silently relabel as 1893. Digital witness contains readings, not original notes and vocabulary. Upstream describes double OCR with manual collation and warns about residual errors: not critical-editing or independent diacritic gold. |
| Nunn, *Short Syntax*, Cambridge 1920 | [1912](https://openlibrary.org/books/OL24178135M/A_short_syntax_of_New_Testament_Greek) and [1924 fourth edition](https://openlibrary.org/show-records/ia%3Ashortsyntaxofnew0000nunn_m9o0) are distinct. 1920 commercial electronic edition is not a reusable grant. Hold exact print impression, author term, digitization licence and appendix content until independently verified. |
| Blass, *Grammar of New Testament Greek*, trans. H. St John Thackeray, Macmillan 1898 | [Wikimedia historical scan labeled PD](https://commons.wikimedia.org/wiki/File:Grammar_of_New_Testament_Greek_(IA_grammarofnewtest00blasrich).pdf); author/editor and translation dates are given. Eligible historical print candidate, but no checked e-text or exact table extraction yet. Hold until transcription and verb-table references verified. |
| Metzger, *Lexical Aids*, Princeton 1946 | [Original publication record](https://doi.org/10.1093/jaarel/XV.3.189-b). Tertius asserts the original American edition PD; the author's later edition carries copyright notices including 1946. Do not equate public-domain claim in the US with worldwide clearance; later editions prohibited. Hold pending specific rights evidence; use independent frequency/gloss data. |
| Greek Learner Texts Project | [Source inventory](https://greek-learner-texts.org/texts/) identifies pedagogical readers, early Christian corpus and annotated Susanna. Review individual repo and base edition/transcription grants; do not infer openness from the project description or incorrectly promote NC/SA text. |

Publication verified: the single source workflow [52389799897](https://github.com/CrispStrobe/CrispFolio/actions/runs/52389799897) completed successfully, and an independent connector read checked the exact TSV and metadata at [immutable HF revision f307b714](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/f307b7141fc9544b30aa4a0b83b2613ecd8e5ab0/learning/tier-b/moss-first-greek-reader). The optional Tier B reader catalogue pins that revision and rejects any differing SHA-256. Headings and provenance are adjacent files. Test the importer locally by setting `MOSS_READER_TSV` to the verified TSV. Direct HF write was denied; the bounded job used the existing HF secret. Reuse its publication script with the reviewed source file for validation. No copyrighted audio or unresolved source is published.

## Validation and follow-up
- Focused Dart tests cover accent separation, absent annotation denominator, scope deduplication, declarations, exercise evidence, independent skills, five-day mastery, assisted answers, lapses, due ordering and profile round-trips.
- The task runtime lacks Dart/Flutter; the new tests and analyzer have **not** run here. Verify through one consolidated CI job before merging app changes. Python source extraction was independently executed against the pinned source file and matched all 2,060 lines and digest.
- Add native and actual-browser device integration tests, localized strings, large-library performance checks, full collection-level deduplicated decks, portable independent sense identities, source-verified instructional corpora, richer grammar/cloze and separate voice/evidence metadata. Do not mark the lanes closed before those acceptance criteria are met.
