# Historical texts and scholarly reading

See [reader tasks](docs/PLAN.md) and [completed work](docs/HISTORY.md).

## First sprint

| ID | Deliverable | How to check it |
| --- | --- | --- |
| COR-01 | Generate inventory counts, distinguish editions from works and volumes, and flag drift between registries, documentation, reader pins and HF. | Detect a changed digest, a stale pin, a missing volume, a duplicate ID and an incorrect rights label. Retain the first 21 of 37 pointed Hebrew records. |
| COR-02 | Acquire edited Judaeo-Arabic originals and Hebrew translations. Start with Maimonides, Baḥya ibn Paqūda, Saadia, Judah Halevi and the Ibn Tibbon family. | Match version, language, script, translator, rights and source bytes. Check chapter navigation on real payloads. |
| COR-03 | Acquire structured fiqh across five schools and philosophical prose. | Track uncovered schools and volumes. Verify imports, variant identities and work-specific redistribution rights before release. |
| SCH-01 | Review [candidate chapter links](docs/GUIDE_CHAPTERS.md) for the *Guide* and its five commentaries. | Check both directions against the edition. Show gaps and leave unreviewed candidates labelled. |
| SCH-02 | Add a reversible Judaeo-Arabic script view and search aids. | Preserve source code points, final forms, marks and mixed text. Expose ambiguous conversions and test exact round trips. |
| STEIN-01 | Index Steinschneider’s *Die hebräischen Übersetzungen des Mittelalters* by numbered entry and page. | Sample German, Hebrew and Arabic text against scans. Record printed page and scan leaf separately. Retain original OCR, corrections and evidence for each identified work, translation, manuscript and shelfmark. |
| DIA-01 | Build independent Arabic and Hebrew evaluation sets. | Hold out authors and editions, flag near duplicates, separate sources and genres. Exclude OCR, predictions, modern introductions and Aramaic from Hebrew gold evaluation. |

## Acquisition order

1. **Judaeo-Arabic and Hebrew transmission.** Find both medieval Hebrew versions of the *Guide*, *Eight Chapters*, medical writings, *Duties of the Heart*, *Kuzari*, Saadia’s philosophical and biblical works and Abraham Maimonides’ *Kifāyat al-ʿābidīn*. Continue with Ibn Falaquera, Gersonides, Narboni and publisher-cleared Geniza transcriptions.
2. **Law.** Cover Ḥanafī (al-Qudūrī, al-Saraḫsī, al-Marġīnānī, Ibn ʿĀbidīn), Mālikī (Ibn Abī Zayd, Ḫalīl, Ibn Rušd, al-Qarāfī), Šāfiʿī (al-Ǧuwaynī, al-Ġazālī, al-Nawawī), Ḥanbalī (Ibn Qudāma, Ibn Taymiyya, Ibn Qayyim) and Ǧaʿfarī (al-Ṭūsī, al-Muḥaqqiq al-Ḥillī, al-Šahīd al-Ṯānī, al-Anṣārī) traditions.
3. **Philosophy, kalām and mysticism.** Seek Ibn Sīnā’s *Išārāt*, *Naǧāt* and *Šifāʾ*, Ibn Rušd’s commentaries and *Tahāfut*, al-Ġazālī’s *Mustaṣfā* and *Maqāṣid*, al-Suhrawardī, al-Qūnawī, Ibn ʿArabī and al-Nābulusī. Start Mullā Ṣadrā with *al-Mašāʿir*, then *al-Asfār*, Mīr Dāmād and al-Sabzawārī.
4. **Bibliographies and editions.** Seek a searchable *Fihrist*, link Steinschneider’s entries to exact editions, align Dieterici’s selections with the four Hindawi volumes of the *Rasāʾil*, and expand pointed Hebrew. Prefer edited e-texts. Acquire scans where they add unique evidence.

## Further reader work

| Priority | ID | Scope |
| --- | --- | --- |
| P0 | SCH-03 | Evidence-backed terminology concordance across Arabic, Hebrew, Greek and Latin. Pilot العقل الفعّال, השכל הפועל, νοῦς ποιητικός and intellectus agens. Record attribution, passage and confidence for each proposed sense. |
| P0 | SCH-04 | Stable author, work, translation and edition IDs with script and title variants. |
| P1 | SCH-05 | Citation and quotation candidates with source spans, review status and precision on held-out examples. |
| P1 | SCH-06 | Reconcile manuscript shelfmarks and printed references, retaining conflicting identifications. |
| P1 | SCH-07 | Page-synchronized diplomatic and normalized text with reversible offsets to ALTO or scan regions. |
| P1 | SCH-08 | Historical dictionaries with edition, lemma, sense, citation and licence. |
| P2 | SCH-09 | Classify variants such as orthography, omission and transposition. Preserve uncertain readings. |
| P2 | SCH-10 | Trace translation and reception through reviewed, citable relationships. |

## Release and evaluation

- Keep a machine-readable list of candidates, edition scope, rights evidence, gaps and rejection reasons. Tier A excludes NC, SA and GPL for App Store distribution. Tier B permits these under their individual terms in the optional channel. Exclude ND, research-only and unclear redistribution rights from both. Keep links for unresolved sources.
- Preserve original bytes and record paths, digests and attribution. Publish cleared variants together against the current HF parent, verify every payload and catalog record at the resulting revision, then pin the reader. Test clean imports and preservation of old records.
- Score internal and final vowels, šadda, hamza and manual-mark preservation separately. Report Hebrew niqqud and cantillation separately. Split by genre, author, publisher and period. Retain the Arabic research branch and current font defaults until the manual-mark regression is resolved.
- Use free tiers, local tests and consolidated CI. Avoid duplicate publishers and extra Pages runs. Integrate against current main with a non-force update or a single reviewed PR.

## Arabic and Latin Corpus follow-up

Preserve [edition IDs, translator credits and Tier B restrictions](docs/ALCORPUS.md).

| Priority | ID | Deliverable and acceptance criteria |
| --- | --- | --- |
| P0 | ALC-01 · SCH-04 | Check the work groupings in the installed library with partial downloads. Keep narrow excerpts distinct and review the two unmatched Arabic works against new Latin witnesses. |
| P1 | ALC-03 · DIA-01 | Extend the marks audit to the remaining 32 Arabic editions. Report prose, verse and paratext separately with explicit denominators. |
| P1 | ALC-04 · SCH-10 | Verify [chapter correspondences](docs/alcorpus-chapters.md) against the cited passages. Record ambiguous boundaries and missing sections in the mapping. |
| P2 | ALC-05 · SCH-03 | Review the [twelve heading pairs](docs/alcorpus-terms.md) in both cited passages. Flag omissions, paraphrases and shifts of meaning before expanding the lexical cues. |

## Medieval Latin editions and manuscript witnesses (MED-24–34)

Start with [the e-text audit](docs/MEDIEVAL_ETEXTS.md) and [manuscript sources](docs/MEDIEVAL_SOURCES.md). Prioritise edited Latin, then human transcriptions. Preserve each edition, shelfmark, folio range, language, attribution and revision status. Count excerpts separately from complete works. Keep raw recognition and scans in their own collections.

### Acquisition and verification

| ID | Deliverable | How to check it |
| --- | --- | --- |
| MED-24 | Check existing mirror paths before publishing the remaining 23 [Reichenau pairs](tool/medieval_followup_acquisition.json). Recheck the 12 unpaired records for new downloads. | Require item-level rights and matching plain OCR and ALTO digests. Pin verified plain text in the reader and retain ALTO in the archive. |
| MED-25 | Extend the [LTA rights review](tool/medieval_lta_rights_audit.json) beyond the pilot. | Compare licences, edition IDs, hashes and coverage. Identify partial volumes and duplicates. Exclude NC files from store exports. |
| MED-26 | Recheck the seven withheld [London witnesses](tool/medieval_priority_rights_audit.json) when new rights evidence appears. | Reconcile each TEI header with the repository terms before inclusion. |
| MED-28 | Verify the eligible [SCTA](https://scta.info/) sections against immutable mirrors and extend the review to further offline-enabled works. | Preserve work, witness, paragraph and redaction IDs and source credit. Separate licences by component. Exclude full mixed-grant Plaoul files, download-disabled works, ND and unresolved grants. |
| MED-29 | Cross-reference [DRCS](https://drcs.zahnd.be/) with SCTA, library shelfmarks and IIIF. Prioritise Hugh of Saint-Cher, Klapwell, Arnold of Seehusen, Marchia, Meyronnes and Ripa. | Track lost, anonymous, unedited, partially edited and published works separately. Verify uncertain matches by incipit and folios. |
| MED-30 | Trace Eckhart, Tauler and Cusanus through [PiK](https://pik.ku.de/), Cod. Cus. 21 and 96, Aldobrandinus, Proclus, Eriugena and the Dionysian tradition. Locate Paris 1514 vol. II and sermon witnesses. | Separate authentic, attributed and reported readings. Cite marginalia by folio. Link only to ND Acta Cusana. |
| MED-31 | Build an article and edition register for SIEPM and AHDLMA, starting with Eckhart trial documents, Wisdom commentary, Klapwell and Hugh. Evaluate Richard Rufus, Gloss-e and the Index Thomisticus Treebank. | Record editor, publication, pages, original witness, grant and decision per item. Keep restricted resources as references. |

### Scholarly reading

- **MED-32** Extend parallel reading to manuscript, print and critical editions. Preserve TEI apparatus (app, lem, rdg, witness sigla), abbreviation and expansion, and IIIF folio and column links. Test omissions, additions and competing readings without injecting variants into the base text.
- **MED-33** Resolve liber, distinctio, quaestio, articulus and argumentum citations. Combine lemma concordances with quotation and paraphrase search. Test *esse*, *intellectus* and *unitas* across editions. Show side-by-side evidence and distinguish candidate parallels from documented dependence.
- **MED-34** Acquire the [Wroot Bonaventure](https://bonaventure.wrootpress.com/) working-draft Latin–English corpus from the pinned public source repository, including Quaracchi page citations, paragraph correspondence, apparatus, source and authority indices. Treat structured Latin, English and indices as CC BY-NC (Tier B only); distinguish doubtful attributions, translated apparatus and working notes. Compare with existing Quaracchi OCR packs and SCTA by edition and coverage. Validate IDs, source hashes and paragraph alignment, then publish verified payloads to HF without duplication. A separately verified plain Latin extraction may qualify for Tier A; request a permissive grant for the structured corpus if needed.
  - **MED-34a (done)**: independently verified and pinned 114 Wroot reading TEIs for 57 bilingual works and 3,048 corresponding chunk IDs at `dc2ae49383a88bda77b5db70f6cead340bc9e7cd`. The source ZIP and indexes are archival. CC BY-NC 4.0 applies to the whole batch. Chunk-level citation/authority navigation, paginated structured ledger search and exact admitted-ID backlinks implemented in the follow-up auxiliary index, locally reopened from the existing ZIP. Reuse shared-chunk references and the shared TextMatcher for approximate within-chunk sentence suggestions. Preview navigation now targets the rendered proposed word in the chosen edition, validated against the original passage tokens before use. Independently validate finer correspondence and historical source adjudication.
  - **MED-35 (done)**: verified four recovered BLB pairs and all 19 remaining eligible pairs. The reader now pins 237 of 249 candidate records as raw OCR, with separate ALTO archive references. The other 12 catalogue records lack paired downloads.

Tier A is store-safe. Tier B is opt-in and respects NC, SA and applicable copyleft obligations. Exclude ND, research-only and unclear grants from both. Use free tiers and local checks where available. Consolidate publication against the current HF parent, verify sizes, SHA-256 and catalogue receipts at the resulting revision, then pin new reader URLs while preserving old pins. Keep GitHub CI minimal and merge implementation after successful checks.

## Biblical coverage and verification

- Check publisher archive installation in a browser with a locally held ZIP.
  Verify cancellation, replacement protection and the store distribution rules.
- Follow the [coverage audit](docs/BIBLICAL_COVERAGE.md) to fill book and
  numbering gaps. Revisit Turkish and Burmese editions when edition-specific
  rights evidence becomes available.

### Apocrypha and scholarly concordances

| ID | Status and scope | Acceptance checks |
| --- | --- | --- |
| BIB-06 | Review the remaining OCP editions and TEI apparatus. | Verify each witness and its licence before publishing. Retain lacunae and variant evidence and replay offline. |
| BIB-07 | Add canon and tradition metadata to the apocrypha catalogue. | Distinguish Jewish, Orthodox, Ethiopian and Christian traditions. Link duplicate works while retaining edition and reference distinctions. |
| BIB-08 | Planned · Christian apocrypha, Nag Hammadi and historical translations. | Audit public-domain releases and modern licences separately. no scan-only material without unique value. |
| BIB-09 | Expose the cross-edition concordance and lexical links in the reader. | Keep edition, language, lemma confidence, KWIC, reference and variants distinct. build on existing concordance after #90. |
| BIB-10 | Planned · Hebrew–Greek lexical correspondences and LXX morphology. | Verify source/annotation rights and token alignment. count actual occurrences only. |
| BIB-11–15 | Planned · Manuscript transcriptions, ancient versions, syntax, lexica/commentaries, reception, historical concordances. | Prefer open structured e-texts. record exact licences and evidence, no speculative reconstructions as attested text. |

Tier A remains store-safe, Tier B opt-in (NC/SA/GPL eligible subject to obligations);
ND, research-only and unclear grants excluded. Publish only verified source packs,
compare HF parent and verify resulting digests before pinning. Reuse existing CI,
no duplicate jobs. Defer shared reader changes until coordination with #90.

## Aristotle editions and citation evidence

Use the [edition register and review notes](docs/ARISTOTLE_EDITIONS.md) to track source rights.

| ID | Next action | Acceptance checks |
| --- | --- | --- |
| ARI-02 | Peters 1893 converted and pack verified locally; HF credential denied writes, so remain unpinned. Continue source review. | Deduplicate against existing editions and verify licence, source and digest. |
| ARI-03 | First agent-reviewed Categories pilot complete (10/24 exact); expand to independent human-reviewed samples across works. | Report exact matches, distances within five and ten words, omissions and abstentions. |
| ARI-04 | 45 works, 2,676 verified chapter-start coordinates; book-aware column jumps and line-level chapter labels implemented. Shared editorial addresses now constrain parallel suggestions; reuse TextMatcher for approximate sentence placement. Go To now targets the stored line-anchor token where available, with column fallback and explicit approximation labels. Reconcile Isagoge coordinates; independently assess cross-edition alignment and extend synchronized scrolling. | Reopen all pinned packs; test unequal paragraph counts, missing passages and approximate projection labels. |
| ARI-05 | Complete bilingual lexicon search. | Test accent handling, author filters and stable frequency sorting. |
| ARI-06 | Extend morphology, phrase and word links. | Verify each annotation licence independently and preserve source offsets. |
| ARI-07 | Edition-aware text and JSON exports implemented; validate UI and add reviewed correction workflow. | Include the source location and distinguish proposed changes from confirmed readings. |

### Church history and law (biblical study follow-up, 2026-12-27)

- ECC-01 — Check Friedberg II and the promulgation bulls against the printed edition. Record uncertain readings, source columns and correction evidence.
- [ECC-05 — Translations](docs/CHURCH_SOURCES.md#translations-and-parallel-reading) · Trent, Vatican I and Leo XIII in English, German–English confessional texts and work-level links to the Fathers. Remaining work includes French transcriptions, independent checks of the corrected OCR and Latin counterparts.
- ECC-02 — Historical church narratives, creeds and councils. Check each Greek original and English, German and French translation separately. Exclude duplicate editions and incomplete witnesses from complete-work listings.
- [ECC-03 — Canon law](docs/CHURCH_SOURCES.md#canon-law-witnesses) · All 2,414 Latin canons of 1917 and 1,971 Liber extra chapter links. Remaining work includes translation rights and print collation.
- ECC-03 follow-up — Papal encyclicals and the 1917 and 1983 codes. Distinguish the Corpus iuris canonici from both Codices. Require edition-level rights, version dates and historical labels. No automatic reuse of modern translations.
- **ECC-04 verified** · Offline replay checked citations and concordance hits in 29 packs. The store build includes 24 and excludes the three LiLa texts and two Wikisource transcriptions. Both web builds passed in [CI](https://github.com/CrispStrobe/CrispFolio/actions/runs/52127532492).

#### Church sources and next checks

- **ECC-05 delivered** in [#111](https://github.com/CrispStrobe/CrispFolio/pull/111). Ten new Tier A packs include Trent, Vatican I, Leo XIII and confessional texts. The Augsburg Confession and Heidelberg Catechism have 157 German–English pairs. Keep independent references where editions divide the text differently.
- **ECC-03 publication verified.** [The Latin Code of 1917](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/9c82b9d59fbf3613c5984bf73a3037b9a4515cb5/church/cic1917) has 2,414 canons in five books. Its 2007 transcription has no apparatus. [#118](https://github.com/CrispStrobe/CrispFolio/pull/118) merged the reader and 1,971 chapter links to Robinson’s *Liber extra*.
- **ECC-06 delivered** · [The canon-by-canon index](docs/cic1917/README.md) links 1,839 Latin quotations in Bachofen and 1,188 English summary sections in Woywod. Keep uncertain OCR outside both tiers. Review the unlinked headings and multi-canon sections against print.
- **ECC-07 in progress** · The same index maps all 2,414 Latin–French headings, including the displaced 867–869. The French edition remains external. The [Trent catalogue](docs/CHURCH_SOURCES.md#trent-in-latin-english-and-french) links the decree on saints, relics and images across the Latin sessions, Waterworth’s English and Chanut’s French excerpt. The two Tier B additions cover 496 Latin passages and nine French paragraphs. Next check Chanut’s untranscribed pages and the omitted Latin closing documents against print. Review German and English translations by edition.

## Translation evidence, reusable alignments and Arabic editions

This work extends [the coverage and score reader](docs/ARABIC-COVERAGE.md)
from #112. Coordinate with SCH-03/04, ALC-03 and DIA-01, the existing
passage comparison tools and the parallel editions reader. Share their
edition identities and review records. Keep OCR acquisition separate.

### Implementation order and acceptance checks

1. **EVD-01 · Word evidence.** Keep MT decoder evidence separate from AL
   link strength. Add continuous colour scales, adjustable thresholds,
   accessible text labels and navigation to uncertain passages. Highlight
   corresponding words on both sides, including multiword links. Preserve
   hover, long press, compact uppercase labels and independent switches.
   Distinguish missing scores, doubtful links and reviewed corrections.
   Provide alternative translations with their own model scores where
   decoding permits. Identify candidate omissions, additions and untranslated
   spans for review. Never infer an omission from a missing link alone.
2. **EVD-02 · Reuse.** Persist paragraph, sentence and word alignments,
   including many-to-many spans, unaligned spans and direction. Key them by
   both content hashes, segmentation, engine, model revision and settings.
   Reopen offline without inference. Keep human link and translation edits
   in a separate layer across rebuilds. Flag stale anchors after source
   changes. Test restart, invalidation, deterministic export/import, conflicts,
   malformed input and preservation of corrections. Publish reviewed pairs
   on HF only with redistributable rights on both sides and the annotations.
3. **EVD-03 · Edition metadata.** Keep measured zero separate from unknown.
   Extend the marked-word filter with letter coverage, complete pointing
   under an explicit orthographic rule, and case-ending coverage on eligible
   tokens. Report denominators and exclusions. Do not equate any final mark
   with a grammatical case ending. Distinguish original, supplied editorial,
   automatic and reviewed marks. Record transcription method, OCR status,
   editorial evidence, century, genre, author and licence tier. Combine
   filters. Rebuild the index from hash-verified reading text.
4. **EVD-04 · Acquisition.** Prioritize edited 10th–19th-century prose with
   independent Latin, English, German or French parallels. Include unpointed
   editions. Check for duplicate editions and record gaps and source quality.
   - Begin with Ibn Sīnā, al-Fārābī, al-Ġazālī, Ibn Rušd and their commentators.
     Pilot logic and metaphysics beside the existing Arabic–Latin pairs.
   - Follow with the Brethren of Purity and scientific encyclopaedias,
     Muʿtazilite, Ašʿarite and Māturīdite kalām, Ibn ʿArabī, al-Qūnawī,
     al-Nābulusī and their commentators.
   - Add uṣūl al-fiqh and comparative law, postclassical logic and philosophical
     theology, Arabic Christian theology and Muslim–Christian polemics,
     dictionaries, bibliographies and biographical literature.
   - Tier A excludes NC, SA, GPL and ND. Tier B admits open NC, SA and GPL
     editions. Exclude ND, research-only and unclear grants from both.
     Preserve sources, attribution and notices. Verify immutable HF readback
     by SHA-256, audit, tier snapshot and real reader import before pinning.
5. **EVD-05 · Vocalization review.** Reuse the Arabic review tools. Keep
   original code points immutable. Add optional generated readings, per-mark
   uncertainty, scored alternatives and corrections. Export reviewed layers
   for training only where rights and contributor consent allow it.
6. **EVD-06 · Comparison.** Synchronize independently switchable, searchable
   original, vocalized, DIN 31635, historical Latin, published modern and
   machine translations with morphology, dictionary, commentary and textual
   variants. Preserve citation anchors across toggles and RTL/LTR selection.
   Test unequal divisions, missing witnesses and narrow screens.

### Evaluation and delivery

Use blind, independently reviewed Arabic–English, Arabic–Latin, Greek–English
and Latin–English samples. Hold out editions and authors. Report link precision,
recall and coverage, calibration by engine and language pair, and false alarms
for suspected omissions. Compare review time and errors with colouring off.
Keep raw model scores labelled as evidence until calibrated. Preserve existing
packs and private corrections. Run targeted local tests, consolidate code CI
on free runners and avoid duplicate jobs for data-only changes.
