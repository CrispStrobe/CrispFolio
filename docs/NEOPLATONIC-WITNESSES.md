# Independent Neoplatonic historical witnesses (VN-03/08/09/11)

Reviewed 2026-12-28. This is separate from the Vetera Novis 29-language-witness batch, with no full-text VN endpoint acquisition. The exact upstream and derived-byte pins, rights evidence, and structural link receipts are in [neoplatonic_witnesses.json](../tool/neoplatonic_witnesses.json). Seven Tier A editions (3,431,274 bytes) validated locally; **HF publication and reader pinning pending** ([one dedicated job](https://github.com/CrispStrobe/CrispFolio/actions/runs/52386386285)).

| Edition | Scope | Rights and limitations |
| --- | --- | --- |
| Proclus, Elements of Theology, Creuzer 1822, Greek | 13 selected propositions (12 incomplete) | Historical PD text, page-image checked according to Wroot Press; encoding CC BY 4.0, attribution Wilson Pruitt / Wroot Press. No modern English or apparatus. |
| Proclus, Elements of Theology, Taylor, English | 211 proposition sections | Historical PD; digital source names Thomas Taylor but not exact print edition. Duplicate label 75, absent 76; retain second 75 as 75-2. |
| Proclus, Timaeus commentary, Taylor, English | Five books, introductions and notes | Historical PD (1820 translation); no independent full collation or claim of scan-complete coverage. |
| Proclus, First Alcibiades commentary, Taylor, English | Historical 1804 extracts | Historical PD; not the complete commentary. |
| Proclus, Cratylus commentary, Taylor, English | 273 paragraphs, 121 associated notes | Historical PD (1804), source already reviewed by VN-04; exact earlier prepared bytes; not the full commentary. |
| Liber de causis, Bardenhewer 1882, Arabic | Propositions 1–8 | Historical PD, independent edition; Wroot encoding CC BY 4.0. |
| Liber de causis, Bardenhewer 1882, Latin | Propositions 1–8 | Historical PD, independent edition; Wroot encoding CC BY 4.0. |

Sources: [Plato Scroll attribution](https://plato-scroll.com/about#licences), [Wroot colophon](https://neoplatonism.org/colophon), [Creuzer witness](https://neoplatonism.org/text/proclus-elements-creuzer-1822/), [Arabic witness](https://neoplatonism.org/text/kalam-fi-mahd-al-khair-bardenhewer-1882/), [Latin witness](https://neoplatonism.org/text/liber-de-causis-bardenhewer-1882/). Wroot's September 29 export explicitly records the per-witness digital base. Volkmann's Plotinus and Kroll's Syrianus are First1K Greek derivatives (CC BY-SA, not a new independent Tier A text); Ross 1924 also has unresolved EU edition rights. Do not promote them to Tier A on the basis of historic print dates. Parma samples are deferred pending separate edition identity review. Taylor's full-text source is a historical e-text, not an independently measured transcription gold standard.

## Alignment

13 manually checked Creuzer/Taylor proposition-level correspondences. All retained Greek headings match Taylor's proposition themes; Greek 12 is an extract, not complete. Eight Arabic/Latin LdC proposition correspondences use the source's Bardenhewer locators. The Wroot Bardenhewer/Aquinas concordance supplies separate primary and comparison links to the ingested Creuzer propositions; un-ingested endpoints are listed explicitly rather than fabricated. These are structural and reception links, not sentence or word alignment; translator's historical notes remain separate where marked by the source.

## Rights discrepancy in previous VN Greek release

The already-pinned Dodds Greek payload (HF revision `ddcb4899a1c22bb6ebe4d3b75502f6021de8b0d2`, SHA-256 `e5557ba3ed23191a2ef12b68ba4b96987f0ccf990cceaaa46caed298a4dbf297`) has 211 proposition divisions, but both the individual TEI bibliography and attribution specify **only 1–65**. All 211 point to that same bibliography. The 146 further propositions are not independently cleared. Do not republish, train on, or benchmark with 66–211 on the present evidence. Request clarification from VN or find a separately cleared edition; existing immutable payload is not overwritten by this batch. The unrelated independent Creuzer witness has its own explicit rights.

## Independent Greek sample (VN-11)

Compare the three overlapping Creuzer propositions within the Dodds explicitly declared scope, with both source digests checked. Normalize Unicode, remove combining marks, casefold, and tokenize Greek letter runs. All 43 lemma tokens agree. Proof differences:

| Proposition | Creuzer words | Compared Dodds words | Token edits |
| --- | ---: | ---: | ---: |
| 12 (partial Creuzer, prefix comparison) | 102 | 101 | 5 |
| 56 | 156 | 157 | 9 |
| 57 | 187 | 220 | 38 |

These counts cannot establish a transcription error rate: editions differ, a witness may omit text, and the normalization suppresses diacritics. Investigate proposition 57 against the printed pages before using it as gold. [Receipt](../tool/neoplatonic_greek_sample.json) and [reproduction script](../tool/verify_neoplatonic_greek_sample.py) contain no reproduced Greek text. No propositions beyond 65 were compared.

## Reproduce

`python -m unittest discover -s tool -p test_neoplatonic_witnesses.py -v`

`python tool/mirror_neoplatonic_witnesses.py --output /tmp/crispfolio-neoplatonic`

The publisher verifies exact input and output hashes and validates alignment endpoints before the atomic, parent-checked HF catalogue/manifest commit. The same importer verifies all published payloads by readback. The catalog rebuild refuses partial or changed releases. No full text is added to GitHub; no new reader offer until the immutable HF revision is verified.
