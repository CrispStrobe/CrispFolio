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
| P1 | SCH-08 | Historical dictionaries with edition, lemma, sense, citation and licence; see the [2026-12-31 source audit](docs/SOURCES.md#dictionary-sources-audit-2026-12-31) and DICT-08–11 below. |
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

The complete v0.4.0 release is mirrored and hash-verified on HF (209 editions: 53 Arabic and 156 Latin across 165 works; see HISTORY). The four lanes above are the remaining editorial checks, not missing payloads.

## Dictionary intake (DICT-08–11)

Use the [dictionary source audit](docs/SOURCES.md#dictionary-sources-audit-2026-12-31) and [`tool/lexicon_sources_audit.json`](tool/lexicon_sources_audit.json) for rights evidence. Tier A is store-safe; Tier B is opt-in; ND, research-only and unclear grants are excluded. Preserve original bytes, source hashes, edition identity and attribution, publish packs only against the current HF parent, and verify read-back before pinning. DICT-01–07 and the Ramminger NLW, Autenrieth and Sophocles OCR intakes in DICT-11 are completed and recorded in [HISTORY](docs/HISTORY.md).

| Priority | ID | Deliverable and acceptance criteria |
| --- | --- | --- |
| P2 | DICT-08 | Extract selected public-domain scan lexica on Kaggle/Colab (not the Mac): Pape 1864 Greek–German; Wahrmund Arabic–German; Ingerslev Latin–German and Göttingen Georges 1870 German→Latin (obtain A–J); independent Sen 1841/Steingass 1892 scan transcription for Persian–English (do not copy DSAL CC BY-NC-ND data); Vullers Persian–Latin; Freytag Arabic–Latin; Gesenius/Buxtorf Hebrew–German/Latin; Zenker/Redhouse Turkish. Record PDM/PD evidence, segmentation, hashes and independent sample accuracy before import. |
| P2 | DICT-09 | Seek a cleared Persian→German source and review OMW Persian/Hebrew wordnet licences plus Wikidata Lexemes CC0 as multilingual lexical supplements; preserve direct sense IDs and avoid machine-translated glosses. |
| P1 | DICT-10 | Sample the imported Thayer machine extraction against the 1889 scans (including duplicate Strong entries such as G792), correct or withhold defective entries while retaining the `needs_review` layer and source pages, and record sample precision before treating it as verified reference text. |
| P1 | DICT-11 | Seek written clarification from UZH/Philipp Roelli of the “CC BY-SA 3.0, exclusively non-commercial” terms for the iaka Dictan files and Corpus Corporum self-transcribed texts; if confirmed, import only the cleared files as Tier B (Pape, Georges 1913, Graesse; Du Cange already held via CAMENA), keeping Gaffiot 2016 (CC BY-NC-ND 4.0) and all restricted third-party Corpus Corporum texts out. The local `tool/import_dictan.py` converter is ready for user-supplied private files. Seek a separately cleared structured transcription of Schütz's public-domain Thomas-Lexikon (Corpus Thomisticum's 2006 edition claims all rights reserved); audit the remaining Corpus Corporum partner projects (SourcEncyMe, CGL, PAL, noscemus, Peter King, Mirabile, Biblioteca Italiana, ALIM, Bullinger Digital, Richard Rufus) project by project before any intake. |

## Manuscript HTR training

- [ ] **Intake.** Pair full-resolution folio images or exact IIIF canvases with reviewed PAGE XML or ALTO XML. Record shelfmark, folio side, hand, image dimensions, reading order, link or hash, annotation revision, transcription rules and separate terms for images, annotations and weights. Validate region, line and baseline coordinates against the same image rendition. Catalogue entries provide leads and the individual releases supply the files and terms. [HTR-United catalogue](https://htr-united.github.io/catalog.html) · [Transkribus datasets](https://www.transkribus.org/datasets)
- [ ] **Evaluation.** Freeze whole folio blocks for same-hand testing and whole manuscripts or hands for transfer. Check shelfmarks, IIIF canvases and image fingerprints for overlap across training sets and pretrained model inventories. Keep page-level transcriptions, geometry-only annotations and automatic proposals in their own tracks. Score strict NFC and NFD CER on the same line crops, then test full-page omissions, split and merged lines, and reading order separately. Require under 10% strict CER on reviewed folios from each target hand before scaling.

| Target | Training and reference sources |
| --- | --- |
| Greek | EPARCHOS reports 120 scanned page images, 9,285 lines and 18,809 words from two hands in BL Add MS 6791 (c. 1500–1530), with PAGE region, line and word annotations. Use HPGTR’s Barocci images for added hands under the catalogue’s CC BY-NC-SA 3.0 terms. GreekHTR documents manually corrected readings and segmentation conventions for medieval minuscule. Obtain the actual paired releases and scan permissions before training with those files. Keep Dresden A. 151 as a transfer check and add further securely paired witnesses. [EPARCHOS](https://zenodo.org/records/4095301) · [HPGTR](https://github.com/vivianpl/HPGTR) · [GreekHTR](https://github.com/PatristicTextArchive/GreekHTR) · [Vienna Dresden data](https://github.com/HTR-School-Vienna/2023--byzantine-greek) |
| Arabic | Start with Agapet’s expert-corrected Christian Arabic PAGE data from Sinai Arabic 418 and 423 and BnF Arabe 76. Add metadata-selected manuscript subsets of OpenITI MAKHZAN (images and line ALTO, CC BY-NC-SA 4.0) and Muharaf-public (1,216 images with PAGE and JSON, Zenodo declares CC BY-NC-SA 2.0). TranscriboQuest 2024 Arabic has 153 diplomatic ALTO lines. The 2025 release is primarily annotated zones and lines and supplies a layout benchmark. Check RTL conventions and match the target hand before mixing subsets. [Agapet](https://zenodo.org/records/15473122) · [MAKHZAN](https://zenodo.org/records/19861912) · [Muharaf-public](https://zenodo.org/records/11492215) · [2024 Arabic](https://zenodo.org/records/13757996) · [2025 Arabic](https://zenodo.org/records/17107061) |
| Hebrew | Start with BiblIA’s 202 medieval manuscript images annotated in ALTO and Vienna’s PAGE transcriptions of the Sephardi *Mishneh Torah*, BL Or. 10037. BiblIA declares CC BY-NC-SA 4.0 and the Vienna repository declares CC BY-SA 4.0. Stratify Ashkenazi, Sephardi and Italian hands. Use MiDRASH’s automatic Geniza release to find fragments for independent review. Seek reusable image-aligned reviewed Tikkoun Sofrim exports before adding them to training. [BiblIA](https://zenodo.org/records/5167263) · [Vienna 2025 Hebrew](https://github.com/HTR-School-Vienna/2025-hebrew) · [MiDRASH](https://zenodo.org/records/17734473) · [Tikkoun Sofrim](https://dh-abstracts.library.virginia.edu/works/10087) |
| Latin | Use the CATMuS Medieval corpus for graphematic bookhands and the Latin/French documentary release with its underlying Alcar-HOME, e-NDP and chancery corpora for charters and registers. Audit HTRomance and Austrian National Library winter-school corpora for coverage and overlap with CATMuS. Keep abbreviated and expanded transcription policies explicit. [CATMuS dataset](https://huggingface.co/datasets/CATMuS/medieval) · [Latin and French documentary evaluation](https://zenodo.org/records/7401833) · [HTRomance ground truth](https://github.com/HTRomance-Project/medieval-latin) · [HTR Winter School](https://www.oeaw.ac.at/detail/news/discovering-the-power-of-ai-for-reading-medieval-manuscripts-htr-winter-school-2022) |
| Middle High German | Begin with the Middle High German subset of TranscriboQuest 2024 Medieval Literary, a mixed-language release of expert-transcribed images and ALTO. Consult the Vienna German manuscript projects for additional matched folios and transcription conventions, then reserve a separate German witness. Keep neighbouring German varieties and Latin-script sources identifiable in the manifests. CHURRO-DS groups Middle High German with adjacent varieties, so verify individual sources before using those page pairs. [CHURRO paper](https://arxiv.org/abs/2509.19768) · [TranscriboQuest 2024](https://zenodo.org/records/13757440) · [Vienna German manuscript work](https://www.oeaw.ac.at/detail/news/winter-school-of-htr-of-medieval-documents-2024-growth-and-vision-for-the-future) |

- [ ] **Training runs.** Use a separate layout pass for columns, glosses and marginalia. Keep original Unicode and diplomatic readings, record the normalization profile, and train separate heads or models when editorial conventions are incompatible. Compare PP-OCRv6 small and medium and a matched specialist on the frozen crops. Use CATMuS weights for Latin-script bookhands. Evaluate Party on full images with supplied line prompts. Use CHURRO-DS page-image and ordered-text pairs for page-level VLM experiments, checking source overlap and rights per collection. Compare single-hand fine-tuning with mixed-hand batches drawn from compatible transcription policies. Use Colab for GPU jobs and Kaggle for CPU jobs. [HTRMoPo model catalogue](https://htrmopo.inria.fr/catalog) · [PP-OCRv6](https://zenodo.org/records/21788410) · [CATMuS weights](https://zenodo.org/records/21488839) · [Party](https://zenodo.org/records/20642057) · [CHURRO-DS](https://huggingface.co/datasets/stanford-oval/churro-dataset)

The Colab follow-up shows why the split matters. After two epochs, Greek PP-OCRv6 medium went from 27.67% to 6.88% NFD CER on 228 EPARCHOS lines and from 41.62% to 52.42% on 61 Dresden lines. The base model's published training inventory includes EPARCHOS. On the provisional 57-line Munich reference, continuing small moved from 12.80% to 12.61% strict CER, while adapting medium moved from 12.93% to 14.41%. The next training batches should add independently reviewed difficult lines and additional hands.

## Medieval Latin editions and manuscript witnesses (MED-24–34)

Start with [the e-text audit](docs/MEDIEVAL_ETEXTS.md) and [manuscript sources](docs/MEDIEVAL_SOURCES.md). Prioritise edited Latin, then human transcriptions. Preserve each edition, shelfmark, folio range, language, attribution and revision status. Count excerpts separately from complete works. Keep raw recognition and scans in their own collections.

### Acquisition and verification

| ID | Deliverable | How to check it |
| --- | --- | --- |
| MED-24 | Recheck the 12 unpaired [Reichenau records](tool/medieval_followup_acquisition.json) for new downloads (237 of 249 paired records are pinned; the 12 still lack pairs as of 2026-12-30). | Require item-level rights and matching plain OCR and ALTO digests. Pin verified plain text in the reader and retain ALTO in the archive. |
| MED-25 | Extend the [LTA rights review](tool/medieval_lta_rights_audit.json) beyond the pilot. | Compare licences, edition IDs, hashes and coverage. Identify partial volumes and duplicates. Exclude NC files from store exports. |
| MED-26 | Recheck the seven withheld [London witnesses](tool/medieval_priority_rights_audit.json) when new rights evidence appears. | Reconcile each TEI header with the repository terms before inclusion. |
| MED-28 | Extend the SCTA review only to further offline-enabled works. Completed 2026-12-31: the seven remote `scta-research-reading` works (141 components, 9 language variants, zero held) were audited from live XML, pinned at `63167d63`, and added to the local reader (`scta.g.dart` 222 works); the four missing CC BY-NC-SA works were published at `e2b1e049`. | Preserve work, witness, paragraph and redaction IDs and source credit. Separate licences by component. Exclude full mixed-grant Plaoul files, download-disabled works, ND and unresolved grants. `guqs8x` is a 5-word placeholder and stays out of the reader index. |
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
| BIB-06 | Extend the 21-witness OCP pilot recorded in HISTORY to the remaining OCP editions and TEI apparatus. | Verify each witness and its licence before publishing. Retain lacunae and variant evidence and replay offline. |
| BIB-07 | Add tradition-specific canon classification to the apocrypha catalogue (the pilot labels are recorded in HISTORY). | Distinguish Jewish, Orthodox, Ethiopian and Christian traditions. Link duplicate works while retaining edition and reference distinctions. |
| BIB-08 | Planned · Christian apocrypha, Nag Hammadi and historical translations. | Audit public-domain releases and modern licences separately. no scan-only material without unique value. |
| BIB-09 | Expose the existing CLI/MCP cross-edition concordance (recorded in HISTORY) as reader lexical links. | Keep edition, language, lemma confidence, KWIC, reference and variants distinct. build on existing concordance after #90. |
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
| ARI-02 | Publish and pin the locally verified Peters 1893 conversion (657,155-byte XML, SHA-256 `ddb8168c…`) when write access is available. Verify the remote digest before pinning. | Deduplicate against existing editions and verify licence, source and digest. |
| ARI-03 | Obtain independent human reviews of projected Bekker positions across works; only an agent-reviewed single-work Categories pilot (10 of 24 exact) exists. | Report exact matches, distances within five and ten words, omissions and abstentions. |
| ARI-04 | Finish Isagoge coordinate reconciliation and continuous cross-edition scrolling; 45 works have verified chapter starts. | Reopen pinned packs and test unequal paragraph counts, missing passages and approximate projection labels. |
| ARI-05 | Complete bilingual lexicon search. | Test accent handling, author filters and stable frequency sorting. |
| ARI-06 | Extend morphology, phrase and word links. | Verify each annotation licence independently and preserve source offsets. |
| ARI-07 | Add a review step for corrections; edition-aware text and JSON exports are recorded in HISTORY. | Include the source location and distinguish proposed changes from confirmed readings. |

### Church history and law (biblical study follow-up, 2026-12-27)

Completed ECC-03, ECC-05, ECC-06 and ECC-07 are recorded in [HISTORY](docs/HISTORY.md).

- ECC-01 — Check Friedberg II and the promulgation bulls against the printed edition. Record uncertain readings, source columns and correction evidence.
- ECC-02 — Historical church narratives, creeds and councils. Check each Greek original and English, German and French translation separately. Exclude duplicate editions and incomplete witnesses from complete-work listings.
- ECC-03 follow-up — Papal encyclicals and the 1917 and 1983 codes. Distinguish the Corpus iuris canonici from both Codices. Require edition-level rights, version dates and historical labels. No automatic reuse of modern translations.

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
