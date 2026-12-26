# Historical texts and scholarly reading

The first milestone is a reader who can move from Maimonides’ *Guide* to its five Hebrew commentaries, identify each edition, and check the evidence behind a proposed parallel. Build on the existing [historical corpus](docs/historical-arabic-hebrew-sources.md), [Arabic](docs/hq-arabic-etexts.md) and [Hebrew](docs/hq-hebrew-etexts.md) editions and the reader’s existing OCR and parallel-passage tools.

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
