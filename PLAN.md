# Historical texts and scholarly reading

The first milestone is a reader who can move from Maimonides’ *Guide* to its five Hebrew commentaries, identify each edition, and check the evidence behind a proposed parallel. Build on the existing [historical corpus](docs/historical-arabic-hebrew-sources.md), [Arabic](docs/hq-arabic-etexts.md) and [Hebrew](docs/hq-hebrew-etexts.md) editions and the reader’s existing OCR and parallel-passage tools.

## Implementation checkpoint

- [OpenITI readings](docs/OPENITI_READINGS.md) already cover the *Fihrist*, *Bidāya*, *Muḫtaṣar*, *ʿUmda*, *Minhāǧ*, three works by Mullā Ṣadrā and three by al-Nābulusī in Tier B. Continue with distinct editions and missing traditions. The first extension adds nine law and philosophy downloads, including two Ǧaʿfarī texts.
- [Transmission](docs/TRANSMISSION.md) records seven direct Sefaria downloads and four groups of work-level commentary links. The seven Sefaria files use a verified HF mirror. OpenITI remains on demand at pinned upstream revisions. [Chapter coverage](docs/GUIDE_CHAPTERS.md) provides 726 candidates for review. Passage-level alignment remains open.
- The [inventory check](tool/test_historical_inventory.py) covers the original 147 records and reader indexes. Live catalog reconciliation and completeness checks across other collections remain open.
- The [offline research tools](tool/historical_reading.mjs) provide an experimental script view, Steinschneider OCR anchors and a holdout candidate list. Outstanding work includes scan checks, linguistic review, passage deduplication and benchmark scoring.

## First sprint

| ID | Deliverable | How to check it |
| --- | --- | --- |
| COR-01 | Generate inventory counts, distinguish editions from works and volumes, and flag drift between registries, documentation, reader pins and HF. | Detect a changed digest, a stale pin, a missing volume, a duplicate ID and an incorrect rights label. Retain the first 21 of 37 pointed Hebrew records. |
| COR-02 | Acquire edited Judaeo-Arabic originals and Hebrew translations. Start with Maimonides, Baḥya ibn Paqūda, Saadia, Judah Halevi and the Ibn Tibbon family. | Match version, language, script, translator, rights and source bytes. Check chapter navigation on real payloads. |
| COR-03 | Acquire structured fiqh across five schools and philosophical prose. | Track uncovered schools and volumes. Verify imports, variant identities and work-specific redistribution rights before release. |
| SCH-01 | Link the *Guide* to Efodi, Asher Crescas, Abarbanel, Shem Tov and Moses Narboni in both directions. | Check all six catalog IDs. Distinguish work-level links from verified chapter or passage anchors. Test introductions, gaps and differing chapter numbers. |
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

[PR #75](https://github.com/CrispStrobe/CrispFolio/pull/75) supplies 53 Arabic and 156 Latin TEI editions at the [verified HF revision](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/367369bf22532f512d5437ff9c759f08babc27b6). Prioritize the following work on those existing downloads. Keep their edition IDs, original wording, translator credits and Tier B restrictions intact.

| Priority | ID | Deliverable and acceptance criteria |
| --- | --- | --- |
| P0 | ALC-01 · SCH-04 | Group Arabic and Latin witnesses in the corpus browser and installed library. Check all 44 shared upstream stems, review translator-specific IDs individually and preserve distinct Latin translations. Test Ibn al-Hayṯam, al-Kindī, al-Ḫwārizmī and negative examples. A common work does not establish passage alignment. |
| P0 | ALC-02 · COR-01 | Make the published audit reproducible offline. Compare every reader field with the pinned audit, validate edition, language, licence, digest and path together, and test tampering and missing witnesses. Use the existing HF snapshot without republishing. |
| P1 | ALC-03 · DIA-01 | Report supplied Arabic marks by edition and by category, with explicit denominators. Review prose, verse and paratext separately. Preserve all original marks and exclude sparsely marked passages from fully vocalized evaluation. |
| P1 | ALC-04 · SCH-10 | Pilot chapter correspondence in Ibn Sīnā’s metaphysics and al-Fārābī’s enumeration of sciences. Cite edition IDs, printed pages and passage spans on both sides. Test gaps, reordered sections and one-to-many mappings before offering synchronized navigation. |
| P2 | ALC-05 · SCH-03 | Build a reviewed bilingual terminology index from those anchors. Include Arabic-script, transliterated and Latin forms, source contexts and attribution. Measure precision on held-out chapters before expanding. |

## Medieval Latin editions and manuscript witnesses (MED-24–33)

Start with [the e-text audit](docs/MEDIEVAL_ETEXTS.md) and [manuscript sources](docs/MEDIEVAL_SOURCES.md). Prioritise edited Latin, then human transcriptions. Preserve each edition, shelfmark, folio range, language, attribution and revision status. Count excerpts separately from complete works. Keep raw recognition and scans in their own collections.

### Acquisition and verification

| ID | Deliverable | How to check it |
| --- | --- | --- |
| MED-24 | Repair BLB Karlsruhe D̄ḡ 212 publication. Isolate optional Hus *Proice omnia ista* from BLB failures. | Require item-level rights and identity and both pinned hashes. Expose Bonaventure plain OCR only, retain ALTO coordinates in HF. Require the exact Zenodo grant, checksums and witnesses before adding Hus as critical TEI. |
| MED-25 | Recheck [16 LTA TEI files](tool/medieval_lta_rights_audit.json) for Tier B, beginning with Cusanus, Lombard, Abelard and Albert. Expand to the catalogue after the pilot. | Compare file licences, edition IDs, hashes and coverage. Identify partial volumes and duplicates. Exclude every NC file from store exports. |
| MED-26 | Preserve [LDLT](tool/medieval_priority_rights_audit.json) Gracilis I lectures 1–20 and eligible London diplomatic witnesses separately. | Verify each TEI header against repository terms. Show draft and review status per file. Hold conflicts, including Hedon, and avoid counting SCTA parallels twice. |
| MED-27 | Import [Faithful Transcriptions](https://lab.sbb.berlin/datensets-transkribathon/) CC0 excerpts, starting with Leipzig 687, 688, 758 and 762. | Validate XML, manuscript, languages and transcribed pages. Test folio links. Check image rights separately. |
| MED-28 | Audit existing [SCTA](https://scta.info/) offline-enabled works for immutable mirrors. Prioritise Plaoul, Auriol and Durandus. | Match work, redaction and witness IDs. Preserve paragraph IDs and source credit. Exclude download-disabled works, ND and unresolved grants. |
| MED-29 | Cross-reference [DRCS](https://drcs.zahnd.be/) with SCTA, library shelfmarks and IIIF. Prioritise Hugh of Saint-Cher, Klapwell, Arnold of Seehusen, Marchia, Meyronnes and Ripa. | Track lost, anonymous, unedited, partially edited and published works separately. Verify uncertain matches by incipit and folios. |
| MED-30 | Trace Eckhart, Tauler and Cusanus through [PiK](https://pik.ku.de/), Cod. Cus. 21 and 96, Aldobrandinus, Proclus, Eriugena and the Dionysian tradition. Locate Paris 1514 vol. II and sermon witnesses. | Separate authentic, attributed and reported readings. Cite marginalia by folio. Link only to ND Acta Cusana. |
| MED-31 | Build an article and edition register for SIEPM and AHDLMA, starting with Eckhart trial documents, Wisdom commentary, Klapwell and Hugh. Evaluate Richard Rufus, Gloss-e and the Index Thomisticus Treebank. | Record editor, publication, pages, original witness, grant and decision per item. Keep restricted resources as references. |

### Scholarly reading

- **MED-32** Extend parallel reading to manuscript, print and critical editions. Preserve TEI apparatus (app, lem, rdg, witness sigla), abbreviation and expansion, and IIIF folio and column links. Test omissions, additions and competing readings without injecting variants into the base text.
- **MED-33** Resolve liber, distinctio, quaestio, articulus and argumentum citations. Combine lemma concordances with quotation and paraphrase search. Test *esse*, *intellectus* and *unitas* across editions. Show side-by-side evidence and distinguish candidate parallels from documented dependence.

Tier A is store-safe. Tier B is opt-in and respects NC, SA and applicable copyleft obligations. Exclude ND, research-only and unclear grants from both. Use free tiers and local checks where available. Consolidate publication against the current HF parent, verify sizes, SHA-256 and catalogue receipts at the resulting revision, then pin new reader URLs while preserving old pins. Keep GitHub CI minimal and merge implementation after successful checks.

## Biblical editions and textual criticism (BIB, claimed 2026-12-26)

**Owner** — CrispFolio biblical study thread (Emmaus comparison), branch
`feature/biblical-evidence`. Coordinate overlapping changes here before
starting a second implementation. Baseline on main includes #70, #72 and #77.

| ID | Status and scope | Acceptance checks |
| --- | --- | --- |
| BIB-01 | Claimed · Link Greek variant hits to their source row and base reading. | Preserve source revision, STEP position, form, Strong number, morphology and explicit support in CLI/MCP evidence. Keep multiple alternatives apart and handle verses absent from the base. |
| BIB-02 | Claimed · Review TAGNT support and provide reproducible full-source checks. | Verify the two pinned files, reconcile variant counts and displaced sigla, test John 1.18 and Matthew 13.4, and keep alternative words out of base concordance counts. |
| BIB-03 | Claimed · Test verified publisher ZIP installation through the web reader. | Exercise picker cancellation, wrong edition, replacement protection and store-tier gating. Reuse the catalogue digest and attribution checks. |
| BIB-04 | Claimed · Audit missing biblical witnesses and commentary coverage. | Record rights per edition, actual book coverage, numbering and gaps. Revisit Turkish and Burmese only with new rights evidence. |
| BIB-05 | Claimed · Biblical reference dictionaries and topical lookup, branch `feature/biblical-dictionaries`. | Import Easton, Smith, Hitchcock, Hastings, Schaff and Nave separately. Check definition counts, credit and multiline subjects. Keep unassigned verse lists out of author evidence. |

[Biblical coverage audit](docs/BIBLICAL_COVERAGE.md) records the independent BIB-02 recount, BIB-04 apparatus-only passages and BIB-05 source checks.

This scope is limited to biblical packs and their study tools. SCH-01/02
and #79 own Guide links and Judaeo-Arabic, ALC and #80 own Arabic–Latin
relationships, MED-32/33 own medieval TEI and scholastic references.
Coordinate shared reader changes with those owners. Leave general SCH-09
classification, OCR, diacritics training and corpus publication to their
respective threads. Preserve both licence tiers. Keep tests offline by
default and use existing CI.

### Apocrypha and scholarly concordances (follow-up, 2026-12-27)

**Owner** — biblical study thread; branch `feature/biblical-apocrypha`.
BIB-01–04 merged in #81 and BIB-05 in #84; local offline replay verified both.
#90 owns the shared reader integration and #91 the Drey editions; keep their
files and branches intact. Start with independent acquisition/replay tooling.

| ID | Status and scope | Acceptance checks |
| --- | --- | --- |
| BIB-06 | Claimed · Online Critical Pseudepigrapha TEI acquisition and apparatus evidence. | Pin each edition, audit per-file rights and source credits; preserve readings, witnesses, lacunae and recensions, reject uncertain reuse. Replay offline. |
| BIB-07 | Claimed · Apocrypha catalogue and canon metadata. | Distinguish Jewish, Orthodox, Ethiopian and Christian traditions; deduplicate existing works while preserving distinct editions and reference schemes. |
| BIB-08 | Planned · Christian apocrypha, Nag Hammadi and historical translations. | Audit public-domain releases and modern licences separately; no scan-only material without unique value. |
| BIB-09 | Planned · Cross-corpus concordance and lexical links. | Keep edition, language, lemma confidence, KWIC, reference and variants distinct; build on existing concordance after #90. |
| BIB-10 | Planned · Hebrew–Greek lexical correspondences and LXX morphology. | Verify source/annotation rights and token alignment; count actual occurrences only. |
| BIB-11–15 | Planned · Manuscript transcriptions, ancient versions, syntax, lexica/commentaries, reception, historical concordances. | Prefer open structured e-texts; record exact licences and evidence, no speculative reconstructions as attested text. |

Tier A remains store-safe, Tier B opt-in (NC/SA/GPL eligible subject to obligations);
ND, research-only and unclear grants excluded. Publish only verified source packs,
compare HF parent and verify resulting digests before pinning. Reuse existing CI,
no duplicate jobs. Defer shared reader changes until coordination with #90.

## Aristotle scholarly reader parity (ARI, claimed 2026-12-27)

**Owner** — classical/medieval scholarly acquisition thread; branch
`feature/aristotle-scholarly-parity-20261227`. Work independently of the medieval
publication/PR #97, ALC and biblical evidence lanes; coordinate shared reader
changes before merging. See [the comparison and acceptance criteria](docs/ARISTOTLE_PARITY.md).

| ID | Status and scope | Acceptance checks |
| --- | --- | --- |
| ARI-01 | Implemented on feature branch · edition rights, provenance and existing metadata. | Keep old immutable URLs and payload hashes; De Plantis Tier B, Fuhrmann-derived Rhetorica ad Alexandrum Greek held until source-specific clearance. Correct four secondary translator edition labels. Reconcile HF catalogue rights metadata without duplicating text uploads. |
| ARI-02 | Claimed · Acquire additional licensed English/German translations and corrected text rows. | Audit 18 absent public-registry translation entries against all installed collections and individual editions, then obtain independent rights to text and alignment. Preserve old versions, author-attribution and non-Bekker reference schemes. Publish only verified eligible files, with exact hashes and immutable revisions. |
| ARI-03 | Initial implementation · Project Bekker anchors from word links and make source vs approximate visible. | Unicode-safe offsets, no clamped false positions, source milestones retained, uncertain projected captions labelled. Pilot CLI and reader; evaluate independently reviewed held-out hard cases against baseline and report exact, ±5 and ±10 words. |
| ARI-04 | Claimed · Match precise chapter boundaries, paragraph-level and synchronized scrolling across differently sized translations. | Sample Ethics VI.2, Politics, Rhetoric, reversed/omitted clauses and chapter starts mid-column. Only reviewed chapter starts are exact; scroll lock must not skip passages and must work on phone. |
| ARI-05 | Initial implementation · Lexicon by author, accent-sensitive queries and alphabet/frequency sorting; complete bilingual search. | Ensure author-scoped results count only that corpus and link to matching concordance. Greek lemma and English phrase AND/OR, proximity and exclusions across corresponding spans; compare per-chapter counts, measure paging latency. |
| ARI-06 | Planned · Morphology, dictionaries, phrases and word-level links at corpus scale. | Keep separate data grants: CC BY-SA LSJ in Tier B, independently cleared morphology and local aligner; distinguish supplied translation words from no-link and ambiguity. Cross-language links reusable for Plato, Homer, Latin and Arabic texts. |
| ARI-07 | Planned · Cross-reference and correction evidence. | Edition-aware citation export, source locations, report errors, show reviewed vs algorithmic placement and preserve corrections instead of overriding text. Support reception links to scholastic translations and commentaries under MED-32/33. |

Use free tiers and consolidated CI; no new publication until edition-specific
rights and hashes are checked, and no competing publication runs. Full parity
requires independent validation, not just implementing the controls.
