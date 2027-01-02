# Source → e-text → reader reconciliation

The unit of completeness is an exact **author / work / edition / language / variant**,
not the number of PDFs or the number of files bearing an author's name. Editions
and translations are never deduplicated merely by title; facsimiles are evidence,
not readings. Where a text already exists under a different source path, verify
the identity before reporting a true missing work.

## Baseline (2026-12-30)

The audit against dataset revision
`bf22281511dfa971db8da6159c742b7f255f1352` found 11,873 catalogued variants:
7,853 exact reader-path matches, 2,703 text-format candidates with no exact
reader path, 7 catalogued scan-only variants, 1,310 other-format review rows,
and 658 additional files under authors/ not in catalog/variants.jsonl.

The separately tested site index at
`7b423ada28f17d877b35295c9542ec203282cbf2` admitted 611 additional generic
plain-text/TEI readers. These figures are snapshots at different revisions.

## Closure workflow

1. Run `python3 tool/close_etext_gaps.py --out gap-report` against the current
   dataset. The report lists each unmapped text, scan-only source, orphan
   and other format; manifest/cat discrepancies are separate. The scheduled
   audit runs daily once merged.
2. First use the already-cleared native e-text or exact source-level OCR. Never
   infer that modern editions, editorial apparatus or translations are public
   domain from the age of an original author. Verify item-level rights.
3. For cleared historical prints, run the extraction workflow. Poppler text
   layers are tried before language-aware OCR; every scan page gets a stable
   ordinal, confidence/review flags and a source checksum. A provisional
   raw OCR text is explicitly not a proofread edition. Handwritten scans
   need a separate evaluated transcription lane.
4. Only screened machine transcriptions are published, with flagged pages
   recorded in text and audit. Use an atomic optimistic-lock update of
   catalogue/manifest; never overwrite a differing payload. Unknown rights,
   failed pages and bad OCR need review rather than silently becoming readings.
5. The current web build admits exact-path reviewed readers first, then
   verified hash-pinned plain-text / explicitly named TEI variants when their
   source and variant rights, attribution and provenance agree. Structured
   JSON/CSV/TSV, ambiguous XML and restricted sources still need a format-
   and rights-specific reader. Refresh coverage after each verified publish.

The Pages index now emits `reader-gaps.jsonl` containing a primary admission
reason per unresolved/source-only variant. `summary.json` reports the status
counts and works with an actual reader mapping. The catalogue defaults to
reader e-texts, offers direct reader links, and exposes all source evidence
and gap reasons independently of the reading results. The daily audit writes
`reader-admission-ledger.jsonl` using the same actual reader admission gate.

OpenITI round-3 entries are admitted as **Tier B only** using the existing
OpenITI mARkdown importer: the publisher's exact reviewed registry, source and
variant licence/rights, URL, byte length, SHA-256, source revision, credits and
explicit non-store/non-commercial-training flags must all agree. Reading
preserves the existing importer's structural headings and page annotations;
metadata and technical markup are not treated as reading text. This is not
blanket admission of other NC-SA files or independently verified underlying
editions.

## Priority witnesses

- Dieterici 1883–1886, three Arabic **selections** of the Ikhwān al-Ṣafāʾ
  (not the whole Rasāʾil).
- Ibn al-Nadīm, Flügel/Roediger/Müller 1871–72; Ben Sira 1858. Two Arabic
  handwritten witnesses are separate review cases.
- Al-Fārābī, Dieterici 1892 German translation (Wellcome Collection
  [byqgenay](https://identity.wellcomecollection.org/works/byqgenay), PDM);
  distinguish this collection from each individual treatise and from the
  1890 Arabic edition. Acquire from exact item OCR or Commons scan.
- Averroes, Müller 1859 Arabic edition, [Bavarian Academy digital
  publication](https://tll-open.badw.de/de/003403819) CC BY 4.0, with
  credit and source URL retained. An observed unregistered PDF under the
  Averroes author directory is not presumed to be this licensed scan.
- Arabic and Latin Corpus (ALCorpus) and SCTA are already represented in
  the dataset. Reconcile all variants to the reader; audit Corpus Corporum
  and other independently licensed sources at the edition level. The
  exact identity of the separately named “CorLat” corpus is not confirmed.

## Exit criteria

A gap closes only once the particular e-text is verified, catalogued,
mapped to a reader ticket, and can open. Mere metadata, scans, or a queued
job do not satisfy this criterion. Publish the exact remaining counts by
status and do not claim zero gaps before the reconciliation confirms it.

## Arabic Van Dyck book slices

[eBible’s edition notice](https://ebible.org/arb-vd/copyright.htm) identifies
the Syrian Mission translation contributed by the American Bible Society
as public domain. The [verse-per-line archive](https://ebible.org/Scriptures/arb-vd_vpl.zip)
and its uncompressed text matched both SHA-256 pins in
`tool/arabic_vocalized_works.json`. Its 31,104 distinct verse records split
into 66 book files using the byte-preserving procedure in
`tool/mirror_vocalized.py`. Each file matched its registry digest, byte
count and corresponding variant in Hugging Face revision
`8345f1693f0204ac5a2c75027114a1d201dc13cc`.

The catalogue omitted the rights fields on these rows. The reader accepts
that omission only for matching book, source, credit, licence, quality,
URL and file pins. Any new rights field requires review. The VPL reader
keeps the publisher’s chapter and verse numbers, maps eleven book codes to
USFM and uses the same numbering scheme as the complete Van Dyck edition.
