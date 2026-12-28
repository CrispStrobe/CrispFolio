# Historical texts and scholarly reading

## Scholarly reader sprint

Work in the order below. Use this file for priorities, the [field checklists](docs/PLAN.md)
for detailed procedures and [history](docs/HISTORY.md) for completed work. Move each
verified item to history with its test evidence. Keep unfinished checks here.

### P0 · Integration and publication

- **REL-01** Compare local changes, untracked sources, branches and PR heads with
  current main. Preserve unique work, identify duplicate patches and generated
  platform files, and reconcile concurrent edits in an isolated checkout.
  Verify new corpus entries against editions, licences, download pins and hashes.
- **REL-02** Check the release commit against the running app and worker, the
  catalogue and model revisions. Reject missing or stale assets, preserve existing
  downloads, and test a cached browser upgrading as well as a fresh profile.
  Check load, memory and disk before builds. Run focused tests locally at low
  priority, combine CI checks and use one web release per verified revision.

### P0 · Study pane

- **PANE-01** Offer editable presets for biblical studies, Quranic studies,
  classical philology, historical texts and manuscript research. Make changes
  reversible and preserve individual choices across selections and restarts.
  Test absent sections, hidden sections, reset, RTL and a narrow screen.
- **PANE-02** Respond to a word, passage or open text. Start with form, lemma
  and morphology, installed dictionary articles, then translations and linked
  words. Keep occurrences, concordance, commentary, variants, witnesses and
  facsimiles compact. Collapse guessed roots and experiments. Distinguish
  editorial evidence, manual corrections and predictions. Put benchmarks,
  licence, model revision, URL and technical details behind an information
  button. Check chapter notes before a verse is selected.

### P0 · CrispEmbed and CrispNLP

- **CAP-01** Compare the backends with the actual reader commands and selectors.
  Generate a machine-readable inventory by task, platform, model and language
  pair. Test that supported choices remain reachable and unsupported engines
  explain their requirements. Cover statistical, neural and supervised alignment.
- **CAP-02** Offer one searchable model catalogue with task, language pair,
  download size, memory requirements where known, availability, installation,
  removal, licence and source links. Show evaluation evidence with its scope.
  Exercise missing helpers, offline use and removal on desktop and web.
- **CAP-03** Compare vocalizers on one passage and retain manual corrections.
  Distinguish dictionary morphology, scholarly annotation and model output.
  Test multilingual semantic search and retrieval of parallel passages.
  Follow the [desktop and memory checks](docs/PLAN.md#reader-checks).

### P0 · Permanent reader checks

Automate these journeys with small fixtures and repeat them against the published
app and local builds. Cover empty caches, restart, offline use after download,
German labels, large type, phone and tablet widths. Keep remote downloads out
of routine unit tests. Use the [physical tablet checklist](docs/PLAN.md#scripture-study-on-a-physical-tablet).

| ID | Passage or source | Verify |
| --- | --- | --- |
| QA-01 | Quran 1:3 · الرحمن | Open Lane on the first click, check headword and text, inspect Lisān, morphology, translation and aligned words. |
| QA-02 | Quran 2:255 | Compare editions, search a translation and return to the same ayah. |
| QA-03 | Genesis 1:1 | Inspect Hebrew morphology and parallel Greek and Latin readings. |
| QA-04 | John 1:1 · λόγος | Follow lexica, occurrences and translation equivalents back to the word. |
| QA-05 | Vulgate | Find Glossa ordinaria with other commentaries and distinguish chapter and verse notes. |
| QA-06 | Maimonides | Check Judaeo-Arabic, Hebrew and Latin passage correspondence and gaps. |
| QA-07 | Patrologia Graeca | Follow Greek–Latin word links to the scanned page. |
| QA-08 | Manuscript witnesses | Inspect variants and relationships, edit a reading and round-trip the apparatus. |

### P1 · Parallel reading, facsimiles and lexicography

- **PAR-01** Save named research workspaces with independently selected texts,
  translations, positions and alignment methods. Restore synchronized columns,
  tolerate a missing edition and retain citation anchors through layout changes.
  Pilot an Arabic philosophical text with Hebrew, Latin and modern translations.
- **PAR-02** Highlight both directions, including multiword links. Edit and
  persist links, distinguish editorial, automatic and reviewed correspondences,
  and open occurrences from frequency counts. Verify unequal divisions, stale
  alignments and reinstallation with EVD-01, EVD-02 and EVD-06.
- **FAC-01** Synchronize facsimile and transcription by folio, side, printed page
  and region. Switch diplomatic and normalized text without losing position.
  Review OCR overlays and persist corrections separately from the source.
- **FAC-02** Compare witnesses side by side with linked zoom and pan. Navigate
  directly from a variant to its image region and back. Handle absent scans,
  rotated images, different resolutions and offline files.
- **LEX-01** Review ambiguous roots and clitic segmentation on held-out Arabic
  prose and scripture. Verify headwords and full article boundaries. Measure
  long Lisān translations on a phone and verify redistribution rights before
  offering any published translation.

### P2 · Expansion and evaluation

Prioritize gaps found by the reader journeys below. Follow COR-01–03, SCH-01–10,
DIA-01 and the edition-specific checks. Publish independently verified texts,
record unresolved gaps and repeat the journeys with real editions.

## Corpus and evidence priorities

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
| MED-24 | Recheck the 12 unpaired [Reichenau records](tool/medieval_followup_acquisition.json) for new downloads. | Require item-level rights and matching plain OCR and ALTO digests. Pin verified plain text in the reader and retain ALTO in the archive. |
| MED-25 | Extend the [LTA rights review](tool/medieval_lta_rights_audit.json) beyond the pilot. | Compare licences, edition IDs, hashes and coverage. Identify partial volumes and duplicates. Exclude NC files from store exports. |
| MED-26 | Recheck the seven withheld [London witnesses](tool/medieval_priority_rights_audit.json) when new rights evidence appears. | Reconcile each TEI header with the repository terms before inclusion. |
| MED-28 | Verify the eligible [SCTA](https://scta.info/) sections against immutable mirrors and extend the review to further offline-enabled works. | Preserve work, witness, paragraph and redaction IDs and source credit. Separate licences by component. Exclude full mixed-grant Plaoul files, download-disabled works, ND and unresolved grants. |
| MED-29 | Cross-reference [DRCS](https://drcs.zahnd.be/) with SCTA, library shelfmarks and IIIF. Prioritise Hugh of Saint-Cher, Klapwell, Arnold of Seehusen, Marchia, Meyronnes and Ripa. | Track lost, anonymous, unedited, partially edited and published works separately. Verify uncertain matches by incipit and folios. |
| MED-30 | Trace Eckhart, Tauler and Cusanus through [PiK](https://pik.ku.de/), Cod. Cus. 21 and 96, Aldobrandinus, Proclus, Eriugena and the Dionysian tradition. Locate Paris 1514 vol. II and sermon witnesses. | Separate authentic, attributed and reported readings. Cite marginalia by folio. Link only to ND Acta Cusana. |
| MED-31 | Build an article and edition register for SIEPM and AHDLMA, starting with Eckhart trial documents, Wisdom commentary, Klapwell and Hugh. Evaluate Richard Rufus, Gloss-e and the Index Thomisticus Treebank. | Record editor, publication, pages, original witness, grant and decision per item. Keep restricted resources as references. |

### Scholarly reading

- **MED-32** Extend parallel reading to manuscript, print and critical editions. Preserve TEI apparatus (app, lem, rdg, witness sigla), abbreviation and expansion, and IIIF folio and column links. Test omissions, additions and competing readings without injecting variants into the base text.
- **MED-33** Resolve liber, distinctio, quaestio, articulus and argumentum citations. Combine lemma concordances with quotation and paraphrase search. Test *esse*, *intellectus* and *unitas* across editions. Show side-by-side evidence and distinguish candidate parallels from documented dependence.
- **MED-34** Check paragraph correspondence, source identifications and disputed attributions in the [Wroot Bonaventure](https://bonaventure.wrootpress.com/) working drafts against Quaracchi and SCTA. Preserve apparatus and edition differences. Verify the auxiliary index against the pinned archive before publication. Keep the structured corpus in Tier B and investigate separate permission for a store edition.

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
no duplicate jobs.

## Aristotle editions and citation evidence

Use the [edition register and review notes](docs/ARISTOTLE_EDITIONS.md) to track source rights.

| ID | Next action | Acceptance checks |
| --- | --- | --- |
| ARI-02 | Peters 1893 published and independently verified; pin the separate Tier A reader variant. Review the remaining Taylor and Owen candidates. | Deduplicate against existing editions and verify licence, source and digest. |
| ARI-03 | Obtain independent human reviews of projected Bekker positions across works. | Report exact matches, distances within five and ten words, omissions and abstentions. |
| ARI-04 | Reconcile Isagoge coordinates and improve scrolling and alignment within columns. | Reopen pinned packs and test unequal paragraph counts, missing passages and approximate projection labels. |
| ARI-05 | Complete bilingual lexicon search. | Test accent handling, author filters and stable frequency sorting. |
| ARI-06 | Extend morphology, phrase and word links. | Verify each annotation licence independently and preserve source offsets. |
| ARI-07 | Validate text and JSON exports in the reader and add a review step for corrections. | Include the source location and distinguish proposed changes from confirmed readings. |

### Church history and law (biblical study follow-up, 2026-12-27)

- ECC-01 — Check Friedberg II and the promulgation bulls against the printed edition. Record uncertain readings, source columns and correction evidence.
- [ECC-05 — Translations](docs/CHURCH_SOURCES.md#translations-and-parallel-reading) · Acquire French transcriptions, independently check the corrected OCR and link each translation to its Latin counterpart.
- ECC-02 — Historical church narratives, creeds and councils. Check each Greek original and English, German and French translation separately. Exclude duplicate editions and incomplete witnesses from complete-work listings.
- [ECC-03 — Canon law](docs/CHURCH_SOURCES.md#canon-law-witnesses) · Review translation rights and collate the 1917 canons and Liber extra chapter links against print.
- ECC-03 follow-up — Papal encyclicals and the 1917 and 1983 codes. Distinguish the Corpus iuris canonici from both Codices. Require edition-level rights, version dates and historical labels. No automatic reuse of modern translations.
- **ECC-06** · Review unlinked headings and multi-canon sections in the
  [commentary index](docs/cic1917/README.md) against print. Compare
  [Bachofen](https://archive.org/details/1917CodeOfCanonLawCommentary) with
  [Toronto](https://archive.org/details/newcanonlaw00woywuoft) and
  [California](https://archive.org/details/newcanonlawcomme00woywiala)
  copies of Woywod. Keep uncertain OCR out of both tiers.
- **ECC-07** · Check Chanut’s untranscribed pages and omitted Latin closing
  documents against print. Preserve session and decree divisions.
  Review German and English translation rights by edition. Keep German
  interface labels distinct from translated canon text.

## Translation evidence, reusable alignments and Arabic editions

This work extends [the coverage and score reader](docs/ARABIC-COVERAGE.md)
from #112. Coordinate with SCH-03/04, ALC-03 and DIA-01, the existing
passage comparison tools and the parallel editions reader. Share their
edition identities and review records. Keep OCR acquisition separate.

### Implementation order and acceptance checks

1. **EVD-01 · Word evidence.** Test multiword highlighting in both directions
   with screen readers, large type and mixed scripts. Check the alternative
   translation against its own decoder score. Flag candidate omissions,
   additions and untranslated spans for review only with independent evidence.
2. **EVD-02 · Reuse.** Extend alignment exchange to many-to-many and
   unaligned spans at paragraph, sentence and word level. Preserve the
   direction, model revision, segmentation, settings and reader corrections.
   Test round trips, conflicts and stale anchors after editing or reinstalling
   either edition. Publish reviewed pairs only when redistribution rights
   cover both texts and the annotations.
3. **EVD-03 · Edition metadata.** Measure grammatical case endings on eligible
   tokens and report denominators and exclusions separately from the visible
   final-mark count. Distinguish editorial, generated and reviewed marks.
   Combine century, genre, author and transcription method with the coverage,
   OCR and licence filters. Verify each new index against its reader packs.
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
   original code points immutable. Distinguish individual signs within a
   scored letter cluster where the model supports it. Compare alternatives
   and preserve corrections. Export reviewed layers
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
