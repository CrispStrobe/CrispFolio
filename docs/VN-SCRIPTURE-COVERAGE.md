# VN Scripture coverage, 29 December 2026

**Defer bulk import of the 73 English candidates.** All 73 books already
have a Latin VN entry and an English edition available in the biblical
reader. The identity of each VN English edition remains unverified.
Prioritize a separate release if the translator, revision, annotations or
verse structure add material that readers cannot already access.

## What is already available

The [VN inventory](../tool/vetera_library_inventory.json) lists 73
uninspected English *Sacred Scripture* candidates. Each slug matches a
[Latin VN entry](../packages/folio_import/lib/src/works/vetera_novis.g.dart)
with a unique biblical book code and Vulgate numbering. The Latin credits
identify Michael Tweedale's Clementine Vulgate Project. All candidates
have work-level public-domain and parallel-paragraph flags. English
source credits, the edition of the underlying text and permission for
any separate editorial additions still need language-specific review.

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
from an edition division. Check actual English chapter and verse keys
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
