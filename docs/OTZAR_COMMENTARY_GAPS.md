# Otzar commentary acquisition — 29 December 2026

Otzar/SeferFit is discovery only. No SeferFit catalogue or text is copied. The exact-title inventory was reconciled with independently published Sefaria export paths, the HF catalogue, and pending edition registries. 1,050 title identifiers lacked an exact active source path (not necessarily an absent work; alternate witnesses may already exist). Largest categories: Halakhah 328, Talmud 292, Tanakh 133, Tosefta 127, Mishnah 101. Prioritize edited text over OCR/scan volume.

## Reviewed edition batch

| Family | Edition | Accepted | Licence | Hebrew-script words | Reader passages |
|---|---|---:|---|---:|---:|
| Abarbanel on Torah | Warsaw, 1862 | 1 | PD | 1,093,397 | 3,512 |
| Piskei Tosafot | Vilna edition | 37 | PD | 110,057 | 6,069 |
| Petach Einayim | Jerusalem, 1959 | 61 | PD | 483,148 | 3,010 |
| Brief Commentary (Saul Lieberman) | JTS 2001 | 33 | CC BY 3.0 | 110,573 | 6,247 |
| Tosefta Kifshutah (Saul Lieberman) | JTS 2001 | 33 | CC BY 3.0 | 2,154,559 | 14,657 |
| **Total** | | **165** | **Tier A** | **3,951,734** | **33,495** |

99 public-domain and 66 CC BY 3.0 witnesses. Each official live version grant is checked against the exact export label, source URL, language and author topics; generic CC-BY resolves to 3.0 per the pinned Sefaria license map (not an author-death inference). Source edition checks retain attribution, hashes, source version, official index structure and base mapping. Payload total 36,582,651 bytes. No explicit OCR provenance accepted; text quality and scholarly completeness are not independently proofread. Only 111 Hebrew-script words bear vowel marks. Piskei Tosafot authored anonymously; their own numbered comment addresses are **not** Vilna daf-line links. Abarbanel complex named book/introduction structure remains intact.

All 165 actual reader packs constructed with exact digest and Tier A check; every Hebrew-bearing address survives, all 33,495 nonempty segments correspond to reader passages. The registry records actual pack passage counts. The 34 Otzar Python tests and full catalogue merge dry-run passed locally.

## Explicit many-to-one commentary address audit

The 33 Lieberman base Tosefta payloads at HF revision `814be38be344f3dd50b5c589ea5f90740e915a71` each matched their catalogued digest and size. For each of the 66 commentary titles, the source index declared the exact corresponding base title and `many_to_one` mapping. All 20,904 commentary segment addresses had a corresponding nonempty base chapter/halakhah address; zero unmatched. See [audit](../tool/otzar_gap_links.json), and [reproducible script](../tool/otzar_gap_links.py). These are explicit-address candidates, not independently reviewed semantic links; do not activate automatic alignment based only on title similarity.

## Holds

The [per-edition audit](../tool/otzar_gap_audit.json) contains 168 selected records and three holds:
- Petach Einayim on Mishnah Oktzin: live grant unknown.
- Two Megillat Antiochus Open Siddur Project editions: Hebrew live/export source URL discrepancy, Aramaic advertised as Hebrew. Acquire directly from upstream only after exact licence and language review.
- Beyond this batch, Haggahot Ya'avetz, Meiri, Tziyyun LeNefesh Chayyah, Yam shel Shelomoh and several Jewish Thought/Responsa titles have unknown or missing grants. Even Ha'azel needs Friedberg digital-source review; Torat Emet labels on related Rambam commentary versions vary between PD and NC. Review each separately. Chiddushei HaRim explicitly identifies OCR; defer in HQ lane. Prioritize independent high-quality editions of the large remaining commentary families.

## Publication

One leased HF commit with independent immutable byte readback; use the receipt to generate reader URLs. Keep the prior Biur Halacha job serialized, not parallel. No general hosted test matrix; only single branch publisher. Registry/audit are metadata; actual payloads are staged outside git. Until verified publication receipt and merge, the new reader offers are pending, not active.
