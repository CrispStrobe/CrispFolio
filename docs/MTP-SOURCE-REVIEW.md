# MTP independent acquisition review · 2026-12-28

The Modern Translation Project's [source list](https://moderntranslationproject.com/sources/) is a discovery source, not a bulk-copy licence. Its [copyright notice](https://moderntranslationproject.com/copyright/) restricts its own 2026 translations, notes, audio and substantial republication. None of these are acquired. The project assesses US or Indian public-domain expiry; for global app distribution we check authors/translators, edition dates, digital rights and relevant local terms (including [§ 64](https://www.gesetze-im-internet.de/urhg/__64.html) and [§ 70](https://www.gesetze-im-internet.de/urhg/__70.html) UrhG). Link only to modern editions. 

## Batch b01

Three independent SARIT transcriptions: exact TEI headers grant CC BY-SA 3.0; original bytes preserved, Tier B only. Git blob hashes, SHA-256, byte sizes, XML parse, licence and paragraph counts were checked locally against source revision 1eac9ee0b055c8d11147edac4a75c76008ccc363. Not new translations or OCR. Registry: `tool/mtp_sarit_b01.json`. These are digital edition witnesses, not independently collated critical editions. In particular Bhoja manuscript identification remains incomplete and the Praśastapāda witness does not include the entire printed Śrīdhara commentary.

| Witness | TEI bytes | Paragraph elements | Source |
|---|---:|---:|---|
| Pātañjalayogaśāstra | 207531 | 597 | Āgāśe, 1904; SARIT/Philipp Maas |
| Padārthadharmasaṅgraha | 293273 | 415 | Dvivedin, 1895 reprint; SARIT/Tokunaga/Muroya/Wujastyk |
| Rājamārtaṇḍa | 292361 | 711 | Suryansu Ray's 2012 manuscript transcription; SARIT |

All three witnesses passed HF publication and independent readback. The reader verifies each file before import.

## Structural alignment pilot (MTP-05)

The [Johnston interpretation](https://www.gutenberg.org/ebooks/2526) adds English to the two Sanskrit editions. The [1912 work](https://openlibrary.org/works/OL42718381W/The_Yoga_sutras_of_Patanjali) is public domain. The [pinned 200,113-byte file](https://huggingface.co/datasets/cstr/crispfolio-sources/commit/267ff244c0629d16b4d8ab8b432556da15613fc5) retains the Project Gutenberg licence and credits. Its own [registry](../tool/spiritual_yoga.json) and revision receipt are independent of the earlier spiritual texts. The reader lists it under **Theology, letters and spiritual writings**. Download both Sanskrit editions from **Sanskrit philosophy and poetry · SARIT and Ancient Buddhist Texts** in the non-store build to switch among all three. Reimport older local SARIT packs to obtain the newly recovered references.

| Edition pair | Bidirectional sūtra matches |
|---|---:|
| Johnston and Patañjali with Bhāṣya | 195 |
| Johnston and Bhoja | 194 |
| Patañjali with Bhāṣya and Bhoja | 194 |

The English edition has four books of 51, 55, 55 and 34 numbered interpretations. The importer recognizes two missing full stops at 2.5 and 3.34. Introductory and explanatory paragraphs remain readable outside the switching index.

The Sanskrit audit uses printed labels to recover Patañjali 2.33 and Bhoja 1.48, 2.19, 2.30 and 2.49. Bhoja 1.18, 2.15 and 4.1 are explicitly marked segments ending commentary paragraphs. The importer splits them only when the segment identifier and trailing label agree. Bhoja lacks the independent sūtra 4.16 of the other editions. His 4.16–33 map to their 4.17–34, preserving both local citations. The final pair concerns kaivalya. All matches are structural and remain unreviewed as translations.

Run `python tool/mtp_sutra_refs.py CACHE report.json` with the two registered SARIT files under their original filenames. To exercise every switch and its reverse, set `FOLIO_YOGA_STAGE` to a mirror root with the three pinned payloads and run `dart test packages/folio_tools/test/edition_switch_test.dart`. The English edition is counted separately from the MTP catalogue below.

## Acquisition and withheld queue

| Independent source / edition | Status / next action |
|---|---|
| Standard Ebooks Herodotus, G. C. Macaulay | Published with the complete original archive and pinned TEI. |
| Standard Ebooks Plutarch Moralia | Candidate; reconcile existing Plutarch EEBO, Gutenberg and VN entries before import; verify translator and edition. |
| Perseus Lysias Greek (Lamb 1930) | Already in app's Perseus collection: all 34 original and 34 Lamb English variants; do not duplicate. Review territorial eligibility and preserve existing licences; English Lamb edition term requires review. |
| Indian classics: DCS | Official DCS site grants CC BY 3.0; downloadable data may have different CC BY 4.0 grant; audit exact per-source edition and release. Parse-layer and machine-reconstructed text are not proofread critical editions. |
| Ambuda direct exports | 108 CC0 texts verified per edition. See [Indic evidence](MTP-INDIC-REVIEW.md). |
| GRETIL | Per-file terms: NC-SA may qualify for Tier B; academic-only, reference-only, ND, missing terms withheld. |
| SARIT Aṣṭāvakragītā, 1971 edition | Held until scope and editorial rights checked. |
| SARIT Bhartṛhari Vākyapadīya, Rau 1977 | Held: header cites publisher copyright and licence for digital contribution; underlying rights unclear. |
| SARIT Nyāyasūtra/Nyāyabhāṣya | Held pending scope of 1997 edition and newer corrections. |
| SARIT Manusmṛti, Nāradasmṛti, Skandapurāṇa | Held pending component rights in modern critical editions, including apparatus and corrections. |
| MTP newly generated English, audio and explanatory notes | Withhold from both tiers, external-link only; request explicit written redistribution permission before reconsidering. |

No new corpus or project-specific protected text was copied from MTP. Further MTP-01–08 work: complete edition reconciliation, Tier A text batch, other Sanskrit sources, canonical alignment to historical translations, reader UI/SDK tests, and an independent translation-verification pipeline using cleared original-language inputs. 

## Reconciliation against actual reader catalogue

The HF mirror alone understates app coverage. The generated `perseus_greek.g.dart` at current main contains 1,612 edition rows. Grouping by canonical TLG work identifiers: Lysias 34 works / 68 variants (34 Greek, 34 English); Herodotus one work / Godley English and Greek; Plutarch 143 identifiers / 349 variants (195 English, 154 Greek); Plato 36 / 72 (36 Greek, 36 English); Xenophon 14 / 28; Lucian 71 / 227. These figures are reader index rows, not independent source clearance or complete downloaded bytes. Do not copy entire Perseus collections to HF to claim new reader content; reconcile genuinely distinct translations and editions, and audit existing digital licence labels. Aristotle Reader and Vetera Novis provide additional coverage beyond this index.

## Tier A batch b02: Herodotus (Macaulay)

The 1890 Macaulay translation was independently acquired from Standard Ebooks at `ace49670eda4360bc5b5fb0d4646a9c3830ed341`. Historical edition and translator death evidence: https://en.wikisource.org/wiki/Author:George_Campbell_Macaulay ; upstream licence: https://github.com/standardebooks/herodotus_histories_g-c-macaulay/blob/ace49670eda4360bc5b5fb0d4646a9c3830ed341/LICENSE.md. The ebook contributions are explicitly CC0; source translation predates 1931 and translator died 1915.

All 14 selected original files (nine book XHTMLs, preface, endnotes, uncopyright, OPF, LICENSE) were individually read, checked against upstream Git blob hashes and hashed with SHA-256. Total original bytes 2,149,334. Deterministic stored ZIP 2,151,120 bytes and derived TEI 1,837,393 bytes. Reader TEI preserves all prose under whitespace normalization, explicit section numbers and all linked note contents (1,454 notes with no dangling, duplicated or unreferenced note IDs). Inline typography, link destinations and decorative separators are not reproduced in the TEI; exact original files in ZIP preserve these. Section anchor 7.35 is absent in upstream markup: the archived XML retains the entire prose under 7.34. See the reader correction below. 1,533 explicit canonical section IDs. No claim of independent critical-text collation. 

Both variants passed full immutable HF readback. The reader offers only the TEI. The original archive is preserved for comparison.

### Herodotus reader comparison

The Macaulay reader separates 7.35 at Xerxes’ reaction after the storm has destroyed the bridges. Both [Godley Greek](https://github.com/PerseusDL/canonical-greekLit/blob/7d430e754771db61a4ae6dc3e79965bf937623e9/data/tlg0016/tlg001/tlg0016.tlg001.perseus-grc2.xml) and [Godley English](https://github.com/PerseusDL/canonical-greekLit/blob/7d430e754771db61a4ae6dc3e79965bf937623e9/data/tlg0016/tlg001/tlg0016.tlg001.perseus-eng2.xml) place the boundary here. Only the pinned Macaulay revision receives this reader division. Rebuild existing packs to see it. All 1,454 notes remain. The three proems (1.p1, 1.1.0, 1.1.pr) are separate from chapter 1.1.

The eight reviewed Greek → English differences are 6.11.3 → 4, 6.49.2 → 3, 6.58.3 → 6, 7.19.2 → 3, 7.37.3 → 4, 7.41.2 → 3, 7.67.2 → 3 and 7.83.2 → 3 within their respective chapters. Each pair was checked against the passage text. The 4,326 equal numbered addresses plus these eight and the proem cover 4,335 Greek passages. English 1.148.2, 6.122.1 and 6.122.2 have no separate Greek target. Macaulay has 1,534 chapters plus the proem, all linked to English and all except 6.122 linked to Greek. These are structural links.

The Godley English import keeps 4,004 TGN and Perseus gazetteer expansions as place annotations alongside the printed names. Another 301 occur inside notes, which retain their text. The original XML files and their licences are unchanged.

## Verified reader catalogue · 29 December 2026

All 115 pinned reader files (4,634,406 bytes) passed independent HTTP download and SHA-256 checks. The ZIP is a second archival variant of Herodotus, counted once in the reader.

| Edition | Reader texts | Immutable HF revision |
|---|---:|---|
| [Buddhacarita Sanskrit](MTP-INDIC-REVIEW.md#buddhacarita-in-sanskrit-and-english) | 1 | c648de6fdd6fa63c507e2b52744348be9e38d445 |
| Buddhacarita Cowell Sanskrit | 1 | bc01fb4f242c467aa68ea4058e2c6758a49e474b |
| Buddhacarita English | 1 | 658e8c03b2203e419b04701ad0507fa9aa4ccdfd |
| SARIT philosophy | 3 | 8bb0e6eccfe2a68d685b0c623ee83b7cc4b1011b |
| Macaulay | 1 | 53879f98fbbf37d88e2d05e9874eb2b66d1fc68d |
| Upaniṣads | 29 | 0e24372efd944a008410ffeed358d0c452dc7ca2 |
| Śaṅkara-attributed treatises | 21 | d3d6fa6ebf2779707c4b96eeeaff53f49f8de7d2 |
| Śrīveṅkaṭeśa hymns | 4 | 37c8fdab37b3beb9cdcf96ca503ab7744f151e6a |
| Śaṅkara-attributed hymns | 35 | 6bb7b1935052337db9e28b7200c195b949de8f9f |
| Additional Upaniṣads | 9 | 3141b87a16f4ced4cb097ee2f481775aef0644a3 |
| Additional Śaṅkara-attributed works | 10 | bb1eaf862a2ac6b7e3a633ce8a2b2d26bd3b23d7 |

Run `python -I tool/generate_works.py . mtp-classics-a mtp-sanskrit-a mtp-sanskrit-b` to reproduce the offers. Set `FOLIO_MTP_STAGE` to a local mirror root containing the original authors hierarchy to exercise full imports in `packages/folio_import/test/mtp_test.dart`. The app’s passage comparison requires both editions on the shelf. It displays each edition’s own notes and reading estimate. Missing matches do not redirect to adjacent passages.

### Upaniṣad extension

Nine [further CC0 texts](MTP-INDIC-REVIEW.md#additional-upaniṣads--29-december-2026) add 90,840 bytes. The two Upaniṣad batches restore 38 distinct witnesses. The ten further Śaṅkara-attributed texts add 228,953 bytes. The reader now offers 109 Tier A editions and six Tier B editions including three Buddhacarita witnesses. Each batch has its own immutable revision and registry digest.

### Attic orators and place annotations

The ten orators in the pinned Perseus collection have 162 paired works. The reader switched 9,935 Greek passages and 9,934 English passages back to their native addresses. A return from Lycurgus 119 includes the decree heading and the following paragraph together. These counts verify structural links only. Existing licensing and territorial reviews, including Lamb, still apply. No new copy is offered.

| Author | Works | Greek passages linked | English passages linked |
|---|---:|---:|---:|
| Aeschines | 3 | 640 | 640 |
| Andocides | 4 | 261 | 261 |
| Antiphon | 6 | 295 | 295 |
| Demosthenes | 63 | 4,465 | 4,465 |
| Dinarchus | 3 | 162 | 162 |
| Hyperides | 6 | 177 | 177 |
| Isaeus | 12 | 549 | 549 |
| Isocrates | 30 | 2,118 | 2,118 |
| Lycurgus | 1 | 152 | 151 |
| Lysias | 34 | 1,116 | 1,116 |

* In Andocides 1, 2 and 4, English rhetorical divisions prefix continuous section numbers. The 220 matches use the divisions and their actual endpoints.
* In the Panathenaicus (tlg0010.tlg021), Greek 268 corresponds to English 269 (abandoning the work because of age and illness). Greek 269 corresponds to English 269a (the listeners’ praise). A literal 269-to-269 switch would land on the wrong passage.
* Hyperides 1, 2 and 5 retain 24 numbered and lettered fragment readings under Greek heading references. The collected citations at the end of 5 correspond as a group. Greek 30 and frag_36 in Hyperides 3 remain unmatched.
* Lycurgus preserves the argument and sections 100, 107 and 119. Both parts of 119 must be present in order. Other headings and the separate numerals of Demosthenes’ Exordia stay outside the comparison.

To reproduce, place the 324 XML files from the pinned Perseus collection under one directory using their source filenames. Set `FOLIO_ORATORS_STAGE` to that directory and run `dart test packages/folio_tools/test/edition_switch_test.dart`. The Places panel in passage notes and comparison previews reads gazetteer annotations from rebuilt packs.

### Plutarch · paired Lives and Moralia

The existing Perseus catalogue contains 349 XML files under `tlg0007` at revision `7d430e754771db61a4ae6dc3e79965bf937623e9`. Of those, 348 belong to 142 works with at least one Greek and one English edition. The remaining Greek epitome on the Timaeus (`tlg135`) has no English counterpart in this collection. The 66 French Wikisource files at `418596adaf98666472e4ffce1ecfe0dd752ce095` all use paragraph labels such as p1, so their paragraph order does not establish section correspondence. This comparison adds no copies or licence changes.

| Direction | Before | After |
|---|---:|---:|
| Greek to English | 14,884 | 17,202 |
| English to Greek | 14,070 | 15,690 |
| Between editions in the same language | 4,362 | 5,872 |
| Total | 33,316 | 38,764 |

Each count represents a source passage with a reversible match in a particular target edition. A chapter opening several sections counts once in that direction. There are 279 edition pairs, including 215 Greek–English pairs. All 558 directions have matches. Of those, 133 gained coverage across 25 works and 72 previously had no matches. These checks do not certify translation accuracy.

* Keep Agis and Cleomenes distinct within work 051, and Tiberius and Caius within 052. Keep the letter in 082a, 082b, 084a and 084b. The Roman and Greek Questions have separate numbering.
* Use a heading address only in reviewed editions where the passage includes the reading itself. Goodwin's Spartan sayings group the sayings for each speaker. A standalone speaker heading in the other witnesses does not count as a saying. The eighth story of the Bravery of Women has the label V8 in Babbitt.
* In Solon, Greek 11.1 corresponds to English 11.11. In Demetrius, Greek 33.4 corresponds to English 33.5. In Camillus, English 6.3 covers Greek 6.3–4 and Greek 38.3 covers English 38.3–4. In the sayings of Pompey, Babbitt 89.14 includes the account of his death at 89.15 in both Greek witnesses. These combined readings require both consecutive passages in the divided edition.

To repeat the check, put the original XML files in a directory under their Perseus filenames, set `FOLIO_PLUTARCH_STAGE` to that directory, then run `dart test packages/folio_tools/test/edition_switch_test.dart`. The eight Plutarch groups can run separately with the test name filter on smaller machines.
