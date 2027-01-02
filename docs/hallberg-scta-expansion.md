# Full Hallberg and supplementary SCTA audit (2026-12-30)

## Arabic E-Book Corpus
Source: Andreas Hallberg, *The Arabic E-Book Corpus*, v1 (2024), University of
Gothenburg, [DOI](https://doi.org/10.5878/7rbh-gy93), CC BY 4.0; original
Hindawi texts. Complete metadata and both ZIP archives verified against the
previously documented SHA-256 pins. Publisher colophons individually inspected.
The baseline is HF revision `a06b41115199ae97a6176890d811d475a18bc0e2`:
138 already mirrored text files, independently matched by source book ID and
payload SHA-256. No new variant duplicates a baseline text payload.

- 1,745 metadata records: 1,254 original Arabic books, 491 translations.
- 1,449 further eligible witnesses (1,122 original Arabic, 327 translations);
  each exact text payload, metadata and colophon hash, and title-page attribution
  recorded. No cover/HTML assets. All eligible texts are Tier A CC BY 4.0.
- 158 translations held: 148 lack the required explicit Arabic translation
  grant; 10 have different original-work rights. Do not infer a translator's
  licence from the publisher's licence for page design.
- 535,547,465 bytes of new text. 50,030,982 estimated Arabic words, 5,614,251
  marked (11.22%), 5,596,176 with vowel/sukun, 2,300,380 with final vowel,
  4,389,255 with internal vowel, 1,474,075 with shadda. 132 new editions have
  at least 80% marked words, including 66 with at least 95%.
  These are source-mark coverage measurements of supplied plain text
  (including possible paratext), not accuracy, fully vocalized gold, or
  evidence of historical edition quality. The source includes modern fiction,
  children's literature, poetry, history, and translated works as distinct genres.

Audit SHA-256 `d52fb0ebcfd9033a9f5b5201026880cce16a481e3ad6a474a6e1104afa24a869`.
Publication uses one guarded, resumable runner job, highest-mark-coverage
editions first, 180-record batches, immutable batch receipts, no paid jobs.
Reader rows and coverage filters must be generated from verified HF receipts,
not presumed from local staging. Reconcile concurrent additions by exact
publisher number and payload hash.

### Previously published DCGAS Arabic supplemental prose
| Edition | words | marked | vowel/sukun | final vowel | shadda |
|---|---:|---:|---:|---:|---:|
| Aristotle, De Interpretatione | 7489 | 1536 | 443 | 443 | 1142 |
| Aristotle, Poetics | 11016 | 0 | 0 | 0 | 0 |
| Galen, On the Elements | 15468 | 3091 | 577 | 577 | 2594 |

These are separate Tier B source-mark measurements; none is fully vocalized.

## SCTA research release
[SCTA corpus 2026.10](https://huggingface.co/datasets/scta/scta-corpus/tree/370b483a8b3824bf7b934e87dacffa3dff50b2a0),
CC BY-NC-SA 4.0. 391 reading groups, 228 lemmatized groups, 1,404 data files.
192 groups matched a previously mirrored SCTA work ID. Of 199 unmatched groups,
163 had empty (17 bytes or less) text artifacts, 34 were substantial (>1 KB),
and two were small. All 34 substantial candidates queried at the official TEI
API; 7 cleared under individual matching component licence grants:

| Work | Components | Grant |
|---|---:|---|
| Porphyry, Isagoge (SCTA: Isogoge) | 1 | CC BY-NC-SA 4.0 |
| Bullinger, Sermonum decades | 50 (44 la, 4 de, 2 en) | CC BY-NC-SA 4.0 |
| Peter of Candia, Sentences Commentary | 2 | CC BY-NC-SA 4.0 |
| John of Jandun, Quaestiones in De anima Aristotelis, redactio secunda | 8 | CC BY-SA 4.0 |
| Guillelmus Hedonensis, Tractatus de anima | 1 | CC BY-SA 4.0 |
| Glossa ordinaria interlinearia | 15 | CC BY-NC-SA 4.0 |
| Johann Gerhard, Loci Theologici | 64 | CC BY-NC-SA 4.0 |

9 language variants, 141 components, all Tier B. Bullinger's language variants
are serialized separately with retained headers; all other source corpus bytes
remain unchanged. Glossa language assigned Latin from reviewed Strasbourg 1481
transcription, as the TEI text has no XML language declaration. Keep drafts
distinct from critical editions. Do not bypass ND or absent grants. Turrettin's
label says attribution but links to a noncommercial ShareAlike grant; withheld
pending clarification. Summa Halensis remains withheld under the existing
legacy ND conflict policy despite current headers.

Identifier-only research tables contain 76,960 citation records (76,845 with two
SCTA URIs), 3,026,573 ancestor observations (3,024,305 with two SCTA URIs).
These are upstream records, not independently qualified reader links.
Of 44,788 question titles, 132 matched exact xml:id in these specifically
cleared TEI. Only that subset is copied. The full source manifest is preserved;
paragraph and lemma exports for uncleared witnesses are not copied.

Publication uses `tool/publish_hallberg_scta.py`; immutable output receipt is
`audit/hallberg-scta-publication-d52fb0ebcfd9033a9f5b5201026880cce16a481e3ad6a474a6e1104afa24a869.json`.
Await verified remote revision before reader integration.

## Reader preparation

An independent application-compatible NFC coverage pass measured all 1,449 staged
variants: 50,032,152 words, 5,614,816 with at least one U+064B–U+0652 mark,
472,271 meeting the strict every-letter-vowelled test. 132 editions have at
least 80%, 65 at least 95% marked words. The staged evidence is
`tool/hallberg_reader_coverage_staged.jsonl` (SHA-256
`817ea6a59ca51ada72446f52c40ef2da218747201d43f7471b30c022ac6a908b`), not a
published reader registry. `tool/hallberg_reader_index.py materialize` accepts
an independently checked immutable HF receipt, revision, variants catalog and
these counts. It verifies all paths and variant equality before emitting the
compact registry and coverage Dart map. Regenerate the two collection row
files using `python tool/generate_works.py . hq-arabic scta` after publication.
The empty coverage map and absent registry expose no unverified reader rows.

## DCGAS extension candidates

All 333 official XML download URLs were inspected using HTTP range requests for the complete TEI header. 326 have individual CC BY-SA 4.0 targets, the official DCGAS distributor, 2025 publication date and source bibliography. Of these, 22 already have HF source variant IDs; 304 are new acquisition candidates. Seven are withheld at the header gate. The candidate metadata, bibliography and header hashes are in `tool/dcgas_header_candidates.json`. Header evidence is not full-XML approval; validate the body, witness identity, provenance, source spelling and marks prior to publication.

## Verified publication checkpoint

Six batch receipts at HF revision `2bec740a226b069f248244fae79222227b3c90ba` independently passed 1,080 object hash, size and catalog-equality checks: 1,071 Arabic additions and nine SCTA variants. The compact registry, deferred reader rows and mark filter use only this immutable revision. `tool/hallberg_partial_batch_pins.json` lists the six receipt paths and digests, with the canonical ordered local bundle digest. The remaining 378 Arabic witnesses and research evidence await the resume-safe publisher. First targeted job stopped on HF HTTP 409 writer lock after six atomic commits; retry the same exact-parent guarded import with bounded backoff.

## Final publication and reader verification (2026-12-30)

The resumed targeted GH Actions run 52704416053 completed successfully. All 1,458 edition objects (1,449 Hallberg Arabic, nine SCTA) independently verified at immutable HF revision `63167d63524d9b3913e9d940604723d6752b368c` against the atomic nine batch receipts, source SHA-256/Git object hash, length and the exact `catalog/variants.jsonl` records. The final receipt digest is `88dba55e7cb5454aa96b03da443df720ec001f144f34ee3cefcacfec225d1f57`. Full audit SHA matches `d52fb0ebcfd9033a9f5b5201026880cce16a481e3ad6a474a6e1104afa24a869`; independently read back all five SCTA 2026.10 research artifacts (manifest, citation and ancestor tables, verified question title subset, summary), matching local source hashes. Reader registry and coverage now contain all 1,449 eligible Arabic additions and nine SCTA variants pinned to this revision. Collections contain 1,589 HQ Arabic and 219 SCTA reader offers. Preserve the earlier six-batch evidence as a historical checkpoint. Research table publication does not yet expose unverified passage links or treat structural records as validated alignments.
