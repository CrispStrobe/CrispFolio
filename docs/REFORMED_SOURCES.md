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

## Wave 2 Tier A expansion (`reformed-library-a` +119 works -> **184 Tier A total**)

Auditing the remaining 416 PDFs in Reformed Books Online's media library cleared two additional born-digital public-domain editions (while confirming that the 2024/2026 Discord/AI Latin-to-English translations lack open redistribution grants and remain excluded), and Text Creation Partnership's `CC0-1.0` Evans-TCP (`N...`), ECCO-TCP (`K...`), and EEBO-TCP (`A...`/`B...`) repositories supplied 117 additional landmark Reformed & Puritan classics:

- **2 newly audited RBO public-domain PDFs (`LicenseRef-Public-Domain`)**: Thomas Boston, *A Discourse on the Experimental Knowledge of Christ* (c. 1712–1715; RBO 2025) and Robert L. Dabney, *Vindicatory Justice Essential to God* (1881; RBO 2018).
- **24 Colonial American & 18th-Century Reformed classics (Evans-TCP & ECCO-TCP, `CC0-1.0`)**: **Jonathan Edwards** (9 works: *Freedom of Will* `N05663`, *Religious Affections* `N04635`, *Original Sin Defended* `N06399`, *Two Dissertations: End of Creation & True Virtue* `N07809`, *History of the Work of Redemption* `N13864`, *Thoughts on the Revival* `N04004`, *Discourses / Justification by Faith Alone* `N03467`, *Life of David Brainerd* `N05034`, *Sinners in the Hands of an Angry God* `N03833`), Thomas Boston (*Human Nature in Its Fourfold State* `N34404`), Samuel Willard (*Compleat Body of Divinity* `N02384`, *The Truly Blessed Man* `N00802`), Joseph Bellamy (*True Religion Delineated* `N05136`), Jonathan Dickinson (*Familiar Letters* `N04493`), Solomon Stoddard (*Safety of Appearing* `N00357`), Increase Mather (*Illustrious Providences* `N00296`), Cotton Mather (*Psalterium Americanum* `N01640`), George Whitefield (*Sermons* `N03789`), Gilbert Tennent (*Chief End of Man* `N04442`), John Gill (*Free Grace Displayed* `N06193`), John Brown of Haddington (*Compendious History of the British Churches* Vols. 1–2 `K102523.001`/`.002`), Philip Doddridge (*Hymns* `K077667.000`), and Isaac Watts (*Horæ Lyricæ* `K067329.000`).
- **93 additional Early Modern Reformed & Puritan classics (EEBO-TCP, `CC0-1.0`)**: Savoy Declaration (1659, `A52591`), Second London Baptist Confession (1677, `A34255`), Zacharias Ursinus (*Summe of Christian Religion* `A64611`), Peter Martyr Vermigli (*The Common Places* `A14350`), John Calvin (5 English editions: *Job*, *Deuteronomie*, *Galatians*, *Harmonie of the Three Evangelists*, *Acts*), Hugh Latimer (*27 Sermons*), John Knox (*Historie of the Reformation of Scotland*), John Owen (7 more: *Display of Arminianism*, *Of the Death of Christ*, *Saints Perseverance*, *Of Temptation*, *Psalm 130*, *Trinity*, *Exercitations on Hebrews*), Stephen Charnock (*Existence and Attributes of God*), William Gurnall (*Christian in Compleat Armour*), Thomas Manton (*Jude*), Thomas Brooks (3), Thomas Goodwin (2), Jeremiah Burroughs (5), Richard Sibbes (3), Thomas Watson (4), John Flavel (4), Samuel Rutherford (4), William Guthrie (*Christian's Great Interest*), Hugh Binning (2), David Calderwood (2), Robert Rollock (*Thessalonians*), James Durham (4: *Revelation*, *Isaiah 53*, *Clavis Cantici*, *Scandal*), David Dickson (4: *Psalms* Vols. 1–3, *Matthew*), George Hutcheson (3: *John*, *XII Minor Prophets*, *Job*), John Bunyan (3), Richard Baxter (3), William Perkins (3), John Preston (4), John Ball (2), William Bridge (2), Thomas Hooker (3), John Cotton (2), Thomas Shepard (2), Joseph Alleine (*Alarme*), Matthew Mead (*Almost Christian*), John Howe (2), William Bates (*Harmony of the Divine Attributes*), and William Gouge (*Commentary on Hebrews*).

## Wave 3 Tier A expansion (`reformed-library-a` +120 works -> **304 Tier A total**)

Adds 120 individually `CC0-1.0`-verified Early Modern and 18th-century Reformed commentaries and classics from Text Creation Partnership (EEBO-TCP and Evans-TCP):

- **Whole-Bible & classic Puritan commentaries**: **Matthew Poole** (*Annotations upon the Holy Bible* Vols. 1–2, Gen–Rev), **John Trapp** (5 volumes: Ezra–Psalms, Proverbs–Daniel, XII Minor Prophets, Gospels & Acts, Epistles & Revelation), **Robert Leighton** (*Practical Commentary upon 1 Peter* Vols. 1–2 & *Sermons*), **Thomas Manton** (*190 Sermons on Psalm 119*, *Second* & *Fourth Volumes of Sermons*, *18 Sermons on 2 Thess. 2*, *Christ's Temptation & Transfiguration*), **David Dickson** (*All St. Paul's Epistles*), **Alexander Nisbet** (*Ecclesiastes*), **James Fergusson** (*Galatians & Ephesians*), **Paul Baynes** (*Ephesians 1*), **Nicholas Byfield** (*1 Peter 2*).
- **Major Reformed & Puritan classics (EEBO-TCP)**: **John Owen** (8 more -> 21 total: *True Nature of a Gospel Church*, *Reason of Faith*, *Dominion of Sin and Grace*, *Divine Originall of the Scriptures*, *Enquiry into Evangelical Churches*, *Of Schisme*, *Eshcol*, *Hebrews Ch. 6–10*), **John Calvin** (*Institution of Christian Religion* tr. Thomas Norton 1561, *Romans*, *Joshua*), **William Tyndale** (*Obedience of a Christen Man*, *Practyse of Prelates*), **John Jewel** (*Defence of the Apologie*), **John Foxe** (*Actes and Monuments* 1583), **Richard Baxter** (8 more), **John Bunyan** (5 more), **William Perkins** (6 more), **William Ames** (3 more), **Anthony Burgess** (5), **Edward Reynolds** (3), **James Ussher** (*Annals of the World*), **Jeremiah Burroughs** (2), **Richard Sibbes** (5), **Thomas Goodwin** (2), **Thomas Brooks** (3), **Thomas Watson** (4), **John Flavel** (4), **Samuel Rutherford** (3 more), **George & Patrick Gillespie** (3), **John Brown of Wamphray** (3), **Henry Scougal** (*Life of God in the Soul of Man*), **Robert Bolton** (2), **John Downame**, **Obadiah Sedgwick**, **Christopher Love**, **Thomas Vincent**, **John Howe**, **David Clarkson**, **Edward Polhill**, **William Twisse**, and **John Davenant**.
- **18th-century Evans-TCP classics**: **Jonathan Edwards** (4 more -> 13 total: *Distinguishing Marks*, *Humble Inquiry*, *Humble Attempt*, *Farewell-Sermon*), **Cotton Mather** (*Bonifacius*, *Manuductio ad Ministerium*), **Philip Doddridge** (*Rise and Progress of Religion in the Soul*), **Thomas Halyburton** (*Memoirs*), **John Witherspoon** (*Dominion of Providence*), **Thomas Doolittle** (*Lord's Supper*), and **Isaac Watts** (*Psalms of David Imitated*).

## Wave 4 Tier A expansion (`reformed-library-a` +46 works -> **350 Tier A total**)

Completes the EEBO/Evans-TCP Reformed & Puritan shelf with 46 final individually `CC0-1.0`-verified classics (45 English + 1 Latin):

- **Puritan & Reformed commentaries**: **William Greenhill** (*Exposition of Ezekiel* Vols. 1–3, Ch. 1–19), **John Owen** (*Hebrews* Ch. 1–2 `A53674` & Ch. 3–5 `A53675`, completing Owen's monumental Hebrews commentary to 23 Owen works total), **Thomas Manton** (*Epistle of James*, *Fifth Volume of Sermons*), **James Fergusson** (*Philippians & Colossians*, *1–2 Thessalonians*), **John Cotton** (*Ecclesiastes*, *Canticles*, *1 John*), **Thomas Adams** (*Second Epistle of Peter*), **William Gouge** (*Whole-Armor of God*), **Jeremiah Burroughs** (*Hosea* Ch. 1–3), **John Calvin** (*Psalms* tr. Arthur Golding 1571, *1–2 Timothy & Titus*, *Harmony of Matthew, Mark, Luke & John* 1610), **Martin Luther** (*Galatians* 1575, *Psalms of Degrees* 1577, *Special and Chosen Sermons* 1578).
- **Reformed orthodoxy, covenants & ecclesiology**: **Robert Baron** (*Metaphysica Generalis*, Latin `A31015`), **Samuel Rutherford** (*Christ Dying and Drawing Sinners* `A57964`, *Peaceable and Temperate Plea* `A57977`), **John Knox** (*Answer to a Great Number of Blasphemous Cavillations / On Predestination*), **Richard Hooker** (*Lawes of Ecclesiasticall Politie* Book V `A03594`), **Thomas Cartwright** (*Confutation of the Rhemists Translation*), **Edward Stillingfleet** (*Origines Sacrae*), **Richard Baxter** (*Catholic Theologie*, *Methodus* / *Reasons of the Christian Religion*, *Reformed Liturgy*), **John Bunyan** (*Holy War*, *Come and Welcome*, *Sighs from Hell*), **William Perkins** (*Whole Treatise of the Cases of Conscience* / *Prophesying* & *Exposition of the Creed*), **John Flavel** (*Navigation Spiritualized*, *Husbandry Spiritualized*, *Pneumatologia*), **Thomas Goodwin** (*Christ Set Forth*, *Child of Light Walking in Darkness*), **Thomas Brooks** (*Precious Remedies*, *Unsearchable Riches*, *Apples of Gold*), **Richard Sibbes** (*Fountain Sealed*, *Bowels Opened*), **John Preston** (*New Covenant*, *Breast-Plate of Faith*), **Jonathan Edwards** (*Narrative of Surprising Conversions*, *Sermons on Various Important Subjects*), and **Cotton Mather** (*Magnalia Christi Americana* / *Ratio Disciplinae*).

## Publication receipts

- **Wave 1 (72 works — 65 Tier A, 7 Tier B)**:
  - HF dataset `cstr/crispfolio-sources` at immutable commit `b9db52725ebdcfbdcf326e04d8820ea8a55b251b`
  - Workflow run: [reformed-library-publish.yml #52403061706](https://github.com/CrispStrobe/CrispFolio/actions/runs/52403061706)
  - Totals: 7,401 sections, 126,381 paragraphs, 11,837,297 words, 76,372,110 TEI bytes; Dart smoke 72/72 packs (41,007 passages, 11,907,527 tokens).
- **Wave 2 (119 Tier A works)**:
  - HF dataset `cstr/crispfolio-sources` at immutable commit `01a9f4e44941073eed2380199bf452d826b9dac3`
  - Workflow run: [reformed-library-wave2-publish.yml #52479108583](https://github.com/CrispStrobe/CrispFolio/actions/runs/52479108583)
  - Totals: 11,531 sections, 128,148 paragraphs, 21,631,694 words, 133,184,101 TEI bytes; Dart smoke 119/119 packs (41,428 passages, 21,663,398 tokens).
- **Wave 3 (120 Tier A works)**:
  - HF dataset `cstr/crispfolio-sources` at immutable commit `08f88beae6f8849b2289a966dd4a6acaf74f10c4`
  - Workflow run: [reformed-library-wave3-publish.yml #52516121084](https://github.com/CrispStrobe/CrispFolio/actions/runs/52516121084)
  - Totals: 14,611 sections, 196,110 paragraphs, 21,030,579 words, 134,946,277 TEI bytes; Dart smoke 120/120 packs (43,689 passages, 21,081,613 tokens).
- **Wave 4 (46 Tier A works)**:
  - HF dataset `cstr/crispfolio-sources` at immutable commit `2d5a8c19930caaaa9268c130a98b60339abf7fb9`
  - Workflow run: [reformed-library-wave4-publish.yml #52547865526](https://github.com/CrispStrobe/CrispFolio/actions/runs/52547865526)
  - Totals: 4,169 sections, 53,242 paragraphs, 7,607,431 words, 47,412,278 TEI bytes; Dart smoke 46/46 packs (12,818 passages, 7,624,159 tokens).
- **Combined totals**: **357 works** (**350 Tier A** in `reformed-library-a`, **7 Tier B** in `reformed-library-b`), **62,107,001 words**, **391,914,766 TEI bytes**.
- **Pinned release & revision files**: [`tool/reformed_library_release.json`](../tool/reformed_library_release.json), [`tool/reformed_library_wave2_release.json`](../tool/reformed_library_wave2_release.json), [`tool/reformed_library_wave3_release.json`](../tool/reformed_library_wave3_release.json), [`tool/reformed_library_wave4_release.json`](../tool/reformed_library_wave4_release.json), and [`tool/reformed_library_revision.json`](../tool/reformed_library_revision.json).

## Verification and reproduction

```sh
python3 -m unittest discover -s tool -p test_reformed_library.py -v
python3 tool/reformed_library.py --cache /path/to/cache --output /path/to/out
python3 tool/reformed_library_wave2.py --cache /path/to/cache --output /path/to/out2
python3 tool/reformed_library_wave3.py --cache /path/to/cache --output /path/to/out3
python3 tool/reformed_library_wave4.py --cache /path/to/cache --output /path/to/out4
dart run packages/folio_import/tool/reformed_library_pack_smoke.dart tool/reformed_library_release.json /path/to/out
dart run packages/folio_import/tool/reformed_library_pack_smoke.dart tool/reformed_library_wave2_release.json /path/to/out2
dart run packages/folio_import/tool/reformed_library_pack_smoke.dart tool/reformed_library_wave3_release.json /path/to/out3
dart run packages/folio_import/tool/reformed_library_pack_smoke.dart tool/reformed_library_wave4_release.json /path/to/out4
python3 tool/reformed_library_index.py --registry tool/reformed_library_release.json --revision b9db52725ebdcfbdcf326e04d8820ea8a55b251b
python3 tool/reformed_library_index.py --registry tool/reformed_library_wave2_release.json --revision 01a9f4e44941073eed2380199bf452d826b9dac3
python3 tool/reformed_library_index.py --registry tool/reformed_library_wave3_release.json --revision 08f88beae6f8849b2289a966dd4a6acaf74f10c4
python3 tool/reformed_library_index.py --registry tool/reformed_library_wave4_release.json --revision 2d5a8c19930caaaa9268c130a98b60339abf7fb9
python3 -I tool/generate_works.py SOURCES reformed-library-a reformed-library-b
python3 tool/verify_catalog.py
```
