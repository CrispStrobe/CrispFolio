# Otzar historical rabbinic witnesses (fourth batch, 2026-12-29)

61 title-level author/index checks and 77 exact Hebrew version records reviewed
using live Sefaria API metadata. 55 dated Public Domain versions matched the
official export; five tiny partial witnesses are held pending identification.
50 editions are locally staged, including 47 transcriptions/digitizations
of unspecified method and three explicitly described, public-domain OCR releases.
Total: 142,807,403 source bytes; 73,397 nonempty source segments; 16,457,736
Hebrew-script word tokens, not distinct words. Source segmentation is not
necessarily the reader passage count. No independent proofreading or complete
edition claim.

Priority: Noda BiYehudah, Radbaz six volumes, Ri Migash, Rivash, Rosh,
Maharam of Rothenburg (four edition witnesses), Maharashdam, Maharit,
Chatam Sofer, Tashbetz, Rema, Terumat HaDeshen, the Coronel Geonic anthology;
early Hasidic and Musar texts including Toldot Yaakov Yosef, Degel Machaneh
Ephraim, Beit Aharon, Peri Tzadik, Yismach Moshe and others.
The edition-specific OCR releases of Maharam of Padua, Ran and Akiva Eiger
are explicitly distinguished from the CC BY-SA Dicta Library downloads.

Holds: 15 unknown/blank licence records, one conflicting Wikisource share-alike
source marked PD by Sefaria, two unambiguously unavailable export paths,
two later/undated candidates and two versions outside this Tier A historical
selection; additionally five tiny extracts (Rosh 1607 and 1885, Bayit Chadash
1697, Maharshal 1768 and Chatam Sofer typed 1855). See
`tool/otzar_rabbinic_version_audit.json` for individual records and reasons.
Additional independent licence/edition review is required for held versions;
do not infer PD from print date alone.

## OCR quality correction

Four earlier exact Sefaria editions were classified as transcriptions despite
explicit source version notes identifying OCR: Nishmat Chayyim (1876), Avkat
Rokhel (1859), Ibn Ezra HaKatzar on Exodus (1840) and Halakhot Ketanot (1897).
The generated reader labels now derive OCR status from those notes, and
the fourth registry carries a guarded metadata-only HF correction, retaining
the exact payload hashes, paths, licences and prior immutable publication
revisions. No change to source bytes. The parent-leased catalog dry run
validated all four corrections.

## Verification

The source exports passed exact version/license and author-topic validation,
deduplication against the pinned HF catalogue and local source registry,
and an additive publication dry run. The largest monolithic reader pack
(14.8 MB source) exceeded local memory limits, so the narrow remote job checks
reader packs in small groups (large editions individually) prior to publication.
No reader pin is emitted until the remote publication and readback succeed.
If a large individual pack fails remotely, retain raw data and implement
logical subdivision that preserves source references rather than silently
dropping the edition.


## Reconciliation after hosted verification

All 50 staged editions passed the hosted reader verification (73,396 passages).
The original publication stopped safely before any write because the concurrently
published TorahCloud batch contained Degel Machaneh Ephraim (Korets 1810) and
Shivchei HaBesht (Kopyst 1815), with identical source URLs, licenses, sizes and
SHA-256 hashes. Their immutable HF files were read back independently at
e8c3e85f8b1ee0cd5bb822e2aa1a3f9c8557d5bf; the existing TC reader pins are retained.
The spelling variant of Moses Hayyim Ephraim's author ID is reconciled through
the identical authoritative Sefaria author topic, rather than inventing a
second copy. The full excluded rows remain in the registry's reconciled_exact
audit. 48 new Tier A editions remain (16,246,363 Hebrew-script words, 140,944,763
bytes, 72,179 reader passages already verified by the hosted run).

The replacement publisher preflights the current HF catalog before downloads
and again under the commit lease, and folds the 48 new rabbinic and 18 thought
editions into a single atomic publication. It retains existing immutable data,
validates both known overlaps, applies the four guarded OCR labels, marks the
six exact catalog rights holds, and only emits separate receipts after whole
bundle byte-for-byte readback. The original fourth-only publisher is superseded.
