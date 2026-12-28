# MTP independent acquisition review · 2026-12-28

The Modern Translation Project's [source list](https://moderntranslationproject.com/sources/) is a discovery source, not a bulk-copy licence. Its [copyright notice](https://moderntranslationproject.com/copyright/) restricts its own 2026 translations, notes, audio and substantial republication. None of these are acquired. The project assesses US or Indian public-domain expiry; for global app distribution we check authors/translators, edition dates, digital rights and relevant local terms (including [§ 64](https://www.gesetze-im-internet.de/urhg/__64.html) and [§ 70](https://www.gesetze-im-internet.de/urhg/__70.html) UrhG). Link only to modern editions. 

## Batch b01

Three independent SARIT transcriptions: exact TEI headers grant CC BY-SA 3.0; original bytes preserved, Tier B only. Git blob hashes, SHA-256, byte sizes, XML parse, licence and paragraph counts were checked locally against source revision 1eac9ee0b055c8d11147edac4a75c76008ccc363. Not new translations or OCR. Registry: `tool/mtp_sarit_b01.json`. These are digital edition witnesses, not independently collated critical editions. In particular Bhoja manuscript identification remains incomplete and the Praśastapāda witness does not include the entire printed Śrīdhara commentary.

| Witness | TEI bytes | Paragraph elements | Source |
|---|---:|---:|---|
| Pātañjalayogaśāstra | 207531 | 597 | Āgāśe, 1904; SARIT/Philipp Maas |
| Padārthadharmasaṅgraha | 293273 | 415 | Dvivedin, 1895 reprint; SARIT/Tokunaga/Muroya/Wujastyk |
| Rājamārtaṇḍa | 292361 | 711 | Suryansu Ray's 2012 manuscript transcription; SARIT |

Publication must be additive, lease-protected and independently read back at exact HF revision; the reader-offer function fails closed until an immutable registry-matched receipt exists. Three local synthetic tests passed (tamper rejection, readback/restore, receipt and tier gate) plus all three full-file preparations. No Flutter run or reader catalogue pin yet.

## Structural alignment pilot (MTP-05)

Source IDs in Patañjali and Bhoja yield 175 exact unique reference candidates, 8 left-only, 12 right-only, 36 left unparsed and 3 right unparsed. No duplicate parsed keys. Compare only explicitly identified sūtra IDs; don't infer missing IDs or assume same-number passages necessarily have the same wording. `tool/mtp_sutra_refs.py` reproduces this from the exact pinned full-file witnesses. This is not multilingual lexical alignment or reviewed gold.

## Acquisition and withheld queue

| Independent source / edition | Status / next action |
|---|---|
| Standard Ebooks Herodotus, G. C. Macaulay translation | Tier A staged: 1890 translation, translator died 1915; 9 books, preface, endnotes, original archive and derived TEI with all source IDs. Publication and reader verification pending. |
| Standard Ebooks Plutarch Moralia | Candidate; reconcile existing Plutarch EEBO, Gutenberg and VN entries before import; verify translator and edition. |
| Perseus Lysias Greek (Lamb 1930) | Already in app's Perseus collection: all 34 original and 34 Lamb English variants; do not duplicate. Review territorial eligibility and preserve existing licences; English Lamb edition term requires review. |
| Indian classics: DCS | Official DCS site grants CC BY 3.0; downloadable data may have different CC BY 4.0 grant; audit exact per-source edition and release. Parse-layer and machine-reconstructed text are not proofread critical editions. |
| Ambuda direct exports | Per-TEI headers may grant CC0, including some Upaniṣads. Inspect each print edition and contributor/quality flags; do not infer CC0 for GRETIL-derived works. Use https://ambuda.org/texts/downloads/ header archive and source-specific provenance. |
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

All 14 selected original files (nine book XHTMLs, preface, endnotes, uncopyright, OPF, LICENSE) were individually read, checked against upstream Git blob hashes and hashed with SHA-256. Total original bytes 2,149,334. Deterministic stored ZIP 2,151,120 bytes and derived TEI 1,837,393 bytes. Reader TEI preserves all prose under whitespace normalization, explicit section numbers and all linked note contents (1,454 notes with no dangling, duplicated or unreferenced note IDs). Inline typography, link destinations and decorative separators are not reproduced in the TEI; exact original files in ZIP preserve these. Section anchor 7.35 is absent in upstream markup: preserve the entire prose and flag an unresolved reference; do not manufacture a boundary. 1,533 explicit canonical section IDs. No claim of independent critical-text collation. 

`tool/mtp_standard_ebooks.py` reproduces both variants from exact pins; `tool/publish_mtp_macaulay.py` stages and supports additive HF publication and independent readback. Five focused tests pass across MTP batches, and real-file stage/restore/catalogue readback verified locally. Macaulay publication has not been run: reuse a single existing HF publication opportunity after SARIT job completes, do not launch another starved runner just for the metadata. Reader pin remains absent. 
