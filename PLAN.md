# Historical texts and scholarly reading

## Early Islamic Works

Follow the [acquisition and verification commands](docs/EARLY_ISLAMIC_WORKS.md).
Check permissions for each edition, translation and image separately.

- [ ] **EIW-01** The reviewed 4,053-record snapshot with receipt prefix
  `6af21622af23d773` is published and byte-verified at HF `124ccde4`;
  reader pinned to identical bytes.
  Resolve the Schøyen MS 2980 discrepancy and review ten changed records
  before the next refresh. Recheck the advertised JSONL manifest.
- [ ] **EIW-02** Review 17 proposed work matches, 30 author matches and 1,199
  unresolved works. Audit the 799 OpenITI leads individually. Keep lost and
  unresolved works in the metadata index.
- [ ] **EIW-03** Collate independent Arabic witnesses and review further
  editions before adding offers. Second review: 11 cleaned primary Arabic
  texts (185,564 OpenITI tokens), six leads withheld with reasons; review
  further leads. Third review: 55 additional cleaned primary texts (287,523
  source tokens), 32 al-Hādī, 22 al-Qāsim al-Rassī and one al-Ǧāḥiẓ; two
  ambiguous work identities withheld. All 70 Arabic offers now use verified
  immutable HF pins; third publication revision `b7d72852`.
  Independent print collation remains open.
- [ ] **EIW-04** Extend passage evidence, split codices and diplomatic
  collation to works beyond the Quran.
- [ ] **EIW-05** Exercise the coverage page on a phone and in the published
  reader. Check large type, screen readers, Eastern digits, offline access,
  overlapping citations and filtered navigation to the first covered verse.
- [ ] **EIW-06** Connect Bānat Suʿād to parallel reading. Show both unmatched
  items and distinguish abridgements from exact pairs. Implemented sparse
  source-recension navigation: 57 verified pairs, two explicit gaps, no
  positional or inferred fallback; bidirectional tests against actual texts.
  Check Flutter UI and additional
  translations. The four historical variants and poem alignment have
  verified HF payloads at `124ccde4`; facsimile downloads are independent.
- [ ] **EIW-07** Defer the 435 MB Leiden Or. 298 mirror to separate
  facsimile storage; keep the verified source link. The prior upload job
  failed before publication (HTTP 403 on Wikimedia). Check line anchors for PERF 731, PERF 665 and Raqqāda before
  promoting passage candidates. Record rights for each additional image.
- [ ] **EIW-08** Review 154 proposed verse links to physical objects and
  extend the review to hadith and other passages.
- [ ] **EIW-09** Check quotation spans and recensions for al-Warrāq, al-Rassī
  and al-Ǧāḥiẓ. Resolve bibliographic references separately from fragments.
- [ ] **EIW-10** Add a catalogue timeline, map, AH and CE dates, and filters
  for uncertain dates and preservation.
- [ ] **EIW-11** Supplement, Arabic witnesses and full catalogue verified (83 payloads
  in publication job, 48 independently rechecked); all reader pins updated.
  Generated edition offers from the reviewed manifest and verified-prefix
  receipt. Third publication verified all 303 payloads at `b7d72852`;
  75 reader offers now have immutable HF pins. Test incremental update with
  existing downloads.

## Scholarly reader sprint

Work in the order below. Use this file for priorities, the [field checklists](docs/PLAN.md)
for detailed procedures and [history](docs/HISTORY.md) for completed work. Move each
verified item to history with its test evidence. Keep unfinished checks here.

### P0 · Release and reader checks

- **REL-03** Include post-`b4c41834` additions in the next verified Pages
  build. Check the Hebrew grammar, Kaufmann and early German editions, review
  preferences and offline reading. Run the read-only Arabic check if the
  timing script changes without an app release.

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

### AR-LEX · Offline lexical lookup and paradigms (Arabic first)

Coordinate with [CrispNLP AR-LEX](https://github.com/CrispStrobe/CrispNLP/blob/main/PLAN.md#ar-lex-offline-lexical-services-arabic-first-multilingual).
Do not duplicate the dictionary screen, `folio inspect ar`, root evidence,
existing lexical packs or the classical Arabic ranker.

- **AR-LEX-05** Connect existing word inspector and lexicon pages to the
  [new source-scoped lexical contract](https://github.com/CrispStrobe/CrispNLP/blob/c773c83a58687e10f629efd79ce5722244b1d688/LEXICON.md)
  and [native generation ABI 4](https://github.com/CrispStrobe/CrispEmbed/blob/fac4dc9461d4b44a95ab821d2715f4c689dde5ea/docs/validation/camel-morph-generation-20261228/README.md).
  Preserve separate readings by lexeme/POS, source-evidenced root families,
  past/present/imperative, case/voice/person and attested plural/masdar
  alternatives; distinguish generated forms, predicted roots and attested
  text. Do not equate root-family membership with a specific sense.
  Reuse verified Camel Morph CC BY 4.0 noprob/proofing packs; no default SA
  disambiguator. Gate rollout on mobile, wasm and signed SDK qualification.
- **AR-LEX-06/08/12** Audit rights per digital edition and display the
  language, source, sense and licence of each result. Keep the two Princeton
  notices with WordNet. Mark AI-assisted definitions as unreviewed. Reuse
  ChainBank and keep Qabas ND out of redistributed data.
- **AR-LEX-07/11** Pin attributed Arabic and English–German example exports.
  Check the author, licence and sentence ID on both sides. Show attested
  passages with edition, reference, genre, century and tier. Keep dates of
  attestations distinct from dates of dictionary publication.
- **AR-LEX-09/10/15** Compare the compact native model and deterministic
  candidates on a fresh reviewed panel before promoting a new encoder.
  Check [the earlier trial](tool/arabic_camelbert/README.md) and audit
  training and teacher lineage separately. Use Tier A data for new training.

- **AR-LEX-13/14/16** Reuse shared transliteration, diacritics and reader
  learning UI. Preserve original spelling, DMG display and ambiguity;
  practice only explicitly evidenced or reference-validated forms.
  Generalize lexical queries to Greek, Hebrew, Latin and Persian rather
  than creating a second Arabic-only dictionary engine.

- **AR-LEX-17** Compare cold memory with the native dictionary on a phone.
  Check exact and conservative searches against independently reviewed
  entries, including distinct senses and ambiguous spellings.
- **AR-LEX-19** Exercise incomplete notices, interrupted installs, storage
  limits and offline reopening in real IndexedDB and device storage.
  Confirm removal and recovery across upgrades.

### AR-LEX-20 · Arabic dictionary in the reader

- Check the [reader implementation](docs/ARABIC-LEXICAL-SOURCES.md#reader-release)
  in the next deployed build and on Android and iOS hardware. Measure cold
  open, memory, switching selections, narrow layouts and interrupted downloads.
  Test **الكتب → كِتَاب** with and without **Exact spelling**, and check that
  **علم** lets readers switch senses while the first citation stays near the
  forms. Compare against the [offline tests](docs/ARABIC-LEXICAL-SOURCES.md#reader-release).
  Keep desktop installations compatible with the original compact release.
- Check the [short maṣdar lists](docs/ARABIC-LEXICAL-SOURCES.md#learner-display)
  against independent evidence. Review the 47 lexical preferences and
  distinguish mīm verbal nouns from places and times. Check numbered senses
  separately. The [road entry](docs/ARABIC-LEXICAL-SOURCES.md#learner-display)
  has independent plural evidence. Keep the broader method sense separate.
- Review generated weak verb and plural alternatives with a speaker and
  independently check direct maṣdar candidates against lexicalized nouns.
  Of 11,320 verbs, 9,010 have three generated inflections, 5,668 a possible
  maṣdar, and 5,050 both. Extend classical coverage only with documented
  evidence. Keep spelling matches in examples separate from sense assignments.

### P0 · Permanent reader checks

Automate these journeys with small fixtures and repeat them against the published
app and local builds (`app/test/qa_journeys_test.dart` automates offline
fixtures for `QA-01`–`QA-08`, including German labels, large text, phone/tablet
widths, offline restart, and TEI apparatus round-trip; live release and physical
tablet checks remain ongoing). Cover empty caches, restart, offline use after download,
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
| P0 | SCH-03 | Let readers browse the multilingual terminology concordance, inspect attributed matches and return to the exact passage. Distinguish automatic suggestions from reviewed equivalents. |
| P0 | SCH-04 | Stable author, work, translation and edition IDs with script and title variants. |
| P1 | SCH-05 | Citation and quotation candidates with source spans, review status and precision on held-out examples. |
| P1 | SCH-06 | Reconcile manuscript shelfmarks and printed references, retaining conflicting identifications. |
| P1 | SCH-07 | Page-synchronized diplomatic and normalized text with reversible offsets to ALTO or scan regions. |
| P1 | SCH-08 | Historical dictionaries with edition, lemma, sense, citation and licence. |
| P2 | SCH-09 | Detect transpositions and add reader filters for manuscript variant types. Test overlapping readings and uncertain classifications. |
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
| MED-24 | Recheck the six [unpaired Reichenau prints](tool/reichenau_unpaired_review.json) for new transcription downloads. | Run `python tool/audit_reichenau.py` and optionally `--hf`. Exclude parent catalogue records from work counts. |
| MED-36 | Verify PAGE and TEI identity and reader references for the [six Reichenau excerpts](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/3337cd0b839c113415574d74e00b3faf8e927a68). | Run `python tool/verify_reichenau_ground_truth.py <download-directory>`. Keep these text-only excerpts separate from full works and held-out examples. |
| MED-25 | Identify the remaining works in the [LTA audit](tool/medieval_lta_expansion_audit.json) and resolve three rights holds. | Preserve automatic lemma labels and analytical-edition limitations. Exclude NC material from store exports. |
| MED-26 | Recheck the seven withheld [London witnesses](tool/medieval_priority_rights_audit.json) when new rights evidence appears. | Reconcile each TEI header with the repository terms before inclusion. |
| MED-28 | Verify the eligible [SCTA](https://scta.info/) sections against immutable mirrors and extend the review to further offline-enabled works. | Preserve work, witness, paragraph and redaction IDs and source credit. Separate licences by component. Exclude full mixed-grant Plaoul files, download-disabled works, ND and unresolved grants. |
| MED-29 | Cross-reference [DRCS](https://drcs.zahnd.be/) with SCTA, library shelfmarks and IIIF. Prioritise Hugh of Saint-Cher, Klapwell, Arnold of Seehusen, Marchia, Meyronnes and Ripa. | Track lost, anonymous, unedited, partially edited and published works separately. Verify uncertain matches by incipit and folios. |
| MED-30 | Trace Eckhart, Tauler and Cusanus through [PiK](https://pik.ku.de/), Cod. Cus. 21 and 96, Aldobrandinus, Proclus, Eriugena and the Dionysian tradition. Locate Paris 1514 vol. II and sermon witnesses. | Separate authentic, attributed and reported readings. Cite marginalia by folio. Link only to ND Acta Cusana. |
| MED-31 | Build an article and edition register for SIEPM and AHDLMA, starting with Eckhart trial documents, Wisdom commentary, Klapwell and Hugh. Evaluate Richard Rufus, Gloss-e and the Index Thomisticus Treebank. | Record editor, publication, pages, original witness, grant and decision per item. Keep restricted resources as references. |

### Author-focused corpus expansion (MED-37–44)

See the [edition gap audit and rights leads](docs/AUTHOR_EXPANSION.md). Scope the lanes by existing reader witnesses, not only HF filenames.

| ID | Deliverable | Acceptance |
| --- | --- | --- |
| MED-37 | Hammer-Purgstall: 25 reviewed Graz correspondence TEI letters; 21 metadata-only holds. Expand historical Orientalist works and translations. | Preserve source sender, addressee, date, editorial notes and multilingual metadata; verify GAMS licence and immutable bytes. Reuse existing Ḥāfiẓ translation. |
| MED-38 | Scotus and Scotist commentators. | Add cleared Lectura, Reportatio, Metaphysics and other distinct redactions/witnesses; check modern editor/translation grants separately. |
| MED-39 | Ockham and nominalist commentaries, political and logical texts. | Reuse existing Summa logicae and SCTA; ensure Dialogus pending batch verification; add distinct editions and author citations. |
| MED-40 | Abaelard and Anselm; two reviewed LTA Anselm editions. | Verify logical/theological redactions and letters, avoiding duplicate work claims; keep original attribution. |
| MED-41 | Chartres intellectual tradition: 15 reviewed LTA Fulbert/Gilbert editions; extend to William, Thierry, Bernard, Clarembald, Bernardus Silvestris, John of Salisbury. | Distinguish precursors, disputed attribution and school affiliation; four Boethius commentaries plus other reading texts; no modern critical edition without grant. |
| MED-42 | Henry of Ghent and associated scholastic debates. | Verify existing SCTA readings, add edition-specific cleared critical/manuscript texts, align quaestiones and articles. |
| MED-43 | Tauler, Seuse and related vernacular mysticism. | Vetter and Bihlmeyer witnesses; PiK transmission links; audit TextGrid child transcription rights; MHG versus Latin translations separated. |
| MED-44 | Zwingli, Bullinger and early Swiss Reformation. | Audit UZH Corpus Reformatorum text redistribution and e-rara text only; separate software licences from modern translations; preserve Latin/German, letters and disputations. |

Continue original-language Scotus, Ockham, Chartres, mystical texts, Hammer monographs and Reformation confessions. Verify each grant independently. Hold conflicting grants, metadata-only letters and unmatched draft components. Consult the [component audit](docs/AUTHOR_EXPANSION.md).
Keep editions with unresolved rights out of the catalogue.

### Scholarly reading

- **MED-32** Parallel manuscript/print/critical apparatus extraction, IIIF folio/column anchor resolution, non-destructive abbreviation expansion, and side-by-side witness divergence comparison implemented in `packages/folio_core/lib/src/manuscript_apparatus.dart` (preserving diplomatic base text without injecting variants; interactive multi-witness UI pane integration remains).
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
| ARI-04 | Reconcile Isagoge, extend reviewed pairs, benchmark physical phone/tablet and continuous synchronization. | Keep each edition’s references and label estimated positions. Follow the [chapter checks](docs/ARISTOTLE_EDITIONS.md#chapter-anchored-parallel-reading-nicomachean-ethics). |
| ARI-05 | Library concordance: implemented language/author search of installed linked editions using indexed form/lemma postings; next benchmark large-library memory and latency. | Keep direct evidence and guarded edition-local attestations; generic links only for compatible works, report unreadable packs, separate doubts. |
| ARI-06 | Independently evaluate semantic and word alignment in Greek/English, Latin/English, Arabic/English and further pairs. | Annotate omissions, false links, confidence calibration and both directions; verify annotation licences and preserve source offsets. |
| ARI-07 | Validate against TEI schema and extend correction review and secondary apparatus exports. | Keep estimated rows out of verified TMX translation units. Include the source location and distinguish proposed changes from confirmed readings. |

### Greek commentary follow-up

| ID | Next action | Acceptance checks |
| --- | --- | --- |
| VN-01 | Cross-check [the edition inventory](docs/VETERA-COMMENTARIES.md) against the earlier Greek corpus. | Document differences in attribution, corrections and book boundaries for each overlapping edition. |
| VN-02 | Review future Greek edition changes against the pinned source register. | Keep historical witnesses and permissions separate. Verify links, licence, credit and exact bytes before replacing any file. |
| VN-03 | Seek historical English editions for the 18 provisional translations. | Record the translator, source, terms and completeness. Evaluate section links independently of lexical alignment. |
| VN-04 | Check the [source links](docs/VETERA_NOVIS_COMMENTARIES.md) against the original lemmas and review the 13 external references to Michael on *Ethics* V. | Record ambiguous and missing correspondences separately. Keep the independently published Taylor extract distinct from the withheld composite. |

### Vetera Novis full-catalogue follow-up (VN-05–11, 2026-12-28)

| ID | Next action | Acceptance checks |
| --- | --- | --- |
| VN-05 | Synchronize the official VN catalogue across works and languages. | Reconcile existing HF and reader editions by slug, language and source; distinguish complete, incomplete, unlicensed and changed witnesses. |
| VN-06 | Add eligible English translations, prioritizing medieval and early modern scholasticism. | Verify language-specific sources and licence, preserve TEI and section IDs; label provisional AI as reader-only, not gold or training data. |
| VN-07 | Add eligible Spanish, Portuguese and Latin translations. | Same clearance and immutable publication criteria as VN-06; exclude permission-only, ND, research-only and unidentified editions. |
| VN-08 | Audit mixed licences and editorial additions, including Proclus/Taylor, and SA provenance. | Keep every component and attribution; require explicit rights for additions, hold ambiguous cases, never relicense upstream SA. |
| VN-09 | Seek truly independent Tier A historical Greek transcriptions where current editions are Tier B. | Do not remove SA notice from a reused digital text; independently establish public-domain or permissive source, provenance and quality. |
| VN-10 | Generalize alignment of editions and translations using stable source sections. | Separate structural correspondences, source-attested commentary links and inferred lexical/sentence links; support arbitrary languages and abstention. |
| VN-11 | Evaluate Greek/Latin transcription and English translation quality on independent witnesses. | Independent historical editions, coverage, discrepancy and reviewed samples; no use of VN AI translations as independent gold. |

- **VN-03/08/09/11** Rechecked the [Creuzer continuations](docs/CREUZER-VARIANTS.md) and aligned 547 Greek proof words with 64 print lines. Seek independent human review of diacritics, especially 256.2.
  Review the 187 provisional Cratylus groups, omissions and transpositions
  before using any correspondence in an evaluation.
  Verify Volkmann 1883 and the historical English editions independently.
  Resolve the conflicting Dodds coverage for propositions 66–211. Keep the
  two legacy holds and retain share-alike terms on derived transcriptions.
- **VN-05–08/10** [B05 and B06](https://github.com/CrispStrobe/CrispFolio/actions/runs/52410527497) passed publication and independent readback. The six [multilingual releases](docs/VETERA-LICENSING.md#historical-and-scholastic-english-editions) supply 113 TEI files plus 96 original-language views. The 50 new English witnesses have 4,173 shared structural IDs, including one heading. Review the [four Latin exceptions](docs/VETERA-LICENSING.md#when-a-shared-section-contains-different-material) against print. Continue independent checks of translation accuracy before using any material for evaluation.
- **VN-06** [B07](https://github.com/CrispStrobe/CrispFolio/actions/runs/52462319412) verified 25 Aristotle and 14 Plato translations and enabled 284 multilingual offers. [B08](https://github.com/CrispStrobe/CrispFolio/actions/runs/52463008594) adds seven verified translations and seven original views for 298 offers. The English queue is inspected. Include the staged B09 Proclus *Elements of Physics* with the next combined publication. Resolve six Jowett source gaps and check the [73 biblical editions](docs/VN-SCRIPTURE-COVERAGE.md) against print, prioritizing six empty verses and 54 potential boundary changes. Resolve the Frassen metadata and Portuguese attribution gaps. Retain the six base-edition holds.
- **VN-08/12** Keep the [two quarantined Proclus objects](tool/vn_legacy_exposure.json) out of future publications. Active removal and the complete parent comparison passed. Preserve historical receipts.
- **VN-09/11** Reviewed [ten Greek print samples](docs/VN-GREEK-PRINT.md) and located 14 First1K edits in 13 regions. Obtain independent human readings before evaluation and extend coverage beyond Alexander and Proclus.

- **VN-12** Review the [withheld editions](docs/VN-WITHHELD-EDITIONS.md)
  against independent sources. Keep rights holds separate from incomplete
  exports and exclude unverified supplementary text.
- Review the 463 B03 structural links before suggesting translations. B03 and B04 passed independent HF readback, covering 63 pinned witnesses and 52 original-language views across the first four batches.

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

## Edition verification

- [ ] DIA-01 / COR-03: seek separate edition/transcription grants for Maqraah classical primers and The Nahwi Perowne Āǧurrūmiyya; verify Sanadset source-level rights/mark provenance. Prioritize original authored 11th–19th-century prose, independent editorial groups and human-reviewed gold; do not treat modern translations or omitted vowels as classical reference truth.

## Scripture and comparative reading

| Priority | Task | Acceptance |
| --- | --- | --- |
| P0 | PARITY-01 · Provider permissions | Require reviewed edition-specific grants, reporting and expiry rules before enabling a remote provider. Test missing and revoked permissions. |
| P0 | PARITY-02 · Plan continuity | Verify round trips between a phone and desktop with large type, interrupted saves and a replacement edition. Confirm cancellation preserves the receiving device’s saved plan. |
| P1 | PARITY-03 · Topic evidence | Verify all 15 anchors against full edition files. Have a second reader review each rationale. Link reviewed topics from related passages and distinguish quotation, reception and shared topic. |
| P1 | PARITY-04 · Passage requests | Exercise incomplete responses, cross-chapter gaps, offline policy and expired caches with a fixture provider. Keep credentials server-side and require explicit edition selection. |
| P1 | PARITY-05 · Recorded reading | Pilot a cleared recording with narrator credit, revision and digest. Test cue-based seeking, background playback and independent removal of offline audio. |
| P1 | PARITY-06 · Navigation | Verify progress and chapter transitions under zoom and touch. Test accessible inline previews and portable passage links with attribution. |
| P2 | PARITY-07 · Edition review | Check Haydock, Spurgeon and patristic reception citations against the catalogue. Record original-language coverage, editors, numbering and distribution terms separately for each proposed addition. |
| P2 | PARITY-08 · Privacy | Audit network requests and provide an offline-only switch for web and native builds. Make reminders opt-in and device-local. |

## TorahCloud discovery and independently sourced Judaica (TC-01–08, 2026-12-28)

Use [TorahCloud Books](https://torahcloud.org/books) for discovery only. Count individual tractates under grouped orders. Follow the [licensing notice](https://torahcloud.org/license). Link to original project material and source editions independently. Exclude bundled downloads, translations, alignments, repairs and catalogues from ingestion and training.

| ID | Priority / deliverable | Acceptance |
| --- | --- | --- |
| TC-01 | P0: reconcile all 81 shelf entries with our Sefaria, Wikisource, HQ Hebrew and HF inventories, including exact edition/language pairs. | Track covered, partial, missing and ambiguous separately; never count a seder as a complete tractate or a work title as proof of payload availability. |
| TC-02 | P0: medieval Jewish philosophy / ethics: Guide, Kuzari, Sefer HaIkkarim, Akeidat Yitzchak, Duties of the Heart, Kad HaKemach and Ran; then Maharal, Rema and Parashat Derakhim. | Prefer independent edited Hebrew/Judaeo-Arabic, preserve historical translations and compare version rights; reuse COR-02/SCH-04, avoid duplicate editions. |
| TC-03 | P1: classical Midrash: Rabbah, both Tanchuma traditions, both Pesiktot, Sifrei, Mekhilta, Tanna DeBei Eliyahu, Seder Olam, Pirkei DeRabbi Eliezer and Avot DeRabbi Natan. | Preserve recension, sections, language, edition-level rights, and gaps. |
| TC-04 | P1: mysticism/Hasidism/Musar: Tanya, Chabad and early Hasidic masters, Shelah, Megaleh Amukot, Yalkut Reuveni, Ben Ish Hai sermons, ethical literature. | Prioritize high-quality e-texts; distinguish homonymous works, editions and sections; mark Hebrew/Aramaic and niqqud provenance separately. |
| TC-05 | P1: Mishnah, Bavli and four halakhic works. | Inventory at tractate and chapter/daf level, not six aggregate shelves; retain independent source references and edition-specific coverage. |
| TC-06 | P1: independently cleared translations, starting with historical English translations of the medieval works and upstream Sefaria CC0/CC BY versions; investigate other languages. | Audit translator, editor, publication, version and grant; separate human from AI, keep unreviewed translation out of gold sets. |
| TC-07 | P1: deterministic catalogue/coverage tooling and rights gating; publish only new cleared editions in HF, preserve existing parents, verify immutable size/digest and catalog receipts and pin reader URLs. | Tier A PD/CC0/CC BY; Tier B only separately cleared SA/NC/GPL with applicable restrictions. Exclude ND, research-only, unclear rights and all TorahCloud material with training prohibition from training. No automated TorahCloud fetch. Test locally, keep CI minimal. |
| TC-08 | P2: use authorized independent data for passage-level reading (chapter/daf/mishnah), translation alignment, attribution, commentary anchors and calendars. | Reuse existing reader/aligner; separate source-attested from inferred links, test unmatched sections and bilingual references; do not copy TorahCloud's proprietary interface or compiled alignments. |

- Resolve the nine unmatched titles and four homonyms in the
  [reference audit](docs/TORAHCLOUD_FOLLOWUP.md). Review completeness and
  passage meaning for the nine structurally matched pairs before suggesting
  parallel reading.

- TC-04/05/06/08 (29 December 2026). [Independent editions and passage evidence](docs/TORAHCLOUD_WITNESSES.md#reader-update-of-29-december-2026). Eleven Chabad editions and twelve separate [Dicta OCR variants](docs/TORAHCLOUD_DICTA_OCR.md) verified and pinned. The 31-edition supplement passed its separate HF readback and brings the active e-text count to 444 (310 A, 134 B). Keep the three TC rights holds in effect. Preserve the 402 other download pins and apply the 135 corrected source credits.
- Reader navigation now respects exact edition pairs, duplicate and missing addresses, exclusions, limited review decisions, and many-to-one paragraph groups. Prioritize independent review of the 1,764 Kaufmann–Romm lexical candidates, 46 Torah Ohr candidates and 29 Derekh groups. The six selected Alnakawa and Rosanes parallels remain provisional.
- TC-08 Hebrew commentary navigation (29 December 2026). [Quotation audit](tool/chabad_notes_review.json) links 9,437 Kehot notes on Likkutei Torah and 3,514 on Torah Ohr to 4,748 paragraphs. Bidirectional reader verification passed on all four pinned editions. Keep these links provisional. Next, independently sample quotations, including difficult abbreviated and repeated lemmata.
- TC-08 follow-up (29 December 2026). Verified all 54 Chabad, Dicta and supplement payloads against the two pinned HF revisions. Added 346 repeated quotation candidates between independent anchors. All 13,297 commentary links round-trip across 4,748 paragraphs. [Local ChabadText import](docs/TORAHCLOUD_WITNESSES.md#private-chabadtext-import) verified on 79 articles across three private packs. Archive redistribution remains withheld.
- Review archived ChabadText licence notices and attribution history for the 79 target pages. Seek independently cleared, proofread Hebrew Paaneach Raza and Panim Yafot. Collate the six additional Warsaw Yalkut Reuveni paragraphs, including the three uncertain source abbreviations, before release.

## Corpus-based learning and vocabulary

The [learning guide](docs/LEARNING.md) covers review semantics, attribution,
licence checks and reproducible measurements. Keep private progress local.

| ID | Next verification |
| --- | --- |
| LEARN-01 | Author selection checks edition IDs and reviewed credits for Plato, Epictetus and Rouse. Extend the authority register before grouping further homonyms. |
| LEARN-02 | Leave FSRS state and review histories in Anki. Verify schedule transfer with desktop GUIs and changes in local day boundaries. |
| LEARN-03 | WordUniverse review boxes and observed delayed recall are available. Measure sustained review latency and retention on low-memory devices. |
| LEARN-04 | Quiz prompts and reveals have live semantics. Validate selection, word details and parallel overlays with VoiceOver and TalkBack. |
| LEARN-05 | 31 cited lexical links across four languages. Review further sense-specific evidence and keep spelling-only matches separate. |
| LEARN-06 | Two guided sequences filter eight skills by playable evidence, saved words and due dates. Evaluate teaching outcomes on independent learners. |
| LEARN-07 | Synthetic voice labels, foreground guard and offline voice recheck implemented. Test Apple builds, backgrounding and audible playback on handsets. |
| LEARN-08 | Five more noncommercial readers pinned after HF readback. Hold the conflicting Exocortex Morice and Colson copies. Verify the Moss appendix, Souter 1916 and Blass tables. Hold Nunn and Metzger pending rights evidence. |
| LEARN-09 | Restart recovery and 10,000-card isolation tested. Typed copies reduce edit overhead. Measure end-to-end saves and OS eviction on hardware. |

## Independent Judaica acquisition (OTZ-01–08, 2026-12-28)

Reconcile candidate titles with existing holdings. Verify each edition, volume, author and source licence independently.

| ID | Priority / deliverable | Acceptance |
| --- | --- | --- |
| OTZ-01 | P0: reconcile discovered titles with current Sefaria, Wikisource, TC, HQ Hebrew and HF inventories, including exact versions and volumes. | Distinguish confirmed, partial, missing, ambiguous and rights-held; record evidence and stable source identifiers. |
| OTZ-02 | P0: independently acquire missing edited Sefaria PD/CC0/CC BY versions and eligible Tier B versions. | Verify per-version licence, language, section completeness, provenance, source and payload digest; deduplicate exact editions before upload. |
| OTZ-03 | P0: review Dicta manifest by edition, acquire cleared unpointed/pointed pairs from its authorized download URLs. | Explicit edition clearance; Tier B only with attribution, SA and OCR/generated-nikud labels; reject unsafe archives, empty payloads and mismatched pairs; no bulk approval by year alone. |
| OTZ-04 | P0: philosophy, grammar and lexicography. | Start with Sha'ar HaGemul, Maimonides' resurrection treatise, Mivchar HaPeninim, Gershon ben Solomon, Falaquera, Abraham bar Hiyya, Abba Mari, Rashba, Abravanel; Radak, Ibn Janah, Menachem, Dunash, Joseph Kimchi, Arukh, Masoretic works and Messer Leon. Distinguish works/attributions; prioritize edited texts. |
| OTZ-05 | P1: rabbinic legal literature, responsa, Kabbalah, Hasidism, Musar and historical bibliography. | Prioritize Geonim, Rishonim, Sephardic responsa, Cordovero, Vital, Luzzatto and early Hasidism; retain local section/reference structures. |
| OTZ-06 | P1: independent historical multilingual witnesses and passage alignment. | Verify each translation/editorship separately, retain structural candidates apart from reviewed alignments; reuse TC/EVD tooling. |
| OTZ-07 | P1: Hebrew vocalization and quality index. | Record niqqud percentage and denominator, distinguish meteg/cantillation and Hebrew/Aramaic, generated vs editorial versus reviewed marks; preserve raw text and exclude machine marks from gold. |
| OTZ-08 | P2: register exceptionally valuable historical editions; defer bulky scan downloads. | Item-level reuse rights, stable direct holding-library link and edition identity; facsimile-only records must not count as text. |

- Review seven candidate reference matches by hand and reconcile the
  23 held records in the [follow-up audit](docs/OTZAR_FOLLOWUP.md).
- Continue individual rights and coverage reviews for edited philosophy,
  lexicography, responsa and early printed texts. Keep scans separate.

- **OTZ-04/07** Recheck the rights holds in the [source register](tool/otzar_alternative_sources.json). Keep the partial *Shorashim* coverage explicit and avoid duplicating Falaquera and Gersonides.

- **OTZ-05** Verify the latest responsa, Musar and early Hasidism batch against its publication receipt. Preserve earlier pins. Check four OCR labels without changing text digests. Resolve unknown rights and the conflicting Wikisource grant separately.

- **OTZ-04/05** Reconcile all original-language edition records under the Otzar Jewish Thought, Kabbalah, Musar and Reference categories against the latest exact HF paths and pending TC/OTZ registries. Explicit version/translation licence and author/attribution review before payload acquisition; distinguish held audit URLs from actually staged sources; pursue Tier B alternatives for withheld historical texts. Prioritize edited text over OCR; do not start a parallel HF write while OTZ batch four is pending.

**OTZ-04/05 fifth acquisition recovery (2026-12-29):** 104 titles / 140 version records audited against HF `53879f98fbbf37d88e2d05e9874eb2b66d1fc68d`; 67 exact existing, 3 pending OTZ, 28 candidate, 42 unknown/conflicting. Six related Sefer Yetzirah titles checked separately. Abba Mari Pressburg 1838 payload independently hashed. 13 variants locally staged (5 A, 8 B; 811,890 Hebrew-script words, 8,404 source segments, 88 Wikisource pages) before the executor went offline. [Recovery evidence](tool/otzar_thought_recovery.json) records the exact eight live Munk Judaeo-Arabic Guide sections, digest and source metrics, plus the 12 remaining reviewed candidate editions; recover or revalidate their exact full registries before publication. [Recovery script](tool/otzar_sefaria_live_recovery.py) refuses drift and missing-text fallback; its remote copy still needs a fresh recovery run. [Reusable audit](tool/otzar_edition_audit.py) and held-URL deduplication regression tests committed. Hold dubious modern annotations, tiny Kav HaYashar excerpt and conflicting PD/Wikisource labels; investigate the existing Iggeret HaGra store classification. Do not start a parallel HF write while PR #200's [fourth publication](https://github.com/CrispStrobe/CrispFolio/actions/runs/52408417087) is pending. No new reader URL until actual readback receipt.


**OTZ-04/05/06 update (2026-12-29):** recovered the full fifth registry, all original 13 exact payloads and 88 revision-pinned pages; subsequently folded in 5 independently licensed CC BY-SA 4.0 replacement witnesses (Sefat Yeter partial 1–90, Ritva Haggadah commentary, Noam Elimelekh, Yahel Ohr, Mateh Efrayim partial). The expanded single batch is 18 variants (5 A, 13 B), 1,320,455 Hebrew-script words, 12,161,987 bytes, 19,775 locally verified reader passages and 201 revision-pinned Wikisource text pages; 17 acquisition unit tests passed. Four punctuation-only blocks omitted from the reader but retained in source; explicit unproofread OCR appendix withheld. [Draft PR #206](https://github.com/CrispStrobe/CrispFolio/pull/206) contains the full review, strict live-version importer, and receipt-gated single publisher. All 50 fourth-batch payloads also passed local packing (73,396 reader passages), plus a sequential catalogue merge dry run through the third, fourth and fifth batches (no collisions; no data lost). PR #200's publisher completed reader verification but failed safely at the HF merge on a concurrent exact TC source. Reconciled two identical editions (Degel Machaneh Ephraim, Shivchei HaBesht) by exact metadata and independent immutable HF byte readback; existing reader pins retained. Consolidate the remaining 48 rabbinic and 18 thought editions (66 new, 17,566,818 Hebrew-script words, 91,954 reader passages previously verified) into one leased job on #206. The preflight checks the live catalogue before staged download and under the publication lease; separate receipts follow whole-bundle readback. The old #200 job is superseded. Apply the six exact catalog rights-hold annotations without altering original payload hashes or historical licence claims. Neither batch is advertised as HF-published before actual immutable readback.

**OTZ-02/04/05, TC rights reconciliation:** [19 exact reader offers](tool/judaica_rights_holds.json) (13 direct, 6 HF-pinned) had PD labels and Wikisource source URLs. Withhold these offers from the generated reader pending edition-level reconciliation; this is a precaution, not a finding of infringement. Preserve original registries and historical HF receipt digests. The six old HF catalogue variants require a separate rights-status correction/independent replacement in the next leased catalogue publication, and prior immutable revisions remain historical. Obtain explicit edition-specific grants or exact independently sourced historical transcriptions; the new Tier B Iggeret HaGra alternative is ready pending verified publication. Five additional Tier B replacements are now staged in #206, not yet published. Remaining replacement discovery: Ben Ish Hai and Shev Shmateta need recursive chapter extraction (index pages are not text); Torat HaOlah (165 links), Biur Halacha (526), Par Echad (54) require page-level review; Beur HaGra explicitly cites Grimoar text, so retain rights hold; Tobit’s 2012 paratext needs edition-specific review. Keep Sefat Yeter and Mateh Efrayim partial. Do not silently restore held IDs or change prior digests.

Keep CI small. Consolidate publication into one job per batch and check the
published files against their receipts before enabling new downloads.

## Classical and Sanskrit witness acquisition

| ID | Priority / deliverable | Acceptance |
| --- | --- | --- |
| MTP-01 | P0: edition-level source discovery and deduplicated HF catalogue reconciliation. | Separate original, translation, reviser, edition, volume, source licence, territory, quality, existing/partial/missing/held status and immutable evidence. |
| MTP-02 | P0: missing Tier A Greek/Latin originals and historical translations. | Prioritize Plato's attributed works, Plutarch Moralia, Lysias, Herodotus and alternate philosophical translations; independent sources, checksums, completeness and exact reader pins. |
| MTP-03 | P1: eligible Tier B digital witnesses. | Preserve SA/NC/GPL restrictions and attribution; never vendor in Tier A, no licence inference from free access. |
| MTP-04 | P0: Sanskrit, Hindu, Buddhist and Jain philosophical witnesses. | Prioritize Upanisads and Sankara commentaries, Nagarjuna, Santideva, Brahma/Nyaya/Yoga sutras, Bhartrhari, Kalidasa. Support Unicode Devanagari, IAST, independent edition IDs, original references and parallel translations; no unsupported morphology claims. |
| MTP-05 | P1: canonical passage alignment across editions and languages. | Reuse current alignment tooling; exact reference matches, unmatched ranges, confidence and human review status; never call inferred matches gold. |
| MTP-06 | P1: translation switching, reading times, inline notes and comparison. | Preserve position using canonical anchors; compare independent licensed witnesses and source-specific notes, distinguish inferred alignment and unavailable passages, accessible native/web UI. |
| MTP-07 | P1: independent translation and multi-model verification. | Original-language input and existing cleared historical references only, independent verifier, sentence/term confidence and error reporting, explicit provider opt-in, offline path, no protected MTP translations for training or validation. |
| MTP-08 | P0: rights-held edition register and external links. | Record reasons and independently sourced alternatives; link protected modern editions without mirroring their content, audio or notes. |

Use free tiers and minimal CI. Work in small locally validated batches; do not overwrite concurrent HF catalogue updates. Upload only cleared payloads with hashes/attribution, then independently read back all bytes at the resulting revision and pin reader offers. Record partial acceptance honestly; do not declare feature parity or scholarly quality without tests and independent review.

- **MTP-01–08 · 29 December 2026** [PR #195](https://github.com/CrispStrobe/CrispFolio/pull/195) adds 93 HF-pinned reader editions. All 93 reader URLs returned matching SHA-256 digests. Tier A includes Macaulay’s Herodotus and 89 Ambuda texts. Three SARIT editions are optional Tier B. See [acquisition evidence](docs/MTP-SOURCE-REVIEW.md) and [discovery register](docs/MTP_DISCOVERY.md).
- Edition switching uses unique explicit addresses and labels chapter-level comparisons. Herodotus 7.35 lacks a separate Macaulay anchor and Greek 6.122 is absent. The 183 Yoga correspondences remain unreviewed. Continue scholarly review and assess model quality with two independently licensed models. Protected MTP material stays external.

### Follow-up on historical editions

- Acquire original-language Zwingli witnesses and complete German editions
  with independently verified rights. Keep early prints distinct from
  manuscript readings. Recheck access for ReM M340 and corpus XML.

- Keep the three partial Latin witnesses explicitly labelled in the reader.
- Compare the [nine pinned Spanish dialogues](docs/VN-SPANISH-WIKISOURCE.md) with print, starting with the two scan-page dialogues.

- **OTZ-04/05:** Consolidated PR #206 contains 66 nonduplicate editions after reconciling two already-published TorahCloud paths. Combined run 52462489780 stopped on a transient Wikisource fetch before upload; rate-limit and retry transport with immutable-revision verification. Keep pending, not reader-active, until verified receipt.

- **OTZ-04/07 recursive alternatives:** Four further independently licensed Hebrew Wikisource editions (Ben Ish Hai, Shev Shmateta, Par Echad and Torat HaOlah), 464 pinned leaves, 689,478 Hebrew-script words, 8,956 actual reader passages, staged Tier B. See [recursive review](docs/OTZAR_RECURSIVE.md). Publish only after the concurrent 66-edition Otzar bundle has completed; require full immutable readback and receiver pins. Do not reactivate held Sefaria witnesses.

- **OTZ-04/07 next section sources:** Hebrew Neubauer Tobit (13 source chapters) and Gorfinkle English Eight Chapters (8 chapters, introduction, foreword and distinct scholarly notes); 698 actual reader passages, direct Tier B Wikisource. Source selectors are pinned and checked, including host and layout. Publish as one leased batch with the additional exact legacy Hebrew Eight Chapters rights hold. Complete Biur Halacha leaf audit separately.

- **OTZ-04/07 Biur Halacha:** 526 source index links audited; 524 text-bearing simanim, 2 exact navigation-only placeholders excluded, 472,513 Hebrew-script words, 5,338 reader passages, Tier B CC BY-SA. Publish only after immutable readback and generate pinned reader row. [Coverage audit](docs/OTZAR_READER_COVERAGE.md) separates exact HF paths and generated direct readers; target unreconciled titles first and recheck rights per edition.

- **OTZ-04/05/06/07 commentary gap acquisition (2026-12-29):** [edition review](docs/OTZAR_COMMENTARY_GAPS.md) and [exact registry](tool/otzar_gap_editions.json) stage 165 Tier A independent Sefaria editions (99 PD, 66 CC BY 3.0), 3,951,734 Hebrew-script words and 33,495 validated reader passages. Source structure, edition licence, attribution, language, hash, and explicit base mappings are rechecked before a single leased publication. All 66 Lieberman commentary titles matched 20,904 explicit candidate addresses against 33 immutable existing base witnesses; no mismatches but not yet human-reviewed semantic alignment. Three selected witnesses withheld for unknown grant or conflicting metadata. Continue rights checks and independently sourced alternatives for remaining Halakhah, Talmud, Tanakh and Mishnah commentary families; treat exact-title gaps as candidates, not automatically absent works. Keep old pins, avoid parallel HF writers, and enable reader offers only after immutable readback.

- **OTZ-02/04 upstream rights follow-up:** [exact provenance audit](docs/OTZAR_UPSTREAM_RIGHTS.md) found 17 older HF variants with Torat Emet digital-licence discrepancies (8 archived A, 9 archived B; all individually checked), now digest-bound reader-held and their exact navigation links suppressed. Preserve historical pins and existing local copies; apply catalog rights-hold markers in the next leased HF commit and acquire independently cleared alternatives. A further 277 grouped direct Friedberg offers / 1,297 parts are review-pending; 39 family representative live versions confirmed source and PD label, but no broad direct-offer removal until edition-level grant reconciliation. No new acquisitions from disputed provenance without evidence. Direct CC BY-SA 4.0 Open Siddur Project Aramaic/English Megilat Antiokhos replacement source and exact JSON pin verified; implement separate reader extraction and row correspondence in next batch.
