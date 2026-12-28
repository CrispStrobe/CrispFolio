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
| Standard Ebooks Herodotus, G. C. Macaulay translation | Priority Tier A lead; verify 1890 edition and translator death, ingest all nine books independently from upstream plus source notices. |
| Standard Ebooks Plutarch Moralia | Candidate; reconcile existing Plutarch EEBO, Gutenberg and VN entries before import; verify translator and edition. |
| Perseus Lysias Greek (Lamb 1930) | Tier B lead: explicit CC BY-SA 4.0 markup; original Greek edition and embedded editorial material need scope review. English Lamb translation held pending territorial death-date review. |
| Indian classics: DCS | Official DCS site grants CC BY 3.0; downloadable data may have different CC BY 4.0 grant; audit exact per-source edition and release. Parse-layer and machine-reconstructed text are not proofread critical editions. |
| Ambuda direct exports | Per-TEI headers may grant CC0, including some Upaniṣads. Inspect each print edition and contributor/quality flags; do not infer CC0 for GRETIL-derived works. Use https://ambuda.org/texts/downloads/ header archive and source-specific provenance. |
| GRETIL | Per-file terms: NC-SA may qualify for Tier B; academic-only, reference-only, ND, missing terms withheld. |
| SARIT Aṣṭāvakragītā, 1971 edition | Held until scope and editorial rights checked. |
| SARIT Bhartṛhari Vākyapadīya, Rau 1977 | Held: header cites publisher copyright and licence for digital contribution; underlying rights unclear. |
| SARIT Nyāyasūtra/Nyāyabhāṣya | Held pending scope of 1997 edition and newer corrections. |
| SARIT Manusmṛti, Nāradasmṛti, Skandapurāṇa | Held pending component rights in modern critical editions, including apparatus and corrections. |
| MTP newly generated English, audio and explanatory notes | Withhold from both tiers, external-link only; request explicit written redistribution permission before reconsidering. |

No new corpus or project-specific protected text was copied from MTP. Further MTP-01–08 work: complete edition reconciliation, Tier A text batch, other Sanskrit sources, canonical alignment to historical translations, reader UI/SDK tests, and an independent translation-verification pipeline using cleared original-language inputs. 
