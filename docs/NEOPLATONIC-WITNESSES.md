# Independent Neoplatonic historical witnesses (VN-03/08/09/11)

Reviewed 2026-12-28. This is separate from the Vetera Novis 29-language-witness batch, with no full-text VN endpoint acquisition. The exact upstream and derived-byte pins, rights evidence, and structural link receipts are in [neoplatonic_witnesses.json](../tool/neoplatonic_witnesses.json). [Publication and readback](https://github.com/CrispStrobe/CrispFolio/actions/runs/52386386285) succeeded. All seven Tier A editions (3,431,274 bytes) are pinned to [HF revision 6a0e6c7](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/6a0e6c7bdb36030f42cd098a82f91a151082cdf1). Independent readback verified all seven files plus their audit, four catalogue tables and nested manifest entries. The immutable paths omit the intermediate `works/` segment. Use the actual variant paths from the receipt. The identical Cratylus extract in an earlier batch is offered once.

| Edition | Scope | Rights and limitations |
| --- | --- | --- |
| Proclus, Elements of Theology, Creuzer 1822, Greek | 13 selected propositions (12, 57 and 171 incomplete) | Historical PD text, page-image checked according to Wroot Press; encoding CC BY 4.0, attribution Wilson Pruitt / Wroot Press. No modern English or apparatus. |
| Proclus, Elements of Theology, Taylor, English | 211 proposition sections | Historical PD; digital source names Thomas Taylor but not exact print edition. Duplicate label 75, absent 76; retain second 75 as 75-2. |
| Proclus, Timaeus commentary, Taylor, English | Five books, introductions and notes | Historical PD (1820 translation); no independent full collation or claim of scan-complete coverage. |
| Proclus, First Alcibiades commentary, Taylor, English | Historical 1804 extracts | Historical PD; not the complete commentary. |
| Proclus, Cratylus commentary, Taylor, English | 273 paragraphs, 121 associated notes | Historical PD (1804), source already reviewed by VN-04; exact earlier prepared bytes; not the full commentary. |
| Liber de causis, Bardenhewer 1882, Arabic | Propositions 1–8 | Historical PD, independent edition; Wroot encoding CC BY 4.0. |
| Liber de causis, Bardenhewer 1882, Latin | Propositions 1–8 | Historical PD, independent edition; Wroot encoding CC BY 4.0. |

Sources: [Plato Scroll attribution](https://plato-scroll.com/about#licences), [Wroot colophon](https://neoplatonism.org/colophon), [Creuzer witness](https://neoplatonism.org/text/proclus-elements-creuzer-1822/), [Arabic witness](https://neoplatonism.org/text/kalam-fi-mahd-al-khair-bardenhewer-1882/), [Latin witness](https://neoplatonism.org/text/liber-de-causis-bardenhewer-1882/). Wroot's September 29 export explicitly records the per-witness digital base. Volkmann's Plotinus and Kroll's Syrianus are First1K Greek derivatives (CC BY-SA, not a new independent Tier A text); Ross 1924 also has unresolved EU edition rights. Do not promote them to Tier A on the basis of historic print dates. Parma samples are deferred pending separate edition identity review. Taylor's full-text source is a historical e-text, not an independently measured transcription gold standard.

## Alignment

13 manually checked Creuzer/Taylor proposition-level correspondences. All retained Greek headings match Taylor's proposition themes; Greek 12, 57 and 171 are partial. [The independent continuations](CREUZER-VARIANTS.md) appear as attributed reader notes, outside the body and its quotations. Eight Arabic/Latin LdC proposition correspondences use the source's Bardenhewer locators. The Wroot Bardenhewer/Aquinas concordance supplies separate primary and comparison links to the ingested Creuzer propositions; un-ingested endpoints are listed explicitly rather than fabricated. These are structural and reception links, not sentence or word alignment; translator's historical notes remain separate where marked by the source.

## Rights discrepancy in previous VN Greek release

The already-pinned Dodds Greek payload (HF revision `ddcb4899a1c22bb6ebe4d3b75502f6021de8b0d2`, SHA-256 `e5557ba3ed23191a2ef12b68ba4b96987f0ccf990cceaaa46caed298a4dbf297`) has 211 proposition divisions, but both the individual TEI bibliography and attribution specify **only 1–65**. All 211 point to that same bibliography. The 146 further propositions are not independently cleared. Do not republish, train on, or benchmark with 66–211 on the present evidence. Request clarification from VN or find a separately cleared edition; existing immutable payload is not overwritten by this batch. The unrelated independent Creuzer witness has its own explicit rights.

## Independent Greek sample (VN-11)

Compare the three overlapping Creuzer propositions within the Dodds explicitly declared scope, with both source digests checked. Normalize Unicode, remove combining marks, casefold, and tokenize Greek letter runs. All 43 lemma tokens agree. Proof differences:

| Proposition | Creuzer words | Compared Dodds words | Token edits |
| --- | ---: | ---: | ---: |
| 12 (partial Creuzer, prefix comparison) | 102 | 101 | 5 |
| 56 | 156 | 157 | 9 |
| 57 | 187 | 220 | 38 |

These counts cannot establish a transcription error rate: editions differ, a witness may omit text, and the normalization suppresses diacritics. The [print comparison](CREUZER-VARIANTS.md) accounts for 31 of the 38 edits by the missing ending on p. 92. [Receipt](../tool/neoplatonic_greek_sample.json) and [reproduction script](../tool/verify_neoplatonic_greek_sample.py) contain no reproduced Greek text. No propositions beyond 65 were compared.

## Reproduce

`python -m unittest discover -s tool -p test_neoplatonic_witnesses.py -v`

`python tool/mirror_neoplatonic_witnesses.py --output /tmp/crispfolio-neoplatonic`

The publisher verifies exact input and output hashes and validates alignment endpoints before the atomic, parent-checked HF catalogue/manifest commit. The same importer verifies all published payloads by readback. The catalog rebuild refuses partial or changed releases. The new reader collection is `neoplatonic`. Rebuild its index with `python -I tool/generate_works.py . neoplatonic` and check downloaded files with `dart tool/verify_neoplatonic_packs.dart /path/to/verified-HF-tree`. The real seven-pack roundtrip covered 4,740 passages and 564,120 tokens. The full TEIs remain on HF.

## Reader navigation

Taylor’s Cratylus extract has [187 provisional correspondence groups](../tool/vn_taylor_alignment.json), covering 199 of 228 Greek paragraphs and 270 of 273 English body paragraphs. There are 290 paragraph links and 280 distinct links from the corresponding Greek sections. The two sets give access to the same Greek text. The 29 unmatched Greek paragraphs, English paratext at 1 and 273, the transition at 240 and all 121 separate notes remain unlinked. Greek 184.1 and 102.1 appear out of order in Taylor 35 and 36. Taylor 115 repeats part of 36. The matches record shared subject matter, including partial excerpts, without assuming the same order or exact translation.

The 41 prefixed Timaeus references are checked against adjacent columns of both actual Plato packs. They apply only to the marked paragraphs. No intermediate columns are inferred. The English Bury reader is available only in the open build. Run `python tool/neoplatonic_timaeus.py /path/to/verified/timaeus/en-tei.xml` to reproduce those references.

Run `python tool/neoplatonic_index.py --revision 6a0e6c7bdb36030f42cd098a82f91a151082cdf1` for an independent readback and regenerated edition links. The original source-vs-payload registry remains immutable. The page comparison updates its incomplete-coverage note in the reader.
