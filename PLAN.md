# Historical texts and scholarly reading

## Scholarly reader sprint

Work in the order below. Use this file for priorities, the [field checklists](docs/PLAN.md)
for detailed procedures and [history](docs/HISTORY.md) for completed work. Move each
verified item to history with its test evidence. Keep unfinished checks here.

### P0 · Release and reader checks

- **REL-02** For each release run `python3 tool/web_release.py SITE --check COMMIT`
  and `node tool/reader_smoke.mjs SITE COMMIT` with the full commit ID and a
  shared Chromium. Check which optional screens need a first online visit.
  Test retrying an interrupted install from the library on a phone with
  little free storage. Verify that only complete editions appear on the shelf.
- **PANE-02** Review the word, passage and open-text defaults with readers
  using large text and a screen reader. Keep direct access to citations,
  variants and chapter commentary. Verify that manual corrections, editorial
  readings and predictions can be distinguished in all five presets.
- **CAP-01** Compare new upstream model releases with the reader inventory.
  Compare real model output on reviewed supported and experimental pairs.
  Verify the native and browser matchers against the same examples and
  quantify the effect of clitic segmentation on the Arabic pairs.
- **CAP-02** Measure memory and offline installation, cancellation, retry and
  removal on a phone, desktop and browser. Verify that the source, revision
  and evaluation shown for each downloaded model match its exact bytes.
- **CAP-03** Measure vocalizer disagreements on independently reviewed Arabic
  and Hebrew passages. Reopen corrected passages after replacing model files.
  Compare dictionary morphology, scholarly annotation and predictions.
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

- **PAR-01** Pilot a named workspace for an Arabic philosophical text with Hebrew,
  Latin and modern translations. Compare saved workspaces with library sessions,
  reconcile duplicate controls and test independent positions in unequal editions.
- **PAR-02** Highlight both directions, including multiword links. Edit and
  persist links, distinguish editorial, automatic and reviewed correspondences,
  and open occurrences from frequency counts. Verify unequal divisions, stale
  alignments and reinstallation with EVD-01, EVD-02 and EVD-06.
- **FAC-01** Verify printed page, folio side and region offsets against independent
  facsimiles. Review OCR overlays and persist corrections separately from the source.
- **FAC-02** Test linked pan and zoom on two physical displays, including rotated
  scans, missing pages, low memory and a completely offline witness collection.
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
| MED-24 | Reichenau: all 237 eligible OCR/ALTO pairs pinned; [live review of 12 unpaired records](tool/reichenau_unpaired_review.json) found six parent records and six genuinely unpaired prints/volumes. | Run `python tool/audit_reichenau.py` (optional `--hf` immutable metadata audit); recheck the six prints for new transcription downloads. Never count parent records as additional texts. |
| MED-36 | Acquire the BLB's [Reichenau ground-truth excerpts](https://zenodo.org/records/11046062) as a separate Tier B text-only corpus. | Validate the three versioned ZIP MD5s and CC BY-SA 4.0, retain original PAGE XML and provenance, omit all images, distinguish training excerpts from complete editions and held-out evaluation samples, and publish only verified text payloads. |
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
| ARI-02 | Review the remaining Taylor and Owen candidates. | Deduplicate against existing editions and verify licence, source and digest. |
| ARI-03 | Obtain independent human reviews of projected Bekker positions across works. | Report exact matches, distances within five and ten words, omissions and abstentions. |
| ARI-04 | Independent panes and scroll-end lock implemented; reconcile Isagoge, extend reviewed pairs, benchmark physical phone/tablet and continuous synchronization. | Keep each edition’s references and label estimated positions. Follow the [chapter checks](docs/ARISTOTLE_EDITIONS.md#chapter-anchored-parallel-reading-nicomachean-ethics). |
| ARI-05 | Pair-scoped bilingual concordance and multi-pair author-filter core implemented; extend search UI to installed library and pre-index large works. | Folded form/lemma lookup, distinct doubtful counts, exact attestations; test author filters and stable frequency sorting. |
| ARI-06 | Bounded statistical/model sentence suggestions and digest-guarded local cache implemented; independently evaluate semantic and word alignment in Greek/English, Latin/English, Arabic/English and further pairs. | Annotate omissions, false links, confidence calibration and both directions; verify annotation licences and preserve source offsets. |
| ARI-07 | Comparative TEI preserves distinct edition-local refs and estimated links; validate against TEI schema and extend correction review and secondary apparatus exports. | Keep estimated rows out of verified TMX translation units. Include the source location and distinguish proposed changes from confirmed readings. |

### Vetera Novis Greek commentary refresh (VN-01–04, 2026-12-28)

The [Vetera Novis library](https://veteranovis.org/) advertises a growing set
of Greek commentaries on Aristotle and Plato with English. Reconcile its
current public catalogue with our Dec 25 snapshot (`tool/vetera_novis_works.json`)
and the existing [source register](docs/SOURCES.md). This is an edition-level
delta, not a bulk reimport: a work already in First1K Greek or CAG can still
benefit from an independently corrected edition. The advertised set of 20
requires a complete inventory before claiming parity. The [2026-12-28 review](docs/VETERA_NOVIS_COMMENTARIES.md)
now identifies 21 entries (19 explicit commentary relationships), verifies nine existing
HF Greek witnesses, prepares three independent witnesses and records 531 source-declared
references. New VN exports remain blocked pending authorized access; the three prepared
witnesses require verified HF publication before catalogue registration. Coordinate with ARI-04–07
for shared alignment, citation and parallel-reader mechanisms.

| ID | Next action | Acceptance checks |
| --- | --- | --- |
| VN-01 | Inventory the live Greek Aristotle/Plato commentary set and compare work, edition and language coverage against both generated Vetera Novis catalogues and First1K/CAG. Start with Alexander of Aphrodisias (*Metaphysics*, *De anima*, *Mantissa*), Themistius (*De anima*), Asclepius (*Metaphysics* I–VII), Michael of Ephesus/Pseudo-Alexander (VI–XIV), Philoponus, Simplicius, Ammonius, Syrianus and Proclus. | Record canonical work/edition IDs, source and edition dates, editor/translator, language, completeness, corrected-text status, available rights evidence, and whether each is already present, an edition delta or missing. Resolve attribution and book boundaries; distinguish complete texts from excerpts. Do not equate public readability with redistribution rights. |
| VN-02 | Acquire cleared high-quality Greek edition deltas first, including correction-rich witnesses; retain existing independent editions. | Verify text and transcription rights individually; Tier A for permissive/PD, Tier B for eligible restricted open terms under project policy; exclude ND, research-only and unverified rights. Respect site robots/access conditions (use authorised export or permission when needed). Preserve source attribution, revision, references and checksums; upload cleared artefacts to HF, verify bytes and generated reader URLs before cataloguing. Link-only otherwise. |
| VN-03 | Add Greek–English parallel editions only where translation redistribution is independently established; seek suitable public-domain historical English editions as alternatives. | Identify translator, edition and translation-specific licence, and disclose machine-assisted versus human translation and review status. Reuse ARI-06 alignment with edition-local citations, confidence and abstention; no fabricated complete or verified translation alignment. |
| VN-04 | Connect commentary passages to the original Aristotle/Plato passages and related commentaries in the existing scholarly reader. | Preserve source-attested Bekker/Stephanus references, source edition and book/chapter; label inferred links distinctly. Test multiple independent commentators, ambiguous references, omitted spans, duplicate versions and link roundtrips with small offline fixtures. |

Do not merge modern copyrighted base editions or English renderings solely
on the strength of the website's availability. Track acquisition/review
evidence in the source register; keep corpus-only changes free of redundant
CI runs and reuse existing test jobs for reader changes.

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

## HQ classical Arabic publication follow-up

- [x] Three Hallberg/Hindawi classical e-texts: published through one job, byte-verified at HF `660d2884fd8702ae64c0862a62ff211a5e475a20`; reader and pointing coverage pins updated.
- [x] [DCGAS Arabic scholarly witnesses](docs/DCGAS-ARABIC.md): 15 individually licensed CC BY-SA TEI editions, published and independently byte-verified at HF revision `7780b56659e0eac7a17d02d2bcab84089e188b96`. Dedicated optional reader collection, exact digest/revision pins, coverage counts and catalog rebuild verification. Not training or app-store material.

- [x] Nine dense-supplement Hallberg/Hindawi books, exact source colophons and contributor attribution; HF revision `8346d7ae9212e6d7517a0836b02aa7cea7e69278` independently reopened, catalog/manifest/audit verified. 140 HQ reader titles, including newly indexed coverage and six explicitly labelled modern translations.
- [x] [HumaReC and CERES scholarly e-texts](docs/SCHOLARLY-TEI.md): 14 non-OCR witnesses (300,483 bytes), HF `28c0237b6077a7f6321ed44fddd5b1fbfd0e802a`; all payloads, catalogue/manifest/audit verified. Reader pins and five Arabic pointing counts; Tier A/B separation, source verse/segment references, partial-witness labelling and catalogue rebuild preservation.
- [ ] DIA-01 / COR-03: seek separate edition/transcription grants for Maqraah classical primers and The Nahwi Perowne Āǧurrūmiyya; verify Sanadset source-level rights/mark provenance. Prioritize original authored 11th–19th-century prose, independent editorial groups and human-reviewed gold; do not treat modern translations or omitted vowels as classical reference truth.


## Scripture and comparative reading parity (PARITY-01–08, 2026-12-28)

Comparison sources: [Bible SDK](https://github.com/cameronapak/bible-sdk) (MIT-0 code, independently licensed content), [Numa Bible](https://numabible.com/), and [Verses Across release notes](https://versesacross.com/whats-new) ([AGPL app and separate content terms](https://versesacross.com/about)). Implement independently in Dart; do not copy Verses Across code, branding, layouts, proprietary data or Numa content. Existing parallel reading, local/offline packs, interlinear morphology, cross-reference previews, lexica, edition apparatus, church fathers, personal notes and semantic search are not new lanes. Coordinate with BIB-09, SCH-05, PAR-01/02 and EVD-06.

| Priority | Lane | Scope and acceptance |
| --- | --- | --- |
| P0 | PARITY-01 · Usage decisions | Extend existing Licence/PackInfo with a conservative, purpose-specific rights report: commercial reading, offline, redistribution, AI prompt/training and attribution; distinguish conditional and unknown, keep licence and source/revision, never treat corpus tier as a grant for every use. Unit-test unknown, ND, NC, SA, PD and missing provenance. Expose report in reader/CLI; online providers require reviewed edition-specific overrides before opening. |
| P0 | PARITY-02 · Reading plans | Generate edition-local chapter/section plans in source order for any scripture or classical pack; configurable duration, no invented missing chapters, stable anchors, private explicit completion and progress after restart. Test uneven sections, partial editions, re-reading and revision drift. Add a reader-accessible workflow; daily reading uses local date, never implies a plan is complete from opening a link. |
| P1 | PARITY-03 · Thematic dossier | Independent, citable, multilingual cross-tradition thematic entry points (pilot creation, mercy, justice, hospitality, flood); distinguish shared topic, explicit quotation, reception and merely similar wording. Include exact edition-local references, independent review status, no asserted equivalence across traditions; integrate with installed library and related passages, test missing editions and alternate numbering. |
| P1 | PARITY-04 · Scripture provider boundary | Prototype provider-neutral edition discovery, passage/range requests, capabilities, distinct version IDs, credit and cache expiry; first local pack adapter, then independently reviewed public API adapter (AO Lab, fetch.bible). Test cross-chapter coverage, partial/gapped responses, no cross-provider fallback, offline/cache policy and server-only credentials. Exclude YouVersion/API.Bible integration until usage/account terms and reporting are cleared. |
| P1 | PARITY-05 · Read-along audio | Edition- and recording-specific audio manifests, duration, verse/word cue alignment, recording rights, narrator and digest; support local/imported recording playback, offline text/audio separately, seeking and background playback. Pilot public-domain recordings only after checking recording rights; invalid/nonmonotonic cue tests; no fabricated timings, no unlicensed recordings. |
| P1 | PARITY-06 · Reader ergonomics | Explicit chapter progress and estimated minutes, optional continuous chapter transitions, first-class reference navigation from search, shareable credited passage links/snippets, accessible inline reference previews. Reuse existing deep links, citations and reading presets; distinguish estimated reading time from observed reading. |
| P2 | PARITY-07 · Library and reception audit | Inventory Numa's advertised classics/commentaries/lexica/hymns and Verses Across traditions versus installed metadata; acquire only genuinely missing, edition-level cleared HQ e-texts; compare commentary notes vs works, link only to restricted sources, no blanket grants or competitor scraping. Add curated church-father reception links with source citations and separate historical interpretation. |
| P2 | PARITY-08 · Privacy and optional daily study | Audit all network exits including AI, update/download calls and feedback, provide explicit offline-only switch (fail closed across web/native); optional local reading reminders/daily passage and portable user-owned progress, no unsolicited sync or analytics. Defer collaborative/sync service until scoped threat model, deletion/export and consent. |

Claim PARITY-01–03 first; then provider and audio foundations. Keep source review separate from app changes, consolidate tests/CI, free tiers only. Do not mark parity complete until the reader journeys and rights gates are verified.
