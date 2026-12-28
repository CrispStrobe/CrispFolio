# Historical texts and scholarly reading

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
- **AR-LEX-06/08/12** Audit historical dictionaries per digital edition and
  preserve notices. Existing Arabic ChainBank CC BY 4.0 and Arabic Verb
  Statistics CC BY 4.0 are Tier A; old OMW and Wiktionary/Lane digitizations
  are Tier B. Arabic WordNet v4.1 now has a [pinned native converter with complete
  upstream notices](https://github.com/CrispStrobe/CrispNLP/commit/28960df5e18572c162fb8c0b857f6d4914db1838):
  184,238 senses, 120,630 synsets, 424,366 relation records; preserve both
  Princeton 3.0 and 3.1 notices, label AI-assisted definitions unreviewed.
  The Dart WN-LMF importer (`packages/folio_import/lib/src/wordnet.dart`) now
  preserves `Sense`/`Synset`/`LexicalEntry` IDs, valid Collaborative Interlingual
  Index (`ili`, ignoring placeholder `ili="in"`), lexicon/source/licence metadata,
  unreviewed AI-assisted definition flags, and multilingual cross-link labels in
  structured `wordnet` annotations. Compact data and publish a verified external
  pack before catalogue promotion. Qabas ND is excluded. No new duplicate
  source assets for the existing ChainBank. Distinguish translation language,
  sense, provenance and licence.
- **AR-LEX-07/11** Reuse concordance; return actual passages with edition,
  reference, genre, century and tier; `packages/folio_import/lib/src/tatoeba.dart`
  now parses detailed attributed exports (`sentences_detailed.csv` and
  `sentences_CC0.tsv`), preserves both source and translation sentence IDs,
  individual contributor credit and per-sentence licence in `tatoeba` annotations,
  and supports fail-closed licence and attribution filtering; pin an attributed
  EN-DE / AR export before promoting Arabic Tatoeba packs. Do not fabricate
  examples or date a sense based solely on a modern morphology dictionary.
- **AR-LEX-09/10/15** Check `tool/arabic_camelbert/README.md` before training
  or quantization: the frozen encoder adds 1/49 development correct and
  0/40 transfer correct versus its linear baseline; the all-feature transfer
  model gains 1/40. Existing experiment uses NC-SA OpenITI labels, not Tier A.
  Compare the current compact native model and deterministic candidates on
  a fresh reviewed licensed panel before promoting a new encoder. Audit
  training and teacher lineage separately; permit A-only new training.
- **AR-LEX-13/14/16** Reuse shared transliteration, diacritics and reader
  learning UI. Preserve original spelling, DMG display and ambiguity;
  practice only explicitly evidenced or reference-validated forms.
  Generalize lexical queries to Greek, Hebrew, Latin and Persian rather
  than creating a second Arabic-only dictionary engine.

- **AR-LEX-17** Connect the [CRLEX2 reader](packages/folio_core/lib/src/compact_lexical_pack.dart)
  to local file storage and the existing word inspector. Verify the digest,
  revision, licence and source notices before enabling a pack. Test missing
  and truncated reads, cancellation on selection changes, distinct senses,
  and exact and conservative form searches on real Arabic entries.
  Compare cold memory with the native dictionary on a phone. Keep the packs
  external and measure accuracy on independently reviewed words.

- **AR-LEX-19** Integrate explicit installation and removal in Downloads.
  Verify the immutable browser file before serving paged results to the
  existing word inspector. Show each source separately. Exercise missing
  notices, interrupted installs, storage limits and offline reopening.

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
| P0 | SCH-03 | Evidence-backed terminology concordance across Arabic, Judaeo-Arabic, Hebrew, Greek and Latin implemented in `packages/folio_core/lib/src/term_concordance.dart` (pilots العقل الفعّال, אלעקל אלפעאל, השכל הפועל, νοῦς ποιητικός, intellectus agens with real pack attestation extraction, attribution, confidence and review status; UI browser remains). |
| P0 | SCH-04 | Stable author, work, translation and edition IDs with script and title variants. |
| P1 | SCH-05 | Citation and quotation candidates with source spans, review status and precision on held-out examples. |
| P1 | SCH-06 | Reconcile manuscript shelfmarks and printed references, retaining conflicting identifications. |
| P1 | SCH-07 | Page-synchronized diplomatic and normalized text with reversible offsets to ALTO or scan regions. |
| P1 | SCH-08 | Historical dictionaries with edition, lemma, sense, citation and licence. |
| P2 | SCH-09 | Variant classification (omission, addition, substitution, orthography, expansion, correction, lacuna, unclear) implemented in `packages/folio_core/lib/src/manuscript_apparatus.dart`; transposition detection and UI filters remain. |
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
| MED-36 | BLB [Reichenau ground-truth excerpts](https://zenodo.org/records/11046062): six text-only payloads published and SHA-256 verified; 2,207 page excerpts / 125,328 lines in three separately pinned Tier B reader partitions. | Run `python tool/verify_reichenau_ground_truth.py <download-directory>` against the six files in [HF revision 3337cd0](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/3337cd0b839c113415574d74e00b3faf8e927a68); verify PAGE/TEI identity and reader references. No images, no complete-work or held-out evaluation claims. |
| MED-25 | [LTA expansion audit](tool/medieval_lta_expansion_audit.json): 52 downloaded editions individually reviewed; 49 Tier B editions published and independently SHA-256 verified at [HF dd6397e](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/dd6397e09e3e786c2adbfc58b77abeaab9578ba2); 3 upstream-rights holds. | Reader pinned to verified immutable receipt; all 49 local reader imports passed. Preserve automatic lemma status and analytical-edition limitations; identify remaining works and keep NC out of store exports. |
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

Priority continuation (2026-12-28): 13 already indexed SCTA texts reviewed for immutable pins, four additional explicitly licensed works/extracts (Peter of Candia, John of Jandun, Bullinger, Gerhard), 55 further Graz correspondence TEI letters; 72 published, independently verified text-only payloads. See the [component-specific audit](docs/AUTHOR_EXPANSION.md#priority-scta-and-graz-expansion-med-3744-staged-2026-12-28) and `tool/scta_priority_audit.json`. [One successful publication job](https://github.com/CrispStrobe/CrispFolio/actions/runs/52405241179), immutable HF revision `7c6b2b889cd2d4875f7d4b0e86344f02fd663d76`, independent checksum read-back and reader pins. Hold conflicting/missing grants, metadata-only letters, and unmatched draft components. Continue remaining original-language Scotus/Ockham, Chartres, mystical texts, Hammer monographs and original Reformation confessions via independent edition-specific grants; no automatic ingestion of Reformed Confessions in Parallel.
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
| ARI-04 | Independent panes and scroll-end lock implemented; reconcile Isagoge, extend reviewed pairs, benchmark physical phone/tablet and continuous synchronization. | Keep each edition’s references and label estimated positions. Follow the [chapter checks](docs/ARISTOTLE_EDITIONS.md#chapter-anchored-parallel-reading-nicomachean-ethics). |
| ARI-05 | Pair-scoped bilingual concordance and multi-pair author-filter core implemented; extend search UI to installed library and pre-index large works. | Folded form/lemma lookup, distinct doubtful counts, exact attestations; test author filters and stable frequency sorting. |
| ARI-06 | Bounded statistical/model sentence suggestions and digest-guarded local cache implemented; independently evaluate semantic and word alignment in Greek/English, Latin/English, Arabic/English and further pairs. | Annotate omissions, false links, confidence calibration and both directions; verify annotation licences and preserve source offsets. |
| ARI-07 | Comparative TEI preserves distinct edition-local refs and estimated links; validate against TEI schema and extend correction review and secondary apparatus exports. | Keep estimated rows out of verified TMX translation units. Include the source location and distinguish proposed changes from confirmed readings. |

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

- **VN-05–08 first batch:** [licensing and inventory](docs/VETERA-LICENSING.md): 360 live works, 694 language entries, 29 individually reviewed and locally validated witnesses (28 Tier A, one Tier B; 31.2 MB). Initial run 52383042753 was cancelled before starting; direct HF write was denied. Republish through the dedicated VN-only concurrency group. No new reader URL until independent HF verification. 266 candidates remain, alongside rights holds, denied and incomplete entries; continue in bounded batches.
- **VN-10 structural pilot:** 25 pairs with 2,998 matching ordered IDs verified against original HF SHA-256 receipts; 23 structurally complete and two partial; no lexical accuracy claim. VN-09 independent Greek source review rejects unproven SA-to-A promotion. VN-11 Deane Proslogium pilot: one normalized word edit across 1,356 words in four independent samples; more independent permissible witnesses and linguistic review required.

- **VN-05–07/10 continuation:** first release (29/31.2 MB) published and SHA-256 read back at HF `52eae6068369245d9cabd7db4c1f30bf5e4bfa2b`, run `52385054410`. Independent remote Git object IDs and sizes match all 29 payloads, the release audit and 23 existing originals. Reader index has 52 pinned offers (48 Tier A, four Tier B), including 23 section views of existing originals, with unchanged licences. Batch two: seven locally cleared Tier A witnesses (9,279,834 bytes; 682 source sections), including Ritzenfeld Proclus Greek, William de la Mare Latin, four Ferrariensis Spanish volumes and Bernard Portuguese. Five translations match all 510 original sections. Job `52387525697` queued; no offers until publication/readback. One Frassen metadata conflict, two Portuguese attribution holds and one new access denial; 255 not-yet-inspected entries. Independent verifier, immutable multi-batch catalogue restore and multilingual section importer; 19 focused Python tests and three Dart tests passed; all 64 actual witnesses imported, 7,612 passages/10,188,544 tokens and exact source section IDs.

- **VN-03/08/09/11 independent witness lane (claimed 2026-12-28):** page-checked Creuzer 1822 selected Greek propositions from Wroot Press's explicit per-witness export; review Volkmann 1883 and other direct historical transcriptions separately, with First1K-derived items retaining SA. Acquire Thomas Taylor historical English witnesses from Plato Scroll (Elements, Timaeus, Alcibiades and the already scoped Cratylus extract), distinguishing complete, excerpt and uncertain edition identity. Verify exact source and payload hashes, preserve locators and notes, match proposition IDs only where the numbering is attested, and publish via one small HF job. No VN draft translation as reference gold. Audit existing Dodds Elements payload: header states propositions 1–65, structure contains 211; hold unconfirmed 66–211 from further reuse and request precise rights evidence. Scope does not overlap the 29-witness VN-05–08 publication batch.

- **VN-03/04/08/09/10/11 independent reader, 2026-12-29.** [Seven Tier A witnesses](docs/NEOPLATONIC-WITNESSES.md) published in [one job](https://github.com/CrispStrobe/CrispFolio/actions/runs/52386386285) and independently read back at HF `6a0e6c7bdb36030f42cd098a82f91a151082cdf1`. Pinned the exact TEI, audit, catalogue and manifest after checking all 3,431,274 bytes. Reader import covers 4,740 passages and 564,120 tokens. Navigation covers 13 Greek/English and eight Arabic/Latin propositions, eight primary and seven comparative reception references, 187 provisional Cratylus correspondence groups and 41 Timaeus commentary anchors in both Plato editions. Store builds omit the share-alike English Plato target. Historical Taylor retains both 75 labels. [Creuzer print review](docs/CREUZER-VARIANTS.md) identified missing endings of propositions 12, 57 and 171 across 20 pages. Separate AI-assisted notes preserve 153 words from pp. 22, 92 and 256 pending human review. Keep both legacy VN holds. The 13 selected proof boundaries have been checked. Full internal collation remains open.

- **VN-04/10/12, 2026-12-29.** [Michael on Ethics V](docs/VETERA_NOVIS_COMMENTARIES.md#michael-of-ephesus-on-ethics-v) now links 76 First1K lemma paragraphs to both Aristotle columns in the open build. All 13 VN starts have been checked, including two cross-line boundaries. The independent Humanitext Greek and AI English remain link-only pending an authorized export. The Cratylus audit records 199 of 228 Greek and 270 of 273 Taylor body paragraphs, with omissions, repetitions and transpositions explicit. These provisional groups need human review before use as evaluation data.

- **VN-12** Review the [withheld editions](docs/VN-WITHHELD-EDITIONS.md)
  against independent sources. Keep rights holds separate from incomplete
  exports and exclude unverified supplementary text.
- Check all 18 witnesses in [the third publication](https://github.com/CrispStrobe/CrispFolio/actions/runs/52402260579)
  against the new receipt. Preserve edition and partial coverage labels and
  review the 463 structural links before suggesting translations.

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

Use [TorahCloud Books](https://torahcloud.org/books) as a discovery reference, not a bulk text source. The live catalogue has 81 shelf entries (12 Chassidut, 17 Midrash, 4 Halakhah, 14 Jewish Thought, 11 Kabbalah, 6 Mishnah orders, 11 Musar, 6 Bavli orders); the orders are groups, not individual tractates. The [21 December 2026 licensing notice](https://torahcloud.org/license) distinguishes PD classical originals, unmodified upstream editions under their original terms, and TorahCloud's own AI-assisted translations, compiled edition, alignments, repairs and catalogues (CC BY-NC-SA 4.0). It prohibits bulk scraping of bundled assets and model training on TorahCloud content. Do not fetch or mirror those assets, import its alignments, or use its translations/catalogues for training. Treat original project material as link-only until explicit permission for the intended separate non-commercial distribution and acquisition method; never vendor it in Tier A. Do not copy its proprietary software or design.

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

- TC-04/05/06/08 follow-up (2026-12-29). Check the official ChabadText offline archive separately from the live site. Acquire Dicta’s Panim Yafot (Genesis) and five Siftei Kohen volumes as explicitly labelled OCR and generated niqqud through the optional OTZ-03 reader. Check each release against current HF and GitHub work. Add conservative bidirectional reference navigation in the reader, including Kaufmann–Romm lexical candidates, tractate references, and a passage-level review of the 17 Alnakawa and Rosanes overlaps. Suppress unsupported matches and retain the existing immutable receipts.
- Review the eight remaining holds and validate the 1,764 lexical candidates
  against passage meaning. Preserve repeated labels in the Kaufmann text.

## Corpus-based learning and vocabulary

The [learning guide](docs/LEARNING.md) covers review semantics, attribution,
licence checks and reproducible measurements. Keep private progress local.

| Lane | Implemented and exercised | Remaining verification |
| --- | --- | --- |
| LEARN-01 | Single-edition book, chapter, range and overlapping reference selections. Author and multi-edition selection, saved words, filtering, TSV enrolment. | Broaden author authority matching beyond exact named authors. |
| LEARN-02 | WordUniverse ease adaptation, distinct UTC days, lapse retry and clock guards. [Anki bridge](docs/LEARNING-ANKI.md) for private recognition or production schedules, tested with Anki 26.11. | Test GUI import on more Anki releases. FSRS state and review histories stay in Anki. |
| LEARN-03 | Ranked book and section coverage, next words, exact lexical overlap. Full SBLGNT measurement with peak RSS in the guide. | Measure retention and latency on memory-constrained devices. |
| LEARN-04 | Reader and interlinear overlays follow each learner. Selection and word details remain available. | Manual VoiceOver and TalkBack checks with text selection and parallel columns. |
| LEARN-05 | 22 cited links for Greek, Latin, Hebrew and Arabic. Explicit sense IDs, source root families and private notes remain independent. | Expand reviewed coverage and acquire independent sense mappings. No automatic transfer from spelling alone. |
| LEARN-06 | Source cloze, inflection, selected Greek and Latin principal parts, syntax from dependencies and explicit subject references. Reject competing answers for a form slot. | Extend curated grammar sequences and validate pedagogical quality. |
| LEARN-07 | [Local speech](docs/LEARNING-SPEECH.md) on Android, web, Apple runners and optional Linux system voice. | Apple build and offline handset playback, backgrounding and voice changes. No historical recording claims. |
| LEARN-08 | Moss, GLTP and Dodson edition registers, checksum enforcement and round-trip tests. See [source status](docs/LEARNING.md#source-and-rights-register-learn-08) for publication and holds. | Check Moss impression and appendix, Souter 1916 transcription and Blass tables. Hold Nunn and Metzger pending appropriate rights. |
| LEARN-09 | Named profiles with per-learner review settings, overlay, lists and notes. Local profile reload and corrupt index isolation, next due time and shared CLI/MCP schedule. | Verify real IndexedDB and device restart, interrupted study sessions and large-profile switching. |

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

- **OTZ-04/07 third acquisition (2026-12-29):** stage 106 exact Wikisource page revisions for *Riqmah*, *Mikhlol* and an explicitly partial *Shorashim* (all Tier B), plus the pinned public-domain Falaquera HF mirror (Tier A; existing direct reader retained). 3,721 new reader passages verified; source attribution and normalized-text hashes preserved. Gersonides Leipzig 1866 already present. Remaining holds recorded in the [source register](tool/otzar_alternative_sources.json); [batch audit](docs/OTZAR_ALTERNATIVES.md). [Single publication run](https://github.com/CrispStrobe/CrispFolio/actions/runs/52406354439) succeeded; all 10 files independently read back at HF revision `385334de6b332615478680f612e646b3e42aa78a`; previous 133 variants remain pinned.

**OTZ-05 fourth acquisition claim (2026-12-29):** 61 historical responsa, Musar and early Hasidism titles, 77 Hebrew version records reviewed against live Sefaria licence/index metadata; 55 dated PD candidates for exact-payload validation, 15 unknown rights held, one conflicting Wikisource PD/SA label held, remaining version issues recorded. Preserve all earlier immutable receipts; correct four earlier explicitly OCR-labelled Sefaria witnesses in reader/catalogue metadata without changing their text hashes. One narrow publication job only after local reader validation.

**OTZ-04/05 fifth acquisition claim (2026-12-29):** reconcile all original-language edition records under the Otzar Jewish Thought, Kabbalah, Musar and Reference categories against the latest exact HF paths and pending TC/OTZ registries. Explicit version/translation licence and author/attribution review before payload acquisition; distinguish held audit URLs from actually staged sources; pursue Tier B alternatives for withheld historical texts. Prioritize edited text over OCR; do not start a parallel HF write while OTZ batch four is pending.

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

- **VN-08/12 active HF exposure review:** Both already reader-withheld Proclus raw paths and their variant/manifest rows confirmed active at HF 5b80c02da41c3074e8b9d6c62952dbba4d87b460. Exact object IDs, sizes and paths recorded in tool/vn_legacy_exposure.json. Guard original and paired acquisition, catalogue rebuild and new section-view publication against held identities. Targeted atomic current-branch quarantine script python tool/vn_legacy_holds.py --publish verifies exact known byte digests, checks parent commit, removes only held raw/source/variant/manifest paths (preserving sources with other variants) and independently reads back active results. Run in next VN job using existing HF secret; no history rewrite or extra CI now. No claim that current active exposure has been removed.

AR-LEX-19 final desktop download receipt: both real `folio get` source installs from the pinned HF dataset passed; all 13 downloaded files byte-for-byte identical to independent stage. Verified offline `استغفر` (one ChainBank lemma) and `عقل` (seven WordNet senses) from installed copies. Six additional reading-command/dictionary regression tests passed locally. [Source and usage audit](docs/ARABIC-LEXICAL-SOURCES.md) records exact terms, pins and next GUI work.

**MTP pilot checkpoint (2026-12-28):** Draft [PR #195](https://github.com/CrispStrobe/CrispFolio/pull/195) contains independent SARIT b01 (3 original Sanskrit TEI files, 793,165 bytes, CC BY-SA 3.0 Tier B) and Standard Ebooks Macaulay Herodotus b02 (all 9 books, preface, 1,454 linked notes, 1,533 explicit canonical section anchors; 7.35 absent as a source anchor; original archive and 1,837,393-byte derived TEI, CC0/historical PD Tier A). Full Git-blob and SHA-256 checks, local XML/text/notes coverage and staged catalogue readback; five focused unit tests pass. SARIT source-ID correspondence audit yields 175 unreviewed exact candidates, with unmatched/no-ID cases preserved. Reader catalogue comparison found existing Perseus Lysias 34 Greek + 34 English, Herodotus Greek/Godley English and 349 Plutarch variants; do not duplicate them. No protected MTP texts copied. Direct HF write rejected (payload limit); one bounded [SARIT publication run](https://github.com/CrispStrobe/CrispFolio/actions/runs/52403945199) queued; verify actual immutable revision and then publish Macaulay in the next consolidated job. Both reader-offer generators fail closed until receipt. Broad CI deferred while draft. Remaining: full edition-level comparison, more Tier A/B acquisitions (especially Upanisads/Sankara, Buddhist and Jain sources), reviewed multilingual alignments, reader integration/UI/SDK tests, independent model verification and linked rights-held register updates. Do not mark lanes done.

### AR-LEX-20 · Arabic dictionary in the reader (2026-12-29, in progress)

- Extend the existing lookup and word detail screens and the Library download controls. Keep the two reviewed sources separate. Show exact and folded matches, paginated root families, unreviewed definitions, direct maṣdar candidates, and cited passages from installed texts. Add attributed Tatoeba Arabic pairs where the export and licence evidence permit.
- Build a versioned external table of generated forms from the verified Camel Morph proofing database and matching ChainBank entries. Keep alternatives and explicit gaps, provide reverse lookup, retain both sets of notices, and preserve desktop compatibility with the first release. No network during lookup.
- Test local and browser storage, interruption, cancellation, offline reopen, changed selections, rights gates, narrow layouts and app localization. Qualify handset performance separately. Publish new data only after validating the exact output. Recheck concurrent changes before integrating.


### Follow-up on historical editions

- Acquire original-language Zwingli witnesses and complete German editions
  with independently verified rights. Keep early prints distinct from
  manuscript readings. Recheck access for ReM M340 and corpus XML.

- **VN-05–08/10 batch four (2026-12-29):** 28 further English candidates inspected, nine individually approved Tier A working translations (seven CC BY, two CC0; 3,528,420 bytes, 387 ordered exact section IDs against older independently read Latin receipts), 19 withheld due to missing bibliography/attribution, undefined base or modern edition components. Includes Alan of Lille, Albertus Magnus, Aquinas historic Leonine Aristotle commentaries and Parma Liber de causis commentary; no new lexical gold. Six additional base-edition review holds (d'Alverny 1965, two unknown-provenance Latin originals, Gauthier 1969/1984/1985): do not create new reader companions or derived translation offers before source rights are proven. Earlier originals require separate review, not a finding of infringement. 197 English candidates remain. Prepare one serialized HF job including the precise old Proclus quarantine, B04 and independent Spanish release.
- **VN-12 independent Spanish Plato (2026-12-29):** All nine previously withheld VN Spanish dialogue editions have separate Spanish Wikisource witnesses staged, Tier B CC BY-SA 4.0; historical Azcárate 1871–72, death 1886. Seven standalone revision-pinned pages; Eutifrón and Critón are 57 proofread (not validated) scan-page transcriptions, with exact component revision hashes, historical Argumento and source notes retained. Digital printed-edition comparator reference-token coverage 99.58–100%; comparator text not included in payload, same source lineage possible, no independent gold. One malformed Eutifrón speaker markup normalized, Clitofón header year corrected to documented vol XI 1872. TEI output and provenance pins in tool/vn_spanish_works.json. New Tier B reader offer gated on independent immutable HF readback; use the existing shared VN publication job, not extra CI.
- Keep the three partial Latin witnesses explicitly labelled in the reader.
- Verify the independent Spanish translations against a published receipt before enabling downloads.
