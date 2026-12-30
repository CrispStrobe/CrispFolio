# Original-language scholarly e-text acquisition (2026-12-30)

The eight acquisition lanes in PLAN.md distinguish rights of the underlying historical text, modern edition, digital transcription and annotations. No scan or raw OCR import is authorized. A licence on a platform or its metadata does not automatically clear its texts.

## First cleared tranche (54 reader selections)

| Provider | Language | Selected | Rights |
| --- | --- | ---: | --- |
| Croatiae auctores Latini (CroALa) | Latin | 21 | 2 CC0 1.0, 1 CC BY 3.0, 18 CC BY 4.0 |
| Digitale Bibliotheek voor de Nederlandse Letteren (DBNL) | Middle Dutch | 13 | Explicit public-domain/reuse notices on the selected source volumes |
| University of Michigan Corpus of Middle English (CME) | Middle English | 20 | Explicit public-domain unrestricted reuse notices in the edition XML |

The selections include Marko Marulić, Matthias Flacius, Ruusbroec and Hadewijch, Wycliffite works, Richard Rolle, Reginald Pecock and medieval sermon traditions. Exact title, source edition, credit, licence evidence, source hash, reading boundary and selected uncompressed hash are listed in [the edition audit](../tool/scholarly_etext_audit.json). Some historical editions are provisional witnesses, not independently collated critical editions; see each entry's notes. The 3.93 million whitespace-delimited body units include inline notes, not solely original prose words.

CroALa's source bytes are preserved. For DBNL and CME only explicitly selected historical reading divisions are retained; all their text nodes survive unchanged, including notes, punctuation and whitespace. The legacy external DTD is removed without fetching external declarations. Source and selected hashes must match the audit before publication. Compression is host-dependent; the remote receipt, catalogue and variant hashes are matched against actual compressed HF bytes, whose decompressed contents must match an independent rebuild.

## Further candidates and holds

[The screen](../tool/scholarly_etext_screen.json) records the broader CroALa (573 parseable TEI records), Textor (380 leads), and MHDBDB (691 catalogue records) candidate inventories. These are **not** rights-clearance counts. Twelve downloaded MHDBDB candidates, including Eckhart and Mechthild, are tracked separately because the annotation licence does not clear underlying editions. The eight Regula Benedicti Trust TEI editions have open digital rights but disclose AI-assisted transcription; human review is noted, and independent Latin collation is needed before inclusion on the high-quality shelf. BFM's NAKALA API was unavailable (503 during scheduled maintenance). ELA/Epistemon still require verified reusable text exports and edition terms. Textor leads require a check against previously published Textor selections before further clearance.

No reader entry should be activated before the independent HF upload verification and immutable pin integration. Run locally with `python tool/mirror_scholarly_etexts.py --cached /path/to/reviewed/source-cache`; public source URLs are also supported without the cache. Upload only on a free, single-purpose publication job using the existing dataset write token; no app CI is required.

## Local reader validation and publication

All 54 actual selected XML readings parsed in the Dart reader: 136,401 passages and 3,829,598 reader tokens, with zero failed imports. This is format/reader validation, not a textual collation.

The first publication run ([52696854361](https://github.com/CrispStrobe/CrispFolio/actions/runs/52696854361)) stopped before uploading due to upstream HTTP 429. The corrected [publication run 52697573946](https://github.com/CrispStrobe/CrispFolio/actions/runs/52697573946) uses only locally rights-checked staged gzip files, verifies both compressed and uncompressed hashes against the review, and independently verifies the uploaded dataset. The stage is confined to the dedicated publication branch. Reader rows are now active: both the publication job and a second independent local read-back verified all 54 compressed and uncompressed files, catalogue, manifest, and receipt. HF revision: [4fa3ce10726e381c222b4ddebb894890ea8136b7](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/4fa3ce10726e381c222b4ddebb894890ea8136b7); [immutable receipt](https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/4fa3ce10726e381c222b4ddebb894890ea8136b7/audit/medieval_736dc7f70316a749a9d1f3f1aef4beb5d2b89065271328be9eb50b51af90cae5.json).

## CroALa wave 2 (43 further selections)

The separate [wave 2 audit](../tool/scholarly_etext_wave2_audit.json) reviews the remaining 67 historical-source leads plus theological/paratext candidates. 43 Latin selections pass source/edition checks (14 explicit CC0 1.0; 29 CC BY 4.0 from the pinned repository), with 39 holds recorded. The selected original Latin covers Marulić’s *De institutione bene vivendi* and *De humilitate et gloria Christi*, Bunić’s *De vita et gestis Christi*, humanist orations, and historical ecclesiastical records. Historical paratexts, incomplete selections and cross-language quotations/notes are explicitly labelled, never presented as complete critical editions.

The two Marulić works named above have historic print sources as well as a modern reference edition in the header, named transcribers, and file-specific CC0 on the TEI. Modern-only critical sources, even with digital CC0, remain held until the underlying editorial rights are clear. CAMENA's [machine-readable text terms](https://mateo.uni-mannheim.de/camena.html) describe attribution/share-alike; the two CroALa-derived CAMENA texts remain held rather than relabelled CC0. The ledger records their upstream origin and the other mixed-language, translation, and quality exclusions.

The expected stage is 2,877,271 compressed bytes and 825,829 whitespace-delimited source body units (includes historical notes), not a precise word count. Wave 2 uses the same fail-closed stage, publish and receipt-verification pipeline with `--batch wave2`. Its publication and reader rows remain independent of the already verified 54-selection receipt.

All 43 staged XML readings passed a local full Dart reader import (44,049 passages, 845,911 tokens, zero failed imports). This validates the reader format, not a textual collation.

The [single free publication job 52702588561](https://github.com/CrispStrobe/CrispFolio/actions/runs/52702588561) and an independent local read-back both verified all 43 selections at [HF revision 0b3ce6860e0d67cba39b91ed767af7230d5d33cf](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/0b3ce6860e0d67cba39b91ed767af7230d5d33cf) with [immutable receipt](https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/0b3ce6860e0d67cba39b91ed767af7230d5d33cf/audit/medieval_b2dd5aedf60cdd063cd8a5b32dfcb7d8bdf6babdec0604af23a820bc8b73797b.json). All 97 scholarly reader rows are Tier A (64 Latin, 13 Middle Dutch, 20 Middle English); the first batch's immutable pins are unchanged. The stage and publication workflow remain off main.

## Regula Benedicti Trust follow-up screen (not cleared)

The eight available TEI files contain two different structures: four use Latin source segments, distinct from apparatus lemmas; four use Latin reading divisions. These are candidate reading sizes, not independently verified text counts.

| Witness | Latin source segments/divisions | Body whitespace units | Edition/quality follow-up |
| --- | ---: | ---: | --- |
| Benedict, Rule | 922 | 12,760 | Hatton 48 and Clm 19408; collate with independent historical edition |
| Gregory, Life of Benedict | 301 | 10,893 | Cod. Sang. 213 |
| Desiderius, Dialogues | 256 | 17,072 | Vat. lat. 1203 |
| Bernard, Steps of Humility and Pride | 164 | 11,962 | PL 182 with Troyes MS 426 readings |
| Hildegard, Explanation of the Rule | 11 | 4,792 | Riesencodex, Vienna and London manuscript witnesses |
| Rupert, On Certain Chapters | 58 | 24,284 | Venice 1751, PL 170, Wolfenbüttel witness |
| Bernard, On Precept and Dispensation | 22 | 11,711 | Cambridge MS 62, Laud 355, PL 182 |
| Benedict of Aniane, Concordance of Rules | 79 | 111,534 | Orléans MS 233; 77 divisions contain explicitly non-Latin descendants, so isolate original content without dropping apparatus evidence |

The historical Latin is identified as public domain in the TEI rights headers; the editorial material and English translation are CC BY 4.0. Manuscript images are not licensed by that notice. Retain the exact source identifiers and variant notes, collate independently against the specified historical bases where possible, and distinguish textual divergence between editions from transcription errors. No publication or reader activation for these eight until the separate quality and track checks pass.


## Wave 3 (27 verified selections)

The [wave 3 edition audit](../tool/scholarly_etext_wave3_audit.json) records 27 Tier A reading selections, 38 unresolved candidates and per-edition evidence. The 15 Middle English selections include Pecock's *Donet* and *Repressor*, the *Lanterne of Liȝt*, the *Pricke of Conscience*, William of Shoreham, *Piers Plowman's Crede*, the *Desert of Religion*, and historically edited religious verse. Explicit excerpts and alternative manuscript witnesses are labelled. The 11 Middle Dutch selections from three individually public-domain DBNL volumes include Boendale's *Der Leken Spieghel*, *Jans Teesteye*, *Boec vander Wraken*, and Maerlant's strophic poems with historical attributions and fragments explicitly noted. Historical notes and quoted language remain in selected source divisions; separate modern matter, translation-only and mixed parallel tracks are not imported.

The Regula Benedicti Trust's Bernard *De gradibus humilitatis et superbiae* v1.2 has a public-domain historical Latin basis and CC BY 4.0 digital editorial material. The provider reports AI-assisted transcription and human line-by-line review. Independent ordered-word comparison against the existing immutable LTA/PL 182 witness gives 11,936 matched words out of 11,952 RBT source words (99.87%) and 12,691 reference words (94.05%); the principal initial gap is 402 reference words. This is **not** an exact manuscript collation or a claim that the reference and reading have identical scope. No LTA wording or restricted annotation is copied or used to repair the RBT reading. The derivative retains 164 original Latin source segments with chapter and source IDs; apparatus lemmas and English are excluded. [Comparison tool](../tool/compare_rbt_latin.py) and exact reference/source hashes and aggregate evidence are recorded in the audit. *De praecepto et dispensatione* has only 86.94% RBT source and 74.28% reference match; hold that edition and six other RBT texts pending independent quality checks.

All 27 actual reading selections passed local Dart reader import (102,924 passages, 964,762 tokens, no failed imports), independent of the publication pipeline. 1,175,614 whitespace units include historical inline notes, not solely original prose words; 2,646,524 gzip bytes. The [publication run](https://github.com/CrispStrobe/CrispFolio/actions/runs/52711156992) succeeded. Independently downloaded all 27 exact compressed payloads from `8e45b8afaef6474a904a29775c839bf718222163` and compared against the original staged archive, exact receipt hash, all catalogue rows and nested manifest. All 27 reader pins generated; 97 earlier shelves remain unchanged (124 total). No extra publication job.

## Further CME set (40 disjoint historical-edition readings)

[The CME-extra audit](../tool/scholarly_etext_cme-extra_audit.json) records the further 55 catalogue candidates. 54 raw XML files were retrieved; 48 passed individual unrestricted reuse and reading-boundary checks. Eight of these are already covered by the concurrent wave 3 audit (all eight have identical exact source hashes), so this batch contains only 40 disjoint reading selections. Seven other candidates remain held, including the grouped Wycliffite Bible and Piers Plowman exports, mixed-language, duplicate, unavailable or derived-edition cases. This batch includes the *Ormulum*, *Cursor mundi* (multiple manuscript versions), Mannyng's *Handlyng synne*, Franciscan and Benedictine rules, medieval biblical versions and religious verse, Honorius's *Elucidarium* in Middle English, Chaucer's *Boece*, and Nicholas Love's *Mirror*. These are historical source editions (including historical vernacular translations explicitly labelled), not uncorrected OCR. Their selected source text nodes remain unchanged; historical variants and inline notes are retained. Historical attribution and philological accuracy are not independently established.

Local stage for the disjoint set: 6,989,587 gzip bytes, 3,088,642 whitespace-delimited source body units including notes. The actual Dart reader imported all 40 (307,379 passages, 2,738,145 reader tokens), with no failures. This verifies reader compatibility, not word-error rate. A preliminary 48-item [publication run 52710611465](https://github.com/CrispStrobe/CrispFolio/actions/runs/52710611465) failed closed on overlapping Pecock catalogue identity. The 40 disjoint paths are absent at both verified wave 3 and DCGAS/Hallberg revisions; the corrected [single publication run 52765230032](https://github.com/CrispStrobe/CrispFolio/actions/runs/52765230032) uses only the 40-entry audit. Do not activate until independent readback. The pipeline refuses collisions and overwrites. No app CI needed.

## Remaining Textor catalogue reconciliation

[The 243-export screen](../tool/medieval_textor_queue243_screen.json) records every remaining catalogue candidate's exact bytes, identity, grant, original reading languages, provenance and hold/direct-source decision. 89 explicitly cite an already-pinned direct digilibLT source handle; all 89 were compared using the actual pinned direct payload (SHA-256 verified) and `compare_textor_digilib.py`. 85 normalized readings are exactly equal, 88 agree at least 99.7% in both directions. Eugraphius's *Commentum Terentii* matches every normalized reference token in order but has 4,092 additional Textor tokens. These results measure agreement, not independent editorial accuracy. Do not duplicate these witnesses or claim the Textor layer is better than the double-proofread direct original. Two other source handles were withheld in direct verification (OPEN-831, OPEN-834; identity mismatch), not silently substituted with their derivatives. The 152 other candidates require exact upstream edition/rights checks, original-language boundaries or independent correction. The 243-export screen is metadata only, not a publication receipt.

Further source access: the official ReM 2.1 registry reports 343 texts (2,154,629 tokens), with the provider's [CC BY-SA 4.0 dataset](https://doi.org/10.5281/zenodo.13982324). The original TEI ZIP download returned HTTP 403, so no additional ReM archive import was made. Existing separate source readings remain. ALIM records with CC BY-NC-ND terms are not candidates under the project's licence policy. CAMENA's source-specific attribution/share-alike requirements remain a separate Tier B lane; do not rely on third-party re-licensing claims.
