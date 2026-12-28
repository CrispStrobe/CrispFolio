# Reformed & Puritan Library (Reformed Books Online audit)

This collection brings cleared Reformed and Puritan primary texts indexed or hosted by
[Reformed Books Online](https://reformedbooksonline.com/) into CrispFolio under strict
per-file licence verification ([`CORPUS_LICENCE_TIERS.md`](CORPUS_LICENCE_TIERS.md)).

No blanket site statement is treated as a rights grant. Every hosted PDF, linked open-access
edition, and upstream transcription was inspected individually.

## Tier A (`reformed-library-a`, store-eligible — 65 works)

### 1. Cleared Reformed Books Online exclusive editions (17 works)

All 58 PDFs listed on `https://reformedbooksonline.com/exclusive-books-to-rbo/` were
downloaded and inspected on 2026-12-28:

- **Admitted — Public Domain (16 works, `LicenseRef-Public-Domain`)**:
  - Archibald Alexander, *God, Creation & Human Rebellion: Lecture Notes on Systematic Theology* (1818, transcribed by Charles Hodge; RBO 2023) — **Chapters 1–17 only (PDF pp. 33–215)**; third-party 2019 foreword (Maurice Roberts) and introduction (James M. Garretson) are excluded.
  - English Puritan Ministers, *A Refutation of the Errors of Separatists* (c. 1604–1609; RBO 2025, explicitly placing the work and editor's introduction wholly in the public domain).
  - Richard Baxter, *On Worship and Catholicity against Separatism and John Owen* (1684; RBO 2024).
  - Jeremiah Dyke, *Of Quenching and Not Quenching of the Spirit* (d. 1620; RBO 2018).
  - Westminster Assembly, *A Short Declaration by Way of Detestation of the Doctrine that God is the Author of Sin* (1645; RBO 2020).
  - Lucas Trelcatius, Jr., *Of the Principles of Sacred Divinity* (1610; RBO 2018).
  - Thomas Johnson, *Stand Up to Your Christian Belief* (1640; RBO 2022).
  - Anthony Burgess, *On Vain Disputing* (1652; RBO 2014) and *Professing Christians are Externally in Covenant with God* (1652; RBO 2015).
  - Francis Roberts, *On the Moral Law and Judicial Law* (1675; RBO 2015), *On the Moral Law and the Law of Nature* (1675; RBO 2015), and *Directions for the Right Singing of Scripture Psalms* (1675; RBO 2025).
  - Richard Rogers, *A Sweet Meditation* (1612; RBO 2014) and *Two Sermons on Conversion from Isaiah 55:1–2* (1612; RBO 2014).
  - Samuel Rutherford, *On the Baptism of the Children of Adherents* (1642; RBO 2014) and *A Defense of the Church of Scotland* (1644; RBO 2015).
- **Admitted — `CC-BY-4.0` (1 work, download-only with attribution)**:
  - Juan Pérez de Pineda, *The Epistle of Consolation to Those Imprisoned by the Inquisition* (1560; tr. Charles F. Johnson from the 1874 Madrid edition; RBO 2019).

#### Excluded / held RBO exclusive PDFs (41 of 58)

- **37 excluded (`CC BY-ND 4.0`)**: RBO uses `CC BY-ND 4.0` not only on modern essays by Travis Fentiman, but also on modernized/translated historical editions (including Rutherford's *The Gospel is Conditional* and Calderwood's *Propositions on Indifferent Things*). CrispFolio excludes all `noDerivatives` licences; where available, original historical editions are sourced directly from EEBO-TCP instead.
- **3 excluded (copyrighted / unstated)**: Two 2014 essays carrying `Copyright © 2014, Travis Fentiman`, and one unstated TOC/index file.
- **1 held (conditional dedication)**: Henry Alting, *A Disputation on the Light of Nature* (tr. T. Fentiman, RBO 2022), which places the translation in the public domain *"to be used only for godly [purposes]"* — held out of unconditional Tier A because of the field-of-use restriction.

### 2. Early Modern Reformed & Puritan classics via EEBO-TCP (48 works, `CC0-1.0`)

RBO indexes the 7,000+ Puritan and Reformed works of EEBO-TCP (*Project Puritas / Puritan Search*). Rather than importing downstream re-edited editions with "All rights reserved" wrappers, CrispFolio acquires the upstream hand-keyed TEI XML files directly from `github.com/textcreationpartnership/<TCP>` under **CC0 1.0 Public Domain**:

- **Westminster Assembly**: *The Confession of Faith, Larger and Shorter Catechisms* (`A34242`, 1671).
- **Systematic & covenant theology**: William Perkins (*A Golden Chaine* `A09339`, *Cases of Conscience* `A09365`, *A Reformed Catholike* `A09453`), William Ames (*Marrow of Sacred Divinity* `A25291`, *Conscience* `A69129`), James Ussher (*Body of Divinitie* `A64622`), Edward Leigh (*Systeme or Body of Divinity* `A47625`), Francis Roberts (*Mysterium & Medulla Bibliorum* `A57385`), Thomas Watson (*Body of Practical Divinity* `A65285`, *Art of Divine Contentment* `A65276`), David Dickson (*Therapeutica Sacra* `A35955`, *Truths Victory over Error* `A35959`), Theodore Beza (*Briefe and Pithie Summe* `A68595`), Heinrich Bullinger (*Fiftie Godlie and Learned Sermons*, Decades 1–2, `A17183`).
- **John Owen**: *Justification* (`A53686`), *Pneumatologia* (`A53720`), *Communion with God* (`A53713`), *Mortification of Sin* (`A53715`), *Indwelling-Sin* (`A53712`), *Glory of Christ* (`A53707`).
- **Scottish Covenanters & ecclesiology**: Samuel Rutherford (*Lex, Rex* `A57975`, *Due Right of Presbyteries* `A57969`, *Joshua Redivivus / Letters* `A57970`, *Survey of the Spirituall Antichrist* `A57980`), George Gillespie (*Aaron's Rod Blossoming* `A42757`, *CXI Propositions* `A42763`, *Dispute Against English-Popish Ceremonies* `A01760`), James Durham (*The Law Unsealed* `A37046`), Richard Hooker (*Lawes of Ecclesiasticall Politie*, Books 1–4, `A03590`).
- **Practical, devotional & Reformation classics**: Richard Baxter (*Saints Everlasting Rest* `A27017`, *Gildas Salvianus: The Reformed Pastor* `A26932`, *A Christian Directory* `A26892`), Richard Sibbes (*Bruised Reede* `A12171`, *Soules Conflict* `A12198`), John Flavel (*Fountain of Life* `A39663`, *Mystery of Providence* `A39659`), Jeremiah Burroughs (*Rare Jewel of Christian Contentment* `A30598`), Thomas Goodwin (*Returne of Prayers* `A01902`), Anthony Burgess (*Spiritual Refining* `A30243`), William Gouge (*Of Domesticall Duties* `A68107`), Thomas Shepard (*The Sound Beleever* `A59685`), John Bunyan (*The Pilgrim's Progress* `A30170`), Thomas Cranmer (*Defence of the True and Catholike Doctrine of the Sacrament* `A19571`), John Jewel (*Apologie of the Church of England* `A04459`), William Tyndale (*Parable of the Wicked Mammon* `A14144`), John Knox (*First Blast of the Trumpet* `A04928`), John Calvin (*Sermons on Ephesians*, tr. Arthur Golding, `A17705`).

Original early-modern spelling is preserved; long s (`ſ`) is normalized to `s`, `vv` to `w`, end-of-line hyphens are joined, and standard contractions are expanded.

## Tier B (`reformed-library-b`, optional restricted open — 7 works)

### Cotton Mather, *Biblia Americana* (Mohr Siebeck Open Access, `CC-BY-SA-4.0`)

Seven published volumes of Cotton Mather's *Biblia Americana* (1693–1728), edited under general editor Reiner Smolinski and executive editor Jan Stievermann and published by Mohr Siebeck (unchanged ebook editions 2024), carry Mohr Siebeck's explicit copyright-page grant:

> *"This publication is licensed since 05/2026 under the license 'Creative Commons Attribution – ShareAlike 4.0 International' (CC BY-SA 4.0)."*

| Volume | Scope | Editor | eISBN |
| --- | --- | --- | --- |
| Vol. 1 | Genesis | Reiner Smolinski | `978-3-16-163498-7` |
| Vol. 2 | Exodus–Deuteronomy | Reiner Smolinski | `978-3-16-163499-4` |
| Vol. 3 | Joshua–2 Chronicles | Kenneth P. Minkema | `978-3-16-163500-7` |
| Vol. 4 | Ezra–Psalms | Harry Clark Maddux | `978-3-16-163501-4` |
| Vol. 5 | Proverbs–Jeremiah | Jan Stievermann | `978-3-16-163502-1` |
| Vol. 9 | Romans–Philemon | Robert E. Brown | `978-3-16-163503-8` |
| Vol. 10 | Hebrews–Revelation | Jan Stievermann | `978-3-16-163504-5` |

- **Scope imported**: Part 2 (*The Text* — Mather's commentary and accompanying scholarly notes, segmented by publisher PDF chapter bookmarks), excluding front matter, bibliography, and indices.
- **Tier B boundaries**: Excluded from App Store builds. Mohr Siebeck also includes a text-and-data-mining reservation under § 44b UrhG; all seven volumes are marked `commercial_training_candidate: false` and offered strictly for optional reading under `CC-BY-SA-4.0`.

## Excluded RBO categories

- **Fair Use excerpts** of modern copyrighted works (e.g., Richard Muller, modern commentaries/translations).
- **AI translations** linked on RBO without open redistribution licences (Monergism *"All rights reserved"* e-books, *The Faith Received* at Mere Orthodoxy, and unlicensed Discord/Substack translations).
- **Internet Archive Controlled Digital Lending** links and US-only non-renewal Loeb volumes.

## Publication receipt

- **Hugging Face dataset**: `cstr/crispfolio-sources` at immutable commit `b9db52725ebdcfbdcf326e04d8820ea8a55b251b`
- **Publication workflow run**: [reformed-library-publish.yml #52403061706](https://github.com/CrispStrobe/CrispFolio/actions/runs/52403061706)
- **Verified totals**: 72 works (65 Tier A in `reformed-library-a`, 7 Tier B in `reformed-library-b`), 7,401 sections, 126,381 paragraphs, 11,837,297 words, 76,372,110 TEI bytes; Dart smoke import verified 72/72 packs (`41,007` passages, `11,907,527` tokens).
- **Pinned release & revision files**: [`tool/reformed_library_release.json`](../tool/reformed_library_release.json) and [`tool/reformed_library_revision.json`](../tool/reformed_library_revision.json).

## Verification and reproduction

```sh
python3 -m unittest discover -s tool -p test_reformed_library.py -v
python3 tool/reformed_library.py --cache /path/to/cache --output /path/to/out
dart run packages/folio_import/tool/reformed_library_pack_smoke.dart tool/reformed_library_release.json /path/to/out
python3 tool/reformed_library_index.py --registry tool/reformed_library_release.json --revision b9db52725ebdcfbdcf326e04d8820ea8a55b251b
python3 -I tool/generate_works.py SOURCES reformed-library-a reformed-library-b
python3 tool/verify_catalog.py
```
