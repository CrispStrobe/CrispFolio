# Otzar historical commentary recovery (2026-12-30)

The current Otzar discovery links and official Sefaria export index
`b271cadec2cb978599a7742a7626eefc37a41cfa` were compared against the immutable
HF catalogue `5c930f1e9c2fbb47abaa7e73ffd79b8824e36251`, existing direct-reader
source paths, and accepted registry paths. This conservative comparison
excluded even reserved direct editions and found 626 titles without an exact
registered source path (838 edition records). This does **not** measure titles
absent from CrispFolio, since alternate editions can already exist. Discovery
HTML remains ephemeral.

## Historical source recovery

A new exact-source review of 24 historical prints in Dicta's pinned 1,205-record
[release manifest](https://github.com/Dicta-Israel-Center-for-Text-Analysis/Dicta-Library-Download/blob/992e6b563afa15a504fba9c05a1c622dbc592dbe/books.json)
uses its explicit [CC BY-SA 4.0 download grant](https://github.com/Dicta-Israel-Center-for-Text-Analysis/Dicta-Library-Download/blob/992e6b563afa15a504fba9c05a1c622dbc592dbe/README.md).
The following 22 print witnesses have matching Hebrew-letter sequences and
identical numeric page inventories in both plain OCR and machine-pointed files:

| Source family | Print witnesses | Variants |
| --- | ---: | ---: |
| Yitzchak Meir Rothenberg Alter, Chiddushei HaRim (tractate commentaries) | 7 | 14 |
| Solomon Luria, Yam shel Shelomoh | 6 | 12 |
| Joshua Isaac Shapira, Noam Yerushalmi | 4 | 8 |
| Ezekiel Landau, Tziyyun LeNefesh Chayyah | 2 | 4 |
| Joseph ibn Migash, Bava Batra and Shevuot | 2 | 4 |
| Moses Halava, Pesachim | 1 | 2 |

2,763 matched source-page IDs per layer; 3,859,105 Hebrew-script words
in the pointed layer, of which 3,203,920 bear vowel marks. The OCR and
machine-generated niqqud/meteg are **not** independently proofread and cannot
be treated as scholarly reference gold. The page labels correspond to source
archives, not canonical Talmud folios. Printed edition scope and missing
numeric IDs remain explicit. No images, OCR HTML or proprietary website
catalogue content are imported. The release manifest (not the older author's
death date alone) supplies the digital edition grant. Some independently
licensed Sefaria prints differ in publication year and segmentation; never
combine their grant or content with these Dicta variants.

Two pairs withheld: Ra'ah on Ketubot (pointed/plain Hebrew-letter drift) and
Tzlach Beitzah (page inventories differ). Their metadata and precise rejection
reasons are recorded in `tool/otzar_dicta_historical_audit.json`.

## Independent Tier A addition

*Tosafot Yeshanim on Yevamot*, Vilna edition, was formerly held because
Sefaria's exact index has no individual author topic. The anonymous Tosafist
collection identity, source base title Yevamot, source edition and exact
public-domain export/live API grant agree; an empty author-topic list is
expected here and is pinned explicitly. This is a separate transcription,
not an OCR witness. The source supplies 469 numbered comment segments,
38,598 Hebrew-script words. No inferred commentary-to-base-text alignment
is asserted. See `tool/otzar_tosafot_yevamot_audit.json` for the precise
reviewed export and edition grant.

Haflaah on Ketubot has a live PD label but a truncated NLI source URL; hold
until exact bibliographic provenance is established. Earlier holds remain in
force, including conflicting grants, incomplete/corrupt Be'eri Bavli PDFs,
and unresolved Meiri edition identity.

## Publication

Local checks: 64 Otzar unit tests, six navigation-generator tests, 13 Dart
parallel Judaica tests, all 45 real reader packs (5,995 passages), an independent
byte/page comparison and catalogue collision preflight.

45 exact, hash-pinned variants in `tool/otzar_commentary_recovery_editions.json`
(44 Tier B OCR and one Tier A transcription): 87,482,301 payload bytes.
The registry is gated by independent source reacquisition, real reader
checks, latest-catalogue collision preflight and immutable HF write/readback
receipt. The same shared publication queue serializes catalog writers; reader
indices activate only upon receipt. No new application CI jobs are needed.
