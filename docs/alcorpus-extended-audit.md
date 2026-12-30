# Extended ALCorpus integration (ALC-06–15)

Evidence date: 2026-12-30. All source-derived metadata and outputs are optional
Tier B (CC BY-SA 4.0), not app-bundled. All TEI inputs are original source bytes.
Source: [Arabic and Latin Corpus](https://www.arabic-latin-corpus.philosophie.uni-wuerzburg.de/),
Dag Nikolaus Hasse with Jon Bornholdt, Andreas Büttner and Irina Galynina,
University of Würzburg. [Archive DOI](https://doi.org/10.5281/zenodo.21065898).
Pin: HF `367369bf22532f512d5437ff9c759f08babc27b6`; 209/209 files independently
downloaded and SHA-256 verified. HF catalogue reconciliation pin
`9883e1504a9ac8f6a2087a69f32e02f13680e5df`.

| Lane | Evidence and scope | Remaining |
|---|---|---|
| ALC-06 | 151 catalogue entries, 17 subjects, 191 official links matching 184 distinct archived editions, 25 unlinked archived editions; 151 Latin incipits, 155 Latin/153 Arabic bibliographic detail rows. | Reader facet and import of source-credited catalogue metadata after HF publication. |
| ALC-07 | 114 missing language/translation sides: five reviewed existing counterparts, three exact-title candidates, 29 external references, four upstream not-extant reports, 73 needing research. | More edition-specific clearance; no implication lost text can be restored. |
| ALC-08 | 58 pair candidates (51 Arabic and 58 Latin editions); 7,585 unique editorial-coordinate/label anchors, 44 length paths. | Independent semantic qualification, reader links and bidirectional review; do not promote candidates based on numbers alone. |
| ALC-09 | 46 explicit existing-HF work-level links, including 38 Greek targets; distinct translation, commentary, adaptation and partial-scope relationships. Seven additional licensed DCGAS witnesses published and hash-verified. | Passage-level cross-language synoptic alignment; seven reader rows pinned; passage links require qualification. |
| ALC-10 | 713 attested co-occurrence term candidates from 96 previously reviewed De interpretatione paragraphs. | Human/independent term evaluation, word-level alignment, confidence and UI. |
| ALC-11 | 50 upstream attribution strings grouped by record and subject, preserving uncertain and composite names. | Resolved translator identities and controlled stylometry; no authorship inferences. |
| ALC-12 | ALGloss external link only; no verified redistribution grant. | Acquire separately licensed data or permission; no copying glossary entries. |
| ALC-13 | 209 TEI apparatus profiles; 28,425 page and 879,562 line breaks, 8,709 notes, 9,831 correction choices. Eight website samples, six matching normalized body reading and two differing despite structural counts matching. | Coordinate qualification, edition-specific facsimile linkage and reader UI. |
| ALC-14 | DARE Metaphysics TEI and DCGAS Arabic Averroes Poetics commentary withheld: no verified individual redistribution grant. | Hebrew/DARE independently licensed editions. |
| ALC-15 | Deterministic catalogue parser and snapshot comparison; source release, licence and identity guards. | Periodic scheduled monitor and review before any publication. |

The five previously present counterparts are SCTA Latin Long Commentary on
Metaphysics and Physics (draft witnesses, CC BY-NC-SA 4.0), and Hindawi/Hallberg
Arabic Epistles 4, 14 and 52 (CC BY 4.0). Their original HF variant hashes and
scope locators are preserved in the gap audit, not asserted to be exact
translations of the catalogue's listed witnesses.

Full 53-edition Arabic prose mark audit: 2,148,117 estimated words, 113,662
marked (5.29%), 63,991 with vowel or sukūn (2.98%), 15,512 final vowel,
56,542 with shadda. This is supplied source evidence, not fully vocalized gold.

Length baseline on previously reviewed De interpretatione paragraph-number
reference: all 96 reference paragraph pairs are included among 99 proposed
paragraph-pair edges. The three additional edges have not been independently
reviewed. Not a word-level or independent semantic benchmark.

## Reproduce

```sh
python tool/alcorpus_catalogue.py catalogue.xhtml audit.json --categories categories --expected-count 151 > catalogue.json
python tool/alcorpus_acquisition.py catalogue.json hf-catalog --revision 9883e1504a9ac8f6a2087a69f32e02f13680e5df > acquisition.json
python tool/alcorpus_batch.py --help
python tool/alcorpus_graph.py catalogue.json tool/alcorpus_works.json hf-catalog/variants.jsonl --revision 9883e1504a9ac8f6a2087a69f32e02f13680e5df > graph.json
python tool/alcorpus_marks.py snapshot > marks.csv
python tool/alcorpus_apparatus.py snapshot --site-samples site-tei > apparatus.json
python tool/alcorpus_supplement.py dcgas-cache staged > supplement.json
python -m unittest discover -s tool -p 'test_alcorpus*.py'
```

Verified immutable HF evidence file (revision `3f8ff67ea68adcba04caa72854807a6309c50cea`):
`audit/alcorpus-evidence-5eb28751abf7dd2bfe1aae17bc6c727cea5a5dc7bcea202ec79b8e001c3d7954.zip`.
It contains the catalogue, gap report, 58 individual pair reports, term proposals,
work-level graph, marks and apparatus profiles plus member checksums and credits.
Published in the optional Tier B HF dataset and verified by independent readback.

Seven DCGAS supplementary TEI witnesses (all individual 2025 CC BY-SA headers):
Galen On the Elements (Greek and Arabic), On Crises (Greek), On the Temperaments
(Greek), On Simple Medicines (Greek), Aristotle De Interpretatione and Poetics
(Arabic base texts, not commentaries). The exact immutable registry lists
individual bibliographies, roles, sizes and checksums. All seven payloads, the audit and four catalog tables were independently verified at HF revision `28097b188caa1bbda270974d8320280b7fda93f0`; the reader pins use that revision. The published paths use `authors/<author>/<work>/<source>/<variant>` (without the usual literal `works/` segment); the exact catalog paths are authoritative and no unverified path rewrite is performed. No Tier A expansion.

## Reciprocal coordinates and marks

At the immutable ALCorpus pin, a fresh read of 109 unique Arabic/Latin
witnesses (58 pair candidates) reduced 2,786 distinct prior paragraph-pair
candidates to 518 reciprocal, noncrossing shared-bibliography coordinate
candidates across seven pairs. The audit abstained on 746 pairs touching
ambiguous occurrences, 895 competing endpoints, 18 crossings and 609
label-only pairs (categories are exclusive, first reason wins). This is
a conservative filter, not an alignment recall improvement or a semantic
qualification. A page/line coordinate may occur within a paragraph and is
not proof that the entire paragraphs correspond. No new links are inserted
in the reader. Among the previously reviewed 96 numbered paragraphs of
Averroes' *De interpretatione* commentary, the strict filter retains 62, with
no other pairs in that one check; these labels are also used as candidate
evidence and are not independent gold. The broader 518 remain unqualified.

[Aggregate reciprocal audit](benchmarks/alcorpus-reciprocal-coordinate-audit.json)
retains witness digests, scopes, alternate translations, abstentions, and
counts; the tool emits detailed reversible candidates only on explicit
request, as optional Tier B data. No interpolation and no promotion.

### Source vocalization strata

[Stratified receipt](benchmarks/alcorpus-dcgas-mark-strata.json) covers all
53 Arabic ALCorpus editions and 110 Arabic DCGAS editions (15 base, 3
supplementary, 92 newly verified). Counts are approximate Arabic word
counts and source-supplied marked words, including shadda; never label as
fully vocalized gold. Tier A and B have separate aggregates. These are
structural TEI strata: prose is explicitly tagged paragraphs;
verse requires a line/line-group element; untagged poetic material may
remain in prose/other. Paratext includes headings and front/back material;
other includes tables, lists and unclassified body text. Notes, figures
and alternative apparatus readings are excluded; source readings in
choice elements are preferred. These definitions differ from existing
app NFC coverage and the earlier paragraph-only census; preserve those
measurements rather than overwriting them.

| Source | Tier | Editions | Prose words | Marked prose words | Explicit verse words | Paratext words | Other words |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| ALCorpus | B | 53 | 2,146,896 | 113,584 | 0 | 26,303 | 1,228 |
| DCGAS supplement | B | 3 | 33,973 | 4,627 | 0 | 39 | 56 |
| DCGAS base | B | 15 | 247,754 | 16,406 | 1,274 | 6,978 | 0 |
| DCGAS full additions | B | 91 | 694,606 | 85,339 | 58 | 5,198 | 51,264 |
| DCGAS full additions | A | 1 | 104,112 | 16,691 | 0 | 68 | 9,148 |

Reproduce from the immutable snapshots and final DCGAS receipt; directories
retain their original HF paths. No models or extra CI runners are required.

```sh
python tool/alcorpus_reciprocal_audit.py ALCORPUS_SNAPSHOT > reciprocal.json
python tool/alcorpus_mark_strata.py ALCORPUS_SNAPSHOT DCGAS_SUPPLEMENT_SNAPSHOT \
  --dcgas-base DCGAS_BASE_SNAPSHOT --full DCGAS_FULL_SNAPSHOT \
  --full-receipt DCGAS_FINAL_RECEIPT \
  --full-revision c6459f543b665bd194b032e5097f57e5444a57a6 > mark-strata.json
```

Next: review independent shared-coordinate and semantic spans on additional
historical works; compare recall against strict reciprocal baselines without
introducing a new false link. Investigate untagged verse using independent
source annotations, not marks density or automatically inferred meter.
