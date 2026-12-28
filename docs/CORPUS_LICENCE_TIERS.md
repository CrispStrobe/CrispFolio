# Corpus licence tiers

- **A**: public domain, CC0, permissive attribution/software licences (MIT, BSD,
  Apache, MPL), or a separately reviewed equivalent; App Store eligible subject
  to attribution and packaging requirements.
- **B**: optional separately downloadable open texts including GPL, LGPL, AGPL,
  CC BY-SA, CC BY-NC and CC BY-NC-SA, ODbL. Not App Store eligible, not a blanket
  permission for commercial use or model training. Preserve each edition's
  licence, notices and corresponding source; keep independent variants separate.
- **Excluded**: ND, research-only, unverified/custom terms unless separately
  cleared. Do not remove private texts imported by a reader. Legacy HF rows
  remain unchanged; classification snapshots report their status.

The app's catalogue filter exposes A/B and download gating uses the same
classification. Software dependencies and Store build licence gate are
unchanged. No Tier B texts are bundled. Legacy restricted-verbatim Quran
entries are excluded from the downloadable corpus in the new policy.
The HF publisher generates a per-variant classification index at
`audit/licence-tiers-<digest>.jsonl` in the same leased commit as new payloads;
the original manifest licence stays authoritative. This is a snapshot, not
a grant, and later independent publications may require regeneration.

## AR-VOC: Tashkeela 0.3 pilot

Original upstream ZIP downloaded from SourceForge, SHA-256
`bfa2353cabaf4f1e8962f411201e4a4f936a70fa4981758d8994b35d7cf37b33`.
Its AUTHORS, COPYING (GPL version 2), readme and citation are mirrored with
the selected verbatim source files and reading CSVs. The data paper is
Zerrouki and Balla (2017), doi:10.1016/j.dib.2017.01.011. Corpus documentation
declares manual vocalization, but a header scan found 69 of 97 classical
files say vocalization and pagination were done automatically. Those files
are **not** admitted to this first batch, nor modern sources or files with
uncleared modern edition material. Retain the publisher's licence and
attribution; no independent guarantee of the underlying Shamela editions
or the correctness/origin of every mark.

Nine selected source documents span the 10th–19th centuries:
al-Ǧaṣṣāṣ, al-Āǧurrī, al-Ǧuwaynī, al-Suhaylī, Ibn Taymiyya, two works of
Ibn Qayyim, al-Zaylaʿī, and al-Šawkānī. Several files are **excerpts**, not
complete books. All are source-supplied, unverified, unassigned to training/
test; no inferred marks or OCR. Preserve the exact original bytes alongside
the derived reading CSV, with source-file hashes, segment references and
full GPL notices. Verify HF readback before pinning new reader URLs.

Further investigation: Graeco-Arabic TEI CC BY-SA editions are now eligible
for Tier B but were sparsely marked in the prior screening; do not describe
them as fully vocalized. Revisit Arabic Wikisource edition-specific edits,
OpenITI CC BY-NC-SA, Sunnah corpus CC BY-SA, and the 69 auto-labelled Tashkeela
files separately; never use those files as gold vocalization by default.

### HF publication verification (2026-12-26)

Immutable HF revision `7413552d3bfec3a2a940a20c8076929b42942eaf`:
nine reading CSVs, nine original source files, four GPL notice/provenance
files, audit `arabic-vocalized-794877189babd5a5.json`, tier snapshot
`licence-tiers-d4e16efcc703404b.jsonl`, manifest and both source/variant
catalogs were independently downloaded and checked (27 files). The nine
variants are explicitly Tier B and not store eligible. Reader entries pin
both the immutable revision and CSV SHA-256.

### Second Tashkeela batch (2026-12-28)

[Six further classical source witnesses](ARABIC_TASHKEELA_2.md) add 1,405,222 words. The archive and source hashes, local conversion and HF byte readback passed. Reader URLs pin HF revision `d8a3617712e58f884c149fa19067125a92e490b5`. Tier B restrictions remain unchanged.
