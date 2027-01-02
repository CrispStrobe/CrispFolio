# VN Scripture coverage, 29 December 2026

**All 73 English TEIs were inspected.** Each identifies the 1899 Challoner
Douay-Rheims edition from eBible engDRA. All 35,809 VN milestones across
1,334 sections match the Latin latVUC address set. Keep the existing English
reader and defer VN publication while editorial changes are reviewed.

The [comparison report](../tool/review_vn_scripture.json) records per-book
digests and every difference by address. After removing USFM Strong tags
and normalizing whitespace, 34,788 of 35,803 shared addresses agree exactly.
The other 1,015 include editorial changes and shifted verse boundaries.
For example, Isaiah 1:22 reads “dress” in the USFM and “dross” in VN.
Differences need checking against print. Preserve the two witnesses separately.

Six VN milestones lack text, at SIR 29:16, 1TH 4:11, 2TH 2:10, ISA 46:11,
JDT 4:5 and PSA 19:9. The report lists 54 candidate boundary changes
where a VN reading equals the preceding English verse or two consecutive
English verses joined by a space. Six are exact joins, including GEN 5:31–32.
No reading was moved or supplied. Each of the 73 books preserves shared
address order. Key equality alone cannot establish correspondence.

## What is already available

The [reader](../packages/folio_import/lib/src/works/vetera_novis.g.dart)
assigns unique book codes and Vulgate numbering to all 73 Latin originals.

The [biblical catalogue](../packages/folio_import/lib/src/catalogue/biblical.dart)
already offers two whole Bibles using the `vul` numbering scheme. The
`copr.htm` records in both eBible archives explicitly mark the text as
public domain. The counts below come from these USFM archives. They
provide no evidence of textual identity with a VN English export.

| Reader ID | eBible edition | Books matching VN codes | Unique verse keys |
|---|---|---:|---:|
| `douay` | [Douay-Rheims, American edition of 1899](https://ebible.org/details.php?id=engDRA) | 73 | 35,811 |
| `vulgata` | [Clementina 1598 with the Glossa ordinaria, Migne 1880](https://ebible.org/details.php?id=latVUC) | 73 | 35,809 |

## Verse boundaries

The two archives share **35,803** book, chapter and verse keys. In 64
books their key sets coincide. The remaining nine books have 14 keys
found in only one archive.

| Present only in | Verse keys |
|---|---|
| English | `2CO.1.24`, `GEN.5.32`, `ISA.45.26`, `JHN.11.57`, `PSA.15.11`, `PSA.42.6`, `PSA.125.7`, `PSA.135.27` |
| Latin | `1TH.4.18`, `2TH.2.17`, `ISA.46.13`, `JDT.4.17`, `PSA.19.10`, `SIR.29.35` |

A shared key can still point to different content. In the English file
the closing exhortation of 1 Thessalonians 4 is verse 17. It is verse 18
in the Latin file. English Psalm 125 splits the final Latin verse 6 into
verses 6 and 7. These two examples were checked against the actual USFM
text. Other differences need individual review before alignment.

## Conditions for a VN edition

Keep the existing [book mapping](../tool/generate_works.py) including
Regum I–IV mapped to `1SA`, `2SA`, `1KI`, `2KI` in order. Preserve
verse milestones in addition to VN section IDs. The
[section importer](../packages/folio_import/lib/src/vetera_commentaries.dart)
currently creates one passage per VN section and loses verse boundaries.
The [original-language importer](../packages/folio_import/lib/src/vetera_novis.dart)
handles verse milestones but treats a translation division differently
from an edition division. Review the differences recorded above
before offering a parallel text. Keep splits, mergers and unresolved
passages visible and separate from any word alignment.

## Reproduce the comparison

Use local copies of the [English](https://ebible.org/Scriptures/engDRA_usfm.zip)
and [Latin](https://ebible.org/Scriptures/latVUC_usfm.zip) USFM archives.
The [offline verifier](../tool/verify_vn_scripture.py) reads each book
directly from its archive. It requires unique book and verse keys and
rejects compound verse labels. It does not retrieve any VN text.

```sh
python3 -I tool/verify_vn_scripture.py engDRA_usfm.zip latVUC_usfm.zip --check
```

The `--check` option enforces the recorded SHA-256 digests and coverage
totals. Omit it to inspect a later eBible snapshot. The script prints
the hashes and all unmatched keys. The live inventory determines the
number of English candidates still awaiting inspection.


To reproduce the VN comparison, place the reviewed English exports named
`<slug>.en.xml` in CACHE. The [verifier](../tool/review_vn_scripture.py)
checks both archive digests, VN identity, edition declarations, milestone
uniqueness, exact Latin address coverage and all recorded differences.

```sh
python3 tool/review_vn_scripture.py engDRA_usfm.zip latVUC_usfm.zip CACHE --check
```
