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
