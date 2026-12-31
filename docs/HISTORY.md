# History

Completed plan items and lanes, newest first.

## 2026-12-31

- **Classical-history sixth batch: 41 more public-domain e-texts (HF-mirrored Tier A).** Added **41 Project Gutenberg e-texts** (23.1 MB), expanding `classical-history` from 109 to **150 works** (103.7 MB). New translations include Terence (Riley), Plautus (Riley), Cato and Varro (Fairfax Harrison), Tibullus (T. C. Williams), Catullus (Ellis; Burton/Smithers), Lucretius (Trevelyan), Horace (Conington, 2 vols.), Ovid's *Metamorphoses*, *Amores*, *Ars Amatoria* and *Remedia Amoris* (Riley, 5 works), Virgil's *Aeneid* (Dryden; Mackail; Morris) and *Georgics* (Rhoades, 4 works), Phaedrus (Riley/Smart), Homer's *Iliad* and *Odyssey* (Pope, 2 works), Aristotle's *History of Animals* (Cresswell), Cicero's *De Amicitia*, *Letters to Atticus* vols. 1–3 (Peabody; Winstedt), Plutarch's *Romane Questions*, *Delay of the Divine Justice* and *Selected Essays* vols. 1–2 (Holland/Jevons; Peabody; Tucker; Prickard), Apollonius Rhodius's *Tale of the Argonauts* (Way/Gollancz), Proclus's *Commentary on Euclid* and *Theology of Plato* (Taylor, 3 works), Emperor Julian's *Works* vols. 1–2 (Wright), Cassiodorus's *Letters* (Hodgkin), Gildas's *On the Ruin of Britain* and Nennius's *History of the Britons* (Giles), Livy's *Roman History* Books I–III (Brodribb/Church/Freese) and Josephus's *Selections* (Thackeray). No PDFs or scans were ingested. Published at HF commit `ee81fc8d341100892fb33cf21ecff0471f494bbb`; all **150 files** verified remote by size/SHA-256 and the audit snapshot matches. All 70 collection tests pass.
- **Automated OCL EEBO-TCP intake, repeat-author seventh batch.** Added `ocl-repeat-authors-b07.json` with **200 further CC0 EEBO-TCP works** (131.2 MB) by already-cleared named authors, reusing author IDs: Puritan 152, Anglican 27, Quaker 7, Reformed 6, Presbyterian 3, Catholic 2, Baptist 2 and Congregational 1. Subjects: Christian life and society 43, controversy/apologetics 43, devotion/prayer 35, sermons 33, Bible commentary 16, church history/lives 12, theology 11, creeds/catechisms 4, church records/order 2 and Bibles/study helps 1. `early-modern-thought` now has **3,640 works** (35 Project Gutenberg + 3,605 EEBO-TCP, 1,450.7 MB). Published at `7440b7e` (200 new files, 131.2 MB); citation pins updated to `7440b7e`.

- **Sophocles Greek Lexicon OCR intake (DICT-11 delivered part, HF-mirrored).**
  - **Source and rights.** Added E. A. Sophocles, *A Greek Lexicon of the Roman and Byzantine Periods (from B.C. 146 to A.D. 1100)* (New York: Charles Scribner’s Sons, 1887; memorial edition 1914), public domain. Used the PatristicTextArchive compilation `PatristicTextArchive/pta_lexika@7697f2df412ddd5386fc4902b13f50e702b34cba` `Sophocles.json` (9,631,282 bytes, SHA-256 `b920350c59ed427e393c8bd40b5902e95e6f3fe72c52e5bc417bc4071363a9f8`, 46,916 entries), compiled from the Ionian University Sophocles Lexicon OCR/TEI via `open-greek/dilemma@6e56044`; PTA has no standalone LICENSE file, and the PTA README/sources README record the public-domain status and OCR provenance. Machine OCR errors remain (e.g. `ΤΙ` for `II` in references).
  - **HF mirror.** Published `lexicons/a/sophocles/Sophocles.json`, `README.md`, `SOURCES_README.md` and `metadata.json` at HF commit `f9a556d7cf5f14362ed8abddcf1bb18b718fc3ef` (parent `454ddede3ed41108e05168ff7a8b7583824e3345`), with byte/SHA-256 read-back verification; extended `tool/mirror_lexicon_sources.py` source registry.
  - **Reader integration.** Added `importSophoclesJson` (`packages/folio_import/lib/src/sophocles.dart`) handling `<b>`/`<br>` HTML and `&gt;` entities, preserving Greek headwords, first-line glosses and a `needs_review` layer on every entry. Added catalogue entry `sophocles` (ancient Greek, Tier A, `needs_review` note, byte/SHA-256/article verification) plus German/French title and edition localisations.
  - **Verification.** Synthetic and full local source tests (`sophocles_test.dart`, 46,916-article build, λόγος/θεός lookups and `needs_review`) plus `scripture_dictionaries_test.dart`, `jastrow_test.dart`, `dictionaries_test.dart`, `addresses_test.dart` and `aids_test.dart` pass **47 tests**; `dart analyze packages/folio_import packages/folio_tools` clean. Updated `docs/SOURCES.md`, `tool/lexicon_sources_audit.json` and `PLAN.md`.

- **Classical-history fifth batch: 36 more public-domain e-texts (HF-mirrored Tier A).** Added **36 Project Gutenberg e-texts** (22.9 MB), expanding `classical-history` from 73 to **109 works** (80.6 MB). New authors/translations include Pausanias (Shilleto), Juvenal/Persius/Sulpicia/Lucilius (Evans/Gifford), Euripides (Buckley; Wodhull/Morley), Sophocles (Campbell; Sheridan), Aeschylus (Morshead; Plumptre; Blackie), Homer (Butler's *Iliad* and *Odyssey*), Hesiod (Evelyn-White), Pindar (Myers), Theocritus (Calverley), Apollonius Rhodius (Seaton), Quintus Smyrnaeus (Way), Plutarch's *Lives* vols. 1–4 and *Morals* (Long/Stewart; Shilleto), Demosthenes (Kennedy; Pickard-Cambridge), Epictetus (Crossley; Rolleston; Higginson), Marcus Aurelius (Long; Chrystal), Cicero (*Letters* vol. 1, *Republic*, *De Officiis*) and Seneca (*Apocolocyntosis*; Harris; Miller). All translators' death dates were individually verified before inclusion, and no PDFs/scans were ingested. Published the raw e-texts and updated catalog, manifest, translations index, clearance registry and audit snapshot at HF commit `454ddede3ed41108e05168ff7a8b7583824e3345`; all **109 classical-history files** verified remote by size/SHA-256 and the snapshot matches. All 70 collection tests pass.
- **DICT-06: Jastrow 1903 collated, mirrored and packed (Tier A).**
  - **Source and converter.** Used the audited Sefaria small-dump snapshot (generation `1798681000843629`; sorted UTF-8 JSONL SHA-256 `c5279f64eda1f7fd6bf68c6d4f75a3a193b06dea34f403d4e3872913e4cc2622`, 32,512 ordered entries) and restored `tool/jastrow/convert.py`, `snapshot.py`, `test_convert.py` and `README.md` from `origin/main`. The unchanged TEI conversion has SHA-256 `055800054db19571724b0ab17f2069bb1be919237374f95ddf82d1b5fb98bf2b` (22,927,222 bytes). The old copyrighted merged XML files and unlicensed Jastrow-Book consolidation were not used.
  - **Print collation.** Added `tool/jastrow/collate.py`, `tool/jastrow/collation.json` and `test_collate.py`; checked six entries against Internet Archive scans `dictionaryoftarg01jastuoft` and `dictionaryoftarg02jastuoft`. `A01175` (p. 45) and `A01345` (p. 51) equivalences verified; `H00049` (p. 418) definition recovered (`Hăbay. Yeb. 115ᵇ bot. ...`); `Q00078` (pp. 774–775) definition and citations recovered (`(μέλαν, τό) black pigment, ink...`); `P01112` (p. 1102) and `U00622` (p. 1545) are bare printed headword pairs, so the source-gap marker is retained with a collation note and no manufactured gloss. Print-collated TEI: 32,512 entries, 22,927,862 bytes, SHA-256 `9c12ece49ea8f8d7754721e13d7ba24df76615d19f71c5af393fc4a04a6b2afe`.
  - **HF mirror and pack.** Published `Jastrow-1903.xml`, `Jastrow-1903-collated.xml`, `collation.json`, `README.md` and `metadata.json` under `lexicons/a/jastrow/` at HF commit `d5084d8bd7ddd7f82379a8c7ffdc660d5ed21438` (parent `47e070be35fcfdcfca9d9e620a63d005b53a6ce5`), with read-back verification; extended `tool/mirror_lexicon_sources.py` for local source staging. Built `packs/jastrow.folio.gz` with `packages/folio_tools/tool/jastrow_pack.dart`: 8,232,187 bytes, SHA-256 `06a32c034a8b6a086a66f12f719941a467308ed9068cb2b7018f4923f2dc53a9`, 32,512 articles, 135,115 tokens, 0 warnings; published it and updated `packs/index.jsonl` at HF commit `c34d9f86ab40ed8ec1d6628bf33da81d39034cd4`, then read back the pack and index by byte/SHA-256. Added catalogue entry `jastrow` (language `he`, public-domain Tier A) plus German/French title localisations.
  - **Verification.** `tool/jastrow` unit tests 9/9 pass; `FOLIO_LEXICON_SOURCES="$PWD/build/hf-crispfolio-sources" dart test packages/folio_import/test/jastrow_test.dart packages/folio_import/test/scripture_dictionaries_test.dart packages/folio_import/test/dictionaries_test.dart packages/folio_import/test/addresses_test.dart packages/folio_tools/test/aids_test.dart` passes 44 tests (including full 32,512-article build, headword lookup counts 9/3/4/1 for א/ברא/אבא/תתנא, and collated definitions/citations); `dart analyze packages/folio_import packages/folio_tools` clean; updated `docs/SOURCES.md`, `tool/lexicon_sources_audit.json`, `PLAN.md` (DICT-06 closed).

- **Automated OCL EEBO-TCP intake, repeat-author sixth batch.** Added `ocl-repeat-authors-b06.json` with **200 further CC0 EEBO-TCP works** (99.0 MB) by already-cleared named authors, reusing author IDs: Puritan 99, Anglican 75, Quaker 9, Reformed 7, Catholic 3, Presbyterian 3, Baptist 2, Lutheran 1 and Congregational 1. Subjects: controversy/apologetics 48, Christian life and society 47, sermons 39, devotion/prayer 24, Bible commentary 13, church history/lives 11, theology 9, creeds/catechisms 7 and Bibles/study helps 2. `early-modern-thought` now has **3,440 works** (35 Project Gutenberg + 3,405 EEBO-TCP, 1,319.5 MB). Published at `668d081ff0f8e1e58977d818acbd03ace3f89332` (200 new files, 99.0 MB); citation pins updated to `668d081ff0f8e1e58977d818acbd03ace3f89332`.

- **DICT-07: Georges 1843 full scan-provenance extraction mirrored (Tier A candidate corpus).**
  - **Source and tooling.** Restored the newer-main Georges 1843 extraction, TEI export, audit and tests from `origin/main` (`tool/georges1843.py`, `tool/georges_tei.py`, `tool/audit_georges1843.py`, `tool/test_georges1843.py`, `tool/GEORGES.md`, `tool/georges1843/`, `tool/data/georges1843_reviews.json`, `tool/data/georges1843_second_sample.json`, `app/assets/georges-1843-sample.xml`). ETH-Bibliothek Zürich scans remain PDM 1.0 (`Rar 45845`, DOI `10.3931/e-rara-102286`); no UZH/Zeno/BSB material was used.
  - **Full extraction and separation.** Reproduced both ETH volumes across 33,688 candidate articles (18,339 + 15,349), 63,646 sense rows and 54,454 snippets; 67 senses in 12 articles carry independent scan-excerpt corrections, while all remaining OCR senses stay unreviewed. TEI exports 33,595 articles with nonempty lemma and sense, sample TEI has 12 articles. Candidate JSONL/SHA-256 `2b580738ad4f900dcc148db6ff35e97a05db4355b2b1e683f5f247afe4649f33`, full TEI `b5930964fc46ef9eafc16c729fa3b96a516f6c33eb5402d43474864c3fc9f4b4`, reviewed sample TEI `149b89b5e336924579be2403ebc5379d41ee06f59445ee4cad5f2b67f2776d24`.
  - **HF mirror.** Published `lexicons/a/georges-1843/entries.jsonl` (42,432,174 bytes), `Georges-1843-OCR.xml` (25,760,612 bytes), `Georges-1843.xml` (27,496 bytes) and `metadata.json` (1,596 bytes) at HF commit `579ba337866a387d1685fefef0b2ab0a2c3464ab` (parent `2ba999cb6610516cbc99192b3662ecd527bc0864`), with read-back verification and receipt `tool/georges1843_published.json`; added repeatable publisher `tool/mirror_georges1843.py`. No app catalogue entry was added, preserving the reviewed/unreviewed separation and warning that OCR candidates are not gold labels.
  - **Verification.** `python3 -m unittest discover -s tool -p test_georges1843.py` passes 9/9; `audit_georges1843.py` records the diagnostic baseline (sample recovery before correction: 36/67 German excerpts, 54/212 snippets); regenerated TEI files match the audited hashes above; `py_compile` passes. Updated `docs/SOURCES.md`, `tool/lexicon_sources_audit.json`, `tool/GEORGES.md` and `PLAN.md`; also recorded PTA/Chaerephon Pape as CC BY-NC-ND 4.0 and held.
- **Automated OCL EEBO-TCP intake, repeat-author fifth batch.** Added `ocl-repeat-authors-b05.json` with **200 further CC0 EEBO-TCP works** (89.8 MB) by already-cleared named authors, reusing author IDs: Anglican 166, Quaker 10, Reformed 9, Catholic 5, Congregational 3, Baptist 3, Presbyterian 2, Lutheran 1 and Puritan 1. Subjects: Christian life and society 64, controversy/apologetics 57, sermons 23, church history/lives 22, devotion/prayer 15, theology 6, creeds/catechisms 5, Bible commentary 4, church records/order 2 and Bibles/study helps 2. `early-modern-thought` now has **3,240 works** (35 Project Gutenberg + 3,205 EEBO-TCP, 1,220.5 MB). Published at `2ba999c` (200 new files, 89.8 MB); citation pins updated to `2ba999c`.

- **Automated OCL EEBO-TCP intake, repeat-author fourth batch.** Added `ocl-repeat-authors-b04.json` with **200 further CC0 EEBO-TCP works** (68.9 MB) by already-cleared named authors, reusing author IDs: Anglican 155, Quaker 13, Reformed 10, Catholic 6, Presbyterian 6, Puritan 4, Baptist 3, Congregational 2 and Lutheran 1. Subjects: controversy/apologetics 60, Christian life and society 53, sermons 27, devotion/prayer 19, church history/lives 18, theology 13, Bible commentary 6, creeds/catechisms 3 and Bibles/study helps 1. `early-modern-thought` now has **3,040 works** (35 Project Gutenberg + 3,005 EEBO-TCP, 1,130.6 MB). Published at `dd04987` (200 new files, 68.9 MB); citation pins updated to `dd04987`.

- **Autenrieth Homeric Dictionary intake (DICT-11 delivered part, HF-mirrored).** Added the Perseus/Alpheios TEI of Georg Autenrieth's *A Homeric Dictionary for Schools and Colleges* (1891) as Tier B catalogue entry `autenrieth`.
  - Pinned `alpheios-project/aut` at `7c6322e1f7a9cca9c40f9ac9c12c844893744d79`, file `db/lexica/grc/aut/uautenrieth.xml` (4,286,227 bytes, SHA-256 `c08cd0fc2880328ae82bf04c9f62d7bec4cc39b63f7c2ec26a4bb0ef3c27e960`), mirrored with metadata at HF commit `be07fef1976cf25d31b996ddce7e3a37e78b8322` under `lexicons/b/autenrieth/`. The repository has no standalone LICENSE file; Perseus's CC BY-SA 4.0 terms are recorded with attribution.
  - Added `importAutenrieth` (9,824 entries; preserves Greek headwords, glosses and Homer citations), catalogue entry with byte/SHA-256/article-count verification, German/French title/error localisations.
  - Verified with synthetic coverage plus full local source build; `scripture_dictionaries_test.dart` and `aids_test.dart` pass (33 tests) and `dart analyze` is clean. Updated `docs/SOURCES.md`, `tool/lexicon_sources_audit.json` and the receipt.
- **Ramminger Neulateinische Wortliste intake (DICT-11 delivered part) and local Dictan converter.** Added the LiLa RDF Neulateinische Wortliste as Tier B `ramminger-nlw` with full HF mirroring.
  - **Source and rights.** Pinned `CIRCSE/NeulateinischeWortliste` at `b71eea21453af951dc0d91db6d4adbd08c8bff21`; RDF `dct:license` is Wikidata Q42553662 = **CC BY-NC-SA 4.0** while the README contains conflicting BY-NC-SA 3.0 badge and BY-SA 4.0 links, so the stricter CC BY-NC-SA 4.0 was recorded. Mirrored raw `ttl/NLW.ttl` (45,793,720 bytes, SHA-256 `e9a6eff5…`), README (996 bytes) and metadata under `lexicons/b/ramminger-nlw/`, plus generated `nlw.jsonl` (4,639,845 bytes, SHA-256 `ea572975…`) at HF commit `ee82bef287753a81997c68a6169063fea4e14077` (parent verified; readback receipt `tool/lexicon_sources_published.json`, 18 files total).
  - **Conversion and reader.** Added `tool/import_ramminger.py`, which parses the pinned Turtle into compact JSON Lines: **21,396 entries / 24,335 senses** preserving ordered German definitions, citation abbreviations and attestation quotations. Added `importRammingerJsonl`, catalogue entry `ramminger-nlw` (byte/SHA-256/article checks), German/French title and error localisations. Tier B remains download-only and omitted from store builds.
  - **Local UZH Dictan files.** Brought back the local `tool/import_dictan.py` + `tool/dictionary_tei.py` converter (from newer main) with its synthetic tests so a user-supplied UZH `.fdb` can be converted to TEI for personal reading like the Georges workflow; public redistribution stays pending written UZH clarification and Gaffiot 2016 remains excluded (CC BY-NC-ND 4.0).
  - **Verification.** `scripture_dictionaries_test.dart` (full local source build for 21,396 entries plus synthetic Ramminger/Elyot checks) and `aids_test` pass; `dart analyze` clean; Dictan converter unit tests 3/3 pass; remote HF tree confirmed `NLW.ttl`, `nlw.jsonl`, README and metadata at `ee82bef`.
- **Automated OCL EEBO-TCP intake, repeat-author third batch.** Added `ocl-repeat-authors-b03.json` with **200 further CC0 EEBO-TCP works** (75.9 MB) by already-cleared named authors, reusing author IDs: Anglican 96, Quaker 24, Catholic 23, Reformed 20, Presbyterian 13, Baptist 13, Congregational 8, Lutheran 2 and Puritan 1. Subjects: controversy/apologetics 61, Christian life and society 53, devotion/prayer 23, sermons 21, church history/lives 19, theology 10, Bible commentary 7, creeds/catechisms 4, church records/order 1 and Bibles/study helps 1; includes Erasmus, John Gother, Robert Parsons and Antonio de Guevara. `early-modern-thought` now has **2,840 works** (35 Project Gutenberg + 2,805 EEBO-TCP, 1,061.8 MB). Published at `1dfd018` (200 new files, 75.9 MB); citation pins updated to `1dfd018`.

- **Automated OCL EEBO-TCP intake, repeat-author Catholic/Reformed-priority batch.** Added `ocl-repeat-authors-b02.json` with **200 further CC0 EEBO-TCP works** (89.2 MB) by already-cleared named authors, reusing their existing author IDs and prioritizing Catholic then Reformed and other traditions: Catholic 51, Quaker 51, Presbyterian 32, Reformed 31, Baptist 17, Congregational 11, Lutheran 3, Puritan 3, Anglican 1. Covers controversy/apologetics 68, Christian life and society 55, church history/lives 21, devotion/prayer 18, theology 12, sermons 10, Bible commentary 5, church records/order 5, Bibles/study helps 3 and creeds/catechisms 3; includes Erasmus, John Gother, Robert Parsons, Antonio de Guevara, Thomas White, Pierre Matthieu, Alfonso Rodríguez and Bartolomé de las Casas. `early-modern-thought` now has **2,640 works** (35 Project Gutenberg + 2,605 EEBO-TCP, 985.9 MB). Published at `93f1f45` (200 new files, 89.2 MB); citation pins updated to `93f1f45`.

- **Dictionary intake DICT-05: Elementary Lewis and Elyot 1538 (HF-mirrored).** Added both Latin–English dictionaries with raw source mirroring and tests.
  - **Elementary Lewis (Tier B, CC BY-SA 4.0).** Mirrored the pinned Perseus XML `PerseusDL/lexica@1c34cdf/.../viaf2845558.viaf001.xml` (14,537,285 bytes, SHA-256 `f6087b2f…`) together with README and metadata under `lexicons/b/elementary-lewis/` at HF commit `c78bed43603876d1235f41653f00049239d7472f`. Extended `PerseusLexicon` to read `<entry>` files as well as `<entryFree>` (17,582 articles, no warnings) and generated `packs/elementary-lewis.folio.gz` (4,169,473 bytes, SHA-256 `5f054854…`) via `packages/folio_tools/tool/dictionaries.dart`, published at HF commit `8861e76040cf889538339bcda318fb93ed56313c`. Updated `_perseusPacks` to that revision and added the distinct `elementary-lewis` catalogue entry (size 4 MB) and German/French title localisations.
  - **Elyot 1538 (Tier A, CC0 1.0).** Mirrored EEBO-TCP `A21313.xml` (`textcreationpartnership/A21313@689a8012`, 4,289,921 bytes, SHA-256 `b2b6b3ee…`) with metadata under `lexicons/a/elyot-1538/` at HF commit `c78bed43`. Added `importElyot` reading the `dictionary` and `addition` divisions (26,338 articles; preserves early modern spelling/long s and keeps a section layer), catalogue entry `elyot-1538` with byte/hash/article checks, and German/French title/error localisations.
  - **Verification.** Extended `scripture_dictionaries_test.dart` with synthetic Elyot coverage and full local source builds (counts 8,674 / 5,896 / 6,134 / 26,338 plus 17,582 for Elementary Lewis) and all 8 tests pass; `aids_test` updated for the new Latin dictionary order and passes; `dart analyze` clean on changed files; remote HEAD checks confirmed both raw files and the packed text at the pinned HF revisions. Remaining dictionary lanes DICT-06–10 are in `PLAN.md`; DICT-06 was updated with the recovered Jastrow snapshot details from the newer main commits.
- **Automated OCL EEBO-TCP intake, repeat-author core batch.** Added `ocl-repeat-authors-b01.json` with **200 further CC0 EEBO-TCP works** (112.5 MB) by 200 named authors already cleared in earlier batches, reusing their existing author IDs: Christian life and society 51, controversy/apologetics 47, devotion/prayer 36, sermons 24, church history/lives 17, Bible commentary 10, theology 6, Bibles/study helps 4, church records/order 3 and creeds/catechisms 2. Extended `tool/ocl_eebo_intake.py` with `--include-existing-authors`; `early-modern-thought` now has **2,440 works** (35 Project Gutenberg + 2,405 EEBO-TCP, 896.7 MB). Published at `34d4e7c` (200 new files, 112.5 MB); citation pins updated to `34d4e7c`.

- **Perseus/Loeb coverage audit and classical-history third batch.** Audited Perseus and Loeb coverage. All **1,612 Greek** and **520 Latin** work XML files in `PerseusDL/canonical-greekLit` and `canonical-latinLit` are already represented in the reader collections (counts match the upstream trees exactly); Greek and First1K pins were current, and Latin was updated from `64c1f4f` to latest `b90cd90b` (10 commits/27 modified files, no new works). First1K has 1,204 work XML files and 1,203 are included (the excluded Coptic Mark has its own terms). Loeb is **not** complete: `ryanfb/loeb-copyright` lists 503 volume records, 276 marked U.S. public domain (124 pre-1923, 152 1923–1963 with non-renewed copyright), while Loebolus has 277 public-domain PDFs (3.7 GB); official HUP Loeb is not openly downloadable. Perseus includes many early Loeb editions/translations and Plato uses the public-domain Loeb translations, but not all public-domain Loeb volumes are encoded as open TEI, and U.S.-public-domain status alone does not establish worldwide clearance for every volume (translator dates must be checked per volume). Continued `classical-history` with **18 more Tier A PG e-texts** (no PDFs): Pliny the Elder's *Natural History* vols. 1–6 (tr. John Bostock, 1773–1846, and H. T. Riley, 1816–1878), Cassius Dio's *Roman History* vols. 1–6 (tr. Herbert Baldwin Foster, 1874–1906), Pliny the Younger's *Letters* (tr. William Melmoth, 1710?–1799; ed. F. C. T. Bosanquet, 1847–1928), Apuleius's *Golden Asse* (tr. William Adlington, 1566), and Lucian's *Works* vols. 1–4 (tr. H. W. Fowler, 1858–1933, and F. G. Fowler, 1870–1918). Added **22 further Tier A PG e-texts** (no PDFs), bringing the collection to **73 works** (57.7 MB): Diogenes Laertius's *Lives and Opinions* (tr. C. D. Yonge, 1812–1891); Athenaeus's *Deipnosophists* vols. 1–3 (tr. Yonge); Plotinus's *Complete Works* vols. 1–4 (tr. Kenneth Sylvan Guthrie, 1871–1940); Porphyry's *Select Works* (tr. Thomas Taylor, 1758–1835); Iamblichus's *Life of Pythagoras* and *On the Mysteries* (tr. Taylor); Prudentius's *Hymns* (tr. R. Martin Pope, 1865–1944); Petronius's *Satyricon* (tr. W. C. Firebaugh, 1882–1945); Seneca's *Morals* (tr. Roger L'Estrange, 1616–1704); Cicero's *Treatises on Friendship and Old Age* and *Letters* (tr. E. S. Shuckburgh, 1843–1906), *Orations* vol. 4, *Tusculan Disputations and Other Treatises*, and *Academic Questions, De Finibus, and Tusculan Disputations* (tr. Yonge); and Xenophon's *Agesilaus*, *Cavalry General* and *Hiero* (tr. H. G. Dakyns, 1838–1911). The batches were published at `ff50f8140fc670c8adaf67964b474c7e3dcceb9f`, `e4cee5fe575de4443d43612e11f358fc70d654f8` and `47e070be35fcfdcfca9d9e620a63d005b53a6ce5`; all 73 files were verified remote by size/SHA-256 and the audit snapshot matches at `47e070be`. All 70 collection tests pass.
- **Greek and Roman history in English: second batch (HF-mirrored Tier A).** Expanded `classical-history` from 14 to **33 works** by adding Livy Books 37–end (tr. W. A. McDevitte, 1834–1909), Herodotus (2 vols, tr. G. C. Macaulay, 1852–1915), Thucydides (tr. Richard Crawley, 1840–1893), eleven Xenophon works (tr. H. G. Dakyns, 1838–1911: Anabasis, Hellenica, Cyropaedia, Memorabilia, Economist, Symposium, Apology, On Horsemanship, On Revenues, The Sportsman, Polity of the Athenians and Lacedaemonians), Caesar's Gallic War and other commentaries (tr. W. A. McDevitte), Sallust (tr. J. S. Watson, 1804–1884), Tacitus's Reign of Tiberius (tr. Thomas Gordon, 1691–1750; ed. Arthur Galton, 1852–1921) and Procopius's Buildings of Justinian (tr. Aubrey Stewart, 1844–1918). Mirrored the 19 new PG texts (10.6 MB) and updated catalog, manifest, translations index and audit snapshot at HF commit `606abb41bbeb909fb3459de0618fb861b4445861`; all 33 texts verified byte/SHA-256 against the remote mirror. All 70 collection tests pass.
- **Greek and Roman history in English (HF-mirrored Tier A).** Added 14 public-domain Project Gutenberg translations of Greek and Roman historians as the `classical-history` collection: Flavius Josephus (Antiquities, Wars, Against Apion, Life; tr. William Whiston, 1667–1752), Ammianus Marcellinus (Roman History; tr. C. D. Yonge, 1812–1891), Polybius (Histories vols. 1–2; tr. Evelyn S. Shuckburgh, 1843–1906), Strabo (Geography vols. 1–3; tr. H. C. Hamilton, 1811–1895 and W. Falconer, 1801–1885), Livy (Books 1–8 tr. Daniel Spillan, d. 1854; Books 9–26 tr. Spillan and Cyrus R. Edmonds, 1809–1868; Books 27–36 tr. Edmonds) and Tacitus (Germania; tr. Thomas Gordon, 1691–1750). Added `tool/mirror_classical_history.py`, `tool/classical_history_works.json`, and `classical_history.g.dart`; published the 14 raw texts (17.0 MB) to `cstr/crispfolio-sources` at `adf207306fb9ee68675a6293446555674b17dab4`, which also updated catalog, manifest and translations index. All 14 files are verified in the HF mirror at pinned commit `54ab836a72c674cdf45d480e2e819dac7d64ab30`; corrected C. D. Yonge's dates to 1812–1891 in the catalog, manifest and audit snapshot at `a5cb2ff2bba783715652f342e56a696824fe63fe`. Also mirrored all 21 Universal Dependencies CoNLL-U files under `ud/<repository>/` plus licenses/READMEs in `cstr/crispfolio-sources`, and updated the `ud` collection to read them from HF rather than GitHub. All 70 collection tests pass.
- **Dictionary intake DICT-01–04 and Dodson (HF-mirrored).** Added structured dictionaries with every source mirrored in `cstr/crispfolio-sources`.
  - **DICT-01 Wiktionary Turkish and Arabic German packs.** Added `wikt-tr` (Turkish→English), `wikt-tr-de` (Turkish→German) and `wikt-ar-de` (Arabic→German) sources/entries and German/French titles. Built packs with `packages/folio_tools/tool/dictionaries.dart` (peak ~840 MB for `wikt-tr`; smaller packs tiny): `packs/wikt-tr.folio.gz` 28,259 articles/4,551,809 bytes/SHA-256 `7d813e75…`, `packs/wikt-tr-de.folio.gz` 682 articles/84,860 bytes, `packs/wikt-ar-de.folio.gz` 335 articles/52,173 bytes. Published via `tool/publish_assets.py` at HF commit `31f83ebec7f959656216eeb7b14fe757b373f994` and pinned `CatalogueEntry.ourFiles` to that revision; `packs/index.jsonl` remote verified to contain all three.
  - **DICT-02/03/04 and source mirroring.** Added `tool/mirror_lexicon_sources.py`, staged and published verified raw dictionary bytes, READMEs and metadata under `lexicons/a/` at HF commit `cf170f2493686efdfe02f245b162a1cc0039f515` (parent `adf20730`, receipt `tool/lexicon_sources_published.json`): Abbott-Smith TEI (`abbott-smith.tei.xml`, 5,698,817 bytes, SHA-256 `99821bee…`, 5,896 body articles / 6,153 entry tags; public domain, Tier A); Open Scriptures HebrewStrong (`HebrewStrong.xml`, 2,749,042 bytes, SHA-256 `a628f4f8…`, 8,674 entries H0001–H8674; CC BY 4.0, Tier A); Thayer JSONL (`thayer_lexicon.jsonl`, 15,789,792 bytes, SHA-256 `837eceef…`, 6,134 entries; CC0, Tier A). Added `importAbbottSmith`, `importHebrewStrong`, `importThayerJsonl`, catalogue entries `abbott-smith`, `hebrew-strong`, `thayer-grc` fetching from the pinned HF revision with byte/SHA-256/article-count verification, and German/French title and error localisations. Thayer remains explicitly flagged `needs_review` with source pages and Strong links; independent scan sampling is the remaining DICT-10 lane. Also ported CC0 Dodson (`74f70358`, 5,410 entries) from the newer main catalogue, reading the already-mirrored HF source at `b7d73c0e/learning/tier-a/dodson-greek-lexicon/dodson.xml`. Added importer tests (`scripture_dictionaries_test.dart`) and updated `aids_test` order; full local source builds passed for all 4 counts (8,674 / 5,896 / 6,134 / 5,410), with `dictionaries_test`, `addresses_test`, `aids_test` and `scripture_dictionaries_test` passing. At that stage the remaining dictionary lanes were DICT-05 (Elementary Lewis/Elyot, completed later the same day — see above), DICT-06 Jastrow, DICT-07–09 scan and Persian sources and DICT-10 Thayer review; heavy OCR stays on Kaggle/Colab.
- **Mirror all CAMENA and ITTB sources into the HF dataset.** Completed the mirror of the two reader collections that previously fetched directly from GitHub: all **1,751 CAMENA TEI P4 XML files** (including the 1,508 substantive works used by the reader and the excluded fragments; 463 MB of works) and all **3 ITTB CoNLL-U files (47.5 MB)** are now present in `cstr/crispfolio-sources` under `camena/<source-path>` and `ittb/la_ittb-ud-*.conllu`; `camena/LICENSE.md`, `camena/README.md`, `ittb/LICENSE.txt` and `ittb/README.md` are mirrored too. Updated `tool/mirror_camena.py` and added `tool/mirror_ittb.py` to stage and verify these paths; `collections.dart` and `generate_works.py` now read CAMENA and ITTB from the HF mirror (`_catalog`), and snapshots record the remote `mirror_path`. Corrected the remote audit snapshots (`audit/camena_works.json` and `audit/ittb_works.json`) at `54ab836`. Citation pins updated to `54ab836`; Dart collection tests pass.
- **Project Gutenberg philosophy and theology expansion, third hymns batch.** Added a new **`philosophy-gutenberg` collection with 30 public-domain Project Gutenberg works** and expanded `christian-theology` by **18 works** using verified editor/translator/contributor death dates (all before 1956), plus **104 further CC0 EEBO-TCP hymns and poems** (`ocl-hymns-b03.json`, 17.4 MB). New `philosophy-gutenberg` collection has **30 works** (18.8 MB) by Francis Bacon, George Berkeley, René Descartes, Richard Hurd, David Hume, John Locke, John Stuart Mill, Adam Smith, Thomas Hobbes, Voltaire and others. `christian-theology` now has **184 works** (87.1 MB); `early-modern-thought` now has **2,240 works** (35 PG + 2,205 EEBO-TCP, 784.2 MB). Published at `d5209070230fee2ce1f765eaf3563707a6ee43e4` (152 files, 52.9 MB); citation pins updated to `d520907`.
- **Live HF corpus audit and dictionary feasibility review.** Re-read the intake flow: per-source `tool/mirror_*.py` builders stage validated files in `build/hf-crispfolio-sources`; `tool/build_hf_catalog.py` builds and audits catalogs, manifest and README; `tool/publish_hf_update.py` publishes cleared items against the current HF parent with size/SHA-256 checks; specialized publishers cover ALCorpus, OCP, tafsir, Tusi, transmission, medieval and asset batches. Audited live HF `main` at immutable commit `74238be2ad44f1392518d1dc013d9bb019e3e367` (2026-12-31T11:09Z): **13,605 variants, 13,016 sources, 4,546 authors, 11,876 works and 5,155 translations**. ALCorpus v0.4.0 remains complete: all **209 editions** (53 Arabic under `alcorpus-v040-ar`, 156 Latin under `alcorpus-v040-la`, 165 works) match `tool/alcorpus_works.json` with zero missing/extra paths and zero SHA-256, byte-count or licence mismatches. Checked local snapshot path coverage against that snapshot with no missing remote paths for arabic_vocalized (68), aristotle (97), byztxt (27), commentary (116), early_modern (2136 at the time of the path check), german_thought, greek_editions (135), hadith (9), hq_etext (124), idealism (305), philosophy (27), plato (84), political_philosophy (13), sefaria_hebrew (77), sefaria_vocalized (37), sermon (150), theology (166) and wroot (114). At the time of that audit the newly added **CAMENA (1,508 works)** and **ITTb (3 files)** reader collections load directly from their pinned GitHub sources and were **not yet mirrored into the HF dataset**; both are now mirrored in full (see the latest entry). The Aphrodisias ZIP is present at HF `aphrodisias/IAph2007inscriptionsXML.zip` from `2bad884`. Dictionary audit recorded in `docs/SOURCES.md` and `tool/lexicon_sources_audit.json`: verified structured, Tier A/B candidates Abbott-Smith TEI (PD, 5,698,817 bytes, SHA-256 `99821bee…`, 6,153 entry tags), Open Scriptures HebrewStrong XML (CC BY 4.0, 2,749,042 bytes, SHA-256 `a628f4f8…`, 8,674 entries), Thayer JSONL (CC0, 6,134 entries, SHA-256 `837eceef…`, machine extraction flagged `needs_review`), Dodson XML (CC0, 5,410 entries, already integrated on newer main), three missing Wiktionary expansions via kaikki (`wikt-tr` 46,254 headwords/60,762 senses, `wikt-tr-de` 819/1,096, `wikt-ar-de` 371/722; CC BY-SA 4.0 Tier B), Elyot 1538 CC0 TEI, and Elementary Lewis CC BY-SA 4.0 Tier B. Held or excluded DSAL Steingass (CC BY-NC-ND 2.0), theobeers-DDSA derivative, UZH Dictan Georges (conflicting grant/wording), Georges 1910/Zeno-derived JSON (provenance unresolved), Klein (modern copyright) and unclear OMW Persian/Hebrew terms. Added pending dictionary lanes DICT-01–09 to `PLAN.md`; no heavy OCR/extraction was run on the Mac (Kaggle/Colab guidance applies to future batches).
- **Universal Dependencies Latin and Greek treebanks intake (Tier B).** Added seven official UD r2.19 treebanks as the `ud` collection: Latin-Perseus (2,273 sentences/29,223 tokens, CC BY-NC-SA 2.5), Latin-PROIEL (18,689/205,566, CC BY-NC-SA 3.0), Latin-LLCT (9,023/242,411, CC BY-SA 4.0), Latin-UDante (1,723/55,555, CC BY-NC-SA 3.0), Ancient Greek-Perseus (13,919/202,989, CC BY-NC-SA 2.5), Ancient Greek-PROIEL (17,082/214,005, CC BY-NC-SA 3.0), and Ancient Greek-PTNK (1,576/39,509, CC BY-SA 4.0): total 64,285 sentences / 989,258 tokens. Pinned each repository at its r2.19 commit with SHA-256 and file metadata in `tool/ud_treebanks.json`, added `ud.g.dart` and tests, and kept all seven Tier B (download-only, omitted from store builds). All 21 CoNLL-U files, licenses and READMEs are mirrored in `cstr/crispfolio-sources` under `ud/<repository>/`. All 70 collection tests pass.
- **Index Thomisticus Treebank intake (Tier B).** Added the official Universal Dependencies Latin-ITTB r2.19 release (`99da4cee`, source `UniversalDependencies/UD_Latin-ITTB`, upstream `CIRCSE/IT-TB`), licensed **CC BY-NC-SA 3.0** per `LICENSE.txt` and README. Audited three CoNLL-U files: 26,977 sentences / 450,517 tokens — development 2,101 sentences/29,888 tokens, test 2,101/29,842, training 22,775/390,787 (Summa contra Gentiles plus 3,290 concordance sentences of *forma*). Added the `ittb` collection and `ittb.g.dart` with lemmas, morphology, syntax and dependency heads via `importConllu`, plus `tool/ittb_works.json`. Tier B: download-only and omitted from store builds. All 67 collection tests pass.
- **CAMENA and Inscriptions of Aphrodisias intake.** Audited and added two Tier-qualified corpora from the featured-site review. CAMENA Neo-Latin: verified the pinned GitHub archive `771bb7f96826dfacdd920e48b8dfb2c33c52efe7` (SHA-256 `615af855…`), parsed all 1,751 TEI P4 XML files, confirmed the repository CC BY-SA 4.0 licence and no conflicting per-file terms, excluded 215 `_front`/`_back`/`_index` fragments and 28 files under 300 words, and added **1,508 works / 50,074,154 words** (808 Poemata, 325 Historica & Politica, 255 Thesaurus Eruditionis, 120 CERA) as the **Tier B** `camena` collection. Added `tool/mirror_camena.py`, `tool/camena_works.json`, `camena.g.dart`, XML-declaration-aware decoding in `Loader.xml` (CAMENA has 506 ISO-8859-1 files), and tests. Inscriptions of Aphrodisias: verified the KCL/Cambridge EpiDoc ZIP (1,505 XML inscriptions, 53,897 edition words, 1,495 Greek / 10 Latin), every file carries a CC BY 2.5 notice and the deposit is CC BY 4.0; published the pinned ZIP and full per-file audit to `cstr/crispfolio-sources` at commit `2bad8847665253b6f98a8196359650604e5768e8` (`aphrodisias/IAph2007inscriptionsXML.zip`, `audit/aphrodisias_works.json`) and verified remote sizes/SHA-256 by read-back. Added the **Tier A** `aphrodisias` epigraphy collection (one work of 1,505 inscriptions, EpiDoc importer), `tool/mirror_aphrodisias.py`, `tool/aphrodisias_works.json`, `tool/aphrodisias_published.json`, and `ZipEntries` loading. All 66 collection tests pass; both collections exclude ND material and `camena` is omitted from store builds.
- **Featured-site licence assessment.** Reviewed the linked classical resources: CAMENA Neo-Latin (`nevenjovanovic/camena-neolatinlit`) is CC BY-SA 4.0 with 1,751 TEI XML files/50.46 million words and is a strong Tier B candidate; Inscriptions of Aphrodisias (KCL Figshare, CC BY 4.0; original CC BY 2.0 UK) is a strong Tier A EpiDoc candidate (~1,500 inscriptions, 3.73 MB); Index Thomisticus Treebank is CC BY-NC-SA 3.0 (Tier B treebank subset, while Corpus Thomisticum itself is all rights reserved); Center for Hellenic Studies online publications default to CC BY-NC-ND 3.0 (ND excluded, though some individual sourcebooks are CC BY 3.0); Arachne/iDAI.objects is CC BY-NC-ND 3.0 DE and iDAI.publications restricts automated downloads (excluded); Classical Continuum/New Alexandria is an open-access research journal rather than a primary-text corpus; Perseus/PhiloLogic and Tufts overlap existing Perseus collections; TEI provides standards, not texts; ISAW and DAI mainly provide object/archaeological databases requiring individual review. Added CAMENA and Inscriptions of Aphrodisias rows under `docs/SOURCES.md` “Worth adding”; neither is mirrored yet.
- **BKV 1912 Griechische Liturgien: Schermann introductions cleared.** Split the BKV Band 5 attributions carefully: Remigius Storf translated the nine liturgies, Theodor Schermann (1878–1922; GND `117221295`, Wikidata `Q54911694`) wrote the eleven standalone introductions, Stephan Krottenthaler (born 1874; death date still unknown) translated the two Palladius/Gerontius works and wrote their two translator introductions, and the joint `Vorwort`/`Einleitung zu den Liturgen` remains held because Storf's death date is unverified. Added Schermann to `tool/import_bkv.py` as verified, added per-work `CONTRIBUTOR_OVERRIDES` for Band 5 and the Lucot translation, recorded Storf/Krottenthaler/Lucot blockers, and refreshed the registry. Published the 11 cleared Schermann introductions at HF commit `2369e42c98577ec21137ba211421b6804857095b` (parent `31fcd777`, remote manifest 13,293 rows); independent read-back verified all 11 hashes/sizes, clearance registry 702 items / 546 cleared / 152 pending / 4 excluded, README 543 cleared public-domain files and 507 BKV translations. `public-domain.g.dart` now has 520 works; all 63 collection tests pass. The remaining 150 pending BKV EPUBs are not Tier A or B under current evidence: 41 published 1931 or later (US copyright still in force), 13 missing publication years (12 Theresia Alkofer volumes and the Thomas *Arbeitsübersetzung*), 1 Genoude `de-loraison-dominicale-2` modern-notes hold, 3 Hörmann identity-conflict holds, and 92 pre-1931 items either with unverified contributor death dates (Storf, Krottenthaler, Lucot, Anselm Eberhard, Baer, Hartl, Mertel, Steeger, Geh, Kozelka, Stoderl and others) or known blockers (Stegmann, Mitterer, Haeuser, Landersdorfer, Fendt, Baur, Bigelmair). None has a Tier A open licence or a verified publisher/CC licence that would qualify for Tier B.
- **Licence-tier audit, Genoude Tertullian batch, and held BKV candidates.** Reviewed the remaining candidates item by item against the Tier A/B policy. Verified Antoine-Eugène/E.-A. de Genoude (1792–1849; GND `117536032`, Wikidata `Q2853923`) and audited all 28 dated French Tertullian EPUBs (2002–2005) plus `bkv-a-scapula`: 27 contain only the 1852 Genoude translation and Genoude's original notes; `bkv-de-loraison-dominicale-2` contains two modern `[Note d’Internet]` annotations and remains pending. Corrected `tool/import_bkv.py` to preserve `E.-A. de Genoude` as a contributor, use the underlying 1852 print year instead of the 2002–2005 transcription year, insert appended bibliographic metadata before the `(Translation, …)` marker, add an edition override for `bkv-a-scapula`, and record the modern-notes hold. Added a documented blocker for Josef Hörmann after the exact-title Epiphanius catalogue record linked GND `1181396190` (1888–1969) conflicted with GND `1055493719` (1881–1951), keeping the three Epiphanius items pending. Recorded that four Palladius/Melania items attributed to Remigius Storf were actually translated by Stephan Krottenthaler (born 1874; death date still unverified), that Schermann's introductions are distinct, and that the Alix and Fr. Wilfrid Bonaventure candidates still lack verified death dates (title-page checks confirmed the 1854 and 1928/1923 print facts). Marked `scta-corpus-2026.10` cleared as an optional Tier B separate collection (`mirror=false`). Refreshed and published 28 newly cleared BKV texts at `0469c7f7c6ae4e20d20b96196caca62acc10b4bc`; independent read-back verified all 28 file bytes/hashes and manifest rows, 13,133 manifest rows total, registry 702 items / 535 cleared / 163 pending / 4 excluded, README 532 cleared public-domain texts and 496 BKV translations, with `bkv-de-loraison-dominicale-2` still pending and `bkv-aquinas-*` still cleared but unmirrored.
- **SCTA research-reading audit and local reader integration.** Audited the seven remote `scta-research-reading` works (nine language variants) from live SCTA XML individually: `glossaordinaria` (15 CC BY-NC-SA 4.0 components), `da-3` (1 CC BY-SA 4.0), `UD1xh4` (50 CC BY-NC-SA 4.0: 4 German, 2 English, 44 Latin), `zef3dd` (64 CC BY-NC-SA 4.0), `da-28` (8 CC BY-SA 4.0), `candiasentcommentary` (2 CC BY-NC-SA 4.0) and `P8h6b5` (1 CC BY-NC-SA 4.0). All 141 components are draft transcriptions with allowed Tier B grants and zero held components. Re-split `UD1xh4` by `<text xml:lang>` and reproduced all three rendered files exactly (SHA-256 and bytes) and matched the other six raw corpora to their remote pins; verified all nine files at pinned revision `63167d63524d9b3913e9d940604723d6752b368c` against the Hallberg/SCTA publication receipt (`audit/hallberg-scta-publication-d52fb0ebcfd9033a9f5b5201026880cce16a481e3ad6a474a6e1104afa24a869.json`). Added the audit metadata under `scta_research` in `tool/medieval_followup_acquisition.json`, appended the nine remote pins to `tool/medieval_witness_published.json`, regenerated `scta.g.dart` (222 works) and `public_domain.g.dart` (509 works), and updated `packages/folio_import/test/collections_test.dart`; all 63 collection tests pass.
- **HF e-text intake pipeline and scoped-corpus audit.** Mapped the publication flow: per-source `tool/mirror_*.py` scripts fetch and validate sources into `build/hf-crispfolio-sources`; `tool/build_hf_catalog.py` builds and audits the catalogs, manifest and README and verifies mirrored paths and hashes; `tool/publish_hf_update.py` merges cleared items and snapshots into `cstr/crispfolio-sources` against the current parent with size/SHA-256 checks and dry-run support; specialized publishers handle ALCorpus (`tool/mirror_alcorpus.py --publish`), assets, OCP, tafsir, Tusi, transmission and medieval batches. Audited remote HF `main` at commit `fc7558229c18685ffe95a3c8efe37437cb2b2197` (2026-12-30): 12,466 variants, 11,878 sources, 3,761 authors, 10,797 works and 4,978 translations. No HF write token was available at this audit stage; after the user supplied one later on 2026-12-31 the BKV and SCTA batches below were published at `055366174dbc22ba61a1a995ec8bf017877b524d` and `e2b1e0497e6daa1f7fa1d74789a034e33b383e53`.
- **ALCorpus completeness verified.** All 209 v0.4.0 editions (156 Latin under `alcorpus-v040-la`, 53 Arabic under `alcorpus-v040-ar`) are present remotely across 165 works. The remote path set matches `tool/alcorpus_works.json` exactly, with zero missing or extra paths and zero SHA-256, byte-count or licence mismatches. Zenodo `21065898` is still the latest v0.4.0 release; older Zenodo `18630254` is a v0.2.4 subset.
- **Scoped corpora and clearance audit.** Registered collections fully match remote paths: commentaries 116/116, sermons 150/150, early-modern thought 1354/1354, German thought 794/794 plus 3 German Wikisource (797 total), philosophy 27/27, political philosophy 13/13, Vetera Novis 321/321, medieval e-texts 279/279 variants, Aristotle 47 works/97 variants, Plato 36 works/84 variants, and Wroot 114/114 published files plus the source archive. Remote counts include EEBO-TCP 1319, Project Gutenberg 566, Deutsches Textarchiv 486, Vetera Novis 323, idealism 305, openMGH 153, Salamanca 126 and ALCorpus 209. `croala` (148) and `digiliblt-open-*` (349) were already mirrored, so their `docs/SOURCES.md` rows were corrected. At the audit stage, `tool/hf_clearance.json` recorded 368 cleared items (366 mirrored; the two cleared but unmirrored items are `bkv-aquinas-de-1886-1892` and `bkv-aquinas-la-1888`, BKV division HTML only), 330 pending items (mostly BKV EPUBs needing translator/publication-year checks or blocked by US copyright) and 4 excluded (later same day: 506 cleared, 192 pending, 4 excluded; see below).
- **SCTA gap review (MED-28).** `tool/scta_works.json` lists 214 `download:true` works. Remote SCTA coverage has 220 manifest rows (187 `scta-reading`, 9 `scta-reading-by`, 7 `scta-reading-pd`, 4 `scta-reading-by-sa`, 9 `scta-research-reading` files for 7 works, and 4 `scta-source` audit paths) covering 209 works. At audit stage, 3 local works absent remotely were eligible CC BY-NC-SA and awaited an HF write token (the later SCTA batch lists all four published works): `guqs8x` (Bartolomé de las Casas, *De unico vocationis modo*), `turrettinusinstitutio` (Franciscus Turrettinus, *Institutio theologiae elencticae*, 13 components) and `x53goz` (Stefan Yavorskyi). Eight ND works are held (`wodehamlectura`, `qda`, `anconacommentary`, `gilesromaquodlibeta`, `mirecourtcommentary`, `dinkelsbuhllectura`, `picoapologia`, `melanderdeanima`) and `ddbrugescommentary` returns an empty `teiCorpus` (87 bytes). At this audit stage `summahalensis` was excluded in the registry until its older CC BY-NC-ND 3.0 notice was settled; the live API already reported 2,389 components all CC BY-NC-SA 4.0 with no ND hits, and that hold was removed later the same day (see the SCTA gap-closure entry below). Remote also carries 7 works / 9 variants under the newer `scta-research-reading` source not in the local registry (Glossa Ordinaria, Guillelmus Hedo, Bullinger in German/English/Latin, Johann Gerhard, John of Jandun, Peter of Candia and Porphyry).
- **Plan and source-document cleanup.** Removed completed ECC-03, ECC-05, ECC-06 and ECC-07 from the open lanes in `PLAN.md` (already recorded in HISTORY on 2026-12-27) and GRC-OCR-6 from `docs/PLAN.md`; narrowed BIB-06/07/09, ARI-02/03/04/07 and MED-24/28 to their genuinely remaining work. Updated stale `docs/SOURCES.md` entries for `croala` and `digiliblt`, added the verified ALCorpus collection row, and recorded the SCTA audit.
- **BKV clearance refresh and local mirroring.** Fixed `tool/import_bkv.py` to parse Roman-numeral publication years, preserve full contributor names, apply volume-level contributors and safely re-evaluate existing pending entries with `--refresh-pending`. Verified translator/editor dates against GND, Wikidata and biographical references. The refresh cleared 137 BKV EPUBs (29 1838 French Jerome/Matougues volumes, 15 Schade, 23 Kellner, 14 Euringer, 11 Weiß/Stolz, 6 Koetschau, 5 Braun, 5 Cohn, and smaller verified groups) and recovered `bkv-johannes-damaskus-de-1923` from its typo `Dionys Steinhofer` as a 138th newly mirrored item. `tool/hf_clearance.json` now has 506 cleared (504 mirrored; still the two Aquinas division-HTML items unmirrored), 192 pending and 4 excluded. The 189 pending BKV EPUBs remain held for reasons including unknown contributor death dates (53), missing publication years (14), publication after 1930/US copyright, or known translators dying after 1955 (Stegmann, Mitterer, Landersdorfer, Haeuser, Baur, Bigelmair, Fendt). Published the 138 new files with updated catalog, manifest, translations index, clearance registry and README at commit `055366174dbc22ba61a1a995ec8bf017877b524d`; the remote manifest contains all 468 mirrored BKV variants.
- **SCTA gap closure and local staging.** Rechecked the four missing eligible SCTA works against the live XML: `guqs8x` (2,115 bytes; 1 CC-BY-NC-SA component), `turrettinusinstitutio` (172,505 bytes; 13), `x53goz` (25,245 bytes; 1) and `summahalensis` (31,148,517 bytes; 2,389, zero held). Added all four with exact hashes/coverage to `tool/medieval_followup_acquisition.json`, removed the obsolete `summahalensis` exclusion from `tool/scta_works.json`, removed `scta.x53goz` from `tool/works_without_text.txt` (it now has 2,187 words; `guqs8x` remains a 5-word placeholder), and extended `tool/mirror_medieval_followup.py` with `--stage` for offline materialization. Published the four works at commit `e2b1e0497e6daa1f7fa1d74789a034e33b383e53` (receipt `audit/medieval_f31be625b35e6476d0688dc5fb3c0df2c7a4e7042d823b4b7aace38de58f0c4a.json`; all 15 payload rows passed independent read-back verification), integrated the receipt into `tool/medieval_witness_published.json`, regenerated `scta.g.dart` (213 works) and `public_domain.g.dart` (481 works), and updated the collection tests. Remote now has 225 SCTA manifest rows across 213 works.

## 2026-12-30

- **Automated OCL EEBO-TCP intake, second hymns and devotional poetry batch.** Added `ocl-hymns-b02.json` with **57 further CC0 EEBO-TCP hymns and devotional poems** by 57 named authors (8.9 MB), bringing `early-modern-thought` to **2136 works** (35 Project Gutenberg + 2101 EEBO-TCP, 766.8 MB). Published at `74238be` (57 new files, 8.9 MB); citation pins updated to `74238be`.

- **Christian theology collection expansion.** Extended `christian-theology` from 100 to **166 public-domain Project Gutenberg works** (70.4 MB additional total) by adding 48 further works from cleared authors under a relaxed per-author limit (up to 30), after PG header checks for absent translator/editor credits. Published 66 new files beyond the previous 100 (27.8 MB) at `826109b`; citation pins updated to `826109b`.

- **New Christian theology collection (100 Project Gutenberg works).** Created `christian-theology` with **100 public-domain Project Gutenberg theology, devotion and church-history works** (42.7 MB) selected through OCL discovery from authors already rights-cleared in existing CrispFolio PG snapshots, with pre-1931 editions and PG metadata checked for absent translator/editor credits. Includes B. H. Roberts, Charles Henry Mackintosh, Daniel Defoe, Edward Hoare, Henry Drummond, John Wesley, Mary Baker Eddy, S. Baring-Gould, Walter Richard Cassels, Booker T. Washington, Charles Kingsley, Francis Aidan Gasquet, Jesse Lyman Hurlbut, John Stoughton, John Henry Newman and others. New `tool/ocl_pg_theology_intake.py`, `tool/mirror_theology.py`, snapshot `tool/theology_works.json`, generator entry and collection test. Published at `7a24439` (100 new files, 42.7 MB); citation pins updated to `7a24439`.

- **Automated OCL EEBO-TCP intake, hymns and final core batch.** Added `ocl-hymns-b01.json` with **56 CC0 EEBO-TCP hymns and devotional poems** (13.9 MB; Anglican 37, Puritan 7, Catholic 5, Presbyterian 2, Quaker 2, Congregational 2, Reformed 1) and `ocl-remaining-core-b01.json` with **23 remaining CC0 works** in Christian life, church history and sermons (4.4 MB; Anglican 10, Puritan 9, Quaker 3, Congregational 1). `early-modern-thought` now has **2079 works** (35 Project Gutenberg + 2044 EEBO-TCP, 757.9 MB). Published at `9ecf5e5` (79 new files, 18.3 MB); citation pins updated to `9ecf5e5`.

- **Automated OCL EEBO-TCP intake, remaining moral/social and religious-life batch.** Added `ocl-remaining-thought-b01.json` with **149 further CC0 EEBO-TCP works** by 149 named authors (33.9 MB; Anglican 80, Puritan 46, Quaker 13, Presbyterian 8, Congregational 1, Lutheran 1), bringing `early-modern-thought` to exactly **2000 works** (35 Project Gutenberg + 1965 EEBO-TCP, 739.6 MB). Published at `31fcd77` (149 new files, 33.9 MB); citation pins updated to `31fcd77`.

- **Automated OCL EEBO-TCP intake, moral and social philosophy batch.** Added `ocl-moral-philosophy-b01.json` with **100 further CC0 EEBO-TCP moral and social philosophy works** by 100 named authors (21.1 MB; Anglican 43, Puritan 33, Quaker 9, Presbyterian 8, Congregational 3, Lutheran 3, Baptist 1), including James Howell, Robert Filmer, Elinor James, Henry Peacham, George Herbert, John Cook, Charles Davenant and others. `early-modern-thought` now has **1851 works** (35 Project Gutenberg + 1816 EEBO-TCP, 705.7 MB). Published at `1806051` (100 new files, 21.1 MB); citation pins updated to `1806051`.

- **Automated OCL EEBO-TCP intake, devotional and religious-lives batch.** Added `ocl-devotional-lives-b01.json` with **100 CC0 EEBO-TCP works** selected from Christian life/society, sermons and church-history/lives under a religious-title filter (22.0 MB; Anglican 39, Puritan 32, Quaker 12, Presbyterian 8, Congregational 5, Baptist 3, Lutheran 1). Authors include John Kelsall, Matthew Henry, Dorothy Leigh, Bartholomew Ashwood, Edward Pecke, Hugh Cloake, John Hartcliffe, Edward Whiston and others. `early-modern-thought` now has **1751 works** (35 Project Gutenberg + 1716 EEBO-TCP, 684.7 MB). Published at `91867a5` (100 new files, 22.0 MB); citation pins updated to `91867a5`.

- **Automated OCL EEBO-TCP intake, second sermons batch.** Added `ocl-sermons-b02.json` with **100 further CC0 EEBO-TCP sermons** by 100 named authors (20.0 MB; Anglican 61, Puritan 35, Catholic 2, Quaker 1, Presbyterian 1). `early-modern-thought` now has **1651 works** (35 Project Gutenberg + 1616 EEBO-TCP, 662.6 MB). Published at `6501833` (100 new files, 20.0 MB); citation pins updated to `6501833`.

- **Automated OCL EEBO-TCP intake, core theology and church-order batch.** Added `ocl-core-theology-b01.json` with **97 remaining CC0 EEBO-TCP works** across controversy/apologetics, church records and order, creeds/catechisms, Bible study helps, theology, devotion and Bible commentary (49.2 MB; Anglican 61, Puritan 23, Baptist 4, Presbyterian 3, Lutheran 2, Congregational 2, Quaker 2). `early-modern-thought` now has **1551 works** (35 Project Gutenberg + 1516 EEBO-TCP, 642.6 MB). Published at `12c65c8` (97 new files, 49.2 MB); citation pins updated to `12c65c8`.

- **Automated OCL EEBO-TCP intake, fifth controversy/apologetics batch.** Added `ocl-controversy-b04.json` with **100 further CC0 EEBO-TCP controversy and apologetics works** by 100 named authors (21.5 MB; Anglican 51, Puritan 23, Quaker 10, Presbyterian 9, Congregational 5, Baptist 2). `early-modern-thought` now has **1454 works** (35 Project Gutenberg + 1419 EEBO-TCP, 593.4 MB). Published at `208b4ec` (100 new files, 21.5 MB); citation pins updated to `208b4ec`.

- **Automated OCL EEBO-TCP intake, Catholic/Reformed follow-up.** Added `ocl-catholic-reformed-b02.json` with the remaining **43 Catholic and 31 Reformed CC0 EEBO-TCP works** across core theology, church order, controversy, Christian life and church history/lives (74 works, 37.0 MB). `early-modern-thought` now has **1354 works** (35 Project Gutenberg + 1319 EEBO-TCP, 571.9 MB). Published at `fc75582` (74 new files, 37.0 MB); citation pins updated to `fc75582`.

- **Automated OCL EEBO-TCP intake, Catholic-first and Reformed-second theology batch.** Added `ocl-catholic-reformed-b01.json` with **100 CC0 EEBO-TCP works** prioritized Catholic (87) then Reformed (13), spanning theology, controversy/apologetics, devotion, creeds/catechisms, church order, biblical helps and Christian life/moral philosophy (44.3 MB). The intake gained multi-subject support plus `--traditions` and `--tradition-priority`; corporate author filters now cover countries, councils, assemblies, universities and similar bodies. `early-modern-thought` now has **1280 works** (35 Project Gutenberg + 1245 EEBO-TCP, 534.9 MB). Published at `4b18043` (100 new files, 44.5 MB); citation pins updated to `4b18043`.

- **Automated OCL EEBO-TCP intake, fourth batch: controversy and apologetics.** Added `ocl-controversy-b03.json` with **100 further CC0 EEBO-TCP controversy and apologetics works** by 100 named authors (27.1 MB; Anglican 40, Puritan 28, Quaker 8, Reformed 7, Catholic 7, Presbyterian 4, Congregational 3, Baptist 3). `early-modern-thought` now has **1180 works** (35 Project Gutenberg + 1145 EEBO-TCP, 490.4 MB). Published at `cce6a7e` (100 new files, 27.1 MB); citation pins updated to `cce6a7e`.

- **Automated OCL EEBO-TCP intake, third batch: more controversy and apologetics.** Added `ocl-controversy-b02.json` with **100 further CC0 EEBO-TCP controversy and apologetics works** by 100 named authors (21.4 MB; Anglican 46, Puritan 20, Catholic 12, Quaker 6, Presbyterian 6, Congregational 3, Reformed 3, Baptist 3, Lutheran 1). Corporate authors are now rejected anywhere in the author string, and titles that are plays, letters, papers, dictionaries or other non-theological matter are excluded by the intake filter. `early-modern-thought` now has **1080 works** (35 Project Gutenberg + 1045 EEBO-TCP, 463.3 MB). Published at `7d37b49` (100 new files, 21.4 MB); citation pins updated to `7d37b49`.

- **Automated OCL EEBO-TCP intake, second batch: controversy and apologetics.** Extended the pinned intake registry with `ocl-controversy-b01.json`: **100 CC0 EEBO-TCP controversy and apologetics works** by 100 named authors (27.1 MB; Anglican 42, Puritan 13, Quaker 12, Catholic 11, Presbyterian 11, Baptist 4, Reformed 4, Congregational 3). The automated selector now also rejects corporate author strings such as England, Wales, Scotland and Parliament; those entries were excluded before publication. `early-modern-thought` now has **980 works** (35 Project Gutenberg + 945 EEBO-TCP, 441.8 MB). Published at `a24c46c` (100 new files, 27.2 MB); citation pins updated to `a24c46c`.

- **Automated OCL EEBO-TCP intake and 100-work sermon batch.** Added `tool/ocl_eebo_intake.py` (catalogue-as-discovery-only selector, original EEBO-TCP TEI fetch, CC0 header validation, SHA-256/byte pinning, fail-closed registry) and `tool/test_ocl_eebo_intake.py`; the loader in `tool/mirror_early_modern.py` now consumes pinned batch registries under `tool/early_modern_eebo_batches/`. First automated batch `ocl-sermons-b01.json` added **100 EEBO-TCP sermons** by 100 named authors (Anglican 59, Puritan 24, Reformed 5, Presbyterian 4, Quaker 3, Catholic 2, Lutheran 2, Congregational 1), including John Howes, Matthew Mead, Richard Gardiner, Richard James, Thomas Jekyll, Aaron Guerdon, Charles Fitz-Geffry, Cornelius Burges, Daniel Price, Robert Harris and others. `early-modern-thought` now has **880 works** (35 Project Gutenberg + 845 EEBO-TCP, 414.7 MB). Published at `3bfbfd8` (100 new files, 13.3 MB); citation pins updated to `3bfbfd8`.

- **Christian sermons, fifth Project Gutenberg batch.** Added 30 further public-domain sermons and addresses to `christian-sermons` (now **150 works**, 52.6 MB): Arthur F. Winnington Ingram (2), Charles Beard (2), Frederic Rowland Marvin, Charles Edward Jefferson, Charles Reynolds Brown, Daniel Alexander Payne, Edward Meyrick Goulburn, Francis Aidan Gasquet, H. C. Beeching, John Codman, John Bovee Dods, Joseph Holden Pott, Norman Maclean, Philip H. Wicksteed, Ezra S. Gannett, C. A. Bartol, William Henry Furness, George Tybout Purves, the Paulist Fathers, John Welch/John Knox/Hugh Latimer’s *Pulpit of the Reformation*, Joseph F. Smith, Mary Baker Eddy, B. H. Roberts, Booker T. Washington, Albert Parker Fitch, Emilius Bayley, John Philip Newman and Richard De Courcy. Authors, editors and translators died before 1956; editions appeared before 1931 (Clovis Chappell, who died 1972, was rejected). Published at `e140852` (30 new files, 5.2 MB); citation pins updated to `e140852`.

- **Open Christian Library pilot, tenth EEBO-TCP batch.** Added the remaining 44 substantive CC0 EEBO-TCP theology, devotion and Bible-commentary works by 44 additional named authors, completing this scoped slice: Thomas Rogers, Thomas Tillam, Thomas Warmstry, Thomas Whitfield, Thomas Wilcox, Thomas Willis, Timothy Jackson, Walter Jenkins, Walter Marshall, Walter Montagu, William Alleine, William Austin, William Bagshawe, William Bell, William Dell, William Dewsbury, William Evans (2), William Hooke, William Rawlinson, William Salmon, William Samuel, William Sheppard, William Stewart, William Touris, William Turner, William Wheeler, William Wilkinson, Zacharias Ursinus and Zacharie Boyd. `early-modern-thought` now has **780 works** (35 Project Gutenberg + 745 EEBO-TCP, 401.3 MB); TEI headers verified for CC0 and fetched from the original Text Creation Partnership repositories. Published at `9c9c944` (44 new files, 11.9 MB); citation pins updated to `9c9c944`.

- **Open Christian Library pilot, ninth EEBO-TCP batch.** Added 80 further EEBO-TCP works by 80 additional named authors, focused on theology, devotion and Bible commentary: Phineas Fletcher, Pierre Nicole, Pierre Viret, Pierre le Loyer, Pietro Martire Vermigli, Richard Alleine, Robert Gordon, René Rapin, Richard Brathwaite, Richard Gilpin, Richard Sheldon, Richard Whitford, Robert Barclay, Robert Fludd, Samuel Bolton, Sebastian Benefield, Susanna Bell, Thomas Ailesbury, Thomas Barlow, Thomas Blake, Thomas Calvert, Thomas Horton, Thomas Jenner, Thomas Ken, Thomas More and others. `early-modern-thought` now has **736 works** (35 Project Gutenberg + 701 EEBO-TCP, 389.5 MB); TEI headers verified for CC0 and fetched from the original Text Creation Partnership repositories. Published at `92d5329` (80 new files, 39.7 MB); citation pins updated to `92d5329`.

- **Christian sermons, fourth Project Gutenberg batch.** Added 30 further public-domain sermons and addresses to `christian-sermons` (now **120 works**, 47.3 MB): Andrew Snape, Daniel Defoe, E. H. Chapin, Edward Hoare (3), Francis Greenwood Peabody, Francis J. Grimké, Henry Benjamin Whipple, Isaac Watts, James Baldwin Brown, James Slade, James Walker, John Brown, John Stoughton, John Tulloch, Lyman Hotchkiss Atwater, Mark Hopkins, Minot J. Savage, Nathan Perkins, Newell Dwight Hillis, Robert Cushman, Robert Louis Stevenson, William Bengo' Collyer, William Dealtry, William Jennings Bryan, William Morley Punshon, William Osler, William Penn and H. J. Wilmot-Buxton. Authors died before 1956; editions appeared before 1931. Published at `75d2571` (30 new files, 6.6 MB); citation pins updated to `75d2571`.

- **Biblical commentaries, fourth Project Gutenberg batch.** Added 23 further public-domain commentaries and expositions to `christian-commentaries` (now **116 works**, 78.0 MB): Andrew Harper’s Expositor’s Bible Deuteronomy (ed. W. Robertson Nicoll), George Adam Smith’s *Four Psalms*, George Foot Moore’s *The Literature of the Old Testament*, Louis Ginzberg’s *Legends of the Jews* vols. 1–2 (tr. Henrietta Szold), Martin Luther’s *Manual of the Book of Psalms* (tr. Henry Cole), Robert Cleaver Chapman, S. Baring-Gould, Sylvester Bliss, Walter Richard Cassels, John Edgar McFadyen, Isaac Landman, William E. Barton (2), Carl Safford Patton, Ellen G. White, Emile Joseph Dillon, James Hudson Taylor, James White, Josiah Blake Tidwell (2), James Oscar Boyd and Arno Clemens Gaebelein. Authors, translators and editors died before 1956; editions appeared before 1931. Published at `40293bc` (23 new files, 11.5 MB); citation pins updated to `40293bc`.

- **Open Christian Library pilot, eighth EEBO-TCP batch.** Added 80 further EEBO-TCP works by 80 additional named authors, focused on theology, devotion and Bible commentary: John Greene, John Griffith, John Guthrie, John Heigham, John Heydon, John Inett, John Jones, John Layer, John Lesly, John Livingston, John Mabb, John Maynard, John Merbecke, John Morton, John Norton, John Onley, John Reading, John Rogers of Dedham, John Salkeld, John Shower, John Swan, John Trapp, John Wallis, John Wingfield, John Woodhouse, Joseph Mede, Joseph Symonds, Juan de Valdés, Lambert Daneau, Lewis Bayly, Ludwig Lavater, Mary Cary, Meric Casaubon, Michael Jermin, Nathanael Homes, Nehemiah Rogers, Nicholas Lockyer, Patrick Gillespie, Phillip Stubbes and others. `early-modern-thought` now has **656 works** (35 Project Gutenberg + 621 EEBO-TCP, 349.8 MB); TEI headers verified for CC0 and fetched from the original Text Creation Partnership repositories. Published at `61c6dd3` (80 new files, 43.4 MB); citation pins updated to `61c6dd3`.

- **Open Christian Library pilot, seventh EEBO-TCP batch.** Added 80 further EEBO-TCP works by 80 additional named authors, focused on theology, devotion and Bible commentary: Francis Cornwell, Francis Howgill, Francis Jenings, Francis Taylor, Francis de Sales, Francisco Arias, Franciscus Junius, Gabriel Powel, George Estey, George Langford, George Phillips, George Rust, Godfrey Goodman, Henry Barrow, Henry Church, Henry Danvers, Henry Jacob, Henry King, Henry Scudder, Herbert Palmer, Hugh Binning, Ignatius of Loyola, Isaac Barrow, James Buck, Jean Taffin, John Arrowsmith, John Gosnold and others. `early-modern-thought` now has **576 works** (35 Project Gutenberg + 541 EEBO-TCP, 306.4 MB); TEI headers verified for CC0 and fetched from the original Text Creation Partnership repositories. Published at `2a9445b` (80 new files, 33.5 MB); citation pins updated to `2a9445b`.

- **Open Christian Library pilot, sixth EEBO-TCP batch.** Added 80 further EEBO-TCP works by 80 additional named authors, focused on theology, devotion and Bible commentary: Nathanael Ranew, Nathanael Vincent, Robert Crofts, Richard Davis, Robert Crowley, Robert Leighton, Robert Rollock, Robert Southwell, Samuel Gott, Samuel How, Stephen Crisp, Theophilus Polwheile, Thomas Broad, Thomas Lupset, Timothy Rogers, Walter Cross, William Spurstowe, William Whately, William Willymat, Amandus Polanus, Andreas Hyperius, Anthony Horneck, Antoine de Chandieu, Balthasar Bekker, Daniel Tossanus, David Blondel, Edward Pococke, Elisha Coles, Ezekiel Hopkins, Francis de Sales, Franciscus Junius, Henry Barrow, Henry Jacob and others. `early-modern-thought` now has **496 works** (35 Project Gutenberg + 461 EEBO-TCP, 272.9 MB); TEI headers verified for CC0 and fetched from the original Text Creation Partnership repositories. Published at `ebbac43` (80 new files, 45.1 MB); citation pins updated to `ebbac43`.

- **Christian sermons, third Project Gutenberg batch.** Added 30 further public-domain sermons and addresses to `christian-sermons` (now **90 works**, 40.7 MB): further volumes by D. L. Moody (3), George Whitefield (3), Edward Hoare (7), the Paulist Fathers (3, including Volume II edited by Isaac Thomas Hecker) and Theodore Parker (4), plus Aelfric’s *Homilies of the Anglo-Saxon Church* (translated by Benjamin Thorpe), Francis Asbury Baker, Frederick Temple, George Jackson, Henry Wace, J. Wilbur Chapman, James Stalker, John Percival, John William Burgon and Robert Hugh Benson. Authors, translators and editors died before 1956; editions appeared before 1931. Published at `862dc81` (30 new files, 13.6 MB); citation pins updated to `862dc81`.

- **Christian sermons, second Project Gutenberg batch.** Added 30 further public-domain sermons and addresses to `christian-sermons` (now **60 works**, 27.1 MB): further volumes by Alexander Whyte (2), Charles Kingsley (6), D. L. Moody (3), George Whitefield (2), Richard Hurd (2), Henry Van Dyke (2), Henry Ward Beecher (2), Henry Alford (2), Edward Hoare (2) and C. J. Vaughan (2), plus George MacDonald, Henry Drummond, S. Baring-Gould, T. De Witt Talmage and Thomas Guthrie. All authors died before 1956 and editions appeared before 1931. Published at `e56ce39` (30 new files, 10.5 MB); citation pins updated to `e56ce39`.

- **Christian sermons collection.** Added `christian-sermons` with **30 public-domain Project Gutenberg sermon collections and addresses** (16.7 MB): Charles Kingsley (4), C. H. Spurgeon (2), D. L. Moody (2), Alexander Whyte, George MacDonald, J. H. Newman (2), J. B. Lightfoot, Isaac Barrow, Hugh Latimer, Martin Luther (2, tr. J. N. Lenker), John Wesley (2), Richard Hurd (2), W. G. T. Shedd, Phillips Brooks, Thomas Arnold, Joseph Butler (ed. Henry Morley), John Keble, J. H. Jowett, Hugh Binning, John Bunyan and George Whitefield. Authors, translators and editors died before 1956; editions appeared before 1931; PG e-texts kept verbatim with the PG License. New `tool/mirror_sermons.py`, snapshot `tool/sermon_works.json`, generator entry, collection metadata and tests. Published at `5c930f1` (30 new files, 16.7 MB); citation pins updated to `5c930f1`.

- **Open Christian Library pilot, fifth EEBO-TCP batch.** Added 80 further EEBO-TCP works by 80 additional named authors, focusing on theology, devotion, Bible commentary and church history: Izaak Walton, Justus Lipsius, Jane Grey, John Eliot, John Leland, Paolo Sarpi, Thomas More, Anne Askew, Daniel Dyke, John Lightfoot, Robert Leighton, John Mayer, John Pordage, John Ray, Nathanael Ranew, Timothy Rogers and others. `early-modern-thought` now has **416 works** (35 Project Gutenberg + 381 EEBO-TCP, 227.7 MB); TEI headers verified for CC0 and fetched from the original Text Creation Partnership repositories. Published at `c6765f5` (80 new files, 48.7 MB); citation pins updated to `c6765f5`.

- **Open Christian Library pilot, fourth EEBO-TCP batch.** Added 80 further EEBO-TCP works by 80 additional named authors, including John Taylor, John Lilburne, John Foxe, Edward Hyde Clarendon, George Wither, James Welwood, John Vicars, Matthew Poole, William Laud, Samuel Parker, Edward Pelling, Henry Parker, Meric Casaubon, John Dee, Desiderius Erasmus, John Eliot and others; all fetched from the original Text Creation Partnership repositories with CC0 verification. `early-modern-thought` now has **336 works** (35 Project Gutenberg + 301 EEBO-TCP, 179.0 MB). Published at `7ded2c4` (80 new files, 17.9 MB); citation pins updated to `7ded2c4`.

- **Biblical commentaries collection.** Added `christian-commentaries` with **30 Project Gutenberg works** (20.3 MB): Expositor’s Bible volumes by Marcus Dods, W. G. Blaikie, G. A. Chadwick, G. G. Findlay, F. W. Farrar, W. H. Bennett, C. J. Ball, Samuel Cox, James Denney, T. C. Edwards, John Monro Gibson, Henry Burton, Charles Gore, William Alexander and Alexander Maclaren, plus Lyman Abbott, Thomas Pelham Dale and John Boys. All authors died before 1956 and selected editions appeared before 1931; per-work birth/death rights notes and PG License retained. New `tool/mirror_commentaries.py`, snapshot `tool/commentary_works.json`, generator entry, collection metadata and tests. Published at `077779a` (30 new files, 20.3 MB); citation pins updated to `077779a`.

- **Biblical commentaries, second Project Gutenberg batch.** Added 30 further public-domain commentaries and expositions to `christian-commentaries` (now **60 works**, 47.0 MB): R. F. Horton, S. H. Kellogg, G. F. Maclear (2), F. D. Maurice, F. B. Meyer, William Milligan, H. C. G. Moule, Alfred Plummer, Robert Rainy, John Skinner, George Adam Smith (4), G. T. Stokes (2), Robert A. Watson (3), J. B. Lightfoot, Isaac Newton, William Tyndale, Julius Wellhausen, C. H. Spurgeon, Alexander Maclaren (4) and Joseph MacRory. Published at `af482c6` (30 new files, 26.7 MB); citation pins updated to `af482c6`.

- **Biblical commentaries, third Project Gutenberg batch.** Added 33 further public-domain commentaries to `christian-commentaries` (now **93 works**, 66.5 MB), including C. H. Mackintosh’s Notes on Genesis–Deuteronomy (6 vols), Luther’s Commentary on Genesis Vols. I–II (tr. J. N. Lenker), J. G. Machen, George A. Barton, T. K. Cheyne, Moncure Conway, Henry Cowles, W. O. E. Oesterley, J. L. Hurlbut (3), George Hodges, S. D. Gordon, Leighton Pullan, A. T. Robertson, E. W. Maunder, T. G. Pinches, George Adam Smith, George Smith, Elizabeth Cady Stanton, J. Hudson Taylor, B. W. Bacon, A. L. O. E., A. C. Gaebelein, C. H. W. Johns, W. K. Tweedie and J. R. Macduff. Published at `550f94f` (33 new files, 19.6 MB); citation pins updated to `550f94f`.

## 2026-12-29

- **German thought: BBAW Schleiermacher, complete located Dialektik/Glaubenslehre editions, OCR cleanup and Open Christian Library scoping.** Added 42 TEI files from BBAW’s *schleiermacher digital* under CC BY-SA 4.0 (Tier B, download-only): 22 lecture/transcript documents (Aesthetics 1819–1832, Ethics 1805/06, Practical Theology 1821/22, Christian Ethics 1822–1826, Jonas’s *Die christliche Sitte*, Church Statistics 1827) and all 20 surviving Tageskalender years (1808–1811, 1817 travel report, 1820–1834). Linked facsimile images were not mirrored; Tageskalender facsimiles are separately CC BY-NC-SA 3.0. Added 16 further Internet Archive OCR editions covering every located *Dialektik* and *Glaubenslehre* edition: *Der christliche Glaube* 1828 Reutlingen reprint (2 vols), 1830/31 second edition Bd. 1 (Bd. 2 not found as a public scan), 1835/36 third edition (2 vols), 1842/43 fourth edition (2 vols), 1861 fifth edition, 1884 sixth edition (2 vols), 1889 four-part edition, 1897 Hendel reprint with Theodor Förster’s Geleitwort, and the 1903 *Dialektik* edited by Isidor Halpern (Izydor Myślicki-Halpern, 1874–1935). Also added two DTA originals spotted via Christian Open Library’s discovery catalogue, Bogatzky’s *Güldenes Schatz-Kästlein* and Jung-Stilling’s *Lebensgeschichte*. To make OCR more usable without guessing words, `tool/ocr_clean.py` builds a deterministic reading layer for the 16 additions (modern umlauts and long s, U+2E17 hyphen normalisation, page-number/running-header/boilerplate removal); raw OCR remains at the IA source, and none of the texts is proofread. Documented Christian Open Library’s terms and a source-routed scoping method in `docs/SOURCES.md`: use its catalogue only as discovery, resolve every candidate to original EEBO-TCP/Gutenberg/IA/DTA/OGL sources, and seek written permission before using OCL copies or more than 10 books. `german-thought` now has 797 works (218 PG, 487 DTA, 33 Schleiermacher OCR, 56 BBAW TEI, 3 German Wikisource). Published at `a1d5459`.

- **Open Christian Library pilot: 61 EEBO-TCP works.** Following the source-routed scoping method, selected 61 EEBO-TCP TEI P5 editions by 60 named early modern authors across Anglican (12), Puritan (17), Presbyterian (5), Reformed (7), Baptist (3), Quaker (4), Catholic (4), Lutheran (5) and philosophy (4) traditions, published 1547–1699 and covering theology (26), controversy/apologetics (16), devotion/prayer (9), Bible commentary (3) and literature/philosophy (7). Candidates were discovered in the Christian Open Library catalogue and fetched from the original `textcreationpartnership/<ID>` GitHub repositories; every TEI header was checked for its CC0 1.0 declaration and original page images were not mirrored. Added these as 61 works to `early-modern-thought`, bringing it from 14 to **75 works** (14 PG + 61 CC0). `tool/mirror_early_modern.py` now builds both sources with per-item rights metadata; `_earlyModern` imports EEBO TEI via `importTei`. A smoke test imported Joseph Hall’s TEI successfully. Published to Hugging Face at `f2cb063` (61 new files, 49.7 MB); updated citation pins; `early-modern-thought` collection test and the full `collections_test.dart` suite pass.

- **Open Christian Library pilot, second EEBO-TCP batch.** Added 80 more EEBO-TCP works by 80 further named authors (Anglican, Puritan, Presbyterian, Reformed, Baptist, Quaker, Catholic and Lutheran), again selected from the OCL discovery catalogue by target subject/tradition/date and fetched from the original Text Creation Partnership GitHub repositories with TEI CC0 verification. `early-modern-thought` now has **155 works** (14 Project Gutenberg + 141 EEBO-TCP, 113.8 MB). The builder, snapshot, collection notes and tests were updated. Published at `9883e15` (80 new files, 51.9 MB); citation pins updated to `9883e15`.

- **Open Christian Library pilot, Project Gutenberg batch.** Added 21 public-domain Project Gutenberg editions to `early-modern-thought`: Bunyan (*Pilgrim's Progress*, *The Holy War*, *Grace Abounding*), Donne (*Devotions*), Butler (*Analogy of Religion*, ed. Howard Malcolm), Barclay (*Apology*), Derham (*Physico-Theology*), James I (*Daemonologie*), Frith, Campion (*Ten Reasons*), Carey (*Enquiry*), Doddridge, Duché, Berkeley, Hume (*Treatise*, *Enquiry*, ed. Selby-Bigge), Spinoza (*Ethics*, *Improvement of the Understanding*, tr. Elwes), Hobbes (*Leviathan*, *De Cive*, ed. Molesworth) and Adam Smith (*Theory of Moral Sentiments*). `early-modern-thought` now has **176 works** (35 Project Gutenberg + 141 EEBO-TCP, 125.2 MB); translator/editor death dates are recorded per work. Published at `3a837dc` (20 new files, 10.7 MB; Adam Smith’s *Theory of Moral Sentiments* already existed as a shared Project Gutenberg variant in `political-philosophy`, and Hume/Spinoza texts also exist in `philosophy-translations` under their existing author paths); citation pins updated to `3a837dc`.

- **Open Christian Library pilot, third EEBO-TCP batch.** Added 80 further EEBO-TCP works by 80 additional named authors, including Tyndale, Latimer, Cranmer, Ridley, Henry Smith, Thomas Wilson, Robert Boyle, William Bridge, John Norris, Thomas Fuller, Richard Bernard, John Downame, John Ball, Richard Rogers, Robert Leighton, Simon Patrick, John Prideaux and others across Anglican, Puritan, Presbyterian, Reformed, Baptist, Quaker, Catholic, Congregational and Lutheran traditions. `early-modern-thought` now has **256 works** (35 Project Gutenberg + 221 EEBO-TCP, 161.1 MB); TEI headers were verified for CC0 and fetched from the original Text Creation Partnership repositories. Published at `fb856dc` (80 new files, 35.9 MB); citation pins updated to `fb856dc`.

## 2026-12-28

- **German thought, poetry and Middle High German.** Added the `german-thought`
  collection with 5 public-domain works: Kant’s *Kritik der reinen Vernunft* in the
  1781 and 1787 editions, Novalis’s *Hymnen an die Nacht / Die Christenheit oder
  Europa*, Angelus Silesius’s *Cherubinischer Wandersmann* selection from Project
  Gutenberg (snapshot `tool/german_thought_works.json`), and the complete Middle High
  German *Die alte Heidelberger Liederhandschrift* (Pfeiffer 1844, Cod. Pal. germ.
  357) from German Wikisource: 305 page sections, 56,096 words. The manuscript pipeline
  now handles German Wikisource templates and `Seite:` page titles. Also added a
  Codex Manesse selection of 201 expanded-abbreviation poem pages (47,535 words)
  from German Wikisource. No German prose fiction is included. BKV: the completed
  download added 133 newly cleared works, bringing `public-domain` to 343 works
  (330 BKV works). Added ten more German Kant works from Project Gutenberg
  (Kritik der Urteilskraft, Kritik der praktischen Vernunft, Religion innerhalb
  der Grenzen der bloßen Vernunft, Zum ewigen Frieden, Was ist Aufklärung? and
  shorter writings) and Martin Luther’s *Geistliche Lieder* (PG 47861, ed.
  Conrad Höfer), bringing `german-thought` to 17 works. Published at `9ab6bce`.
  Then audited Kant corpus alternatives: Bonner Kant-Korpus forbids redistribution;
  BBAW Kant digital has only Band 1 online under CC BY-NC-SA 4.0; German Wikisource
  adds no net-new Kant titles; SLUB has PDM scans without OCR/TEI. Added two
  Deutsches Textarchiv Kant first editions to `german-thought` — *Allgemeine
  Naturgeschichte und Theorie des Himmels* (1755, CC BY-SA 4.0) and *Über Pädagogik*
  (1803, CC0 1.0) — bringing it to 19 works (14 Kant works). Published at
  `3193e5a`. Then added **14 BBAW/TELOTA Kant-Edition TEI files** from Abteilung I,
  Band 1 (11 works and 3 German translations of Latin dissertations) at commit
  `1ff6cc0`, licensed CC BY-NC-SA 4.0 and therefore **Tier B** (download-only,
  omitted from store builds). Also added **29 DTA philosophy/theology TEI editions**:
  Arndt (*Vom wahren Christenthum*, 4 vols), Thomasius (4 works), Spener, Spalding,
  Hamann, Lessing, Mendelssohn, Schleiermacher (*Hermeneutik und Kritik*), Feuerbach,
  Strauß (*Das Leben Jesu*, 2 vols), Dilthey, Tetens (2 vols), Lambert (3 vols),
  Wolff (3 works), Frege, Stirner and Büchner. `german-thought` now has 62 works
  (15 PG, 31 DTA, 14 BBAW, 2 German Wikisource). All 45 XML works were imported in a
  smoke test with no warnings. Published at `241b85a`. Then added 34 more DTA TEI
  editions: Moritz, Rosenkranz, Du Bois-Reymond, Simmel, Zeller, Druskowitz,
  Haeckel, Herzl, Schubert, Erhard and Valentin Weigel, Lavater (4 vols),
  Zinzendorf (2 works), Francke, Arnold, Felgenhauer, Abraham a Sancta Clara,
  Sailer (2 works), Spener, Swedenborg (4 vols), Silesius and Luther’s
  *Enchiridion*. `german-thought` now has 96 works (15 PG, 65 DTA, 14 BBAW,
  2 German Wikisource); all 79 XML works imported with no warnings. DTA licences
  are CC BY-SA 4.0, CC BY 4.0 (Simmel), CC0 1.0 (Luther) and public domain/PG
  (Herzl). Published at `9b61c6f`. Then added 21 more DTA editions: Fessler
  (*Eleusinien*, 2 vols), Nietzsche (*Die Geburt der Tragödie*, *Also sprach
  Zarathustra* in 4 vols), Vischer (*Ästhetik oder Wissenschaft des Schönen*,
  9 vols) and Alexander von Humboldt (*Kosmos*, 5 vols). `german-thought` now has
  117 works (15 PG, 86 DTA, 14 BBAW, 2 German Wikisource); the 21 new XML works
  imported with no warnings. Published at `bcfd014`. Then added 41 more DTA
  first-edition TEI works: Fichte (2), Schelling (1), Hegel (4), Herder (24),
  Schiller (3), Novalis (1), the DTA first editions of Kant’s three Critiques and
  *Was ist Aufklärung?* (4) and Nietzsche’s *Homer und die klassische Philologie*
  and *Idyllen aus Messina* (2). `german-thought` now has 158 works (15 PG,
  127 DTA, 14 BBAW, 2 German Wikisource); all 41 new XML works imported with no
  warnings. Published at `407b71b`. Then added 29 more DTA theology/devotional
  and poetry editions: Abraham a Sancta Clara (*Judas der Ertz-Schelm* 2 vols,
  *Mercks Wienn*), Scriver, Spener (*Natur und Gnade* and the 4-volume
  *Theologische Bedencken*), Luther (95 Thesen, *Passional*, *Betbüchlein*),
  Zollikofer, Tiede, Sturm, Sander, Schmolck, Rosenmüller, Marezoll, Lavater,
  Valentin Weigel (2 more *Gnothi seauton* parts), Löhe (4 sermons), Lerchenfeld,
  Niemeyer and Hecht. Nicolai’s *Frewden Spiegel* was excluded because its DTA
  header is RightsStatements NoC-NC, not an open licence. `german-thought` now
  has 187 works (15 PG, 156 DTA, 14 BBAW, 2 German Wikisource); all 29 new XML
  works imported with no warnings. Published at `ab8662b`. Then expanded the Codex
  Manesse corpus with a second German Wikisource TEI edition of 1,210 additional
  poem pages marked “Mit aufgelösten Lettern” (318,973 words; 1,209 korrigiert and
  1 fertig pages), excluding the 201 pages already in the first selection (1,411
  expanded-letter poem pages in total) and using `selector: expanded_letters`
  support added to `tool/wikisource_manuscripts.py`. `german-thought` now has
  188 works (15 PG, 156 DTA, 14 BBAW, 3 German Wikisource). Published at
  `22edb13`. Then added 50 DTA German poetry editions: Goethe (*West-östlicher
  Divan*), Heine (*Buch der Lieder*, *Deutschland*), Droste-Hülshoff, Eichendorff,
  Hölderlin, Mörike, Klopstock (*Messias* and *Oden*), Bürger, Hölty, Karsch,
  Fleming, Logau, Opitz, Platen, Rückert (*Weisheit des Brahmanen*), Storm, Uhland,
  George, Trakl, Rilke, Meyer, Lenau, Fontane, Freiligrath, Herwegh, Hoffmann von
  Fallersleben, Körner, Arnim (*Des Knaben Wunderhorn*) and more Angelus Silesius
  poetry. `german-thought` now has 238 works (15 PG, 206 DTA, 14 BBAW, 3 German
  Wikisource). Silesius’s DTA *Cherubinischer Wandersmann* (CC BY-NC 3.0 DE) was
  skipped because the PG selection already covers the work and the DTA header is
  non-commercial. Published at `aba24e9`. Then added a philosophy/theology batch:
  Pufendorf’s *Einleitung zur Sitten- und Stats-Lehre*; seven volumes of
  Dannhauer’s *Catechismus-Milch* plus *Index Catecheticus*; Bullinger’s
  *Haußbuoch* (CC BY-NC 3.0 DE, Tier B); two Brenz church orders; Bengel,
  Beneke, Dilger, Pertsch, Wülfer, Wesenigk, Benner (4 vols), Daumer; Luther’s
  *Septembertestament* and *Elltern*; and Schopenhauer’s *Aphorismen zur
  Lebensweisheit* from PG. `german-thought` now has 263 works (16 PG, 230 DTA,
  14 BBAW, 3 German Wikisource); all 24 new DTA XML works imported with no
  warnings. Published at `b605ea9`. Then added 36 more DTA philosophy/theology
  works (Pufendorf, Leibniz, Treviranus, Zeiller, Bucer, Corvinus, Corpus Doctrinae,
  Kirchenordnung, Vom Beruff der Prediger, Hanssen, Leyser, Lütkemann, Sattler,
  Thomasius, Szentiványi, Benner, Rempen, Hesshus, Selnecker, Kirchner) and 11
  German Project Gutenberg works (Nietzsche’s Ecce homo, Götzen-Dämmerung, Jenseits
  von Gut und Böse, Menschliches Allzumenschliches, Der Wille zur Macht; Eduard von
  Hartmann, Rudolf Eucken, Gustav Theodor Fechner, Wilhelm Wundt, Leibniz’s
  Monadologie and Martensen’s Meister Eckart). `german-thought` now has 310 works
  (27 PG, 266 DTA, 14 BBAW, 3 German Wikisource); all 36 new DTA XML works imported
  with no warnings. Published at `8e5d627`. Then added 38 more DTA works
  (Lambert’s second Organon volume; Hesshus, Kirchner, Magirus and Sattler
  Reformation theology; Lütkemann; Haeckel, Schubert, Dilthey, Schelling’s
  *Philosophie der Kunst* and Schiller’s *Über naive und sentimentalische
  Dichtung*) and 6 Project Gutenberg works (Fichte’s *Versuch einer Kritik aller
  Offenbarung* and *Sämmtliche Werke* Bd. 8, Hegel’s *Rede zum Schuljahresabschluß
  1809*, and three further Rudolf Eucken titles). `german-thought` now has 354
  works (33 PG, 304 DTA, 14 BBAW, 3 German Wikisource); all 38 new DTA XML works
  imported with no warnings. Published at `4e7844f`. Then added 29 German Project
  Gutenberg philosophy/theology works: Uphues, Cassirer, Simmel, Eisler, Elsenhans,
  Cohen, Frege, Andreas-Salomé, Hepner, Weininger (2 works), Meier, Weinstein,
  Steiner (2), Zimmermann, de Boer, Cohn, Reichenbach, Schlaf, Vorländer,
  Druskowitz, Bernoulli, Buchwald, Lavater, Freund, Wolff, Kiesewetter and Hensel.
  `german-thought` now has 383 works (62 PG, 304 DTA, 14 BBAW, 3 German Wikisource).
  Published at `03595df`. Then added 27 more works: 10 PG (Steiner, Huch,
  Musil, Romanes/Dennert, Wirth, Cohausz, Grau, Golther, Ohorn, Aristotle/
  Gudemann) and 17 DTA (Vischer’s *Poetik*, Jacobi’s *Betrachtungen* 3 vols,
  Lavater’s prayers, Münter, Schmolck 2, Cramer 2, Bauller, Sattler 2,
  Thomasius’s *Discours*, Goethe’s *Metamorphose*, Hesshus 2). `german-thought`
  now has 410 works (72 PG, 321 DTA, 14 BBAW, 3 German Wikisource); all 17 new
  DTA XML works imported with no warnings. Published at `c765a1b`. Then added
  12 DTA works (Simmel *Philosophie des Geldes* and *Über sociale Differenzierung*,
  Schaumann *Psyche* 2 vols and *Kriminalpsychologie*, Arnold’s
  *Kirchen- und Ketzer-Historie* Bd. 2, Harenberg’s *Vampirs*, Goethe’s
  *Farbenlehre* 2 vols, Schiller’s *Universalgeschichte*, Hilscher and Rotth) and
  5 German Project Gutenberg religious texts (Book of Enoch, Bhagavadgita,
  *Reden Gotamo Buddhos* 3 vols). `german-thought` now has 427 works (77 PG,
  333 DTA, 14 BBAW, 3 German Wikisource); all 12 new DTA XML works imported with no
  warnings. Published at `fd90b7a`. Then added 19 Project Gutenberg
  philosophy/theology works: Lessing’s *Laokoon*, *Gespräche für Freimaurer* and
  *Abhandlungen über die Fabel*; Marcus Aurelius’s *Selbstbetrachtungen* (tr.
  F. C. Schneider, ed. Gleichen-Rußwurm); Schleich’s *Von der Seele*;
  Descartes’s *Betrachtungen* (tr. Ludwig Fischer); Büchner’s *Darwinismus und
  Sozialismus*; Köppen’s *Der Teufel und die Hölle*; Corvin’s *Pfaffenspiegel*;
  Tagore’s *Persönlichkeit* and *Gitanjali*; Kandinsky’s *Über das Geistige in
  der Kunst*; Herrmann’s *Chad Gadja*; Hippel’s *Über die bürgerliche
  Verbesserung der Weiber*; Conrad Hermann’s *Aesthetische Farbenlehre*;
  Blumenbach’s *Über den Bildungstrieb*; Bugenhagen’s Low German New Testament
  (ed. Paulsen); and Spengler’s *Untergang des Abendlandes* (2 vols).
  `german-thought` now has 446 works (96 PG, 333 DTA, 14 BBAW, 3 German
  Wikisource); all 19 new PG works imported with no warnings. Published at `d51b0a3`.
  Then added 18 DTA works (Wundt *Grundriss der Psychologie*, Herbart
  *Psychologie als Wissenschaft* 2 vols and *Lehrbuch zur Psychologie*, Natorp
  *Sozialpädagogik*, Niethammer *Philanthropinismus und Humanismus*, Salzmann
  *Ueber die heimlichen Sünden der Jugend*, Schreber *Kallipädie*, Basedow
  *Philanthropinum*, Rochow *Versuch eines Schulbuches*, Breuer and Freud
  *Studien über Hysterie*, Kraepelin *Compendium der Psychiatrie*, Wernicke
  *Der aphasische Symptomencomplex*, Becher *Psychosophia*, Jacobi *Sammlungen
  für die Heilkunde der Gemüthskrankheiten* Bd. 3, Kerner *Geschichten Besessener
  neuerer Zeit*, Bleuler *Lehrbuch der Psychiatrie*, Ideler *Der religiöse
  Wahnsinn*) and 16 Project Gutenberg works (Lipps 2, Tagore *Nationalismus*,
  Haeckel *Die Welträtsel*, Hanslick, Hecker, Liebermann, Scheffler, Deri,
  Bölsche, Garve, Humboldt, Henne am Rhyn, Grothe, Andreas-Salomé and Funke).
  `german-thought` now has 480 works (112 PG, 351 DTA, 14 BBAW, 3 German
  Wikisource); all 34 new works imported with no warnings. Published at `97e2a58`.
  Then added 14 DTA works (Max Weber *Wissenschaft als Beruf*, *Politik als
  Beruf* and *Der Nationalstaat und die Volkswirtschaftspolitik*; Tönnies
  *Gemeinschaft und Gesellschaft*; Steinthal *Grammatik, Logik und Psychologie*;
  Mendelssohn *Ueber die Frage: was heißt aufklären?*; Mach *Die Mechanik in
  ihrer Entwicklung*; Helmholtz *Über die Erhaltung der Kraft*; Wilhelm von
  Humboldt *Ideen zu einem Versuch, die Gränzen der Wirksamkeit des Staats zu
  bestimmen* and *Ueber die Buchstabenschrift*; Herbart *Erinnerung an die
  Göttingische Katastrophe*; Diesterweg *Ueber das Verderben auf den deutschen
  Universitäten*; two sermons by Alexius Crosner) and 10 Project Gutenberg works
  (Omar al Raschid Bey *Aranada Upanishad*, Simmel *Grundfragen der Soziologie*,
  Steiner *Friedrich Nietzsche*, Bode *Goethes Lebenskunst*, Huxley/Carus
  *Zeugnisse für die Stellung des Menschen in der Natur*, and Freud’s *Die
  Traumdeutung*, *Massenpsychologie und Ich-Analyse*, *Totem und Tabu*, *Das
  Unheimliche* and *Jenseits des Lustprinzips*). `german-thought` now has 504
  works (122 PG, 365 DTA, 14 BBAW, 3 German Wikisource); all 24 new works
  imported with no warnings. Published at `1abde1b`. Then added 20 DTA works
  (Marx and Engels *Manifest der Kommunistischen Partei*, Marx *Das Kapital*
  4 vols and *Der achtzehnte Brumaire des Louis Bonaparte*, Egger *Der
  christliche Vater in der modernen Welt* and *Die christliche Mutter*, Cramer
  *Der christliche Vater*, Koch *Die psychopathischen Minderwertigkeiten*,
  Heinroth *System der psychisch-gerichtlichen Medizin*, Campe *Theophron*
  2 vols, Guts Muths *Spiele*, Jahn/Eiselen *Die deutsche Turnkunst*, Becher
  *Politischer Discurs* and *Närrische Weißheit*, Olearius 2 works, Algermann
  *Geistliche Kirchengesänge*) and 7 Project Gutenberg works (Freud’s *Über
  Psychoanalyse*, *Zur Psychopathologie des Alltagslebens*, *Drei Abhandlungen
  zur Sexualtheorie*, *Der Wahn und die Träume in W. Jensens Gradiva* and
  *Zeitgemäßes über Krieg und Tod*, Haeckel’s *Das Protistenreich*, Lessing’s
  *Hamburgische Dramaturgie*). `german-thought` now has 531 works (129 PG,
  385 DTA, 14 BBAW, 3 German Wikisource); all 27 new works imported with no
  warnings. Published at `2b18715`. Then added 10 DTA works (Hug *Die
  christliche Familie im Kampfe gegen feindliche Mächte*, Oest 2 works, four
  anonymous sixteenth-century Lutheran confessional/church-order texts, Ideler
  *Neue Auswahl medicinisch-gerichtlicher Gutachten*, Cundisius *Der
  Geistreiche Prophet Haggaj*, Tuckermann *Lutherische JubelJahrs Predigt*)
  and 3 Project Gutenberg works (Machiavelli *Macchiavellis Buch vom Fürsten*
  after Rehberg’s translation, ed. Oberbreyer; Aristotle *Poetik*, tr. Gomperz;
  Haeckel *Natur und Mensch*, ed. Neumann). `german-thought` now has 544 works
  (132 PG, 395 DTA, 14 BBAW, 3 German Wikisource); all 13 new works imported with
  no warnings. Published at `7cb1a31`. Then added 8 DTA works (Alexander von
  Humboldt *Reise in die Aequinoktial-Gegenden des neuen Kontinents* 4 vols,
  tr. Hermann Hauff; Feuerbach *Lehrbuch des gemeinen in Deutschland geltenden
  Peinlichen Rechts*; Mathilde Weber *Ein Besuch in Zürich bei den weiblichen
  Studierenden der Medizin* and *Über den heutigen Stand der Ärztinnenfrage*;
  *Refutatio Irenaei* by Marbach, Kirchner and Selnecker) and 2 Project
  Gutenberg works (Rathenau *An Deutschlands Jugend*; first volume of the
  Engels–Marx correspondence, ed. Bebel). `german-thought` now has 554 works
  (134 PG, 403 DTA, 14 BBAW, 3 German Wikisource); all 10 new works imported with
  no warnings. Published at `eef9171`. Then added 6 DTA works (Anton Ulrich’s
  *Erneuerte Kirchen-Ordnung* 2 parts, anonymous *Führer zum Himmel* 1921,
  anonymous *Schul-Gebete* 1792, Braunschweig city ordinance 1579, Württemberg
  *Landtsordnung* 1552) and 7 Project Gutenberg works (Wilhelm von Humboldt
  *Briefe an eine Freundin*, ed. Huhnhäuser; Rochholz *Drei Gaugöttinnen*; Busch
  *Die Mormonen*; Soldan *Geschichte der Hexenprozesse* Bd. 2, ed. Heppe;
  Salzmann *Ameisenbüchlein*; Wurzer *Versuch über die physische Erziehung der
  Kinder*; Gurlitt *Erziehung zur Mannhaftigkeit*). `german-thought` now has 567
  works (141 PG, 409 DTA, 14 BBAW, 3 German Wikisource); all 13 new works
  imported with no warnings. Published at `7d61921`. Then added 4 DTA works
  (Fabricius *Wahrhaftiger Bericht*, Sonnemann *Kurtze und beständige
  Ablehnung*, Günther *Send-Schreiben an einen S. Theologum*, Niviandts
  *Güldenes Schwerd*) and 7 Project Gutenberg works (Bunyan *Pilgerreise*
  1922, Freud *Der Witz und seine Beziehung zum Unbewußten*, *Der Moses des
  Michelangelo* and *Das Motiv der Kästchenwahl*, Bölsche *Von Wundern und
  Tieren*, Blumauer *Beobachtungen über Oesterreichs Aufklärung und Litteratur*
  and Krier *Springprozession in Echternach*). `german-thought` now has 578 works
  (148 PG, 413 DTA, 14 BBAW, 3 German Wikisource); all 11 new works imported with
  no warnings. Published at `d3729d6`. Then added 3 DTA works (Bremscheid *Der
  christliche Mann in seinem Glauben und Leben*, Zeller *Grundlinien der
  Turnkunst*, Braunschweig-Wolfenbüttel *Kirchenordnung* 1569) and 3 Project
  Gutenberg works (Kemmerich *Aus der Geschichte der menschlichen Dummheit*,
  Zell *Straußenpolitik*, Lindworsky *Experimentelle Psychologie*).
  `german-thought` now has 584 works (151 PG, 416 DTA, 14 BBAW, 3 German
  Wikisource); all 6 new works imported with no warnings. Published at `2909d3f`.
  Then added 15 DTA works (Schröder *Vorlesungen über die Algebra der Logik*
  4 parts, Gall *Philosophisch-Medicinische Untersuchungen*, Johannes Müller
  *Über die phantastischen Gesichtserscheinungen*, Busoni *Entwurf einer neuen
  Ästhetik der Tonkunst*, Hedwig Dohm *Erziehung zum Stimmrecht der Frau*,
  Helene Lange *Die höhere Mädchenschule und ihre Bestimmung*, Henriette
  Goldschmidt *Das Erziehungswerk Friedrich Fröbels*, Kepler *Antwort auf Röslini
  Diskurs* and *Tertius interveniens*, Seiler *Ueber das wahre thätige
  Christenthum*, Fabricius *Philosophische Oratorie*, Schönaich *Die ganze
  Aesthetik in einer Nuß*). `german-thought` now has 599 works (151 PG, 431 DTA,
  14 BBAW, 3 German Wikisource); all 15 new works imported with no warnings.
  Published at `ceae453`. Then added 5 DTA works (Schmidt *Die gestriegelte
  Rocken-Philosophia* 2 vols, the pseudonymous *Freymüthige doch bescheidene
  Unterredungen* of Theophilus Modestinus and two responses by Peter
  Tuckermann) and 3 Project Gutenberg works (Schubert *Reise in das Morgenland*
  3 vols, 1838/1839). `german-thought` now has 607 works (154 PG, 436 DTA,
  14 BBAW, 3 German Wikisource); all 8 new works imported with no warnings.
  Published at `72a773f`. Then added 1 DTA work (the pseudonymous
  *Curieuse und sehr wunderbare Relation … von Vampyrs* of W. S. G. E., 1732)
  and 9 Project Gutenberg works (Wengeroff *Memoiren einer Grossmutter* 2 vols,
  Buschan *Die Sitten der Völker* 3 vols, Dannemann *Die Naturwissenschaften in
  ihrer Entwicklung und in ihrem Zusammenhange* 4 vols). `german-thought` now has
  617 works (163 PG, 437 DTA, 14 BBAW, 3 German Wikisource); all 10 new works
  imported with no warnings. Published at `a9330a8`. Then added 30 DTA issues of
  Karl Philipp Moritz’s *Gnothi sauton oder Magazin zur Erfahrungsseelenkunde*
  (Bd. 1–10, 1783–1793; Bd. 1 Stück 1 CC BY-NC 3.0 DE Tier B, the rest CC BY-SA
  4.0) and 5 Project Gutenberg works (Knigge *Ueber den Umgang mit Menschen*,
  Einstein *Über die spezielle und die allgemeine Relativitätstheorie*, Schubart
  *Ideen zu einer Ästhetik der Tonkunst*, and Aristotle *Lehre vom Schluss* and
  *Topik* in Rolfes’s translation). `german-thought` now has 652 works (168 PG,
  467 DTA, 14 BBAW, 3 German Wikisource); all 35 new works imported with no
  warnings. Published at `c22d3f0`. Then added 2 DTA works (Hasak *Die Predigtkirche im
Mittelalter*, CC0 1.0; Daniel Hofmann *Zehen Starcke Anzeigungen*, CC BY-SA
3.0) and 16 Project Gutenberg works (Lippmann *Entstehung und Ausbreitung
der Alchemie*, Gräbner *Bilder der Wunderkunst*, Bücher *Die Frauenfrage im
Mittelalter*, Göhre *Drei Monate Fabrikarbeiter*, Wettstein-Adelt *3½ Monate
Fabrik-Arbeiterin*, Houben *Hier Zensur – wer dort?*, Holitscher *Ravachol
und die Pariser Anarchisten*, Diesel *Solidarismus*, Grimm *Deutsche Sagen*,
Mogk *Germanische Mythologie*, Kemmerich *Kultur-Kuriosa* 2 vols and
*Prophezeiungen*, Volz *Der Graf von Saint-Germain*, Wustmann *Allerhand
Sprachdummheiten* and Saltarino *Abnormitäten*). `german-thought` now has
670 works (184 PG, 469 DTA, 14 BBAW, 3 German Wikisource); all 18 new works
imported with no warnings. Published at `5fbeef3`. Then added 2 DTA works (two further sermons by Peter
Tuckermann) and 12 Project Gutenberg works (Bölsche *Die Abstammung der
Kunst* and *Im Bernsteinwald*, Carus *Briefe über Göthe’s Faust*, Max Simon
*Geschichte der Mathematik im Altertum*, Faraday *Naturgeschichte einer
Kerze*, Steinhausen *Kulturgeschichte der Deutschen im Mittelalter*,
Burckhardt *Geschichte der Zoologie*, Haupt *Die älteste Kunst*, Andree *Die
Metalle bei den Naturvölkern* and *Die Anthropophagie*, Sybel *Entstehung
des Deutschen Königthums*, Spiess *Aberglauben, Sitten und Gebräuche des
sächsischen Obererzgebirges*). `german-thought` now has 684 works (196 PG,
471 DTA, 14 BBAW, 3 German Wikisource); all 14 new works imported with no
warnings. Published at `e4b5c3a`. Then added 1 DTA work (Schletter’s edition of
Heinroth’s *Gerichtsärztliche und Privat-Gutachten*, 1847) and 9 Project
Gutenberg works (Hertwig *Die Zelle und die Gewebe* 2 vols; Hirschfeld
*Berlins Drittes Geschlecht*; Bloch *Der Marquis de Sade und seine Zeit*;
Lyon *Kurzgefaßte Deutsche Stilistik*; Oldenbourg *Buch und Bildung*; Kotz
*Im Banne der Furcht*; Schultze *Irland*; Nansen *Eskimoleben*, tr.
Langfeldt). `german-thought` now has 694 works (205 PG, 472 DTA, 14 BBAW,
3 German Wikisource); all 10 new works imported with no warnings. Published
at `4d0e994`. Then added 3 DTA works (Pahl *Die Philosophen aus dem Uranus*,
and two further sermons by Peter Tuckermann) and 7 Project Gutenberg works
(Darwin *Über die Entstehung der Arten*, tr. Bronn; Nansen *Auf Schneeschuhen
durch Grönland* 2 vols, tr. Mathilde Mann; Hedin *Im Herzen von Asien* 2 vols;
Maeterlinck *Das Leben der Bienen*, tr. Oppeln-Bronikowski; Bölsche *Aus der
Schneegrube*). `german-thought` now has 704 works (212 PG, 475 DTA, 14 BBAW,
3 German Wikisource); all 10 new works imported with no warnings. Published
at `8df2db7`. Then added 10 DTA works (the remaining sermons of Peter
Tuckermann and seven further sermons by Joachim Lütkemann) and 6 Project
Gutenberg works (Emil Fischer *Aus meinem Leben*, ed. Bergmann; Hedin
*Bagdad, Babylon, Ninive*; Bölsche *Von Sonnen und Sonnenstäubchen*;
Cohn-Wiener *Die Entwicklungsgeschichte der Stile in der bildenden Kunst*
2 vols; Lotze *Jahreszahlen der Erdgeschichte*). `german-thought` now has
720 works (218 PG, 485 DTA, 14 BBAW, 3 German Wikisource); all 16 new works
imported with no warnings. Published at `6267595`. Then added 17 Internet Archive OCR editions of Friedrich
Schleiermacher from public-domain 19th-century prints: *Reden über die Religion*
(1799), *Der christliche Glaube* (1821/22, 2 vols), *Dialektik* (ed. Ludwig Jonas,
1839), *Monologen* (1835), *Kurze Darstellung des theologischen Studiums* (1811),
*Die Weihnachtsfeier* (1806), *Die christliche Sitte* (1843), *Die praktische
Theologie* (1850), *Das Leben Jesu* (1864), *Psychologie* (1862), *Vorlesungen
über die Aesthetik* (1842), *Die Lehre vom Staat* (1845), *Erziehungslehre* (1849),
*Grundlinien einer Kritik der bisherigen Sittenlehre* (1803), *Entwurf eines Systems
der Sittenlehre* (1835), *Geschichte der Philosophie* (1839); Lücke’s *Hermeneutik
und Kritik* (1838) was already present as DTA TEI. BBAW reuse terms were checked:
texts/TEI on schleiermacher-digital.de are CC BY-SA 4.0 unless noted (Tageskalender
facsimiles CC BY-NC-SA 3.0); Zeno.org forbids automated copying/bulk database reuse
and allows only private/noncommercial reuse of individual works with attribution,
so it was not used. `german-thought` now has 737 works (218 PG, 485 DTA, 17 IA OCR,
14 BBAW, 3 German Wikisource); all 17 new OCR works imported successfully.
Published at `a83ae28`.

## 2026-12-27

- **French manuscript pipeline, *La Coche*, *Livre des esperitz*, *Chanson de Roland*,
  *La Grivoise*, Villard and *Vitae sanctorum*.** Generalized the Porete conversion into
  `tool/wikisource_manuscripts.py`, driven by `tool/wikisource_manuscripts_works.json`:
  proofread-page fetching, page-quality checks, manuscript-template expansion, chaptered
  prose, verse with folio references, page-by-page prose, gallery lists and output digests.
  Reproduces the Porete TEI byte for byte (SHA-256 `8ce862f0…`). Added Marguerite de
  Navarre’s *La Coche* from Chantilly, Musée Condé, Ms 522 (1542): 88 folio sections
  (2r–45v), 1,402 verse lines. Also added the anonymous *Livre des esperitz* from Cambridge,
  Trinity College, MS O.8.29 (mid-15th century): eight page sections; Turold’s *Chanson de
  Roland* from Oxford MS Digby 23 (143 folio sections, mixed Wikisource quality);
  *La Grivoise du temps ou la Charoloise* (1747 manuscript, 610 page sections);
  Villard de Honnecourt’s 66-caption plate list (finding aid only); and a partial Latin
  *Vitae sanctorum* (Clermont MS 149, 11 pages only). Also added *Le langaige du Bresil*
  (BnF fr. 24269, c. 1540), a three-folio French-Tupi vocabulary. Published at `418596a`.

- **Marguerite Porete, *Mirouer des simples ames*.** Added the full Middle French TEI
  (table of contents, opening poem, Prologue and 138 chapters, closing poem) to the
  `wikisource-french` collection, made from the proofread pages of the Chantilly
  manuscript scan on French Wikisource. Tool `tool/porete_tei.py`; published in
  `cstr/crispfolio-sources` at `6e345ad`.

- **Early modern philosophy and theology.** Added the `early-modern-thought` collection
  with 14 public-domain Project Gutenberg works: Montaigne, Descartes (Latin and English),
  Voltaire, La Rochefoucauld, Pascal, Calvin, Newman and Luther.

- **Political philosophy from Project Gutenberg.** Added the `political-philosophy` collection
  with 13 public-domain English texts: Machiavelli, Hobbes, Locke, Adam Smith, Mill, Marx and
  Engels, Paine and Wollstonecraft. Snapshot `tool/political_philosophy_works.json`; PG files
  verbatim with their licence.

- **Bibliothek der Kirchenväter batch.** `tool/import_bkv.py` converts the
  downloaded BKV EPUBs with the same text extraction as the HF aggregation,
  audits translators per item and adds cleared works to `public-domain`: the
  completed download batch has 332 cleared BKV items, 330 converted in the
  mirror (343 works in `public-domain`); 327 remain pending (Stegmann, Mitterer,
  Eberhard, post-1930 US copyrights and missing years). The 133 newly cleared
  files from the completed download were published at `387d52e`. `importBkv` now reads mixed-case `Kapitel`
  headings and spaced page markers (`S. 8 Text`) while leaving `S. 24 f.`
  citations alone. `tool/download_bkv.py` fetches EPUBs with 11-second waits. Published in
  `cstr/crispfolio-sources` at `e0a79e9` (137 new files, 139 BKV works total); a further commit `ae8b9c7` adds the 8 political-philosophy works; `a9fb42f` adds the next BKV batch (172 new files); `805ebda` adds 12 more BKV texts and 5 more political-philosophy works (13 total); `ca67c33` adds the next BKV batch (8 files); `fbc8325` adds the `early-modern-thought` collection (14 works) and 3 more BKV files.

- **GRC-OCR-6**. Updated the catalogue for the rebuilt Greek volumes
  10, 19, 131 and 143 with corrected opening lines.

- **Arabic word review.** [Coverage filters](ARABIC-COVERAGE.md) include
  letters, word endings, OCR and licence tier. Translation and alignment
  have separate thresholds and a command to find the next passage for review.
  The information button beside the vowel source shows letter scores on demand.
  The browser preserves these values when workers add readings to a text.
- **Alignment reuse.** The reader can reopen unchanged word links after a
  restart, exchange saved passage references and flag stale links. A selected
  word in a parallel text can be brought into view at its verified position.
- **Study pane and parallel reading.** Bavli roots follow the Word study
  setting. Native online lookup requires an explicit action under More
  dictionaries. Arabic coverage filters distinguish 410 editions. Word
  scores distinguish translation from alignment and respect manual links.
- **Scans.** [Browser OCR](WEB_OCR.md) loads recognition data on demand.
  Local OCR supports comparing recognizers and exporting saved transcriptions.
- **MED-34a and MED-35.** Verified 114 Wroot TEIs for 57 bilingual works
  and 3,048 matching chunk IDs at `dc2ae49383a88bda77b5db70f6cead340bc9e7cd`
  under CC BY-NC 4.0. Reopened the archived index locally and added chunk
  citations, authorities and backlinks. Verified 23 additional BLB pairs,
  bringing the reader to 237 of 249 candidate records with raw OCR and
  separate ALTO archive references.
- **ARI-02–04 and ARI-07.** Verified a local pack of Peters 1893. The first
  Categories pilot matched 10 of 24 positions exactly. Added chapter
  navigation by column for 45 works with 2,676 verified chapter starts,
  plus edition-aware text and JSON exports.
- **ECC-03.** Verified publication of the [Latin Code of 1917](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/9c82b9d59fbf3613c5984bf73a3037b9a4515cb5/church/cic1917).
  The 2007 transcription covers 2,414 canons in five books and lacks an
  apparatus. Added [1,971 chapter links to Robinson’s Liber extra](CHURCH_SOURCES.md#canon-law-witnesses).
  Offline replay covered 27 packs, including 24 eligible for the store.
- **ECC-04.** Offline replay checked citations and concordance hits in 29
  packs. The [store build](https://github.com/CrispStrobe/CrispFolio/actions/runs/52127532492)
  includes 24 and excludes the three LiLa texts and two Wikisource transcriptions.
- **ECC-07.** The [Trent catalogue](CHURCH_SOURCES.md#trent-in-latin-english-and-french)
  links the decree on saints, relics and images across the Latin sessions,
  Waterworth’s English and Chanut’s French excerpt. Two Tier B additions
  cover 496 Latin passages and nine French paragraphs.
- **ECC-06 and ECC-07.** The [canon index](cic1917/README.md) links 1,839
  Latin quotations in Bachofen and 1,188 English summary sections in
  Woywod. It maps 2,414 Latin–French headings, including displaced headings
  867–869. The French edition remains external.
- **ECC-05.** [Ten Tier A packs](https://github.com/CrispStrobe/CrispFolio/pull/111)
  cover Trent, Vatican I, Leo XIII and confessional texts. The Augsburg
  Confession and Heidelberg Catechism have 157 German–English pairs.
  Editions that divide passages differently retain their own references.
- **Parallel editions.** Wroot citation and authority search supports paging
  through results. Shared editorial addresses constrain sentence suggestions
  in bilingual works, with approximate positions labelled in the reader.

- **DID-05**. [Latin quantity evidence](HEXAMETER.md#latin-quantity-review)
  protects the nine earlier ties. Compared 38,305 verses and 133,797
  prose windows in both modes. Frequency ranking remains opt-in.
- **DID-05**. [Guarded mixed scanning](HEXAMETER.md#guarded-latin-holdout-and-runtime)
  gained 55 exact schemes on 4,560 new lines. Sharing the search preserved
  the full output across 22,990 verses and all earlier prose counts.

- **DID-05**. [Editorial quantity hints](HEXAMETER.md#latin-quantity-review)
  protect nine earlier ties. [Optional learned votes](HEXAMETER.md#latin-author-holdout-and-mixed-screening)
  recovered 133 ordinary and 126 mixed exact scans on 10,459 Latin lines.
  Mixed screening removed 98 matches and added none on 155,761 prose windows.

- **Plato, Homer, Plutarch and the Qur'an in French.** 226 works from the French Wikisource, 6 million words, all compared with the prints by its volunteers: Plato, Aristotle, Xenophon, Herodotus, Plutarch's *Lives*,
  Homer, the dramatists, Plotinus, Galen, Virgil, Ovid, Horace, Lucretius, Tacitus, Ibn Battuta, the *Rigveda*, the *Edda*. 210 stand beside the original
  ([where they come from](SOURCES.md#ancient-and-medieval-works-in-french-wikisource)).
- **DID-05 follow-up.**
  [Optional learned votes](HEXAMETER.md#learned-latin-quantities)
  recovered 41 ordinary and 37 mixed readings on 2,493 additional Latin
  verses. Mixed acceptance fell by 72 on 133,797 prose windows.

- **Greek plays, Ghazali, the *Kalevala* and the *Heimskringla* in English.** 51 more works from Wikisource, 1 million words: Aristophanes' eleven comedies, all seven tragedies of
  Sophocles in Plumptre's verse and of Aeschylus in Swanwick's, four of Aeschylus in Morshead's, fifteen of Euripides in Way's, Hanno's voyage and the *Periplus of the Erythraean Sea*,
  al-Ghazali's *Confessions* beside the Arabic and his *Alchemy of Happiness* twice. 47 stand beside the original
  ([where they come from](SOURCES.md#ancient-and-medieval-works-in-english-wikisource)).
- **Ancient and medieval works in English from Wikisource.** 67 older translations, 1.8 million words: MacKenna's Plotinus (*Enneads* I–V), Taylor's Proclus and Iamblichus,
  Julian's speeches and letters, Dryden's and Conington's Virgil, Horace's *Satires* and *Epistles*, Juvenal, Seneca's ten tragedies, Yonge's Cicero, Myers's Pindar,
  Arrian's *Anabasis*, Dionysius the Areopagite, Geoffrey of Monmouth, the *Gesta Romanorum*. 57 of them stand beside the original
  ([where they come from](SOURCES.md#ancient-and-medieval-works-in-english-wikisource)).
- **Early Christian and Jewish writings in English.** 127 older translations, 4 million words by 71 authors or under their titles: Enoch, Jubilees and the other pseudepigrapha of
  Charles's circle, the *Odes of Solomon*, apocryphal acts, the *Didascalia* and other church orders, the liturgies of the East, the *Lausiac History* and the *Sayings of the Fathers*,
  chronicles from Joshua the Stylite to John of Nikiu, Gildas and Patrick. Many come from Syriac, Coptic and Ethiopic. Where we have the original, they stand beside it
  ([where they come from](SOURCES.md#early-christian-and-jewish-writings-in-english)).
- **How a translation renders a word.** In the word pane, *Its counterparts throughout the text* counts them: in Migne's volume 126 `λόγος` is mostly
  *verbum*, *sermo* or *ratio*. A tap shows the places. It works for every pair of texts whose words are linked; `folio renderings` does the
  same. Greek and Latin words are known without their endings now, which links more of them, and the pairs come from 24 volumes.
- **Words of the Greek and the Latin Migne belong together.** With both languages of a volume side by side, a tap on a word shows its
  counterpart, word by word has the Latin under the Greek, and the lines stand beside their translation to about two words instead of
  six or seven ([how, and how well](DESIGN.md#collections)). Nothing has to be prepared for it.
- **The Latin of 98 more volumes of the Patrologia Graeca,** 32 million words, stands beside the Greek of clement315 and under the authors of
  the works. Of a few volumes there is no legible scan ([which](SOURCES.md)).
- **Who translated what, as a file.** The dataset has `catalog/translations.jsonl`: 4,612 translations, 3,033 of them with a name.
- **The beginnings of books in Migne.** Where a book begins below a page of contents, its first lines stand in two columns that nobody looked for, so
  Greek and Latin ran into each other. 1,759 such lines are found now in 39 volumes, by the place of the columns on the pages around.
- **Greek of six more volumes.** 10, 19, 40, 131, 142 and 143 are read, checked and offered, 1.1 million words. Apostrophes, words broken at the end of a
  line and lines read twice come out right now ([how](GREEK_OCR.md#what-becomes-of-it)).
- **The Church Fathers in English.** Of the works of the Fathers only three had a translation. Now 372 works by over seventy authors, 13.5 million
  words, stand in the catalogue in the translations of Schaff's *Ante-Nicene* and *Nicene and Post-Nicene Fathers*: Augustine from the
  *Confessions* to the sermons on the Psalms, Chrysostom's homilies, Jerome's letters, Tertullian, Origen, Ephrem and Aphrahat. 277 of them stand beside the Greek, Latin or
  Syriac by the same numbers, for `tool/fathers_tei.py` gives them the sections of the originals where the translators count otherwise
  ([what it leaves out](SOURCES.md#church-fathers-in-english)). Works that Migne prints without an author, such as the *Apostolic Constitutions* and the
  *Testaments of the Twelve Patriarchs*, stand with their other editions now. 364 works name their translators, 93 people from
  Marcus Dods to William Whiston, as the volumes do.
- **Who translated it.** Every translation in the catalogue is looked up for its translator, and between the language and the source stands
  the name: *English*, *Benjamin Jowett*, *Perseus*. 2,082 texts name one of 393 people, each in one spelling. 74 are
  old versions whose makers nobody knows, and 143 come from sources that do not say, which the app says as well. Search finds
  translators, in the app and with `folio corpus` and `folio works`, and a pack made from now on has the field `translator`
  ([how](DESIGN.md#who-translated-a-text)).
- **The Latin of the Patrologia Graeca under the works that it translates.** 59 volumes were offered as volumes only. Now 338 works in them,
  from Hippolytus to Bessarion, stand under their authors, and open where they begin; 123 name their translator, as the volume does. Single Greek
  works (`patrologia-graeca-works`) can have the Latin columns beside them, as whole volumes could. The Greek files of
  volume 87, part 2, count the columns from 22; now they have Migne's numbers, from 1545.
- Added [16 church history and historical law editions and excerpts](CHURCH_SOURCES.md)
  in five languages, with pinned sources and checksums.
- Volumes sharing a commentary archive use the same mirror worker, so one
  volume cannot interrupt another volume’s checksum verification.

- Bundled Noto Sans Thai for Thai Bible titles and reading, including offline.

- Added optional CrispTashkeel for Arabic vowel marks. Its output has
  no calibrated percentage. Reading aids and selected words name the
  source inline and put technical details behind the information button.

- Drey proofreading connects scan pages, the diplomatic transcription
  and reading paragraphs. Restoring a correction creates a new draft.

- ARI-01 and ARI-03 corrected edition metadata and added [projections of
  Bekker line positions](ARISTOTLE_EDITIONS.md) with explicit uncertainty.
  Lexicon queries can filter by author and sort by headword or frequency.
- BIB-09 added a cross-edition concordance to the CLI and MCP.
- Desktop and CLI users can scan vocalized Arabic verse with Crisp Arud.
  [Blind review sheets](nlp-review-panels.md) support independent POS checks.

- **Jewish law, responsa, thought and mysticism, and commentaries on the Mishnah: 448 texts, 102 million words.** Five collections
  from Sefaria: the Rif and the Rosh, the Tur with *Beit Yosef*, the commentaries on the Shulchan Arukh, responsa from the
  Geonim to the Chatam Sofer, *Sefer HaIkkarim*, the *Shelah*, Vital, Cordovero, and the masters of Hasidism
  ([which, and by what rules](SOURCES.md#jewish-law-thought-and-mysticism-and-the-mishnah-from-sefaria)). Eighteen commentaries,
  from Maimonides and Bartenura on, stand beside the Mishnah.
- **Commentaries beside the Jerusalem Talmud: *Penei Moshe*, *Korban HaEdah*, Ridbaz, the Vilna Gaon and nine more.** 308 texts, 5.7
  million words, from the edition of Piotrków. Each comment stands at the line that it explains.
- **Texts of Sefaria keep their footnotes.** The import dropped them without a word: in *Akeidat Yitzchak*
  230,000 of 1.2 million words. Now they are notes at their words. Words in small letters stay, too, where they are no numbers; lines begin
  where the edition begins them, and parts with names have their Hebrew headings.
- **Persian literature.** The catalogue had the first book of Rumi's *Masnavi* and no other Persian work. Now it has 110 by 46
  authors, 8.8 million words: the *Shahnameh*, all six books of the *Masnavi*, the divans of Hafez, Rumi and Saeb, Nezami, Attar, Saadi's
  *Bustan*, *Kalileh va Demneh*. They come from the [Persian Digital Library](SOURCES.md#persian-digital-library), whose files have codes for chapters and,
  in prose, sections in the order 1, 10, 11, 2. Here they have titles, their own order and places as readers cite them, such as
  `ghazal.22.3`. The authors are found under their Persian names and the usual English ones.
- **1,281 more Hebrew works of Project Ben-Yehuda, 9.4 million words.** The collection `ben-yehuda-classics` has authors who
  died by 1925: Smolenskin, Krochmal, Schulman, Fuenn, Milton and Shakespeare in Hebrew, Leon Modena, and poems by Abraham ibn Ezra.
  Short works stand together, a text for each author. [Which, and what is left out](SOURCES.md#authors-of-project-ben-yehuda-who-died-by-1925):
  of the medieval poets almost all, since the dump has them after modern editions. A note number between two words no longer joins them.
- **Points for the Hebrew of the Haskalah: the rules stay first.** On 20 pointed works of Project Ben-Yehuda the rules with the
  rabbinic model have 78 to 81 % of the words right, the model for modern Hebrew 64 to 66 %, fewer than no model
  ([measurements](DESIGN.md#points-for-the-hebrew-of-the-haskalah)).

- Arabic–Latin parallel previews offer optional lexical cues at a selected
  occurrence. [Tests on reviewed paragraphs](alcorpus-chapters.md#reader-retrieval-check)
  found the target in the first two results for all 17 Arabic queries.

- MED-24, MED-27 and MED-28 added 121 verified Reichenau OCR and ALTO
  pairs, eight Berlin manuscript excerpts and eleven SCTA licence groups.

- Restricted Tanzil and Bubenheim editions offer a verified local JSON import.
  Corpus downloads remain disabled. All 6,236 verses in each file were compared
  with the imported passages and the Tanzil source notice was retained.

- [Arabic tafsīr](tafsir.md) groups 29 indexed commentaries and 21 studies.
  Readers can compare overlapping passages at a verse and open the sources
  in context. The store edition filters each download by licence.

- Reading aids, passage details and word details each remember section order,
  visibility and default expansion. Suggested Arabic analyses start collapsed.
  Installing or replacing a dictionary refreshes the selected word. Lane’s
  opening form stays with the first sentence and Lisān articles can be
  translated on request without saving a second dictionary.
- Vocalization labels name the source. The information button opens source
  details, license, model identifiers and the applicable benchmark. Translation
  choices expose download URLs and distinguish device limitations.
- Word-by-word reading uses the selected parallel edition. Embedded glosses
  require a separate choice per edition. The alignment dialog offers statistical
  links, two awesome-align extractions and five SimAlign methods. Added a
  SHA-256-pinned multilingual BERT encoder and a sentence model selector for
  texts with different divisions. Tested all seven neural settings on the
  same five-word German–English example. Other language pairs using this
  encoder remain experimental outside its training pairs.
- Documentary TEI imports keep the facsimile and line coordinates. The scan
  viewer has zoom, fit, full-screen and source controls. Remote scans open
  on request. Checked all four Leipzig witnesses against the pinned files.

- The desktop reader and pasted-text inspector remember a separate
  [CrispNLP model](crispnlp.md) per language. The twelve choices across five
  languages include four distilled taggers and the continued Arabic model. Downloads require a separate
  action. Edition tags are shown only for complete matching word spans.
- [Arabic passage checks](READING_BENCHMARKS.md#arabic-passage-predictions)
  covered 26 verses and 184 written words with three models. Optional analysis
  without vowel marks restores the original spelling and UTF-8 byte ranges.
- The Hadith browser groups 19 vocalized, four partly vocalized and nine
  unvocalized editions.
  The store filter applies per edition. The first five volumes of
  al-Ṭūsī’s *Tahḏīb al-aḥkām* contain 7,008 reports. The first three books of
  *al-Kāfī* I, books 2–4 of volume II, *Kāmil al-ziyārāt* and both volumes
  of *ʿUyūn aḫbār al-Riḍā* are also available.
- BIB-06/07 added [21 historical witness selections](BIBLICAL_APOCRYPHA.md)
  under Apocrypha and pseudepigrapha with German and French catalogue labels.
- Drey’s 1819 edition is available as a reading text and diplomatic transcript.
  The Arabic–Latin reader links open reviewed chapter ranges across editions.
- MED-24 and MED-27 added 93 verified BLB OCR witnesses and the four
  Leipzig excerpts. Local import checks covered Bonaventure BLB 7621173
  and all 51 Leipzig surfaces. The [follow-up review](MEDIEVAL_ETEXTS.md)
  covers 249 Reichenau records, eight Berlin excerpts and ten SCTA works.
  The reader excludes the two full Plaoul texts with mixed permissions.
- The [offline Latin passage finder](alcorpus-chapters.md) checks four
  pinned XML files and accounts for merged and reordered chapters of Ibn
  Sīnā. The ten retrieval checks passed on the actual source editions.
- **The signs of prints before 1500.** “Write out abbreviations” knew strokes over letters only, and passed over every word with
  `ꝑ`, `ꝰ`, `ꝫ`, `ꝙ` or a long `ſ`, or lost the sign: `dicit̉` became *dicit*. In the Reichenau prints it wrote out half of the words with a sign, and
  57 to 77 % of them were right. Now it writes out 99 %, and 85 to 94 % are right, so that *quibus*, *propter* and *dominus* are found where
  `qͥbꝰ`, `ꝓpt̓` and `dn̄s` stand ([measurements](DESIGN.md)). `⁊` is a word now, and is found as *et*.
- **What came in this week, beside what was there.** Galen, Aristotle, Alexander, Ptolemy and Archimedes have their Arabic
  and Latin versions from the Arabic and Latin Corpus in the same place as the Greek: 36 texts. The Latin *De accidenti et morbo* is
  four books of Galen in one, and stands under each. *De utilitate pulsus*, which the corpus calls *On the Use of Breathing*, is his
  book on the pulse. The Reichenau prints stood under "Reichenau (collection)", with titles such as *Hec est noua queda[m]*. The
  first pages say who wrote them and what they are (`tool/blb_prints.txt`): Ulrich Molitor on witches, Vespucci's *Mundus novus* in Latin and German,
  Trithemius, Tortelli, Gregory the Great. They have a language now, too, and with it dictionaries. Sixteen authors who had two names have one,
  among them al-Ghazali, Peter Lombard and Innocent III, but not Gaudentius of Brescia and Gaudenzio da Brescia, who are two.
  Thirty commentaries and studies whose title names the Qur'an stood among its editions. They stand under their authors now, and seven
  Greek pseudepigrapha, such as the *Letter of Aristeas* and the *Testament of Abraham*, stand with their other editions.
- **More commentaries beside the Talmud: Ramban, Ritva, Rabbeinu Chananel, Tosafot Rid, Maharsha and others.** The collection
  `talmud-novellae` has 140 texts with 5.3 million words ([which](SOURCES.md)). Their files only say the page. Now the import finds
  the line by the words that each comment quotes: on 148,338 comments of Rashi, Tosafot, Rashbam and Mefaresh, whose lines are
  known, 95 to 96 % were right ([how](DESIGN.md#commentaries-on-the-lines-of-the-talmud)). The text says that a program did it.
- **FD-30, FD-32: one better model for all older Hebrew.** `marks-rabbinic-hebrew` is now its third version. On six works that
  it has not learnt from, 80.5 instead of 79.3 % of the words come out right, and 82.5 instead of 82.1 % with the rules. On five
  books of the Bible it has 77.8 %, the older model 76.5 %, so it is now offered for the Bible, too, and `marks-older-hebrew`
  no more. Whoever has that keeps it; whoever has the second version keeps it until `folio get marks-rabbinic-hebrew`
  replaces it. [Measurements](DESIGN.md#points-and-accents).
- **Councils and liturgy, after Migne** (`migne-councils`): 47 Latin works, 1.46 million words. The Spanish collection of 73 councils and 103 decretals, where each canon is
  found by the number of its council; Quesnel's *Codex canonum*, Irish canons, the *Liber diurnus*, formularies and rules for monks; the Mozarabic missal and breviary by feasts, with
  psalter and hymns; the *Ordines Romani*, the *Missa Illyrica* and the prayers of Grimald ([SOURCES.md](SOURCES.md#councils-and-liturgy-latin-wikisource)).
- The importer knows headings that begin with a Roman number (`XLVI CONCILIUM TOLETANUM`, `CAP. II. De Dominica`), titles in any letters (`!lines Ymnus`), and headings
  after the page of an old edition (`146 FERIA QUARTA`). The older works stay as they were.
- **69 more works after Migne**, 1.05 million words. Under Bede's name the works on time, numbers, music and the heavens, the commentaries on Genesis to Kings, Matthew and John, his
  hymns and prayers; the homilies through the year of Paul the Deacon, with his letters and poems; Festus; Alcuin on the liturgy, Adso on the Antichrist, Theodore's penitential and Eriugena's *Ambigua*
  ([SOURCES.md](SOURCES.md#latin-church-fathers-latin-wikisource)). Doubtful works say so in the title. One page had nonsense words in its newest versions; we take an earlier one.
- **Bede's homilies and 12 more works after Migne from mended pages**, 498,000 words. An automatic translation had turned part of their Latin on Wikisource into
  Italian and dropped sentences. We compared the pages with scans of the volumes and restored about 9,100 words and 78 sentences
  ([SOURCES.md](SOURCES.md#mended-pages)): Bede, Jonas of Orléans, Hilduin on St Dionysius, six works of Rabanus Maurus and one of Agobard.
  No version in the history of these pages is undamaged. But one of Boethius' *In Categorias* stood under another title, and is now here too (58,000 words).
- The importer reads columns like `[159A]` and headings like `[03]`. Six works (Milo, Widukind, Autpert's *Vita Paldonis*, Cassiodorus' *Complexiones*, Sulpicius' *Dialogi*
  and a *Liber de computo*) had an invisible control character in their text, which is gone.
- **Eriugena's commentary on the *Celestial Hierarchy* and the poems of Theodulf of Orléans** (74,000 words) come from mended pages too, where some 1,800 words were wrong. Theodulf's
  page had up to a dozen verses on one line; they stand on lines of their own again.
- **The commentary on all 150 Psalms under Bede's name** (354,000 words), after Migne, by psalm, part and paragraph.
- **Candidus *De passione* and Dhuoda's *Liber manualis* had the same faults here**, unnoticed. They are replaced. Whoever has them keeps
  the damaged text until `folio get` replaces it.
- **The states of a text.** Manuscripts, their correctors, the stages of a draft and the readings of scholars now have one common
  model ([DESIGN.md](DESIGN.md#states-of-a-text)). From an edition with an apparatus we can give the text of each of its witnesses, and say for
  every word how we know it. `folio states` shows them.
- **TEI files keep their whole apparatus.** The importer had dropped grouped readings, hands, causes, stages and the list of witnesses, and had taken a
  separate apparatus for a text of its own. It wrote words that an author had struck out into the text of a draft (`sourceDoc`), and joined words that are
  marked one by one without blanks. The scholastic archive (SCTA) has the readings of the other witnesses. Transcripts from Münster have
  the corrections at their words, and verses that only a corrector has, such as Mark 1:33 in Sinaiticus.
- In the SBL apparatus, a variant of a word that a verse has more than once goes to the next one, not to the first again.
- **What we changed in the damaged pages of Migne** can be seen in the 18 texts that we made of them: 8,558 places show below their passage what
  Wikisource has there, and `folio states <text> --state=Wikisource --ref=…` gives the passage as it was. Compared with the old pages, word for word, nothing differs
  but headings. The published lists of changes had left out some at the edges of pages and those of capitals only, 287 in all; now they are complete
  ([SOURCES.md](SOURCES.md#mended-pages)). Five slips in the mended pages are corrected, such as `in'omnibus`.
- **Read a manuscript beside its edition.** In the menu of texts to compare with, *Manuscripts, hands and stages…* lists those of which an edition tells. Each can stand beside
  it as a text of its own, several in columns, and be collated. Colour shows where it differs, grey where the edition does not say what it has. Below a passage stand
  all its texts, each with those that have it, and the readings from Münster are put together to whole verses in the same way
  ([how](DESIGN.md#states-of-a-text)). Tested against 52 transcripts from Münster: 48 agree as far as the apparatus tells.
- **Make an apparatus.** *Add a reading of a witness…* below a word writes down what manuscripts have there. On the page that compares two texts, *Take over as a
  witness…* makes one of a whole transcript, with all its differences. `folio reading` and `folio witness` do the same. What the edition says
  stays as it is, and a new download of the text keeps what the reader added ([how](DESIGN.md#states-of-a-text)).
- **The TEI export has the whole apparatus**: witnesses with their hands, stages, readings, gaps, remarks, and which reading arose from which. Read in again, every witness
  has the same text in every passage. Before, the export had left out all variant readings.

## 2026-12-26

- Documentary TEI imports retain folio and line references, both pages of a
  spread and the source canvas. The [terminology pilot](alcorpus-terms.md)
  links twelve Arabic–Latin heading pairs to 24 passages.
- [Historical OCR checks](HISTORICAL_OCR_BATCH.md) flag pagination gaps,
  compare draft and reviewed stages and verify long s on Fraktur pages.
  A nested review is accepted only when the root review field is absent.
- The [Arabic grammar witness](ARABIC_WIKISOURCE_AJURRUMIYYA.md) has
  per-page token digests and an explicit flag for the uncorrected page.
  The chapter audit retains partial results and reports incomplete coverage.

- Integrated the reader with the catalogue, import, OCR and language tools.
  Publication and screening jobs added in this integration run manually.
- **Study across editions.** Words offers matching editions with supplied
  lemmas or a supported local model. The selected edition keeps its own
  references and credits. Bible dictionaries open directly to a scoped lookup.
  The source browser includes the Talmud commentaries and Mishneh Torah.
- **Local study tools.** The desktop reader identifies the prediction model and
  explains unclassified words. Fixed the macOS CLI pipe at end of input.
  An optional desktop build stages the helper next to the executable.
  On macOS an ad hoc signed sandboxed test host launched the signed helper
  and received Latin tags through a pipe.
  Tested Arabic, Ancient Greek, Hebrew, Latin and Persian with real weights,
  including the optional Greek and Hebrew variants. On a vocalized Arabic
  sample all four words received X. Supplied morphology remains separate.
- **Range search.** Shared-word and semantic searches use the selected span.
  A native CrispEmbed check on macOS indexed five passages and retrieved a
  related third passage from a two-passage query. The [live tests](crispnlp.md#verification)
  run explicitly outside routine CI.
- **Biblical sources.** Added row-level Greek variant evidence, checked the
  source counts and coverage, and exercised archive installation safeguards.
  The [coverage audit](BIBLICAL_COVERAGE.md) records the six historical
  dictionaries and their source restrictions.
- **Historical works.** The [OpenITI readings](OPENITI_READINGS.md) and
  [transmission records](TRANSMISSION.md) extend the historical inventory.
  The latter includes seven editions, work links and 726 candidate chapter
  links. The offline research tools provide script display, OCR anchors and
  proposed evaluation holdouts. The inventory test covers 147 original records.
- The [Arabic and Latin Corpus](ALCORPUS.md) includes 53 Arabic and 156
  Latin editions, reviewed work groupings, an offline audit and a pilot
  count of supplied marks in 21 Arabic editions. The first [vocalized
  Arabic release](ARABIC_VOCALIZED.md) includes the Hadith API and ClArTTS.
- The [medieval TEI revision](MEDIEVAL_ETEXTS.md#med-2427-publication-and-reader)
  includes Hus, 16 Latin Text Archive editions and 33 critical and diplomatic
  Gracilis texts. The reader retains the distribution tier of each source.
- **Historical OCR.** Added two-pass OCR and review to Proofread, the
  `transcribe` command and the batch tool, with resumable results, TEI and
  ALTO export. Drey 1819 printed pages 100–149 correspond to scan leaves
  109–158. The initial run identified 15 pages with normalized long s and
  two incomplete reviews. After parser and prompt fixes, all 50 pages passed
  validation, with 1,541 lines, 3,053 occurrences of ſ and 9,716 words.

- **Word search.** Readers build a query from the selected word’s available
  layers. Conditions can apply to one token or anywhere in the passage.
  The book or sura filter applies to the results, counts and statistics.
- **Reading across verses.** The study pane remembers a task per edition.
  In a range, Words moves one verse at a time and returns to the inspected
  verse after a lookup. Notes shows editable personal notes for the range.
  The chapter browser follows one source across chapters. Its reference
  filter can use reader or source numbering while preserving source links.
- **Export from Words.** The Markdown study can include one row per token
  with lemma, root, parsing, source tags, segment addresses and uncertainty
  markers where available. Personal annotations stay out of both exports.
- **Quran morphology.** The [local importer](../README.md#local-quran-morphology)
  checks both source notices, verse and segment sequences and totals. The
  separate edition retains raw analysis, silent suffixes and original
  addresses for 128,219 segments in 77,429 words across 6,236 ayahs. A
  shortcut opens the same ayah in parallel without assuming word alignment.
  Native single-file imports of at least 1 MiB and explicit morphology
  imports run in a worker isolate using only shelf metadata and file inputs.
- **Root estimates.** The [evaluation](READING_BENCHMARKS.md#quran-root-estimates)
  counted 28,040 matches and 21,928 misses among 49,968 supplied word–root
  pairs. It reports conflicting predictions separately from predictions on
  unannotated words. The reader identifies estimates and warns about weak
  roots and attached particles.

- **Source selection.** The scripture browser groups editions by language and
  filters by source, language and download status. Installed commentaries open
  directly. Starred editions and commentaries come first within their groups,
  followed by sources in the text and reader languages. Preferences survive a
  restart. Removing a work clears its preference and recent entry.
- **Reading workflow.** Compare opens a parallel reader at the current reference.
  Find editions and Find commentaries open the relevant library group. Adding
  or removing a source refreshes the study pane. Back to passage restores the
  previous study task after word analysis. Concordances now show counts by book
  or sura and let readers switch directly between sections.
- **Chapter notes.** Reading aids group embedded notes with commentaries.
  A chapter browser combines installed sources and edition notes, retains
  source numbering, filters by text or reference and opens the cited text.
  Bible commentary lookups reuse reference bounds for the lifetime of a pack.
- **Local tafsir.** The [file importer](../README.md#local-quran-commentary)
  validates single ayahs and inclusive ranges within a sura. Overlapping
  entries appear once per passage. Shared links can name a commentary.
  Markdown study exports cover both scriptures and credit embedded notes
  such as the Glossa ordinaria. Personal marks stay private.

- **Quran concordance.** Arabic word details link to matching roots and lemmas
  where the edition supplies them. Lemma matches preserve vowels. Editions
  without root data offer a separate estimate. Recognized dictionary headwords
  have their own results. Readers can filter by sura, form and available parsing,
  open an occurrence and export the match method with its context.

- **Texts and downloads.** Browse opens scriptures by type, then collections and
  other sources. The library lists up to five recent texts ahead of the remaining
  downloads and groups dictionaries and notes by language or reference system.
  Browse folds on screens under 720 logical pixels tall.
- **Bible and Quran study.** The side pane follows settled scroll positions and
  navigation. Pinning a passage or choosing a word or range holds the selection.
  Readers can focus on words, comparisons, notes, readings or related passages.
  The phone sheet uses the same task choices. Parallel editions support inspection
  and search. Quran comparison checks each reference and rejects incomplete ranges.
  Chapter notes expose the Vulgate’s embedded Glossa before verse selection.
  Study notes identify the edition and keep personal notes separate.
- **Reader verification.** Controller, reference, localization and widget checks
  covered pinning, scrolling, phone layouts, Hebrew numbering and commentary links.
  [Full-text tests](../app/test/study_live.dart) matched all 6,236 references
  in the Arabic text and Pickthall translation, opened Quran 2:255 and John 3:16,
  and checked the same Genesis gloss in chapter and verse views. With the local
  files listed in the test, run from `app/` using
  `flutter test --no-pub -j 1 --dart-define=STUDY_FIXTURES=/path/to/files test/study_live.dart`.
- **Local language analysis.** The desktop reader and `folio nlp` can analyze Arabic, Ancient Greek, Hebrew, Persian and Latin. Pasted text also works without a book. The reader keeps predictions separate from edited readings. The CLI exposes the reader's word inspection, verse scanning and CAMeL ranking through `inspect`, `metre` and `word --readings`. See [model setup and limitations](crispnlp.md).

- **The MGH beside the other editions.** 33 volumes of openMGH now stand under each of the 155 works that they hold, too, 136 of them with the
  page where it begins: Paul the Deacon's *Historia Langobardorum* and Erchempert in the *Scriptores rerum Langobardicarum*, the lives by
  Alcuin and Walahfrid in the *Passiones*, all of Claudian, Ausonius and Ennodius. Found by comparing the words of all volumes with those of 3,700
  Latin texts, not by their titles. 20 volumes with one main work are editions of it, such as Einhard's *Vita Caroli Magni*, and eleven authors who stood there
  under two names, `Hincmarus Remensis` and `Hincmar of Reims`, have one.
- **The volumes of the MGH can be cited.** All 153 of openMGH were divided only by their books, so that Thietmar's chronicle was one
  passage of 140,000 words. Now each page is one, as everybody cites them: `55`, and `55.2` where a second part begins on it, with
  the works in a volume as headings. The 13 volumes of charters go by the numbers of these, `5` or `Lo_II.5`, with the date in the
  heading, which was left out before. Where the edition only records a lost charter, the import says so. Words divided at the end
  of a line were two in 180,000 places (`quo- modo`), and no search found them. They are one now, but for 59 that the source has wrong.
  18 volumes, all charters among them, and six of the School of Salamanca counted as texts in several languages, and so had no dictionary
  and no forms of words. They are Latin or Spanish texts now.
- **Whom Athenaeus quotes.** In the *Deipnosophistae*, 2,635 of the 3,107 set-off quotations in Kaibel's edition, and 2,507 of 3,053 in
  Gulick's, now know who wrote them (`athenaeus_quotes.dart`): 195 authors. `speaker:Alexis ιχθυς` finds only verses of Alexis, and
  about thirty poets who had no text here, such as Archestratus, Hermesianax and Strattis, stand among the authors with the
  place of their first verses (*Apud Athenaeum*). The names are those that Athenaeus gives before a quotation. Where Kaibel refers to a page of
  Kock's comic fragments, the name was right in 96 of 100, and there the page decides; the others were read through where no
  reference confirms them, and wherever a second name stands near. Where he doubts, `Antiphanes or Alexis`, nobody is named, and the words count as those of Athenaeus.
- **Who speaks in plays and dialogues.** 296 texts from Perseus say it at each turn: Aeschylus, Sophocles, Euripides, Aristophanes,
  Plautus, Terence, Seneca, Cicero, Plato and Lucian, many in English, too. The import now keeps it in the layer `speaker`, at every
  word, and so `speaker:Σωκράτης αρετη` finds only what Socrates says himself, even in a section where Meno answers him.
  One person has one spelling (`PSEVDOLVS`, `Psevdolvs`), and `Clyt.` is Clytemestra if no other name begins so. Where Seneca's scenes
  begin with all who are in them, nobody is named for the first speech; and if only one speaks, as in the *Republic*, there is
  no layer. Text, references and notes of 587 files are the same as before. Texts that are here already have it once they are fetched again.
- **Rashi, the Tosafists and Rashbam beside the Talmud, and the Mishneh Torah.** Two collections from Sefaria:
  `talmud-commentaries` has 77 texts with 4.9 million words, `mishneh-torah` fifteen with 770,000 ([which files](SOURCES.md)).
  What a commentary says on a line has the number of the line. So the app shows it under the line, puts it beside
  the tractate, and offers it with the aids of each tractate. In the command line, the study notes take a text:
  `folio notes 2a.1 --text sefaria.bavli.berakhot`. `explains` (`work_identity.dart`) says which commentary belongs to which text.
  [How well the lines fit](DESIGN.md#commentaries-on-the-lines-of-the-talmud).
- **Migne's Latin beside his Greek.** A volume of the Patrologia Graeca in Greek and the same one in Latin can be read
  side by side or line by line at once, in the app (which offers the other volume for download), with
  `folio read pg.124 "PG 124, 501 B" --with=migne-graeca.124` and in MCP. Possible for 17 volumes now, and for each whose Greek is read.
- **The columns of Migne for the Patrologia Graeca as Calfa and GREgORI analysed it.** Their text is cited by page and
  line of a scan. `calfaColumns` (`matched_pages.dart`) finds the columns and the letters A to D by another scan of
  the same volume, although its Greek is illegible: the words are as long there as here. In 30 volumes it finds
  17,448 columns and 47,352 letters. In ten of them, 4,809 beginnings of columns could be compared with an independent
  reading: 95 % are within eight words. `importCalfa` takes them as marks.
  The 30 packs are in `cstr/crispfolio-sources`, volumes 42 and 107 among them for the first time.
- **A program that reads the Greek of the scans** whose Greek is illegible in the Internet Archive’s text
  ([how](DESIGN.md#greek-that-the-archive-could-not-read)): `tool/read_greek.py`, with a model for polytonic Greek
  under CC BY 4.0. On lines that people have checked 2 to 3 % of the letters are wrong, accents included. It runs on Kaggle, Colab
  and a Mac as well ([how](GREEK_OCR.md)), goes on after a stop, and first checks on a known page whether the machine reads right.
  Volume 142 is read: 330,362 words with columns and letters. The Hexapla in volume 15 cannot be read this way. The other 39 are open.
- **146 new works after Migne stand with their other editions.** 33 of those that came last were here already under another
  title: *De gestis Langobardorum* and *Historia Langobardorum*, *Thesaurus* and *Excerpta* of Eugippius, the *Vita Caroli* and
  a Latin text called "Life of Charlemagne". Each pair was compared word by word, and the new ones with all other Latin texts:
  twelve commentaries on Paul of the Ambrosiaster stood under Ambrose as well, and John the Deacon's life of Gregory the Great
  under Gregory. `textAuthors` says who wrote such a text; the text itself still shows what its edition says.
- **The poets of the *Anthologia Graeca*.** Its five volumes stood under "Greek Anthology" alone, though each epigram names its
  poet by a number. Now all 3,046 epigrams with a poet have them in the layer `speaker`: the search understands
  `speaker:Meleager ερως`, and the reader says whose verses these are. The poets stand in the list with *Epigrammata*, each volume
  opening at their first one, and with their editions: Simonides, Callimachus, Posidippus. With the Fathers of the catenae
  187 names are new. The edition has only "Antipater" for two poets; namesakes have a second name where it is certain
  (`Antipater Sidonius`), and 78 epigrams by others, such as two of the Dionysii, only the bare name and no place in the list.
  The volumes say which books they hold, and the fifth comes last, not first.
  Other spellings can now be searched beside `speaker:"John Chrysostom"` and `gloss:"to kill"`, whose words got a `~`, too.
- **Who speaks in a catena.** The *catenae* on the New Testament name each Father before his words (`Ὠριγένους.`),
  but a whole chapter was one passage, and nobody could tell or search whose words it had. Now each extract is a passage, and
  the layer `speaker` has its author: 4,709 extracts from 35 Fathers, 1,562 of them from Chrysostom. `catena.dart`
  knows the names in their many misprints (`Ὠριφένους`, `Κυτίλλου`), `Τοῦ αὐτοῦ` as whoever spoke last, the see that tells
  one Theodore from another, and extracts of two. A bare `Γρηγορίου` stays "Gregory", and an extract without a name
  has none. The reader says "Words of Origen, as the edition says", the search has a menu of the Fathers and understands
  `speaker:Origen θεος`, and each Father has *Fragmenta in catenis* in the list, which opens at his first extract
  (`speakersWithin`). All references from before still lead there; catenae that are here already stay as they are until
  they are fetched again. Not done: Cramer's volumes in `editions` (`ogl.catenae-1` to `-8`), the same text from another scan.
- **FD-31**. For later Hebrew, the app offers the pointed commentary Or HaChaim as a second text to learn points from. On seven
  samples, 83.7 instead of 83.2 % of the words come out right with both models, and 79.9 instead of 76.3 % without them.
  [What each text brings, and why more will hardly help](DESIGN.md).
- **DID-05A–C**. Checked [competing readings](HEXAMETER.md#competing-readings-and-quotation-checks)
  on 4,361 more verses. Added an opt-in tie-break and stopped passage
  context at poem boundaries within a source file.

- **DID-05A–C**. Added a [six-author passage benchmark](HEXAMETER.md#passage-experiment)
  and an offline Dart model comparing scansion against abstention.
  Isolated quotations exposed a recall loss. Reader defaults stay unchanged.

- **The Latin Fathers after Migne stand with their other editions.** Of the 59 works that came from Wikisource, 34 stood
  beside the same work under another title: *Historia Francorum* and *Historiae Ecclesiasticae Francorum Libri Decem*,
  *De idolorum vanitate* and *Quod Idola Dii non sint*, eight of Cyprian. Each pair was compared word by word. The
  other way round, the doubtful letters of Sulpicius Severus are not his three on Martin any more, and Arnobius the
  Younger is not Arnobius of Sicca. A title in `workTitles` can now be better than that of a text with a number, too: *De mortalitate*
  and not "De Mortalite", Gorgias' *Encomium of Helen* and not "Testimonium". 8,211 works, 2,797 of them with several texts.
- **Poets, philosophers and historians who are only in collections.** Nobody found Cratinus, Eupolis, Alcman or Leucippus by
  name, since Kock, Meineke, Bergk, Nauck, Kinkel, Diels, Peter and von Arnim stood under their own names alone. `authorsWithin` has
  455 authors in 16 volumes and where each begins; they were taken from the headings, and
  each place was looked at. 386 of them are new in the list, which has 2,352 now, each with "Fragmenta" and the volumes, which open at the author. The
  fragments in Müller stand with them: Ion of Chios as historian, poet and philosopher. Namesakes stay apart: `Crates Comicus`.
  Not in it: whom these editions only name and quote nothing of, and Kock's comic poets after Callias, whom the file of
  his first volume does not have.
- **Parts of up to 230,000 words are divided.** 135 editions number nothing below a book, a poet or a whole treatise, and
  that was one passage, called after its heading: all of Simplicius on the *Categories*, 489,000 letters from Antiphanes to
  Epicrates in Kock. The reader showed it as one block, and nobody could cite or find a place in it. A numbered part of
  more than 5,000 words now has its paragraphs and lines as passages. Of 613 such passages 18 are left, which are one
  paragraph in the source. All 126,829 references from before lead to the same word, and no letter is missing. Texts
  that are here already stay as they are until they are fetched again.
- **The collections of fragments under their authors.** The volumes of von Arnim, Diels, Bergk, Nauck, Kinkel, Meineke (the
  last), Pearson and Schroeder stood under their editors alone. Now they stand under 63 works that are in them, too,
  and open there: von Arnim's third under three works of Chrysippus, Diels's first at "12. HERAKLEITOS" for Heraclitus. The
  words of the texts told which these are. Schroeder's volume is Pindar's four books, and Pearson's three are the fragments of Sophocles. Kock,
  Peter and the first three of Meineke share nothing with other texts and stay with their editors. All have
  the number of the volume and one form of the name: it said "Avgvstvs Navck" and `GRACORUM`.
- **Müller's Latin beside his Greek.** The *Fragmenta historicorum Graecorum* had two works for each historian, "Fragmenta"
  and "Fragmenta in Latin". 441 of these pairs are one work in two languages now, to read side by side: 7,794 works,
  2,586 of them with several texts.
- **A volume opens at the work.** Whoever chose "De Clementia" in Stewart's volume of Seneca, or the Euthyphro in one of
  Schleiermacher's, got its first page. Now it opens where the work begins, or where the reader left it, if that is within
  this work. `folio corpus` says the place: `with other works; from 13.1`. `placesWithin` had 245 places in 67 volumes, all
  but one (Themistius on the *Metaphysics*). `packages/folio_tools/tool/places_in_volumes.dart` finds them by the words of
  another edition; 78, most in translations and scans, were looked up by hand. It also says which are no longer
  there when a volume was made anew.
- **Texts whose title was only a name.** 262 texts of The Latin Library and LacusCurtius had their author as the title and
  no author ("Hrabanus Maurus", "Phaedrus"), a file name ("Arsloquendi", "Prud") or the author of another text (Holberg's
  epigrams stood under Augustin Tünger, a poem of Paulinus under "O Comes"). Each was looked at;
  `tool/latin_library_titles.txt` has their authors and titles, and `generate_works.py` reads it. So they stand with their
  other editions: the five books of Manilius, four of Propertius, Persius, Tibullus, Vitruvius, the *Regula* of Benedict,
  the *Getica* of Iordanes beside his other work. The *Appendix Vergiliana* stands under each poem, the *Passio
  Perpetuae* and Adso's book on the Antichrist beside their editions under other names, and the wars after Caesar's with Caesar.
- **Targums and Hebrew commentaries on the Bible.** The collections `targums` (4 works, pointed), `bible-commentaries` (33,
  from Rashi to Malbim, 11 million words) and `sefaria-pointed` (10, such as Ein Yaakov and the Kuzari).
  [Which, and what was left out](SOURCES.md#targums-commentaries-on-the-bible-and-further-pointed-works-from-sefaria).
  With the six pointed commentaries to learn from, 88.3 instead of 83.5 % of the words of Rashi on Leviticus get the right
  points, see [DESIGN](DESIGN.md).
- **Pointed Hebrew works of Project Ben-Yehuda.** The collection `ben-yehuda-pointed` has 392 works with 1.13 million
  pointed words, among them *Sefer HaAggadah*. [Which, and why they are free](SOURCES.md#pointed-hebrew-from-project-ben-yehuda).
  The import of both Ben-Yehuda collections now puts the notes at their words (25,429 of 25,429, and 2,398 of 2,403 in the
  unpointed one), where numbers stood inside the text before, and leaves out the credit line at the end of each file.
- **DID-05**. [Latin quantity hints and prose reporting](HEXAMETER.md#reading-the-latin-benchmarks)
  recovered seven verse patterns in each mode. The prose evaluator now
  offers pooled acceptance counts and percentages with `--summary`.

- **DID-05**. [Latin ligatures and short function words](HEXAMETER.md#ligatures-and-short-function-words)
  reduced mixed prose acceptances by 194 on earlier windows and 85 on
  five additional books. Recovered and pinned both Lucretius source files.

- **DID-05**. [Exact pause positions](HEXAMETER.md#exact-pause-positions)
  now distinguish the foot, offset, active syllable count and word boundary.
  Checked 4,167 additional verses, rescored 593 earlier Latin marks and
  expanded the printed primary pause tests from seven to eleven.
  [Latin hiatus](HEXAMETER.md#latin-hiatus-and-initial-i) recovered 32
  prior scans and three more on 2,280 additional Lucretius lines in each
  mode. Mixed prose acceptance fell by 63 windows overall.

- **Places as they are cited: recto and verso, columns a and b, the letters A to D of Migne.** `PL 199, 823 B`,
  `fol. 12 recto b`, `f. XIIv` and `vol. II, fol. 3v` find their place, alone and as a range (`PL 199, 823 B–D`). The
  reader shows where each column or leaf begins within the text (`823 B`, `12rb`; “Columns and leaves” in the options
  hides it), names the place of a passage and copies it with the reference; `folio read` and the MCP server say it as
  `place`. If several manuscripts have a text, each place has its siglum: `S: fol. 7v; P: fol. 12rb`.
- **Where the places come from.** SCTA texts: the pages and columns of the manuscripts and early prints. Migne from
  Wikisource: the letters, where the pages have them (about half of the texts). Scans of Migne: the letters between the
  columns, and where one was not recognised, the regular distance of the others. Cusanus 1514: the leaves of volumes 1 and 3,
  592 sides. (The scan lacks volume 2; that it had all three was wrong.) Other TEI and First1KGreek texts: every page or
  milestone with a side (`112r`). The finished packs of Migne’s 283
  scanned volumes and of the Cusanus have them: letters in 307,218 of 356,579 columns. In volume 122, 96 to 99 % of them are
  within a line of the place in a text typed by people.
- **Scans of Migne: columns below text that runs across the page.** The reader found the strip between two columns only
  if most of the page has them. Where a wide text stands above or below, as in the commentaries of Lanfranc (117 of the 843
  pages of volume 150), it mixed the lines of both; it looks at stretches of the page now. Ends of lines of the page
  beside, which the picture shows at its edge, no longer get between the words.
- **Patrologia Graeca: the legible columns, with their numbers.** Of 62 volumes there is only the text recognition of the
  Internet Archive. In 59 of them it took Greek letters for Latin ones (`rov Kvplov`), in volumes 41 to 43 (Epiphanius)
  Latin ones for Greek ones. `importColumns(…, legible: 'la')` tells such lines from the others and leaves them out, so
  that the text runs on from page to page; the number of a column that is left out leads to the one beside it, and a
  citation like “PG 160, 346” finds its place. Volumes 41 to 43 have Greek as their language now.
- **Misread Greek words are corrected.** `correctMisreadings` knows which Greek letters, breathings and accents are taken
  for one another (`χαὶ`, `ἔλαδεν`). Of the Panarion of Epiphanius as First1KGreek has it, 66 % of the words stand in the
  right order in the corrected volume 41, 54 % before; the text recognition of the Archive had 53 % with more than twice as
  many words around them. The finished packs of the 62 volumes (17.6 million words, 1.4 million of them
  corrected) come from `cstr/crispfolio-sources`.
- **Words that a line cut in two, abbreviations in the app.** Correcting misread words now joins a word that a line
  cut without a hyphen (`reperíun tur` → `reperiuntur`): 780 places in the Cusanus of 1514, none in 404,000 words of two
  proofread works of Jerome and Eriugena. The library of the app offers “Write out abbreviations” for old Latin prints
  if there are Latin texts to learn from. The finished packs of Migne’s scans have the joining; those
  of Bonaventure were made before it.
- **DID-05**. Preserve the exact position of a manual Greek or Latin
  pause through JSON and pack updates. The reader now distinguishes
  the two possible breaks within a dactyl in its quantity display.

- **Abbreviations of old Latin prints** (LAT-2, the program): `folio expand <text> --from=all` writes out
  `cōtractū` as `contractum` by what other Latin texts have between the same words, beside what is
  printed. Of the words with a sign in the Cusanus of 1514 that can be compared with the proofread text, 92 to
  95 % are written out, and 95 to 96 % of these are right ([DESIGN.md](DESIGN.md)). A search now also finds the words
  of an edition layer, whatever is printed. The Cusanus is offered as a new pack made so.
- **Patrologia Latina column by column** (LAT-1, the program): the scans are read by the place of each word, so
  the two columns no longer run into each other and heads of pages are gone from the text. Misread
  column numbers are put right by their sequence, and “PL 199, 823” leads to its column, in a typed edition if
  one is installed that has it. Measured on five volumes in [DESIGN.md](DESIGN.md). Correcting misread words
  now keeps notes and marks. All 221 volumes are offered as new packs made so.
- **Kaufmann Mishnah readings**. The app and `folio marks` / `add-marks`
  can request the additional `ss06` rules from Niqqud Noto 2.006. Choose
  Kaufmann Mishnah readings beside the installed Hebrew rules or use
  `--model=mishnah`. Both readings use the same verified file. Installations
  predating this update need to replace their old rules once. Ordinary
  Hebrew stays on the default reading. Source passages and manual choices
  keep their existing priority. [Evaluation on 18 reserved tractates](https://crispstrobe.github.io/crisp-diacritics/#hebrew?works=kaufmann)
  measures the font alone, before combining it with a personal library.
- **Author index and editions**. Search alternate spellings at word
  boundaries. Keep anonymous works and ambiguous unnumbered titles apart.
  A shared ID prefix alone no longer links two editions. Retain the
  catalogue future across rebuilds and isolate store-safe results. Missing
  editions now offer a retry when catalogue loading fails.
  A local check resolved all 16,172 catalogue entries and the 7,356
  store-safe entries back to work groups containing their IDs. This
  checks lookup consistency, not the attribution of individual works.

- **Searches in the collections reach a text at once**: where an author or a work has only one text, it
  stands in the list itself, not behind pages for work, language and source. A search for “Patrologia
  Latina, vol. 199” took five taps to its download and now takes none. The same for facsimiles.
- **One corpus: author, work, language, source, edition** (`work_identity.dart`, `authors.dart`,
  `work_corpus.dart`). All 16,000 texts of the catalogue and the collections stand in one order,
  whatever collection they come from. The numbers in their ids teach which spellings are one author,
  and titles join texts without numbers to numbered works, so Plato's Euthyphro has its Greek, German
  and English texts from five collections together. Books of the Bible are works of their own.
  - "Browse by author and work" has a page for each level. Search leads to authors and works.
    Facsimiles stand among the texts of their work.
  - Some 70 authors who were listed twice under different names are one now. Each pair was looked at:
    people who only have similar names stay apart.
  - The reader's menu of translations offers what can be downloaded of the same work, with the
    reader's languages first, and shows it at once. "Line by line" takes a translation that is here.
  - Some 480 titles lead to works that are listed under another one: "Odes" to the Carmina of Horace,
    "On Anger" to De ira, the Latin De anima to the Greek. Two works of one title keep what tells
    them apart: "Benedictio Cerei (II)". The Peshitta's New Testament stands in the Bible.
  - The Greek and Latin texts of 163 authors were compared by their words (`tool/compare_works.dart` of
    `folio_tools`). Some 290 works were listed twice, mostly Migne's text and the critical edition of Augustine,
    Jerome, Ambrose, Fulgentius and Isidore, and the lives of the Historia Augusta; they are one now. Texts that were
    wrong where they stood: Augustine's Enchiridion under De fide et operibus, a book of Varro on
    farming under De lingua Latina, Hercules Oetaeus under Hercules Furens.
  - A volume with several works stands under each of them: the Berlin edition of the commentaries on Aristotle under Porphyry,
    Ammonius or Philoponus, not under the editors, Schleiermacher's Plato under the dialogues, Cohn's Philo, the
    Cyril of Migne, Suetonius. The list (`worksWithin`) comes from the texts: 90 to 100 % of the words of a work were
    found in its volume. Such a volume says "Holds other works, too" and is not offered to stand beside another
    edition, since it counts its own pages. Nine texts that two authors claim, such as De fide ad Petrum of
    Fulgentius among the works of Augustine, stand with both.
  - Plato's two dialogues called Alcibiades were taken for two books of one work. The English Summa of Thomas
    stands with the Latin one, and both commentaries of Boethius on Porphyry are works of their own.
  - Books that are texts of their own stand below their work in order: the 90 homilies of Chrysostom on
    Matthew, Livy's Periochae, the Church History in Syriac. That was some 1,500 works too many.
    Another book is not offered as a translation, and the end of one leads to the next.
    One button, or `folio get --books <id>`, fetches all books of an edition.
    The search takes all books that are here; in the command line also `folio search "varro lingua latina"`.
  - `folio corpus` shows the same in the command line, and to assistants as `browse_corpus`.
  - The reader's menu opens the facsimiles of the work.
  - A link to a text that is not installed offers it, opens it at the place, and lists its translations.
    A link that wants more texts beside it offers to fetch them.
- **Reader**: one bar with title, (i), view, translation and display where there is room, the language
  of the app, and one menu for machine translation, tools, files and settings.
- **Shorter credits**: dictionaries, study notes and cross-references show name and licence; © opens the
  full credit.
- **Fixed**: the notes of the Vulgate say that they are the Glossa ordinaria (ed. Migne), also in the
  command line and for assistants. The Plato Reader's numbers of Symposium, Parmenides and Philebus
  are exchanged, which put one dialogue beside another; the corpus corrects them. Verses of the Bible
  no longer offer a Latin hexameter.

- **DID-01 and DID-02**. [Rebalanced Latin quotation results](READING_BENCHMARKS.md#repeated-latin-introductions)
  and deferred word usage computations until the panel opens. Added
  close and reopen checks and enlarged Hebrew tablet layouts.
- **DID-05**. Show the suggested pause in the verse and let readers
  inspect alternatives. Added [printed pauses and Plato controls](HEXAMETER.md#plato-and-printed-pauses).

- **Fonts for points and accents are renewed.** They were downloaded once and kept for ever, so
  corrections never arrived. A font has a version now; the one on the device is shown until the new
  one is loaded, which the next session uses (`diacritics_fonts.dart`).
- **Mishnah as in the Kaufmann manuscript**: a new option of Niqqud Noto 2.006 in the reader.
- **CI** needs fewer and shorter turns on the shared runners. `main` does not repeat what a pull
  request was checked with on the same files (`tool/ci_checked.py`), browser tests compile in
  batches (152 to 31 s here), app tests run beside them, both web builds side by side, and changes of
  documentation alone skip browser and app tests.

- **DID-05**. Revised the Greek mixed-text filter and added duplicate
  detection across books. [Fresh checks](HEXAMETER.md#fresh-evaluation-after-pr-32)
  cover 4,020 Homeric lines and 84,015 narrative windows.

- **DID-05**. Added an optional prose filter to the reader for both
  languages and measured [Greek screening](HEXAMETER.md#greek-mixed-text-screening)
  on four more Homeric books and three more narrative books.

- **DID-05**. Added a chapter-based prose benchmark. Measured 19,103
  windows in Greek and Latin Acts without changing scanner thresholds.

- **DID-01**. Added tentative Latin ending matches to short automatic
  searches and twelve Vulgate checks. Translated the Greek Brenton
  edition label into German and French.

- **DID-01 / DID-02**. Added the public-domain Greek Brenton Septuagint,
  tested 21 more passage searches and extended enlarged-text layout tests.
  Short tagged selections now also find quotations with reordered words.

- **DID-01 / DID-02**. Added [passage benchmarks and usage profiles](READING_BENCHMARKS.md),
  a phrase retry for empty automatic queries and reuse of normalized words
  during a usage lookup.
- **DID-05**. Fixed nine mixed-mode regressions and checked three further
  Latin books. See [boundary checks](HEXAMETER.md).

- Added six [Lector aliases](LECTOR.md) for early modern and modern Latin print.
  The command line now accepts full pages without BLLA, requires explicit permission
  to download and checks the length and SHA-256 of cached GGUFs. Local Dart analysis
  and 16 focused tests passed. The [initial Linux package](https://github.com/CrispStrobe/CrispFolio/actions/runs/51869314890)
  passed six clean-cache CLI tests and six offline replays of a synthetic Latin page.
  After [CrispEmbed #356](https://github.com/CrispStrobe/CrispEmbed/commit/0ac316335929f725c157295c627f57f5aa3d4175),
  the [first packaged test](https://github.com/CrispStrobe/CrispFolio/actions/runs/51882567835)
  stopped before verifying Q8_0. The [resume test](https://github.com/CrispStrobe/CrispFolio/actions/runs/51888629865)
  passed all 12 readings, with one retry for the complete 2B Q4_K transfer.
  Pinned [CrispEmbed #360](https://github.com/CrispStrobe/CrispEmbed/commit/3ab2ee0e7564c458fb1b38dcf171792e8b579608)
  so Dart collecting a transfer's exit status still permits SHA-256 verification.
  Accuracy on medieval manuscripts remains unmeasured.
- **What is shown can be typed again.** A check of 33 texts of all kinds took references, outline
  entries and values from each and looked for them. Not found, and now fixed: `Levitikus 1,2` (the
  name the German app itself shows), `Letter of Jeremiah`, `Bel and the Dragon`, `Psalms of Solomon`
  and the Theodotion versions in all three languages; headings such as `1, heading`; and values of
  several words, which are now written `gloss:"to kill"` or `gloss:to_kill`. The search no longer
  offers layers that it cannot look into (`subject`, `refers`, `frame`, `head`): it found nothing
  there and did not say why.
- **Fixed: the search for Strong's numbers below 1000.** `strong:H559` and `strong:G25` (ἀγαπάω)
  found nothing, because the texts write `H0559` and `G0025`. Now the number counts, not how it is
  written: with or without zeros and letter (`strong:3056`), and also as one of several, as in
  `G1537+G4053`. The word study and `folio paradigm` compare in the same way (`strongs.dart`).
  `strong=` still means exactly as written.
- **Shorter checks**. Runners are shared by all repositories and waited for. The tests for browsers
  are now compiled in groups (`tool/browser_tests.py`), tests use all processors, and the two workers of the web app compile side by side. When a pull request is
  merged and `main` has not moved since its check, `main` has exactly the files that were checked, so
  only a web build that is still missing is made (`tool/ci_checked.py`).
- **34 more Latin works after Migne**, 1.8 million words: ten of Haymo, nine of Rufinus of Aquileia, six
  each of Remigius of Auxerre and Odo of Cluny, three of Remigius of Lyon. Commentaries that print `Vers. 3.`
  at the beginning of a line are cited by chapter and verse of the Bible (`^@` in the division).
- **Fixed**: where Migne prints the number of a chapter twice and then goes on with the right one,
  the second is the next chapter. Rabanus' *De universo* has a chapter 8.3 now.
- **Fixed**: chapter 5 of all 15 books of Augustine's *De Trinitate*, and of 19 other works, among them
  Bede on Acts, Mark and Luke and Florus on Paul. Our source has lost those headings, so that the
  chapter was the end of chapter 4. [How they are found](SOURCES.md).
- **Fixed**: chapters of Augustine that begin within a numbered paragraph have its number too: *lib.
  arb.* 2.19.50 was only 2.19. It concerns 43 works.
- Hilary, Fulgentius of Ruspe, Marius Victorinus, Prudentius, Rufinus and Remigius of Auxerre stand once
  in the list of authors, whatever a collection calls them.
- **Greek editions that have accents in part**: the reader can leave accented words as they are and
  complete only the bare ones (`ss08` of Polytonic Gentium 6.106, which also leaves labels of diagrams
  such as `τῷ Ζ Η Θ Ι` alone).
- **Notes follow their passage**: where a newer edition of a text numbers its passages in another way,
  bookmarks, notes and the place read last go to the passage with the same opening words, also from
  a backup. If these words are there more than once or not at all, a note stays at its number.
- **The search looked into 129 texts, three of each collection**: references, outline entries and values
  were taken from each and looked for. Not found, and now fixed:
  - every place in a text whose parts have names, such as `Part 1.5` in the *Guide for the Perplexed*
    and `Positive Commandments 3` in Ibn Gabirol, also written `part 1, 5`;
  - `edition:λόγος` in papyri, inscriptions and Jacobi: the search looked only at the words that the
    edition changes. `edition:"καὶ ἂν"` finds what stands as κἄν in the papyrus;
  - words that go on in the next line of an inscription or a papyrus. `Γλυκέρ α` and `συμ πλήρωσιν` were
    two words, now they are Γλυκέρα and συμπλήρωσιν. Texts that are on a device already have to be
    downloaded again for that. Over a gap nothing is joined.
- **Search by meaning without the wait in nine more Bibles**: Nestle 1904, Elberfelder, the Textbibel of
  Kautzsch, Young, Douay-Rheims, Brenton's Septuagint in Greek and English, the Berean Standard Bible and the Persian Bible.
  Their directions can be downloaded, 3 to 14 MB each, instead of being computed on the device for some ten minutes.
- **Seven works of Cassiodorus after Migne**: the *Variae*, cited by book and letter, *De anima*, *Chronicon*, *De
  orthographia*, *De institutione divinarum litterarum*, *Complexiones* and the preface to the Psalms, 200,000
  words. An earlier note held their Latin to be damaged; compared with the text in The Latin Library, it is not.
- **Haymo's homilies**, 316,000 words. Wikisource has them on seven pages, most of them several times; here each is
  there once. Where a page of another work goes back a little, short passages are not there twice any more either
  (Paschasius on Matthew, Eriugena on the prologue of John, Hincmar's *De divortio*).
- **51 works of 20 more Latin writers after Migne**, 1.6 million words: Cyprian, Pontius, Novatian, Minucius Felix, Arnobius,
  Lactantius, Sulpicius Severus, Cassian, Prosper, Eucherius, Vincent of Lérins, Peter Chrysologus, Maximus of Turin, Salvian,
  Paulinus of Nola, Sidonius, Gregory of Tours, Caesarius, Orosius and Venantius Fortunatus. An earlier search on Wikisource had found
  nothing of Gregory; the copy of the whole site that Wikimedia offers has him, and many more.
- **Fixed**: Roman numbers misprinted on Wikisource. Augustine's *De haeresibus* has a chapter 19 now, *Contra Iulianum
  opus imperfectum* a 3.212 and Hincmar's *De una et non trina deitate* a chapter 14.
- **67 more Latin works after Migne**, 1.8 million words, by 38 writers up to the 8th century: among them Ambrosiaster on Paul, Optatus,
  Tyconius, the poems of Juvencus, Sedulius, Dracontius and Paulinus of Nola, Vigilius of Thapsus, Facundus, Eugippius, Primasius, Taio, Julian and
  Ildefonsus of Toledo, Columbanus, Adamnan, Aldhelm, Boniface and Paul the Deacon.
- **The letters A to D in the finished packs of all 570 works after Migne from Wikisource**: 262 have them, and find `PL 42, 819 B`.
- Three works of Alcuin have the numbers that stood behind the page of an earlier edition (`772 XLI.`), and Gregory's *Historia Francorum*
  no longer begins its second book with a line of the list of chapters.
- **79 more works after Migne, of 33 writers from the time of Charlemagne to that of the Ottonians**, 2.8 million words: Einhard's life of
  Charlemagne, the histories of Nithard (with the Oaths of Strasbourg), Flodoard, Regino, Liutprand, Widukind and Thietmar, Hrotsvitha's
  plays, Notker's sequences, Walafrid's *Hortulus*, and Smaragdus, Amalarius, Angelomus, Sedulius Scotus, Atto and Ratherius. The importer
  can leave out lists of chapters, take the years of a chronicle for headings and put speakers before their words. Jonas of Orléans and
  Theodulf's poems are left out: an automatic correction has made part of their Latin Italian.
- **94 more works after Migne**, 1.7 million words. For the fathers, the *Vitae patrum*: the lives and sayings of the monks in Egypt, Palestine and
  Syria in their old Latin translations, with the *Historia Lausiaca*, the *Pratum spirituale* and Barlaam and Josaphat; the *Regula Magistri*, Basil's Rule and the *Gesta
  Francorum*. For the Carolingians, the *Libri Carolini*, Notker on Charlemagne, the Astronomer on Louis the Pious, Dhuoda, Claudius of
  Turin, Eulogius and Alvarus of Córdoba, Alcuin's poems and Usuard's martyrology.
- **Fixed**: in seven works of the fathers after Migne, `(PL 74 0059)` stood in the text, sometimes as a paragraph of its own, so that the numbers after it were too high
  (Lactantius *De opificio Dei*). Such places are columns now. A cut-off note, `(no app`, no longer ends four others.
- **118 more works after Migne**, 1.5 million words, by 53 writers not here before: the acts of the councils of Nicaea (787) and Constantinople (869) in the
  Latin of Anastasius the Librarian, the capitularies of Charlemagne and of Benedict the Levite, the martyrologies of Ado, Wandalbert and Notker, Egbert's penitential, Chrodegang's
  Rule, the Mozarabic Chronicle, Gerbert's synod of Reims, and some fifty lives and miracles of saints. The two collections have 764 works now. Bede's homilies, Rabanus'
  letters and Hilduin are left out: the correction that made Latin Italian has spoiled them.
- Links to other versions (`cf. hanc versionem`) and the last remains of cut-off notes no longer stand in six older works after Migne.
- **The popes after Migne**, a collection of its own with 79 works, 2.3 million words: letters and decrees of 57 popes from Martin I to Innocent III, 4,200 letters
  that are found by their usual numbers (*Nicolaus I, Epistolae* 99), the councils of Gregory VII, and Innocent III on the misery of man and on the mass. With
  them Eckbert of Schönau against the Cathars and Bernard of Cluny on the unjust steward. For the Carolingians, the commentaries on twenty psalms and on the
  gospels under the name of Walafrid.
- The importer knows Roman numbers above 500, numbers that have lost their point, letters that begin in the line of the last, and a year before the
  number. Six older works have chapters that were missing, or no longer have a number in the text.

## 2026-12-25

- **DID-05**. Revised Latin syllabification and mixed-text screening.
  [Independent checks](HEXAMETER.md) cover 13 additional Latin books,
  four Greek books and prose windows of six to nine words.

- **Attested forms in tables**: the word study arranges the forms of a word that a text really has as
  a grammar does: a table for each tense, voice and mood, or for each gender, with cases or persons by
  number and how often each form occurs. Works with the analyses of all our texts: Greek New
  Testament, Septuagint, Hebrew Bible (verbs by stem, words with a pronoun at the end apart) and
  Universal Dependencies, thus Latin. Accents and capitals that come only from the sentence do not
  count. A form leads to its passages. Also `folio paradigm sblgnt λόγος` and the MCP tool
  `word_paradigm` (`paradigm.dart` in `folio_core`).
- **Fixed**: the word study finds `H559` in texts that write `H0559`, such as the Hebrew Bible.
- **DID-05**. Improved Latin syllable grouping and added optional mixed-text
  screening. [Break and prose tests](HEXAMETER.md) cover twelve additional
  books of verse and five more prose authors.

- **DID-05**. Added a comparison of proposed caesurae, separate Latin elision
  scoring and a stricter check on double spondees. The [new test sets](HEXAMETER.md)
  cover three more books and prose windows from Caesar.

- **`lector-4b-v2` / `lector-2b-v1` Markdown importer, `Qari-OCR` (Arabic) & Tesseract Fraktur FFI, and OCR model catalog**:
  added `packages/folio_import/lib/src/lector.dart` (`importLector`, `unloopLectorOutput`,
  `isLectorMarkdown`, verbatim `lector4bV2Prompt` & `lector2bV1Prompt`, wired into `importText` and
  `guessFormat`) mapping `^[footnotes]`, `^[⟦M⟧ marginalia]`, `^[⟦M⟧⟦R⟧ summaries]`,
  `⟦CONTINUED-NOTE⟧`, `**headings**`, `*italic*`/`**bold**` styles, and page markers into `Pack`
  annotations while preserving long `ſ` and diplomatic spelling; extended `HtrRecognizerKind`
  (`qwen2vl`, `tesseract`, `lighton4b`, `lector2b`), `detectHtrRecognizerKind`, and
  `knownOcrModels` catalog (`folio_translate/lib/src/htr.dart`); exported `qwen2vl_ocr_*`
  (`Qari-OCR` Arabic with diacritics) and `tesseract_lstm_*` (`frk` / `GT4HistOCR` Fraktur, `ara`,
  `grc`, `heb`) in `native/crispembed.cmake` and `NativeHtrEngine` (supporting full-page VLM OCR
  without a Kraken BLLA segmenter); added `frk` Fraktur to `server/app.py` & `server/Dockerfile`;
  documented exact verified Hugging Face SHA-256 provenance pins for CrispEmbed in
  `docs/LECTOR_CRISPEMBED.md`; added unit tests (`lector_test.dart`, `htr_catalog_test.dart`) and
  DE/FR message strings.
- **The Quran by sura, by revelation and by juz**: "Go to" lists the 114 suras with their Arabic
  names, Mecca or Medina and the number of verses, in their order or in that of revelation, and the
  thirty parts for reading. Names lead to places everywhere, also in the CLI: `Al-Baqara 255`,
  `Ya-Sin`, `البقرة`, `Sure 2,255`, `Juz 30`. Each sura has its name above it. All this works for the
  translations, too (`quran.dart` in `folio_core`; metadata of the Tanzil project, CC BY).
- **Reverse interlinear**: a translation word by word has the Hebrew or Greek below, in the order of
  the translation. Each word of the original has its number in the verse (`אֱלֹהִים³`); where a second
  part of the translation renders the same word, only the number is repeated. In files
  (`folio export bsb --with=wlc --view=words`, or "Word by word" when saving in the app) the
  transliteration, dictionary form, grammar and Strong's number follow, as chosen (`--below`), with a
  key to the abbreviations of grammar. The reader shows the words, their numbers and the
  transliteration. `OriginalWords` in `folio_core`. Also: columns in plain text keep the order of
  Hebrew and Arabic words, and name the verse.
- **DID-05**. Recovered all 73 previously lost Latin schemes and reduced
  prose false positives. Greek and Latin now suggest an exact internal word
  break. The [evaluation](HEXAMETER.md) distinguishes unambiguous positions,
  hidden editorial punctuation and explicit source marks.
- **DID-05**. Improved Latin glide, diphthong and hiatus handling and ranked
  readings using word endings and word breaks. Verified Latin and Greek in Dart.
  [Independent benchmarks](HEXAMETER.md) include a new CC BY Latin test set of
  3,820 distinct lines across four poets.
- **DID-05**. Added annotated hexameters across four Latin works and three Greek
  works. Tests cover metre, elision, two caesura types, synizesis, the spondaic
  fifth foot and Greek annotation round trips. Latin now separates the vowels of
  *deum* while preserving the diphthong in *seu*. The benchmark compares marked
  and unmarked Latin, with a separate breakdown of Greek prediction errors.
- **DID-01 and DID-02**. Reports carry edition metadata where available. Review
  rejects inconsistent versions and labels. The word profiler records peak RSS.
- **DID-01**. Added Acts, Romans and optional Augustine labels, passage-level lemma
  coverage checks, and a per-mode summary with a review list of candidate references.
- **DID-02**. Dictionary columns account for enlarged text. Added viewport tests
  and a profiler for local word usage and same-language collection counts.
- **DID-05**. Added separate Latin and Greek evaluation paths. Latin recognises
  consonantal initial i before vowels, treats qu as one consonant, and normalises
  combining marks for analysis. Automatic scans no longer assert a third-foot
  caesura without evidence.
- **DID-02 and DID-05**. Word usage separates suggested readings using model notes
  and token flags. The Latin passage panel prefers a saved scan and can suggest a
  pattern without writing to the text. Updating a scan preserves other lines.
- **Asset publishing**. Stage only finished pack, model and direction files. Exclude
  temporary files and reject linked staging directories or linked outputs.
- **Word links corrected by hand**: a tap on a word shows in its details what it is linked to in
  the text beside it, from either side. "Correct the link" offers the words of the passage there as
  buttons for a finger, and "Back to the link of the program" takes a correction back. Corrections
  stand in a layer of their own (`link:=<source>`), so they stay when the texts are linked again,
  and every view and export that uses links follows them. A word that the reader adds gives up what
  a program had linked it to. Tested at 360 × 640 and on a desktop in `translate_test.dart`.
- **Finished files moved from the site to Hugging Face**: 127 packs, the copies of greCy and the
  directions for the search by meaning of nine Bibles (774 MB) are in `cstr/crispfolio-sources` now.
  All editions load them from there, at a fixed commit. The site of the web app had 860 MB and grew
  with each new dictionary; GitHub Pages allows 1 GB, and every deployment uploaded everything
  again. It has some 90 MB now. `tool/publish_assets.py` (before: `mirror_assets_to_hf.py`) uploads
  such files with their licences and checksums, and `tool/deploy_web.sh` leaves them out.
- **Only builds for Apple's App Store leave out CC BY-SA and CC BY-NC-SA.** The releases for Android,
  Linux and Windows have one edition, with everything; macOS has the normal one and one for the App
  Store.
- **Bonaventure and Cusanus with misread words corrected**: the eleven parts of the Quaracchi *Opera omnia*,
  two smaller Latin editions and the *Opera* of Nicholas of Cusa (Paris 1514) are now finished packs (74 MB
  in `cstr/crispfolio-sources`). A program corrected 608,334 of 7,334,303 words by those of 83 Latin texts
  (8.3 %; in the print of 1514 it is 24 %), and keeps what was read. No person has proofread them. The French
  and English volumes had few mistakes and the German ones are in Gothic type that was read too badly, so these
  stay as they were. The correction itself (`Misreadings`) now also finds frequent mistakes with letters that
  never stand together (`flnis`, `inflnitum`), and no longer makes `Siehe` of a misread `Liebe`.
  `folio_tools/tool/corrected.dart` makes such packs.
- **Patrologia Latina with misread words corrected**: all 221 volumes of `patrologia-latina-migne` are now
  finished packs (1.49 GB in `cstr/crispfolio-sources`) and take the place of the raw scans. A program corrected
  11,473,086 of 126,245,420 words (9.1 %; from 1.8 % in volume 86 to 29.5 % in volume 43), and keeps what was
  read. No person has proofread them. Known to be wrong at times: `Noe` read as `nos`, `numine` as `nomine`.
- **Correction of misread words, measured and improved**: `correction_benchmark.dart` compares corrected scans
  with proofread texts of the same works. In seven volumes 79 to 90 % of the words were right before and
  93 to 97 % are now; of the corrections 96 to 98 % are right. The comparison showed which
  letters were still missing, such as `8` for `s`, `c` for `g` and `ii` for `n`, and for Gothic type `b` for `d`
  and `m` for `w`: in a German volume of 1896, 25,600 of 102,900 words are corrected now, 8,000 before.
  All changes in the 221 volumes of Migne were then counted: a good word that a volume has very often (`papa`,
  `regula`, `basilica`) had been changed there each time, and no longer is.
- **DID-05 · Latin hexameter scansion layer (`scansion.dart`)**: added `parseManualHexameter`,
  `scanLatinHexameter`, `attachScansionLayer`, and `scansionOf` storing quantities, elisions,
  feet, caesurae, and explicit unresolved diagnostics as a separate non-destructive `scansion`
  layer (keeping base text untouched and explicitly refusing automatic Greek scansion until
  evaluated separately). Verified against Vergil *Aeneid* 1.1 & 1.3 in `scansion_test.dart`.
- **Diplomatic manuscript TEI round-trip & OCR quality benchmarks (`MED-09`, `MED-11`)**: extended
  `importTei` to parse `<facsimile>` surfaces/zones onto `page`/`line`/`note` annotations, preserve
  `<cb>` columns, marginalia `place`/`hand`/`bbox`, and `<choice>` `resp`/`cert`; added
  `exportManuscriptTei` and the `'tei-ms'` export format (with DE/FR translations) preserving
  `<facsimile>`, `<pb>`/`<cb>`, marginalia, `<choice><abbr>/<expan>`, `<orig>/<reg>`, and
  `<sic>/<corr>` proofread corrections; added `OcrQualityReport` (`ocr_quality.dart`) benchmarking
  diplomatic vs expanded CER/WER per source and material category with fail-closed held-out and
  model-licence checks.
- **DID-04 · Papyri.info EpiDoc TEI round-trip and diplomatic/normalised reader views**:
  Added openly licensed `P.Oxy. I 119` EpiDoc XML fixture (CC BY 3.0) and upgraded TEI/EpiDoc
  import (`tokenSpans`, `importTei(..., lines: true)`, `importEpidoc`) and TEI export
  (`exportText(..., 'tei')`) to round-trip line numbers (`<lb n="..."/>`, including mid-word
  `break="no"`), gaps (`<gap .../>`), full- and sub-word uncertain letters (`<unclear>`),
  supplied text (`<supplied>` / `<ex>`), deletions, notes, and `<choice>` alternatives
  byte-for-byte cleanly. `importTei` / `importEpidoc` now populate `editionLayer` from `<choice>`
  regularisations/corrections/expansions while leaving `text` strictly diplomatic, and
  `PassageText` + `_ViewBar` render Leiden signs (line numbers, `[...]`/`[…]` gaps, combining
  underdots `\u0323`, `[...]` supplied brackets, `(...)` abbreviations) in diplomatic view so
  readers can switch diplomatic and normalised views without losing the source. Verified in
  `epidoc_roundtrip_test.dart` and `app/test/epidoc_view_test.dart`.
- **Single-job GitHub Pages deployment (`pages.yml`, `release.yml`, `tool/deploy_web.sh`)**: replaced
  GitHub's multi-job legacy `pages-build-deployment` (which cancelled in-flight deploys whenever
  `gh-pages` received a new push while waiting in the shared runner queue) with a single-job
  `.github/workflows/pages.yml` using `cancel-in-progress: false` and direct Pages deployment inside
  `release.yml`.
- **Every page on a small phone and with large letters**: `app/test/narrow_test.dart` opens all 26 pages
  at 360 × 640 in large letters, from left to right and from right to left, and looks for what is cut
  off and for titles without room. Repaired: the bars of the library and of the bookmarks, the marks
  in the options of the reader, the language of the lexicon, and switches whose words were broken in
  the middle, which are a menu now where they have no room. On the search page the count, the filters
  and the statistics scroll away with the passages, which had no room left on a small phone. Menus show
  long names in full, in several lines, where different editions looked the same before; the main bar
  has room for its German and French names on a phone, and names only the chosen page in large letters.
- **One runner for the checks**: Packages and App are one job, as every runner has to be waited for.
- **DID-03 · Cited ranges, shareable links, commentary, RTL, and missing-edition checks**:
  `ReadRoute`, `readerRouteName`, and `parseFolioRoute` round-trip `(edition, compared, start, end)`
  through shareable `/read/<ids>/<start>-<end>` links (with `?to=` fallback when refs contain hyphens).
  `ReaderPage` highlights cited ranges with a directional accent bar, a cited-range bar with
  `Copy link`, and `Detail.range` showing parallel translations and study notes (including commentaries
  named in the link) alongside the range; `Go to` also accepts cited ranges. `Pack.resolve` now
  resolves milestone ranges (such as Stephanus `514a-514b`), and `compare` / `notes` recount verse
  ranges across mismatched verse numberings (e.g. Hebrew Psalm 51:3–5 ↔ English Psalm 51:1–3 and
  Malachi 3:19–20 ↔ 4:1–2). Missing primary or compared editions, incompatible editions, and unknown
  references are reported explicitly without silent substitution. Verified with Hebrew RTL,
  mismatched verse-numbering, and missing-edition tests in `core_test.dart`, `tools_test.dart`, and
  `routes_test.dart` plus EN/DE/FR i18n parity.
- **FD-8, choosing another reading**: a tap on one of the other readings of a word shows it from then
  on. It is no longer doubtful, the details say who chose it, and the reading before is one tap away.
  It is kept when the marks are added again.
- **FD-9, one choice for all places**: the details of such a word offer the same reading for the other
  doubtful places where the word was read the same way, and the way back for those that were changed.
- **FD-10, from doubt to doubt**: such details lead to the next doubtful word and say how many are
  left in the chapter.
- **FD-11, choices outside the app**: `folio choose-reading` and the tool `choose_reading`.
- **FD-13, chosen readings teach**: what a reader chose counts like three places in an edition when
  marks are added again or to another text. Tried without a model: the doubtful words of the first half
  of a book were put right where the right reading was offered, then the second half was marked. Right
  words there: Proverbs 65.2 → 66.7 % (388 words put right), Ecclesiastes 71.1 → 72.6 % (137), Luke in
  Arabic 82.9 → 83.2 % (576); Ruth, Jonah and Malachi together stay at 80.0 % (132). The other books of
  the same Bible were the texts to learn from.
  With a model it helps less, as the model reads most of these words right already: Proverbs 87.8 →
  88.1 %, Ecclesiastes 75.7 → 76.8 %, Luke 90.91 → 90.95 %.
- **FD-14, choices before a model**: tried and not kept. If a chosen reading is preferred to that of the
  model beside the same words, Proverbs loses 0.03 %, Ecclesiastes gains 0.14 % and Luke 0.07 %.
- **FD-15, choices kept apart**: the app also keeps the chosen readings beside the notes
  (`choices.json`). When a text is downloaded anew and marked again, they are put back.
- **FD-16, choices in the backup**: the backup of notes and bookmarks has them, too.
- **FD-17, rules for older Hebrew**: `folio get marks-older-hebrew-rules` and the app offer the rules of
  Crisp Diacritics (2.7 MB). They decide where the texts are in doubt. Words right with `wlc` and
  `mishnah`: Rashi 82.7 % (with the model 77.7 %), Jerusalem Talmud 68.2 % (62.4 %). On 26,125 words,
  the marks were those of the package crisp_diacritics 0.2.0.
- **FD-18, rules and model together**: tried and not kept. If the model decides between the texts and
  the rules where they differ, Rashi loses 0.4 % and the Jerusalem Talmud 0.3 %, and only the Mishnah
  gains (84.5 → 86.3 %), which is there with its points anyway. It would need both downloads.
- **FD-19, rules for Greek**: measured and not kept. Where texts and model are in doubt, the rules of
  Crisp Diacritics give 92.6 → 92.9 % on Euripides and Xenophon, for a download more.
- **Partly pointed Hebrew by the rules**: marks that are printed are now sorted as a font sorts them
  before the rules read them, a shin with a dot gets no second one, and joiners do not part a word.
  Before, about 5 % of the words in such texts differed from the package crisp_diacritics, now none of
  12,449. The rules are pinned at `e067acb0` (Jerusalem Talmud 68.2 → 68.5 %, Rashi 82.6 → 82.7 %).
- **FD-21, Hebrew and the Talmuds learn from each other**: until now nothing that was learnt from Hebrew
  served texts in Aramaic, and these got no rules. The Babylonian Talmud, which is not pointed, now takes
  its points from the Jerusalem Talmud, the Mishnah, the Bible and the rules. If nothing is installed, the
  longest tractate of the Jerusalem Talmud is offered. How sure the texts have to be against the rules
  now depends on how many words of a text they know. Jerusalem Talmud 68.5 → 81.9 % of the words right,
  or 76.6 instead of 70.6 % in passages that occur once; Mishnah 84.6 → 86.6 %; Rashi as before.
- **FD-22, model and rules together**: `folio get marks-rabbinic-hebrew` (12 MB, CC BY 4.0), our own,
  trained on the Bible, the Mishnah, Rashi and the Jerusalem Talmud. Beside the rules it reads the words
  that it is sure of. Two tractates of the Jerusalem Talmud (60,504 words) gain 75.8 → 79.3 % of the words,
  Rashi 82.9 → 84.0 %, six tractates of the Mishnah 86.4 → 86.9 %. A text that was marked by the rules alone can be marked again.
- **FD-25, texts of another tradition**: a model that is sure enough overrules texts that are sure only
  because they spell like the Mishnah of Kaufmann. The two tractates gain 79.3 → 80.3 %, Rashi on Leviticus 82.9 → 83.8 %.
- **FD-23, prose to learn from**: the app offers Sefer HaChinukh beside the Mishnah for later Hebrew, and
  points a text again that was pointed before it came. Rashi on Leviticus gains 83.4 → 85.4 %.
- **Models for points can be downloaded again** from the list of what helps with reading. It showed those that
  were missing as installed.
- **FD-27, what a model or text gains**: beside each model and text that helps with points, the app and
  `folio aids` say how many of 100 words were right in a test with it and without, given what is installed.
- **Second version of `marks-rabbinic-hebrew`**, which has also learnt from pointed legends of Project
  Ben-Yehuda. Without the rules, Rashi on Leviticus gains 82.4 → 83.7 %, with them 83.4 → 83.8 %. It reads the
  Aramaic of the Talmuds without the rules now, which only cost there: 80.8 → 82.0 %. Whoever has the first
  version keeps it until `folio get marks-rabbinic-hebrew` replaces it.
- **FD-28, the rabbinic model without the rules** now overrules texts that are sure, too, as it did
  beside them. Berakhot of the Jerusalem Talmud gains 76.4 → 82.1 % on a sample, Rashi on Leviticus 81.5 → 82.0 %.
- **FD-29, rules and model at the same time**: outside of browsers they read a text at once, not one after the
  other. Rules alone get 60,000 letters at a time, since opening them takes longer than reading.
- **Adding points is faster**: quotations are found in about a tenth of the time, and the native library
  is asked by several isolates at once, which took 10 instead of 28 seconds for 13,000 words. The results
  are the same.
- **FD-26, Sifrei Devarim, not done**: Sefaria ascribes its punctuation to Dan Be'eri, not its points, so
  the model for rabbinic Hebrew is not trained on it.
- **FD-24, fewer grey words**: a word on which texts, rules and model agree is no longer called doubtful.
  In Rashi on Leviticus 57.6 instead of 41.7 % of the words are sure, and still 95.5 % of these right.
- **FD-20, Rashi on the Pentateuch** (`folio get rashi`, 2.8 MB, public domain): a commentary with a
  passage for each verse, which the app shows beside the Bible. It is pointed, so others learn from it.
  On its Genesis and Leviticus (57,873 words) the other three books give 82.2 → 84.7 % of the words
  right, after `wlc`, `mishnah` and Shabbat of the Jerusalem Talmud. Study notes in Hebrew now run from
  right to left.
- **Hebrew abbreviations** such as ב"ד and גמ׳ stay without points, as editions leave them.
- **FD-12, the native library gives other readings**: the pin of CrispEmbed moved to `c82798a5`. For
  Greek (4,279 words of two speeches of Antiphon, after 21 other texts), the right reading is among
  those shown for 99.09 % of the words, before for 98.92 %. The chosen marks are the same.
- **Medieval source network, edition-gap dashboard, and permissive source-pack manifest (`MED-07/08`, `MED-10`, `MED-12`)**:
  added `SourceNetworkGraph` (`source_graph.dart`) with typed evidence edges, fail-closed checks on
  uncleared apparatus quotes and evidence-less verified links, hand-specific marginalia notes
  (`AnnotatedHandNote`), and historical-edition OCR comparison records (`EditionComparisonNote`);
  added `EditionGapDashboard` (`edition_gap.dart`) separating work counts, witness counts, clearance
  states, and canvas counts, wired into `MedievalSourcesPage` with German and French translations;
  added `SourcePackManifest` (`source_pack.dart`) with deterministic canonical JSON, per-layer
  permissive rights validation, and `gitMetadata` vs `approvedOfflineStorage` enforcement; bumped
  the pinned `CrispEmbed` commit in `native/build.{sh,bat}` to `c82798a5` (including DIA-08 word
  certainty and alternative readings).
- **Misread words of scanned books are put right**: "Correct misread words" in the menu of a scanned text, or
  `folio correct <text>` (assistants: `correct_misreadings`), compares it with well-proofread texts in its
  language and stores a corrected copy. It learns from the scan itself which letters are confused (`dafs` for
  `daß`, `spracli` for `sprach`, `ſacit` for `facit`, `quz` for `quæ`), joins words that a line or page has
  broken and parts those that ran together. What had been read is kept, and the app shows it with the word.
  With 50 works of the Fathers after Migne, 34,000 of 533,000 words were corrected in volume 158 of the Patrologia
  Latina, 49,000 of 878,000 in Bonaventure's second volume, and 69,000 of 315,000 in the Cusanus of 1514, in
  about 6 seconds each. Old prints keep their spelling (`vnum`, `siue`, `quæ`).
- **Schleiermacher's Plato with fewer mistakes**: all 31 works were made anew so, with some 26,000 words
  corrected, the names of the speakers put right, and without the numbers of pages and sheets.
- **What else a word may be, by the model**: a doubtful word that a model marked also names its next
  two readings, in the app, `folio marks` and `add_marks` ("by the model"), and in the marks stored
  with a text. Results are in [DESIGN.md](DESIGN.md#points-and-accents).
- **Schleiermacher's Republic beside the Greek**, from the edition of 1870 (`tool/platos_staat.py` leaves out its
  editor's notes); so all 31 works that he translated are there. The Meno no longer has two pages twice.
- **Checking a scanned text without six rows of buttons**: in `ProofreadPage` the passage, the
  jumps, OCR and what reads the scan, and the corrections stand in one bar, and the state of the
  passage and saving stay in view below the text. On a phone a missing scan takes one line. Models of
  several sizes that analyse the words of a language are one card with a menu (Latin had three), and
  long entries of a `ChoiceMenu` wrap. Suggestions for misread words no longer read the whole text
  again at every key (`OcrConfusions`), and correct the word itself, not its letters within another
  one. The server and OCR model settings are folded in.
- **Speakers in Plato begin a line**, in Greek and in the translations, and in the dialogues of Perseus such as
  Lucian's. The sections of Stephanus stay the passages, because Plato is cited by them and the translations
  stand beside the Greek by them. The names are a fixed list, since `Yes.` and `Certainly.` look like speakers.
  Checked against the Greek: all 63 sections of Jowett's *Euthyphro* and 241 of 249 of his *Sophist* have as many
  turns, and works that Socrates tells, such as the *Republic*, have none. Quick exchanges in the *Gorgias* and
  *Meno* stay as Burnet prints them, with dashes. Texts that are installed already keep their form until they are
  downloaded again.
- **Cross-references of the Bible**: below a verse the app lists the places that belong to it, the best first by
  the votes of readers, with their text: from the edition itself, or from another Bible where a New Testament
  does not have what it quotes. 340,000 places from OpenBible.info, most of them from the Treasury of Scripture
  Knowledge. They follow the count of the edition, so that Hebrew Psalm 51:3 has those of the English 51:1. The
  command line has `folio crossrefs`, assistants `find_cross_references`.
- **What dictionaries say about a passage**: below a passage the app lists the articles that cite it, with the
  words before the citation: at *Aen.* 4.545 `revello`, "to tear away, remove", and `Sidon`. The command line has
  `folio attested`, assistants `find_articles_citing`. A tap opens the article at the citation, which may be
  many screens down. Finding the marks of a text is quicker for it, too: all
  4,230 places in the *History of Animals* take 0.3 seconds instead of 4.5.
- **Hardened `crispstro.be` companion server, IIIF proxy, and live OCR spellcheck chips**:
  built zero-dependency Python 3.12 companion server in `server/` (`app.py`, `Dockerfile`,
  `docker-compose.yml`, `Caddyfile`, `README.md`, `test_server.py`, wired into CI) enforcing
  authenticated HMAC-SHA256 sessions, SSRF-hardened allow-listed `/api/iiif-proxy` (DNS/private-IP
  blocking, no redirects, MIME/size caps, disk cache, IP rate limit), validated
  `POST /api/contributions` (zip-bomb, path traversal, DTD/XXE, SHA-256, SPDX open-licence,
  per-user quotas), collaborative `GET/PUT` proofreading locks (`ETag`/`If-Match`, two-scholar
  validation rule), and quota-limited CPU Tesseract `POST /api/ocr`; wired `iiifProxyEndpoint` into
  `Shelf`, `SettingsPage`, and `ProofreadPage`, and added live confusion-pair OCR correction chips
  (`suggestOcrCorrections`) in `ProofreadPage`.
- **Incunabula/early-print discovery & work/authority registry (MED-03, MED-04) and PR #18 integration**.
  Added `incunabula.dart` (`BibliographicCatalogue`, link-out builders for GW/ISTC/VD16/VD17/VD18/BSB-Ink/USTC,
  `EditionRecord`, `PhysicalCopyRecord`, and `EditionCrosswalk` keeping copies, missing leaves,
  marginalia, and per-copy image rights distinct from shared edition IDs) and `authorities.dart`
  (`PersonAuthority`, `WorkAuthority`, `AuthorityRegistry`, `parseAuthoritySnapshotJson` enforcing
  fail-closed permissive rights on GND/Wikidata CC0, Biblissima Etalab 2.0, and Digital Scriptorium
  CC BY 4.0 snapshots while preserving homonyms and rejecting ambiguous auto-merges); integrated
  PR #18's rights-gated medieval facsimile browser (`medieval_sources_page.dart`,
  `app/assets/medieval_sources.json`, `tool/medieval_acquire.py`) with German/French l10n and
  analyzer fixes.
- **On-device CrispEmbed OCR, multi-provider BYOK Vision OCR, and CrispSorter-style bulk proofreading**:
  wired native `CrispEmbed` `NativeHtrEngine` (`crispembed_blla` + `ppocrv6` / `trocr` / `qwen35_ocr`
  Medusa) through `ModelStore` (`build.dart`, `build_io.dart`, `build_web.dart`), `Shelf`,
  `SettingsPage` (GGUF file pickers & engine selector), and `ProofreadPage` (automatic per-line
  `recognizeLines` when folio boxes exist or full-page `transcribeImage`); added pure-Dart
  `ocr_service.dart` supporting BYOK Vision OCR across both OpenAI/Gemini/Ollama/Mistral
  (`/chat/completions`) and Anthropic Claude (`/messages`) with automatic PNG/JPEG/WebP detection;
  adopted CrispSorter's bulk Find & Replace with preview + protected-term / proofread-passage guards
  (`previewBulkCorrection`, `applyBulkCorrection`) and confusion-pair fuzzy suggestions
  (`suggestOcrCorrections`) in `proofread.dart` + `ProofreadPage`, with EN/DE/FR i18n and unit/widget
  tests (`proofread_test.dart`, `ocr_service_test.dart`, `proofread_contribute_test.dart`).
- **OCR Proofreading Mode (`ProofreadPage`) & Translation/OCR Contribution Uploads (`ContributePage`)**:
  added pure-Dart non-destructive proofreading engine (`packages/folio_core/lib/src/proofread.dart`)
  with Wikisource-compatible four-state verification (`unproofread` / `problematic` / `proofread` /
  `validated`), raw OCR snapshot preservation (`ocr` annotations), line/page bounding-box remapping,
  word-level diffing (`proofreadDiff`), and deterministic quick fixes (`applyQuickOcrFixes`);
  added `buildContributionArchive` (`packages/folio_tools/lib/src/contribution.dart`) generating
  canonical `authors/<author>/works/<work>/...` checksummed `.crisp-contrib.zip` bundles with
  mandatory SPDX licence checks; added `ProofreadPage` (side-by-side `FolioScanView` / scan attach,
  live diff, status chips, Vision-LLM or custom `ocrEndpoint` trigger) and `ContributePage`
  (`.zip` export + direct HTTP server upload to configurable `hubEndpoint`, e.g. `crispstro.be`),
  wired into Reader `Options`, `ScreenPage`, and `SettingsPage`, with EN/DE/FR i18n and unit/widget
  tests (`proofread_test.dart`, `contribution_test.dart`, `proofread_contribute_test.dart`).
- **Medieval rights registry and BSB/SBB/UB Frankfurt IIIF adapters (MED-01, MED-02)**.
  Added fail-closed per-layer rights records (`RightsLayer`, `RightsStatus`,
  `RightsRecord`, `RightsRegistry`, `validatePermissiveRights`, `classifyLicenceUri`)
  in `folio_core` with attribution export and tightened `Licence.storeSafe` so
  `LicenseRef-Unknown` and no-derivatives licences are rejected for store builds
  (and added `LicenseRef-Etalab-2.0`). Extended `parseIiifManifest` to preserve
  `seeAlso`, `rendering`, `homepage`/`related`, and v2/v3 `structures` ranges; added
  BSB/MDZ, SBB Berlin, and UB Frankfurt provider URI builders, scoped source IDs,
  fail-closed offline pack assembly (`medieval_providers.dart`), and conditional HTTP
  manifest retrieval (`If-None-Match` / `If-Modified-Since` / `304 Not Modified` +
  SHA-256 checksum in `iiif_fetch.dart`). Bumped the pinned `CrispEmbed` commit to
  `1290a78b` and wired `CRISPEMBED_DIACRITIZER_GREEK_SPELLING` in `NativeMarker`
  for Ancient Greek (`grc`) models with fallback on older native libraries. Fixed
  `translate_test.dart` LatinCy widget selectors for the `sm`/`md`/`lg` model lineup.
- **DID-02 collocations, named collection filter, and phrase/UI audit fixes**: added
  background-frequency collocation scoring (`WordUsage.collocationsBefore` / `collocationsAfter`
  with `Frequency` / `Distinctiveness` toggle in `WordDetails`) and named collection filtering
  (`collectionsOf` / `collectionOf` in `folio_import`, collection filter chips for installed-text
  counts in `WordDetails`, with EN/DE/FR labels); fixed `PhraseStatistics` stopping n-gram
  counting early when a two-text comparison yields no surprising 2-grams despite surprising
  3–5-grams; replaced the uncancellable `Future.delayed` in `PhrasesPage` with a cancellable
  `Timer`, switched corpus/comparison pack loading to `openTransient`, and wired
  `ArabicTyping.finish` on submit; added Enter-to-insert on the Beta Code field in
  `ScriptKeysButton`; synced reader route URLs with `controller.comparedIn(_view)`; fixed
  `tool/test_mirror_assets_to_hf.py` root `unittest` import path and ignored `__pycache__/`;
  repaired `03173e1` regressions (missing `isArabic` import in `details.dart`, root `folio_tools`
  `dev_dependency` for `tool/benchmark_aligners.dart`, `CollectionsPage` filter bar wrapping so
  `Reset` never clips off-screen, and message-file formatting); and added unit and widget tests.
- **Crisp Diacritics OpenType fonts & complete reader Display/Options menu**:
  integrated `CrispStrobe/crisp-diacritics` fonts for all three classical scripts (all SIL OFL 1.1 /
  MIT, store-safe): `Niqqud Noto` for Hebrew & Aramaic (with OpenType stylistic sets `ss01`
  vowels-only, `ss03` known lexicon words only, `ss04` bare Tetragrammaton) and `Polytonic Gentium`
  for Ancient Greek (`ss02` breathings & iota only, `ss06` acute instead of grave) loaded on demand
  and cached offline in `Storage` (`diacritics_fonts.dart`), alongside bundled `Tashkeel Kitab` and
  `Poetry Kitab` for Arabic; exposed all Crisp Diacritics toggles in `SettingsPage` and expanded the
  reader's `Display` (`Options`) dropdown (`view_bar.dart`, `body.dart`) so every display option,
  font stylistic set, word-alignment control, and text capability (`Reading aids & models…`,
  `Check text & expand edition`, `Word & phrase statistics`, `Machine translation`,
  `Collate with witness`, `Inline citations`, `Folio scan`, `Save as a file…`) is accessible in one
  place; added `LicenseRegistry` entries, EN/DE/FR i18n, and unit/widget tests
  (`diacritics_fonts_test.dart`).
- **Multi-platform dual-flavour releases, Author→Work hierarchy, permissive morphology, WordStudy, and aligner benchmarks**:
  expanded `.github/workflows/release.yml` to build all supported platforms (Web, CLI for
  Linux/macOS/Windows, Android APK/AAB, Linux, Windows, macOS, and unsigned iOS IPA) in both
  **full open-licence** and **store-safe permissive** (`FOLIO_STORE_BUILD=true`) flavours, and
  added store-safe web build & Python tool unit test checks to `.github/workflows/ci.yml`;
  added canonical `Author → Work → Language → Source/Variant` grouping (`work_identity.dart`),
  author-grouped `LibraryPage`, `By author` / `By source` toggle in `CollectionsPage`, and
  same-work parallel filtering in `ReaderController` (never offering unrelated authored works for
  alignment); registered permissive `LatinCy la_core_web_md` (70 MB, MIT), `LatinCy la_core_web_lg`
  (283 MB, MIT), and `DictaBERT-joint` (710 MB, CC BY 4.0); added pure-Dart MIT Classical/Quranic
  Arabic morphological segmenter & root extractor (`arabic_morph.dart`), wired into `DetailView`,
  dictionary stem/root fallback, and Arabic statistical word alignment (`wordStem`); fixed
  `_WordDetails` so morphological analysis aids and additional dictionaries are always available
  even when Wiktionary is installed; added `WordStudy` (`word_study.dart`,
  `folio study` / MCP `word_study`, and `DetailView` dialog); added selectable word aligners
  (`Choose word aligner…`) and per-language Precision/Recall/F1/AER benchmark harness
  (`align_benchmark.dart`, `tool/benchmark_aligners.dart`); updated `PLAN.md`, `README.md`,
  EN/DE/FR i18n, and unit tests.
- **Word usage (DID-02)**. Counts of forms and lemmas, recorded analyses of the same
  form and frequent adjacent tokens with links to examples. Optional counts across
  installed texts report coverage. Dictionary articles share two columns when space permits.
- **Parallel search evaluation (DID-01)**. A local benchmark runs the four modes on
  Greek and Latin references, scores distinct passages and reports control hits. See
  [README](../README.md#checking-parallel-search) for scope and interpretation.
- **Places in dictionaries open the text**: a tap on `Il. 1.1` in the complete Liddell-Scott-Jones or in Lewis
  and Short shows the line and a translation from the library, or offers the text for download. Of 700,000
  citations with an address in the files of Perseus, 9 of 10 belong to works that the collections have. The
  packs keep them in the layer `places`; `folio define --places yes` lists them. Dictionaries count differently
  from texts in places (Cicero, Pliny, Plautus, songs in tragedies, single numbers after a full citation), which
  `PerseusPlaces` and `findCitedPlace` settle. Tried on 24 works: 97 to 100 % of the places are found where
  the edition is complete and has the numbers by which it is cited. Details in [DESIGN](DESIGN.md).
- **Inspect parallel passages (DID-01)**. Tap a match in either excerpt to highlight
  its partner. Both headings open the respective editions. The app, CLI and MCP share
  automatic, exact token, normalised spelling and strict lemma modes. Strict lemma
  matching skips texts without lemma layers and individual words without a lemma.
- **Parallel passages (DID-01)**. The command line now shows paired words and reference
  ranges. Structured results include both source records, token positions and the spelling
  key used for each form or lemma. Repeated keys pair in reading order. Ranking is unchanged.

- **Aristotle in Greek, English and German**: added the `aristotle` collection and
  `mirror_aristotle.py`: 47 works (including Porphyry's *Isagoge*) from The Aristotle Reader's
  CC0 line corpus; English facing translations for all 47 works (Reader primaries where
  worldwide PD clearance was verified, Perseus TEI CC BY-SA 4.0 for Metaphysics, Politics,
  Nicomachean Ethics, Poetics, Rhetoric and other unsafe primaries, and the Reader's
  column-aligned public-domain secondaries: Owen for *Categories*, *De Interpretatione* and
  *Posterior Analytics*, Wallace for *De Anima*); and three Project Gutenberg German
  translations by Rolfes (*Topik*, *Erste Analytik*) and Gudemann (*Poetik*). Rows are aligned
  per Bekker column with canonical line milestone annotations (`1094a1`, …); Greek lines are
  dehyphenated. Derived JSON and raw PG files are mirrored under
  `authors/<author>/works/<work>/<source>/`; snapshot `tool/aristotle_works.json`;
  HF commit `f6bef50` (1,835 variants, 767.5 MB). English packs are download-only; Greek and
  German are store-safe. Extended Aristotle citation patterns beyond the five original works
  (Categories, Analytics, Topics, Poetics, Rhetoric, Eudemian/Magna Moralia, natural works and
  more).
- **Arabic words read by a model are no longer all doubtful**: the share that the reader sees for
  `marks-arabic` and `marks-hebrew` is now how often such words were right, measured on texts that
  the models did not learn from. Before, 998 of 1,000 Arabic words were grey. The marks themselves do
  not change. Texts that were marked before keep their old shares until marks are added again, which
  the app offers for them (or `folio add-marks`). Greek and older Hebrew are as they were. Details in [DESIGN](DESIGN.md).
- **Downloads that did not work**: the STEPBible lexicons `lsj` and `tbesg` could not be downloaded since
  24 December, because their address was encoded twice; a test asks all addresses of the catalogue now.
  94 of the new works after Migne had no packs, without which browsers cannot have them. They are at
  Hugging Face now.
- **The complete Liddell-Scott-Jones and Lewis and Short** (`lsj-full`, `lewis-short`): 116,000 Greek
  and 51,000 Latin words with their places, from the files of the Perseus Digital Library (CC BY-SA 4.0,
  not in store builds). Until now the app had full articles for the 5,624 Greek words of the Bible only,
  and for Latin a list of words. Each meaning has its line, vowel lengths are kept, and other spellings
  such as `adclamo` lead to their article. As long articles begin with forms and places, dictionaries now
  show the first translation of each main meaning above them (`gloss` in the answer of `define`). `PerseusLexicon` reads the
  files; `folio_tools/tool/dictionaries.dart` makes the packs, which are at Hugging Face.
- **Books of Project Gutenberg with their chapters** (`importGutenberg`): the 21 philosophical works
  had come in as paragraphs in a row, Kant's Critique of Pure Reason as 1,461 of them. Parts, books,
  chapters and sections are now told by their headings, also where an introduction or appendix
  stands between them, so that a paragraph has a reference such as `2.4.1` and headings stand above
  the text. Lucretius has his verses line by line, printed page numbers are marks, and tables of
  contents and the notes of those who made the files are left out. Checked on all 21 files: nothing
  else is lost, and every passage is in its place. Hume no longer has a translator.
- **Lexicon and phrases over many texts reviewed**: the lexicon of the app and of the command line
  is now one (`Lexicon` in `folio_core`). It took words that differ only in their accents or points
  for the same: εἰς and εἷς, עִם and עַם; 1,340 entries of the Hebrew Bible were such mixtures. They
  are apart now, each leads to its own places, and the page can be searched by meaning too, with the
  screen keyboard. It reads one text after the other and shows how far it is. Phrases over several
  texts are counted by the same code as those of one (`PhraseStatistics.of`, which replaces
  `PhraseCorpus`): the SBL New Testament, Herodotus and the Septuagint in 0.6 instead of 5.6 seconds,
  the King James Bible with Clarke's commentary in 3.5 instead of 28.
  A search for an exact form (`lemma=λαός`) also finds the words that a text encodes in another way.
  It had left them out where the text has both: 11 of 8,984 times καί in the SBL New Testament.
- **CLI/MCP `phrases` and `lexicon` commands, `Shelf.canHold` store-safety, and 14-column `Work` layout**:
  added `phrases` (MCP `find_phrases`, single-text, comparative `--against`, and multi-text
  `PhraseStatistics.of`) and `lexicon` (MCP `corpus_lexicon`, cross-corpus lemma frequency, work coverage,
  POS, and diacritic-insensitive filtering) to `folio_tools`; separated `Work.group`/`description`
  (columns 12–13) from single-book Bible `book`/`numbering` (columns 10–11) so Plato shelves and
  single-book Bibles coexist cleanly; enforced `LocalModel.storeSafe` inside `Shelf.canHold`;
  localised `LexiconPage` language dropdown via `trLanguage`; and added unit tests across
  `folio_core`, `folio_import`, `folio_tools`, and `app`.
- **Philosophy translations, lexicon, corpus phrases and licence audit**: added
  `philosophy-translations` (21 Project Gutenberg public-domain translations of Aristotle,
  Epictetus, Marcus Aurelius, Seneca, Lucretius, Descartes, Spinoza, Kant, Hume and Nietzsche,
  plus six Schleiermacher German Plato OCR volumes from Internet Archive; 27 works, 14.8 MB,
  HF commit `8e8c398`). Added a corpus-wide lexicon page over installed analysed texts, corpus
  scope for the recurrent phrase index (`PhraseStatistics.of`), and grouped Plato collection shelves
  with blurbs and disputed-work labels. Corrected greCy model licences to CC-BY-NC-SA 4.0
  (code MIT; treebank-derived weights; non-store, store builds hide NC/SA model offers), and
  documented Morpheus (MPL-2.0 via perseids-tools/ikelos; PerseusDL CC BY-SA 3.0 US) and LSJ
  (Perseus CC BY-SA 4.0 full; STEPBible TFLSJ CC BY 4.0 subset).
- **Multi-column comparison for all parallel works & comprehensive unit/widget tests**: generalized
  `ReaderController.toggleColumn` / `compareWith`, `_ViewBar`, and `_Reader` so simultaneous
  three-or-more-column comparison and `/read/a,b,c/REF` deep links work for all parallel editions
  (e.g. Plato Burnet + Loeb + Jowett, Augustine, Idealism, Quran), not only Bibles; extracted pure
  `nativeTranslateRequest` in `folio_translate` with unit tests for Marian, MADLAD, and
  M2M-100/WMT21 payloads; added `machinesFor` and `allModels` metadata integrity unit tests in
  `folio_tools`; added widget tests for `TranslatePage`'s backend picker, `LibraryPage`'s
  quick-search bar, and 3-column non-Bible deep links; and added Python unit tests in
  `tool/test_mirror_assets_to_hf.py`.
- **Localised library filter, translated doubt reasons, and CrispEmbed pin (`4757079d`):**
  updated `LibraryPage` quick-search (`app/lib/pages/library_page.dart`) to match localised titles,
  editions, and language names (`trLanguage`) alongside original metadata and ISO codes; translated
  HTR/translation doubt reasons in `ScreenPage` (`app/lib/pages/screen_page.dart`) via `trMessage`;
  and bumped the CrispEmbed pin in `native/build.sh` and `native/build.bat` to `4757079d` (PR #352
  Medusa numpy fix, word-alignment registry entries, LightOnOCR-2 HF parity, and opt-in
  multi-threaded quantization).
- **Matching no longer fails at a long passage of its own**: a translation with more than some 160 sentences in
  one place that the source does not have, such as pages scanned twice, ended in an error.
- **Schleiermacher's Plato beside the Greek**: thirty works of the `plato` collection in German, as finished
  packs from `cstr/crispfolio-sources`, all but the Republic, whose scan can hardly be read.
- **Schleiermacher's Plato, divided like the Greek**: `tool/schleiermacher.sh` finds each dialogue in the scanned
  volumes and gives it the sections of Stephanus, linked word by word (`tool/match_volume.dart` does so for any
  volume, and tells if two works claim the same words). A translation keeps its first and last sentences if a
  scan has broken them to pieces.
- **The app matches sentences by their meaning too**: when a translation is divided differently, the app offers
  the model with the question whether to match, uses one that is there, and says if the result is doubtful. Between `reliable` and
  `doubtful` there is now `approximate`, for free translations whose places can be off by some sentences.
- **Translations find their place in a volume, and say how sure that is**: `folio align` finds a dialogue
  in one of Schleiermacher's volumes, or the New Testament in a whole Bible, and leaves the rest out. A
  model for the search by meaning helps where parts are missing (`--semantic`), known places too
  (`--anchors`). `reliable` is now tried out on sentences that were not learnt from, and doubtful stretches
  are named. Measured on Plato with hidden sections by `tool/alignment_benchmark.dart` (docs/DESIGN.md).
- **Eriugena's Dionysius, his opponents, and Boethius' Aristotle**: 94 more works in Latin after Migne, 1.9 million
  words. `migne-carolingian` (now 142 works) has Eriugena's translation of Dionysius the Areopagite, Prudentius, Florus,
  Hincmar and Ratramnus on predestination, Agobard, Lupus and Gerbert; `migne-fathers` (now 171) Boethius'
  translations of Aristotle, Marius Victorinus and Fulgentius. `importMigne` reads verses without brackets
  (`VERS. 3.--`), a Roman number after a missing one, and `CAPUT. VII`, by which *De civitate Dei* 12.7 and chapters
  of three other works of Augustine were not found.
- **Eriugena, Alcuin, Rabanus Maurus and Paschasius Radbertus in Latin, after Migne** (collection
  `migne-carolingian`): 74 works, 4 million words, with the columns of Migne and the pages of the editions of Froben
  and Sirmond. Packs for browsers in `cstr/crispfolio-sources`, with better ones of 17 works of the fathers. `importMigne` reads columns of
  volumes with three digits, counts paragraphs below numbers with long texts, keeps both versions of a letter that
  begin alike (Leo's 12th had lost a part of the first), and no longer takes a verse as in *Psal. XXXVIII, 2 et
  seq.* for the page of an older edition (125 verses were missing in Ambrose's *De officiis*).
- **On-device WMT21 & M2M-100 translation, backend picker, multi-column Bible URLs, in-app edition expander, and library quick-search**:
  wired optional `source` language forwarding through `Translator.translate` (`folio_translate`,
  `NativeTranslator` `m2m100` backend, and `translatePassages` in `folio_tools`) and registered
  `wmt21-en-x` (`WMT21 dense-24-wide en→x`, MIT), `wmt21-x-en` (`WMT21 dense-24-wide x→en`, MIT),
  and `m2m100` (`M2M-100 418M`, MIT) GGUF models; added a `Backend` selector dropdown with
  installed/size status and `(i)` `showModelAbout` metadata in `TranslatePage` plus a 1-tap
  `Machine translation` action in `ReaderPage`'s `AppBar`; extended `ReadRoute` / `readerRouteName`
  with comma-separated multi-column deep links (`/read/luther,vulgata,sblgnt/GEN.1.1`) synced live
  with open parallel Bible columns; added an in-app deterministic `Expand edition` dialog (`FH-3a`,
  long-s, ligatures, vocalic V, TSV abbreviations and spelling map) in `ScreenPage`; added a
  quick-search filter bar to `LibraryPage` with 1-tap jumps to full-text search and pre-filled
  `CollectionsPage`; updated EN/DE/FR i18n and unit/widget tests.
- **The Plato Reader corpus and parity features**: mirrored 36 Burnet Greek works (CC0),
  36 public-domain Loeb English translations (Perseus TEI, CC BY-SA 4.0) and Jowett's
  edition for 12 works, 84 variants at 13.1 MB, with row-level Stephanus section citations
  and printed speaker labels; catalog at HF commit `60ca162`. Added a recurrent phrase
  index (2–5 words, distinctiveness scoring, filters, sort, compare with another text) and
  an on-screen Greek keyboard with Beta Code input. Greek works are store-safe; translated
  rows are download-only.
- **Gregory the Great, Leo, Isidore, Boethius and Hilary in Latin, after Migne**: 50 more works, 1.7 million words,
  in the collection `migne-fathers`, now "Latin church fathers, after Migne" with 145 works; packs in
  `cstr/crispfolio-sources`, folder `packs/`. `importMigne` can leave out a Greek translation printed beside the
  Latin (`!grc`), prefers the number given for a page to a misprinted heading, no longer takes *Luc. II, 1-14.*
  for a paragraph and divides books printed as one paragraph. The 95 earlier packs stay byte for byte the same.
- **Scholarly reader UX, multi-column Bible comparison, source search, and technical metadata**:
  replaced the multi-row reader `SegmentedButton` + `_OptionsBar` chips with a single compact
  horizontal dropdown row (`Reading view`, `Compare` / `Translation`, `Display`) in
  `app/lib/pages/reader/view_bar.dart`; added direct multi-column Bible comparison (e.g.
  `Lutherbibel | Vulgata | GNT` aligned by versification, with column header bar and quick-install
  core source Bibles) in `controller.dart`, `row.dart`, and `body.dart`; shortened reader and
  library empty-state prose behind `(i)` help buttons; enriched `showAbout` and `showModelAbout`
  behind `(i)` buttons with Pack/Model ID, BCP 47 language code, reference scheme/versification,
  layers, annotation counts, SHA-256, and revision; replaced vague model descriptions (`Search by
  meaning in about a hundred languages`, etc.) with exact upstream model identifiers (`multilingual-e5-small`,
  `multilingual-e5-base`, `MiqraBERT`, `MADLAD-400-3B-MT`, `OPUS-MT`, `PhilBerta-WordAlignment`,
  `UGARIT`, `Ichkil 0.3.0`, `Nakdimon 2.0.0`, `odyCy`, `greCy`, `LatinCy`, `DictaBERT`, `spaCy`);
  upgraded `CollectionsPage` with unified catalogue+collections search, Collection/Language/Licence
  dropdown filters, and `(i)` provenance dialogs; updated EN/DE/FR translations and widget tests;
  and added `tool/mirror_assets_to_hf.py` for offloading heavy `gh-pages` assets to Hugging Face.
- **Manuscript doubt inspection in `ScreenPage` and `FolioScanView`:** Added a `Doubts (N)` tab to
  `ScreenPage` (`app/lib/pages/screen_page.dart`) whenever a pack carries `doubt` annotations (e.g.
  from `folio transcribe`, `folio expand`, or `folio translate`), listing passage ref, confidence,
  reason, and diplomatic text with tap-to-jump; added a cross-folio `Next doubt` button to
  `FolioScanView` (`app/lib/parts/folio_scan.dart`) that steps across folio boundaries directly to
  the next doubtful line; added German/French translations and widget tests in `screen_test.dart`
  and `folio_scan_test.dart`.
- **Catalog layout, unvocalized Greek and Hebrew, and hadiths**: merged `origin/main` and open
  PR #11 (Migne Greek works, Augustine/Ambrose/Jerome/Bede, citations/ witnesses/ manuscript
  review) with the medieval-sources lane; brought in the unmerged `FD-7` measurement commit.
  Rebuilt `cstr/crispfolio-sources` at `d531800` in the author/work/source/variant layout (1,627
  files, 716.1 MB) and added `idealism-edition` (305), `byzantine-nt` (27), `greek-nt-editions`
  (135), `ben-yehuda` (715), `tosefta` (33), `sefaria-classics` (10), `midrash` (21),
  `minor-tractates` (13) and the download-only `hadith` collection (9 unvocalized Arabic books,
  ODbL 1.0). Audited ghazali.org and excluded it: all rights reserved, no redistribution.
- **Native HTR, CrispEmbed pin (`429a63d2`), and CI fixes:** Updated `native/build.sh` and
  `native/build.bat` to CrispEmbed `429a63d2` (including `HTR-04` `ENC-PSL/Medusa0.2Line-4B`,
  diacritics/license-gate fixes, direct sentence-matching word alignment, and MSVC fixes); exported
  `qwen35_ocr_set_max_tokens` and `qwen35_ocr_is_medusa02` in `native/crispembed.cmake`; fixed
  `NativeHtrEngine` to pass `nullptr` when `--prompt` is empty (preserving `Medusa0.2Line-4B` and
  `OvisOCR2/3` trained default prompts), check exact recognizer/segmenter symbols upfront via
  `NativeHtrEngine.supports`, and list unset Qwen3.5/Medusa env gates on `qwen35_ocr_init` failure;
  skipped cache reads under `transcribeManuscript(..., redo: HtrRedoMode.all)`; and fixed
  `packages/folio_tools/test/latin_arabic_test.dart` package-relative fixture paths when run from
  the repository root in CI.
- **Orthography QA screen, edition-layer export, and QuotePage Arabic typing**: added `ScreenPage`
  (`app/lib/pages/screen_page.dart`) reachable from `ReaderBar` (`Check text`) to run `screenPack`
  and `spellingCandidates` (`FH-3a`) offline in the Flutter app with Diplomatic/Edition layer
  switching, per-category filters, jump-to-passage, and variant search; added `edition` layer
  support with provenance credits to `exportText`, `folio export --edition=yes`, and `ExportPage`;
  enabled Latin-to-Arabic typing on `QuotePage` when Arabic texts are installed; added German and
  French translations and tests in `tools_test.dart` and `screen_test.dart`.
- **Audit fixes after merging recent branches**: fixed `CitationMatcher._places` `FormatException`
  when a Latin `PL` edition specifies a column range (`ref.split('.').last`), fixed `RangeError` in
  `ArabicTyping` when clearing or shortening text past the active word start, made Arabic font and
  wordlist loading retryable after transient errors in `ArabicLetters` and `Shelf`, and preserved
  Arabic case endings when Poetry Kitab (`Metre`) is scanning a vocalised verse.
- **Arabic in Latin letters, vowel signs and metre**: search fields and the dictionary turn
  `mar7aba` into مرحبا and offer other spellings; the reader can show Arabic in Tashkeel Kitab
  (vowel signs by the rules of the font) or Poetry Kitab (metre of vocalised verses). See
  [DESIGN.md](DESIGN.md#app).
- **Words broken at the end of a line in TEI texts** are joined, as in texts read by OCR, also across marks of
  lines, columns and pages: in the Patrologia Latina selections one word in 25 was in two pieces (`Grego- rius`),
  so that neither search nor dictionaries knew it. Counted in 200 files of the five collections of CTS texts:
  29,000 words joined in the Patrologia Latina, 1,200 in First1KGreek, 600 in the Latin texts of Perseus.
  Hyphens that belong to a word stay (`twenty-two`). Texts downloaded before keep the old form until they are
  downloaded again.
- **Ambrose, Jerome and Bede in Latin, after Migne** (collection `migne-fathers`): 95 works, 3.2 million words
  in 22,800 passages. `importMigne` now also knows commentaries cited by chapter and verse of the Bible
  (*In Matth.* 1.18), poems cited by line, letters whose first paragraph has no number, and texts without
  numbers below the chapter, whose paragraphs it counts. It finds misprinted chapter numbers by their
  neighbours, turns the page numbers of Vallarsi and the Maurists into marks, and keeps once what a page has
  twice. Three more letters of Augustine have their paragraphs. Browsers get the packs from
  `cstr/crispfolio-sources` (`Collection.madeAt`), at a fixed commit.
- **Augustine in Latin, after Migne** (collection `migne-latin`): 97 works from fixed versions of the
  pages of Latin Wikisource, 4.2 million words in 18,600 passages, cited as usual: *Conf.* 1.1.1,
  *Trin.* 8.6.9, *en. Ps.* 32.2.1.1, *ep.* 105.3. New among them are the sermons on the Psalms,
  *De Trinitate* by book and chapter, *Contra Iulianum* and the late writings on grace. `importMigne`
  finds books, chapters and paragraphs by the words that Migne printed, as the pages have no
  markup for them; the columns, which fifteen of the works have, are
  marks (`32.661`). Phones and computers build a work from
  Wikisource if our site has no pack; browsers may not read that server, so `tool/dictionaries.dart`
  makes packs of all of them for the website (`Collection.alsoMade`).
- **Vetera Novis divided as it is cited**: 235 of the 321 works had passages of more than 1,000
  words, up to 42,387; all of Plato's *Apology* was one. `importVeteraNovis` makes a passage of each
  verse and each page of Stephanus (`2.4`, `17a`) and otherwise of each paragraph, and finds places in
  Aristotle by Bekker's lines (`402a5`): 305,000 passages instead of 50,000. Chapters have the
  number in their heading; the one used before was the place in the file, so Acts 2 was cited as 1.
  *City of God*, *Confessions* and *On the Trinity* are left out: their Latin files have no text.
  Texts downloaded before keep the old division until they are downloaded again.
- **Texts of the Bibliothek der Kirchenväter**: `importBkv` divides them by lines, which are their
  paragraphs; the *Légende dorée* was four passages, one of 446,872 words. In Benedict the page
  numbers and notes, which stuck to the words (`241Lausche`, `Herzens2`), are at their place again.
- **Words broken at the end of a line** are joined in texts read by OCR (Migne, Bonaventure,
  Cusanus): one word in thirty was in two pieces, so that neither search nor dictionaries knew it.
  Hyphens that the text also has inside a line stay (`lui-même`).
- **Our own mirror at a fixed commit**: the 360 works from `cstr/crispfolio-sources` could not be
  downloaded any more after its folders were rearranged; `_mirrored` in `collections.dart` names the
  commit. `generate_works.py` no longer deletes the lists of collections whose names begin alike.

- **Medieval, Migne, Cusanus, SCTA, and Vetera Novis collections + HF `cstr/crispfolio-sources`
  mirror**: integrated seven new collections (`bonaventure`, `public-domain` including Nicholas of
  Cusa’s Paris 1514 *Opera*, `vetera-novis`, `vetera-novis-sa`, `scta`, `patrologia-latina-migne`
  covering all 221 volumes, `patrologia-graeca-migne` covering all 161 volumes), SCTA TEI and OCR
  boilerplate importers (`scta.dart`, `ocr.dart`), `FOLIO_STORE_BUILD` store-safe licence filtering
  across catalogue, collections, and reading aids (preserving parallel `Future.wait` loading),
  German/French translations for all new collections, and transient peer-pack loading plus stale
  cache eviction in `app/lib/parts/citations.dart`.
- **Diplomatic/edition reader toggle and witness collation UI in the app**: added persistent
  `Shelf.showEdition` and an `Edition text` toggle in the reader options bar whenever a pack carries
  a deterministic `edition` layer (`FH-3a`), wired through `PassageText` and `WordDetails` (showing
  the diplomatic or edition counterpart beneath the headline whenever they differ); added
  `CollationPage` (`app/lib/pages/collation_page.dart`) reachable from `ReaderBar` (`Collate`) to
  run `collateWitnesses` (`COL-1`) offline between any two installed witnesses or between a pack's
  diplomatic `text` and `edition` layers, with agreement stats, spelling/punctuation toggles,
  per-kind filters, jump-to-passage, and witness opening; added German and French translations and
  widget tests in `app/test/collation_test.dart`.
- **FH-3, High-accuracy local HTR models, `--redo=doubtful`, and LLM/semi-diplomatic `folio expand`**:
  exported `math_ocr_*` (medieval TrOCR) and `qwen35_ocr_*` (`Medusa0.2Line-4B`) conditionally
  alongside Kraken BLLA and PP-OCRv6 in `native/crispembed.cmake`; extended `NativeHtrEngine`
  (`packages/folio_translate/lib/native.dart`, `src/htr.dart`) with GGUF `general.architecture`
  auto-detection (`ppocrv6`, `trocr`, `qwen35`) and targeted `HtrLineRecognizer.recognizeLines`
  without re-segmentation; added `--redo=doubtful`, `--engine`, and `--prompt` to `folio transcribe`
  (`transcribe.dart`, `cli.dart`); added model-backed `folio expand` (`--model` / `--recognizer`)
  and `expandManuscript` (`packages/folio_tools/lib/src/expand.dart`, `services.dart`) supporting
  both BYOK LLM services (`ServiceExpansionBackend`) and local semi-diplomatic HTR
  (`HtrExpansionBackend`, e.g. `tridis_v2`) to derive a separate, provenance-tagged linked pack
  with preserved `page`/`line` coordinates while leaving the diplomatic base pack byte-for-byte
  immutable (alongside FH-3a's deterministic rule-based `folio expand`). Verified with
  `packages/folio_tools/test/expand_test.dart`, the full `folio_tools` suite, and
  `dart run tool/licence_check.dart --require-app`.
- **CIT-2, Citation links and explorer in the app**: added app-level citation resolution,
  `Expando`-cached whole-pack graph index, and preview snippets (`app/lib/parts/citations.dart`);
  rendered verified inline citations in `PassageText` with category-coloured underlines (Scripture,
  Classical, Scholastic) and direct tap-to-open navigation to the cited passage while keeping word
  taps and text selection intact; added passage-level **Citations** and **Cited by** backlink
  sections with excerpts in `PassageDetails` (`app/lib/parts/details/citations.dart`); added the
  whole-text `CitationsPage` explorer (`app/lib/pages/citations_page.dart`) reachable from
  `ReaderBar` with Cites/Cited-by toggle, category and work filters, and jump-to-passage actions;
  added German and French translations and widget tests in `app/test/citations_test.dart`.
- **COL-1, General two-witness word collation**: added pure-Dart anchor-based two-witness word
  collation (`collateWitnesses`, `CollationReport`, `CollationFlag`, `CollationKind`) in
  `packages/folio_core/lib/src/collate.dart` using two-stage exact + historical `spellingKey`
  alignment over `sameWords` (handling 1-to-2 and 2-to-1 word splits, separate `text`/`edition`
  layers, and passage subsets) to report omissions, insertions, substantive substitutions, spelling
  variants, and opening quotation-mark / square-bracket (`[ ]` vs `( )`) mismatches; exposed via
  `folio collate` / MCP `collate_witnesses` in `packages/folio_tools`, with VM + Chrome unit tests.
- **FD-7, fewer doubts without case endings**: added `readingsWithoutArabicCaseEndings` and
  `caseEndings` handling in `AddedMarks.of` (`packages/folio_core/lib/src/marks_layer.dart`) so
  hiding Arabic case endings merges readings that differ only in final *iʿrāb*, combines their
  shares (without summing across separate model and text-lookup distributions), removes duplicate
  alternatives, and clears doubt once the merged share reaches `sureShare`. Wired through
  `folio marks`, `folio read`, `PassageText`, `InterlinearText`, and `WordDetails`, with unit and
  widget tests in `marks_test.dart`, `tools_test.dart`, and `points_test.dart`.
  Measured on words held out from learning: of the words with a reading, those with a share of at
  least 90 % rise from 60.7 to 73.5 % in four suras (right without endings: 99.3 % before and
  after), and from 54.6 to 63.6 % in Ruth, Jonah and Mark of Van Dyck (89.1 before, 90.0 % after).
- **FH-3a, Deterministic diplomatic → edition expansion and orthography QA screens**: added
  pure-Dart editorial tools (`parseAbbreviationTable`, `parseSpellingMap`, `parseAllowList`,
  `expandDiplomatic`, `screenPack`, `spellingCandidates`) in `packages/folio_core/lib/src/edition.dart`
  supporting literal/token/regex abbreviation tables, longest-match house spelling maps with `KEEP`
  shielding and proper-name allowlists, provenance-tagged `edition` layer generation (keeping `text`
  strictly diplomatic), mechanical QA checks (abbreviation marks, long s, typographic ligatures,
  mixed scripts, hyphen seams, vocalic `V` in all-caps Latin), and intra-text spelling-variant
  candidate discovery; exposed via `folio screen` / MCP `screen_text` and `folio expand` / MCP
  `expand_diplomatic` (including `--abbreviations=@file`, `--spelling=@file`, `--allow=@file`) with
  VM + Chrome unit tests.
- **CIT-1, Inline citation parser and "Who cites whom" backlinks**: added pure-Dart citation
  parsing and verified cross-pack link resolution (`findCitations`, `resolveCitations`,
  `citationGraph`) in `packages/folio_core/lib/src/citations.dart` covering biblical (Latin/Vulgate,
  English, German, French, Roman-numeral prefixes and chapters), scholastic (`Summa Theologiae`,
  `Summa Contra Gentiles` with attribution guards against Cajetan/Scotus), and classical/patristic
  (Aristotle with Averroes/Commentator guards, Augustine with explicit attribution for shared
  titles, Boethius, Anselm, Pseudo-Dionysius) references; exposed outgoing links and incoming
  "cited by" backlinks via `folio citations` / MCP `find_citations` in `packages/folio_tools`, with
  VM + Chrome unit tests.
- `folio transcribe` keeps earlier pages only if image, models and settings are the same, and says so
  if the installed CrispEmbed cannot read manuscripts. The apps ask for its functions only if the
  CrispEmbed they are built with has them.
- **FH-2, Native CrispEmbed HTR bridge and `folio transcribe`**: exported `crispembed_blla_*`,
  `ppocrv6_ocr_*`, and `stbi_load_from_memory`/`stbi_image_free` in `native/crispembed.cmake`;
  added pure-Dart HTR models (`packages/folio_translate/lib/src/htr.dart`) and persistent
  cancellable `NativeHtrEngine` worker isolate (`packages/folio_translate/lib/native.dart`)
  supporting `band` and `polygon-mask` line crops; added resumable, cancellable
  `transcribeManuscript` and `folio transcribe` (`packages/folio_tools/lib/src/transcribe.dart`,
  `cli.dart`) handling local images/folders and IIIF manifests and emitting strictly diplomatic
  packs with per-line coordinates, confidence, doubt annotations, and model provenance. Verified
  with unit/resume/IIIF tests and a live FFI run against `libfolio_crispembed.so` +
  `kraken-blla-base` F16 + `kraken-ppocrv6-small` F16.
- Comparing translations (`compareTranslations`) allows for the ways in which Bibles count verses.
- **Native engines on iOS come as frameworks**: the App Store refuses apps with single `.dylib`
  files. `native/build.sh ios` makes a `.framework`, which Xcode embeds and signs. Not yet tried on
  a Mac.
- **Translation evaluation harness (`evaluate_translation.dart`)**: added pure-Dart
  `compareTranslations`, `chrfScore` (chrF-4), and `wordF1Score` in
  `packages/folio_tools/lib/src/evaluate_translation.dart` evaluating translation packs against a
  source text and printed reference using CrispFolio's `Doubt` checks (with reference baseline,
  per-doubt breakdown, and clean vs doubtful chrF calibration) plus Markdown and JSON output, a CLI
  runner (`packages/folio_tools/tool/compare_translations.dart`), and unit tests in
  `packages/folio_tools/test/evaluate_translation_test.dart`.
- **Search by meaning finds topics of one to three words**: the passages that have the words, also
  in other translations, show where to look (`Meaning.directionIn`). French topics in Luther's
  Bible: 38 % of the first ten verses are right, before 9 %; English ones 32 %, before 12 %.
- **FH-4, Folio image viewer in the app**: added `FolioScanView` and folio geometry parser
  (`app/lib/parts/folio_scan.dart`) reading `page`, `line`, `doubt`, and marginal `note`
  annotations from ALTO/PAGE XML (and future HTR) packs, with interactive zoom/pan, line-polygon
  and baseline overlays, low-confidence doubt highlighting, IIIF/HTTP and local scan image loading,
  and bidirectional line sync; integrated side-by-side (desktop) and top-split (phone) into
  `ReaderPage`, rendered recognition-confidence doubts in `row.dart` and `passage_details.dart`,
  excluded line geometry from `†` marks, added German and French translations, and added unit and
  widget tests in `app/test/folio_scan_test.dart`.
- **Native engines build and bundling for iOS, Windows, and macOS**: added `WIN32` (`.def` exports,
  MSVC/MinGW flags, `PREFIX ""`) and Apple `@rpath` install-name support in `native/library.cmake`
  and `native/crispembed.cmake`; added `ios` (`iphoneos`/`iphonesimulator`) and `windows` targets
  to `native/build.sh` plus `native/build.bat` (auto-detecting MSVC via `vswhere`); wired optional
  native engine bundling into `app/windows/CMakeLists.txt` and `Embed Native Engines` build phases
  in `app/macos/Runner.xcodeproj/project.pbxproj` and `app/ios/Runner.xcodeproj/project.pbxproj`;
  added iOS library lookup (`nativeLibraryPath`) and multi-platform path tests in `folio_translate`.
- Fields for searches, quotations and notes run from right to left when Hebrew or Arabic is typed.
- **Search by meaning finds typed sentences better**: what a query says of its language and kind is
  taken away before it is compared (`withoutStyle`), and typed Hebrew and Arabic loses its vowel
  signs, as the texts do. The right verse comes first for 83 to 89 % between Luther and the King
  James Bible, before 59 to 80 %, and for 74 % between two Qur'an translations, before 53 %; the
  table is in DESIGN. The search takes a third of the time.
- **Search by meaning without the wait**: nine large Bibles (Hebrew Bible, Septuagint, Greek New
  Testament, Vulgate, Luther, King James, Segond, Reina-Valera, Van Dyck) no longer need 15 to 40
  minutes of preparation. Their directions are a download of 3 to 14 MB, and verses like one in
  such a text are found without a model. They serve only for exactly the same words.
- **Finished packs for the largest texts**: the Hebrew Bible is a download of 17 MB instead of 84,
  Swete's Septuagint 9.5 instead of 58, the Berean Bible 9 instead of 86 and the Heidelberg
  inscriptions 11.5 instead of 260. In a browser, the Hebrew Bible takes 3 seconds instead of 31, and
  220 MB of memory. Where the site has no pack, the sources serve as before.
- **Works of the Patrologia Graeca** (collection `patrologia-graeca-works`): 1,985 Greek works from 102
  volumes and parts, 21.9 million words, each with its author and cited by the columns of Migne:
  `585.2` is the second paragraph in column 585. "Go to" also takes `585 B`. Until now there were
  only whole volumes, cut into paragraphs without the columns. Lines that the text recognition was
  unsure of are marked as doubtful. Citations such as `PG 3, 585 B` and `PL 32, 661` in other texts
  lead to the passage, in Augustine after Migne too.
- **Citations and witnesses reviewed**: a tap on a passage opened every text of the library, up to 30
  seconds on the thread that draws. Now `canBeCited` tells from author and title which texts can be
  meant, they are opened one after the other, and the work is done in slices. Verses are mapped
  between ways of counting (Ps 50 of a Latin author is Ps 51), parts of the Summa and of *Contra
  Gentiles* are found, and Plato and Aristotle by the pages of Stephanus and Bekker. Witnesses are
  compared chapter by chapter; the page offers texts in the same language, shows how far it is, and
  says if two texts are not the same work. German quotation marks (`»…«`) are known.
- **Manuscripts reviewed**: Münster names verses in two ways (`B02K1V1`, `Mark.1.1`); both are read.
  ALTO and PAGE lines are counted per column, and PAGE tables and nested regions are kept. `folio
  transcribe` finds finished pages by their image, not by their place in the selection. `folio
  expand`: `--folios` takes ranges as `folio transcribe` does and keeps the other folios; another
  model, mode or corrected source expands again, with the right credit; `--id` never overwrites
  another text; rules also find letters whose marks are written apart.
- **Shelf, marks and models reviewed**: additions to one text wait for each other, where the later one
  undid the earlier. A resumed download must be of the same file, and models are checked by their
  SHA-256. What was prepared for the search by meaning goes with the words it was made for. In
  browsers the readings of a model for marks reach the worker. A store build never installs a text
  whose licence stores do not allow. Arabic: *huwa* and *hiya* keep their last vowel, tanwin is
  transliterated, and the text beside follows the choice of case endings. The files of
  `marks-older-hebrew` and `marks-greek` are on Hugging Face now, and all models for marks are
  taken from a fixed address.
- **SCTA and credits**: words with variant readings keep the reading of the edition, and words go on
  over the end of a line. Three SCTA files hold no text and are left out (210 works). Credits name
  the site a text comes from; the volumes of Migne's Patrologia Graeca from the Internet Archive are
  marked as Latin, since their text recognition knew no Greek.
- **Reader on phones**: all menus of the bar above the text are in sight at 320 px, as symbols where
  words have no room. A long text opens before it is checked. The menu of texts to compare with
  offers the Greek New Testament (its name was wrong, so it never did), no Hebrew Bible beside a
  Gospel, and a translation in the language of the app. The details of a text say in words how its
  places are named.
- **Single books of the Bible**: the 162 books of the Greek New Testament and the 73 of the Vulgate
  from Vetera Novis are cited like whole Bibles (`MAT.5.3`), so they are compared, searched and
  found like them. All 35,809 verses of the Vulgate match the Clementina; of the 39,768 Greek ones,
  39,696 are in Nestle 1904, and the others are differences of the editions.
- **Menus in place of rows of buttons**: the screen keyboard has no buttons for languages above the
  keys. A globe beside the space bar opens a menu with the keyboards, Beta Code and the switch for
  Arabic in Latin letters, which had a row of its own under every search field; the space bar names
  the keyboard. `ChoiceMenu` (`app/lib/parts/common.dart`) is one small button for a choice of
  several and replaces the chips on the pages for collation, checks, citations (now with all works,
  not only twelve), names, search in one text, manuscripts of a verse, translation and settings.
  The page for quotations has the screen keyboard too.
- **Screen keyboard for more scripts** (`app/lib/parts/script_keys.dart`): Hebrew, Arabic, Persian,
  Urdu, Ottoman, Syriac and Coptic as well as Greek, with the layouts of crisp-diacritics.
- **Phrases and the Greek keyboard reviewed**: phrases are counted once, in 0.6 seconds or less for a
  whole Bible, and then only sorted and searched, also by later words. In a comparison the search
  covers all of them, and shows how often the other text has them. Split words (King James, Hebrew)
  count as one. On the keyboard a breathing can follow the accent, and every key has a name for
  screen readers; its button is only there for Greek.
- **Edition Deutscher Idealismus by pages**: the numbers of its divisions only say how deep they are,
  so passages had places such as `1.head51` and up to 17,798 words. `importPaged` cites page and
  paragraph instead (`91.2`). Words, paragraphs and footnotes that a page cuts in two are whole
  again. Marked hyphens (93,100 in Jacobi, Maimon, Reinhold and Schulze) are no longer in the words,
  and running titles are no longer between them. Texts that are installed keep the old
  places until they are downloaded again.

## 2026-12-24

- **Words linked automatically**: a translation that is put beside a text gets its words linked
  without a tap, by the model for Greek and Latin if it is there; the models are finished files of
  116 and 272 MB, no longer downloads of 543 and 1,116 MB that are converted on the device; CrispEmbed
  does the work where its library knows single words (newer than 0.17.21), over four times as fast.
- **FD-3 and FD-6, Models for points and accents**: `folio get marks-arabic`, `marks-hebrew`,
  `marks-older-hebrew` and `marks-greek`, the last two trained by us in CrispEmbed. They read the
  words that the texts leave in doubt, in `marks`, `add-marks` and the app, with the native library
  or in Dart, also in browsers. Of the words of the Bible, 76.2 % are right instead of 71.8 %; of
  works by four Greek authors that were not learnt from, 96.9 % instead of 84.8 %. `mishnah` is a pointed
  Mishnah to learn from. Results are in [DESIGN.md](DESIGN.md#points-and-accents).
- **Big texts need less memory**: the tables of `wlc` and `bsb` are read line by line from their
  bytes (`Loader.lines`), and the builder of packs keeps equal values once (`SharedStrings`). The
  Hebrew Bible needs at most 668 MB in a browser, before 1,639, and 347 MB on a computer, before
  754; the Berean Bible 290, before 675. The packs are the same to the byte.
- **App languages, French (`fr`)**: added French (`Français`) as the third UI language across
  `app/lib/words/{french.dart,french_messages.dart,french_titles.dart}` (100 % parity for UI
  strings, package error/status messages, catalogue titles, and grammatical terminology),
  generalised `app/lib/words/words.dart` to table-driven language dispatch with French number
  formatting (`\u202F` thousands separator, comma decimal), added French biblical book names,
  reference formatting (`Jean 1,1–18`), and input aliases in `packages/folio_core/lib/src/refs.dart`,
  included `shelf.activeLanguage` in offered catalogue dictionaries on `LibraryPage`, and extended
  `words_test.dart`, `language_test.dart`, and `core_test.dart` to verify full German and French
  parity.
- **FD-5b, Arabic case endings in the app**: added persistent `Shelf.showCaseEndings` setting
  (`settings.json`), `Case endings` (`Kasusendungen`) `FilterChip` in the reader options bar for
  vocalised Arabic texts (leaving Persian/Urdu/Ottoman untouched via `hasCaseEndings`), wired
  `caseEndings` through `PassageText`, `InterlinearText` (Arabic text + transliteration), and
  `WordDetails`, added `Case endings` switch on `ExportPage`, and added phone/desktop widget tests
  in `app/test/points_test.dart`.
- **FH-1, ALTO/PAGE XML and IIIF importers**: added diplomatic ALTO v2–v4 and PAGE XML (`PcGts`)
  importers (`packages/folio_import/lib/src/alto.dart`) preserving folio/column/line references
  (`12ra.1`), line coordinates/polygons, low-confidence doubt annotations, and marginalia as
  anchored notes; added IIIF Presentation v2/v3 manifest parser (`iiif.dart`) with
  `manuscripta.at` helper and folio-range selection; wired `alto` and `page` auto-detection into
  `import_text.dart`, `CorpusImport`, and German UI messages.
- **Variants, Single-manuscript transcriptions from Münster**: added Gregory-Aland witness
  mapping (`manuscriptDocId`), NTVMR TEI transcription URLs (`manuscriptTranscriptAddress`),
  `teiraw` XML parser (`manuscriptTranscripts`) handling split verses, supplied text, and scribal
  corrections, and `importManuscriptTranscript` in `packages/folio_import/lib/src/manuscripts.dart`;
  added `--witness` to `folio manuscripts` / `manuscript_readings`, interactive witness chips and
  diplomatic transcription viewer beside the text in `app/lib/parts/details/passage_details.dart`,
  German translations, and unit/widget tests.
- **Correction to FD-5a**: the switch for case endings also took the final *i* that links Persian
  words. It is for Arabic only now (`hasCaseEndings`).
- **FD-5a, Arabic case endings (core, CLI)**: added `withoutArabicCaseEndings` in `marks_layer.dart`
  (stripping final Arabic case and mood vowels *iʿrāb*, including accusative tanwīn before bare alif
  and alif maqṣūra, while keeping shadda, sukūn, and single-letter particles), wired `caseEndings`
  through `shownWord`, `markedText`, `stretchText`, `transliterate`, `InterlinearUnit.transliteration`,
  `exportText`, `folio export --case-endings=no`, and `read`/`interlinear`/`marks` (`case_endings: no`),
  with VM and Chrome unit tests.
- **TUSTEP non-Latin scripts and footnotes**: fixed two-character combined marks after `%` in
  Arabic and Greek (such as shadda + kasra `%>//` and `%>""`, Greek `%)/..`), isolated script state
  inside inline footnotes, apparatus, and margin notes (`TustepDecoder.decodeIsolated`) so notes
  inside `#G+`/`#H+`/`#A+`/`#T+`/`#Y+` neither inherit nor leak script switches, fixed even-caret
  escaping (`^^@F+`) and hyphenation after combining marks, and added Greek, Hebrew, Arabic,
  Coptic, Syriac, and multi-line footnote tests in `packages/folio_import/test/tustep_test.dart`.
- **FH-0, Medieval HTR benchmark harness**: added `tool/htr_benchmark.py` with stdlib ALTO v4 /
  PAGE XML ground-truth extraction, IIIF Presentation v2/v3 folio fetcher (`manuscripta.at`
  support), leakage-aware Split A (ÖNB Cod. 4135 & 4680, Zenodo `14524944`) vs held-out Split B
  scoring (strict NFD/NFC/folded CER & WER, hallucination-loop rate), lazy runners for
  `kraken-ppocrv6`, `TrOCR_Manicule_2026`, `tridis_v2`, `Medusa0.2Line-4B` and optional BYOK
  expansion, plus offline unit tests (`self-test`).
- **Correction to IMP-07**: the page with all collections asked for its 16 lists one after another,
  3.5 s with 150 ms for each answer. They come side by side now.
- **FD-5, Added marks in files and Latin letters**: `folio export --marks=yes` and a switch in the
  app write a text with the points or accents that were added, and say who added them. The
  transliteration uses them, too: *al-ḥamdi* instead of *alḥmd*. `read --marks=yes` shows them on
  the command line, which it did not, and lists the doubtful words.
- **Correction to IMP-12**: a tile on the start page, the collections and the import page stayed in
  the old language after a switch. A test now opens every page at once and compares.
- **Corrections to IMP-09 and IMP-24**: a key that the secure storage refuses stays in
  `service.json`, where it was lost at the next start; on macOS the app uses the keychain that
  needs no entitlement, since the other refused every key. Ctrl+C ends the command line within a
  second again, also `folio mcp` and long computations, which had stopped to hear it.
- **IMP-25, Modularise `commands.dart` and `catalogue.dart`**: split `packages/folio_tools/lib/src/commands.dart`
  into core types/helpers (`commands.dart`), text/translation specs (`commands/text_commands.dart`),
  and study/reference specs (`commands/study_commands.dart`), and split `packages/folio_import/lib/src/catalogue.dart`
  into `CatalogueEntry`/assembly (`catalogue.dart`), biblical texts (`catalogue/biblical.dart`),
  lexicons/commentaries/forms (`catalogue/lexicons.dart`), and literary/epigraphic/Islamicate
  corpora (`catalogue/corpora.dart`), preserving exact command and catalogue ordering.
- **IMP-09, Secure API key storage and debounced settings**: added `SecretStore`
  (`app/lib/data/secrets.dart`, `secrets_io.dart`, `secrets_web.dart`) backed by
  `flutter_secure_storage` (BSD) on iOS, Android, macOS, Windows, and Linux; kept `service.json`
  keyless with one-time legacy plaintext key migration and serialised writes in `Shelf`; added
  `Shelf.previewService` and 400 ms debounced persistence (flushing on submit, provider change,
  and dispose) in `ServiceSettings` with German helper text and tests in `app/test/shelf_test.dart`.
- **IMP-24, CLI `SIGINT` cancellation and engine cleanup**: added `CancellationToken.current` /
  `runWithCancellation` zone binding in `cancel.dart` (shared with `McpServer`), wired
  `ProcessSignal.sigint` to cooperative cancellation in `cli.dart` (cancelling `folio get` HTTP
  transfers, batch `folio import`, and zone-aware commands with exit code `130`), and implemented
  `Closeable` (`FolderLibrary.close()`) in `folder.dart` to release cached native engines on exit,
  with unit tests in `packages/folio_tools/test/cancel_test.dart`.
- **IMP-23, Harden binary model and weight parsers**: added bounds checks, recursion/size caps,
  4-byte alignment checks, protobuf wire-type validation (VM and JS/Chrome-safe), pickle bounds/
  step limits, and safetensors header/offset validation across `msgpack.dart`, `model.dart`,
  `sentencepiece.dart`, `torch_file.dart`, `byte_input.dart`, `convert.dart`, and
  `convert_bert.dart`, with corrupt-input and fuzz tests in `folio_analysis` and `folio_translate`.
- **IMP-10b, Cancellable background jobs in the app**: wired `CancellationToken` and clean
  isolate/worker teardown through `build.dart`, `build_io.dart` (cooperative cancel for pack/model
  downloads and model-backed word linking; immediate isolate kill for CPU-only linking/additions;
  forwarded `cancel` to `analyseText`), `build_web.dart`/`office_web.dart`/`jobs_web.dart`/`worker.dart`,
  `Shelf` (`cancelDownload`, `cancelModelDownload`, `cancelLinking`, `cancelAdding`, and cleanup on
  `dispose`), and cancel controls in `StatusBar`, `OfferTile`, `ReadingAids`, `ModelOffer`, and
  reader `_OptionsBar`, ignoring `CancelledException` without error notices, with unit and widget
  tests in `app/test/shelf_test.dart`.
- **FD-4, Points and accents in the app**: "Add the vowel points that this text leaves out" among
  the aids of a Hebrew, Arabic or Greek text, `folio add-marks` and `store_marks` in the tools,
  and `read --marks=yes`. They are kept in two layers beside the text, with the edition and place
  they were copied from, or how likely each is. Doubtful words are grey, a tap shows the
  other readings, and a switch hides it all.
- **IMP-08, Decompose `Shelf` and stop rebuild storms**: added scoped `AppearanceNotifier`,
  `LibraryNotifier`, `MarksNotifier`, and per-task `TaskProgressNotifier` `ValueNotifier`s in
  `app/lib/data/shelf_notifiers.dart`; scoped `MaterialApp` in `app/lib/main.dart` to
  `Shelf.appearance`, routed intermediate download/model/linking/addition/translation/preparation
  progress ticks exclusively through `Shelf.progress` (`status_bar.dart`, `offers.dart`,
  `reader/body.dart`, `meaning_page.dart`, `translate_page.dart`), and added rebuild-isolation
  tests in `app/test/shelf_test.dart`.
- **IMP-12, Scoped localisation and pluralisation**: added `FolioWords` with
  `LocalizationsDelegate` (`FolioWords.delegate`, `FolioWords.of(context)`) and `plural`/`trPlural`
  helpers in `app/lib/words/words.dart`; removed the full-Element-tree rebuild walk in
  `app/lib/main.dart` and wired `Shelf.activeLanguage` into `MaterialApp.locale`; updated plural
  call sites (`home.dart`, `marks_page.dart`, `collections_page.dart`, `import_page.dart`),
  `PageFrame`, and `words_test.dart`.
- **IMP-10a follow-up**: a request that is stopped while the server prepares its answer ends at once
  and its connection too. Before, the whole file was still downloaded unseen (200 of 200 MB in the
  trial, now 4 MB).
- **IMP-10a, Cooperative cancellation in `folio_tools`**: added `CancellationToken` and
  `CancelledException` (`packages/folio_tools/lib/src/cancel.dart`) with `delay()` and stream
  `bind()` cancellation; wired cooperative cancellation through `persistently`/`answerTo`,
  `download` (rolling back reported bytes on abort), `downloadModel` and `FolderLibrary.getModel`
  (preserving resumable `.part` files), `analyseText` (killing spawned worker isolates immediately
  on cancel), and `McpServer`, with unit tests in `packages/folio_tools/test/cancel_test.dart`.
- **IMP-11b, Extract `ReaderController`**: extracted `ReaderController` (`app/lib/pages/reader/controller.dart`)
  from `app/lib/pages/reader/body.dart` covering anchor/current passage tracking, jump history,
  parallel text loading/compatibility, view mode resolution, word-link counterparts, and pack
  reload updates, with direct unit tests in `app/test/reader_controller_test.dart`.
- **IMP-11a, Modularise `services.dart` and `export.dart`**: split `packages/folio_tools/lib/src/services.dart`
  into core client (`services.dart`), provider registry (`services/providers.dart`), and protocol
  adapters (`services/adapters.dart`), and split `packages/folio_tools/lib/src/export.dart` into
  dispatcher/shared helpers (`export.dart`), plain-text/HTML/Markdown/CSV/JSONL formatters
  (`export/text_formats.dart`), TEI XML (`export/tei.dart`), and DOCX (`export/docx.dart`).
- **IMP-19, Web deep linking and URL routing**: added `FolioRoute` parsing and formatting in
  `app/lib/data/routes.dart`, wired `onGenerateInitialRoutes`/`onGenerateRoute` into `FolioApp`,
  synced tab, search (`#/search?q=...`), marks (`#/marks`), and reader (`#/read/<id>/<ref>`) URLs
  via `RouteSettings` and `SystemNavigator.routeInformationUpdated`, with unit and widget tests in
  `app/test/routes_test.dart`.
- **IMP-21, Importer and query hardening with corrupt-input tests**: added checksum verification
  (`verify: true`) and `FormatException` wrapping for decompression/XML errors plus binary bounds
  and Unicode scalar checks across `dictionary.dart`, `sword.dart`, `docx.dart`, `documents.dart`,
  `tei.dart`, and `tustep_file.dart`, along with `corrupt_input_test.dart` and randomized
  `Query.parse` fuzz tests.
- **IMP-18, Desktop and web keyboard shortcuts**: added `Shortcuts`/`Actions` bindings in
  `HomePage` (`Ctrl/Cmd+K` for Search, `Alt+1`–`5` for tabs) and `ReaderPage` (`Ctrl/Cmd+K` for
  Go-to, `Ctrl/Cmd+F` for in-text search, `Ctrl/Cmd+B` to toggle bookmark, `Alt+Left`/`Alt+Right`
  for jump history, `Esc` to close the detail pane), with widget tests in `reader_test.dart`.
- **IMP-19 and IMP-17 follow-ups**: an address with damaged characters (`#/read/x/%E0%A4%A`) opens
  the list of texts instead of an empty page. What goes wrong with files, backups, downloads and
  services is said in German; a test finds messages without it.
- **IMP-22, Hebrew prefixes by rule**: vowels of the prefixes follow the rules of grammar
  (`marks_prefixes.dart`) instead of words that begin with the same letter. On the test books 50 %
  of the words marked this way are right instead of 26 %, 71.8 % of all words instead of 70.7 % (68.8 %
  without them); the share shown is measured on the texts learnt from, and a guess that would mostly
  be wrong is not made.
- **IMP-17, Bookmarks and notes JSON backup and restore**: added versioned JSON export/import
  (`marksAsJson`, `marksFromJson`) in `app/lib/data/mark.dart`, merge-safe `Shelf.importMarksBackup`
  preserving existing notes and active reading places, backup/restore controls on `MarksPage` and
  `SettingsPage`, German translations, and round-trip/validation tests.
- **FD-1 & FD-2 follow-ups**: added Hebrew inseparable-prefix vocalisation fallback (learning
  prefix pointing and stripped stems in both directions, handling begadkefat dagesh lene and
  dagesh forte) in `marks.dart`, and spelling-variant quotation matching and mark transfer
  (Hebrew plene/defective `ו`/`י` and Arabic hamza variants) in `marks_quoted.dart`.
- **IMP-15, Web worker memory, streaming model storage, and crash recovery**: streamed 100 MB model
  chunks directly into IndexedDB via `ChunkedStorage`/`_ChunkedWorkshop` (`storage_web.dart`,
  `jobs_web.dart`) instead of buffering ~3x RAM; guarded missing chunks and wired `onerror` in
  `_DatabaseStorage`; cleared `Jobs._links` after `finish` and bounded `Jobs._engines` LRU;
  respawned crashed workers lazily in `Desk` (`office_web.dart`); transferred owned `ArrayBuffer`s
  zero-copy in `worker.dart`, `office_web.dart`, and `build_web.dart`.
- **IMP-14, Storage write serialisation, URL/entity safety, and export escaping**: serialised
  per-key writes/deletes with unique temp files in `_FolderStorage` (`storage_io.dart`) and
  persisted text size on `onChangeEnd` via `Shelf.previewTextSize`; encoded individual path
  segments in `woerterbuchAddress` and guarded Unicode scalar range in `decodeWoerterbuchText`
  (`commands/reference.dart`); quoted unsafe YAML frontmatter scalars in Markdown export and
  expanded CSV formula-injection guarding (`[-=+@\t\r]`) in `export.dart`.
- **Correction to IMP-16**: calls of an assistant that store something are done one after another
  again; an analysis taken over from another edition had been overwritten by a second call that ran
  at the same time. Calls that only read still run side by side.
- **IMP-16, MCP server hardening and progress/cancellation**: caught `Object` in `McpServer.handle`
  so Dart `Error`s return JSON-RPC `-32603`; marked `translate` (`machine_translate`) `online: true`
  and aligned `serverInfo.version` to `0.2.0`; added concurrent line dispatch in `folio mcp` with
  MCP `notifications/cancelled` and `notifications/progress` (`_meta.progressToken`) support for
  long-running commands (`prepare_meaning_search`, `translate_whole_texts`).
- **IMP-20, Corrections to IMP-03, IMP-05 and IMP-06**: `FolderLibrary` keeps one encoder for each
  model (each search by meaning had left a session of 170 MB behind); native sessions are given back
  after five minutes without work and opened again when needed, and closed before a model is removed
  (`Closeable`); one row of four attempts for a download (`persistently`), where attempts within
  attempts had made 128 requests and taken 35 s without a network; bytes of a broken attempt are not
  counted; a half-loaded model goes on only from the same address and as long as each attempt gets
  further; a text replaced while the old one is read no longer comes back from the cache.
- **IMP-13, Repo metadata, app CI formatting, and stricter app lints**: switched GitHub default
  branch to `main` and populated repo description, homepage, and topics; added `app/` formatting
  check to `.github/workflows/ci.yml`; enabled `strict-inference`, `cancel_subscriptions`,
  `close_sinks`, and `unawaited_futures` in `app/analysis_options.yaml` (fixing `shelf.dart`);
  added `.github/workflows/release.yml` for `gh-pages` web deployment and cross-platform CLI
  release binaries.
- **IMP-07, Per-collection deferred work indices**: converted `folio_import/lib/src/works/works.dart`
  (and `tool/generate_works.py`) to per-collection `deferred` imports so each collection's work
  index loads on demand instead of pulling the entire ~1.7 MB catalogue as one chunk.
- **IMP-06, Download resilience and integrity**: added request/stream timeouts and transient error
  retries in `download.dart` and `models.dart`, resumable `Range` downloads for `.part` model
  files via `ResumableWorkshop`/`FileWorkshop`, and optional SHA-256 verification for prebuilt
  packs and models.
- **IMP-05, Bounded Pack LRU cache**: added `Pack.byteLength`, a byte-budgeted `PackCache` LRU
  and `TransientLibrary` (`openTransient`/`openOnce`) in `folio_tools`, wired into `FolderLibrary`
  (256 MB cap) and `Shelf` (96 MB cap), and updated multi-text `search` to avoid retaining
  transiently scanned packs.
- **IMP-03, Native FFI lifecycle and safety**: kept persistent worker isolates with open native
  sessions in `NativeTranslator` and `NativeEncoder` (serialized per-unit requests, explicit
  `close()` + `Finalizer`, safe stream cancellation without killing mid-FFI, `onError` wiring),
  and added null-pointer guards in `native/crispasr/translate.cpp`.
- **IMP-04, Pack and archive performance**: binary-searched `Pack.page()` and indexed prefix
  lookups in `Pack.find()`; decoded zip archives once and enforced a 512 MB uncompressed size cap
  in `CorpusImport`; removed redundant `PackBuilder.from(pack).build()` serialization round-trips
  in `_lemmas`, `_analyse`, and `_meanings`.
- **IMP-02, CI gates and lints**: added `--app`/`--require-app` to `tool/licence_check.dart` and
  wired it into the CI `app` job so app dependencies are no longer skipped; added formatting,
  Chrome browser tests (`folio_core`, `folio_translate`), and web/worker build checks to
  `.github/workflows/ci.yml`; enabled `strict-inference`, `unawaited_futures`,
  `cancel_subscriptions`, and `close_sinks` in `analysis_options.yaml`.
- **IMP-01, Storage and binary safety**: fixed IndexedDB `_clear` inclusive upper-bound deletion
  bug (`storage_web.dart`), added filename and pack ID validation against path traversal in
  `_FolderStorage`, `PackInfo.fromJson`, and `FolderLibrary`, and added bounds/alignment checks
  with corrupt-input tests for `Pack.open`, `GgufFile`, and `MeaningIndex.read`.
- **TUSTEP footnotes** (`2015939`): footnote files (`%1` at the start of a line) are imported as
  notes, as the TUSTEP manual describes them.
- **Translate notes** (`03a8db7`): notes are translated alongside passages, including footnotes in
  Word documents.
- **German catalogue titles** (`3ec4648`): German titles and editions for all works in the
  catalogue (`app/lib/words/german_titles.dart`), verified by `app/test/words_test.dart`.
- **Named entities in Greek, Latin, German, English and French** (`dbcc01e`, `cc704f9`, `7671eab`):
  `NameTagger` (including `UGARIT/grc-ner-xlmr`), CLI/MCP commands, and `NamesPage` in the app.
- **FD-2, diacritics from an edition** (`46b6597`): words standing in an installed text with the
  same letters take its marks, naming the source edition and place.
- **FD-1, diacritics from the texts we have** (`6599654`): `folio marks` and MCP `add_marks`,
  measured in [DESIGN.md](DESIGN.md#points-and-accents).
- **Hebrew word links measured** (`746394b`): measured on aligned Bibles and learnt from linked
  Bibles (`folio_tools/tool/bible_links.dart`).
- **Word links with PhilBerta and Ugarit** (`b274a4f`): neural word alignment models converted
  on-device and integrated into `folio align` and the app.
- **Translations in Word layout and coarser divisions** (`7f7b779`, `8ea2545`, `2449849`):
  translations divided less finely than their source align sentence-by-sentence in the reader,
  CLI, MCP and Word exports, preserving formatting and layout.

## Earlier work consolidated from the plan

- **Releases and sources.** Tagged builds cover the web app, CLI and platform
  apps. Apple store builds filter share-alike and noncommercial resources.
  The catalogue includes 210 SCTA texts, Cusanus’s 1514 *Opera* volumes 1 and 3,
  221 Latin and 161 Greek Migne volumes, and the two Vetera Novis collections
  (238 permissive and 80 share-alike works). The mirror tools use the catalogue
  paths maintained by `tool/build_hf_catalog.py`.
- **Texts by tradition.** The catalogue added `byzantine-nt` (27),
  `greek-nt-editions` (135), `ben-yehuda` (715), `tosefta` (33),
  `sefaria-classics` (10), `midrash` (21), `minor-tractates` (13) and
  nine unvocalized Arabic hadith books under ODbL 1.0 outside store builds.
  Aristotle’s 47 Greek works have facing English translations. Three German
  translations use Bekker columns and line milestones.
- **Hebrew readings.** On five Bible books held out from training on the rest
  of `wlc` and `mishnah`, the rabbinic model scored 77.0% and `marks-older-hebrew`
  scored 76.7%. On seven rabbinic samples the model scored 76% and the rules
  scored 81%. Choosing among known forms accounted for 55% of errors.
  [Reweighting the candidates](DESIGN.md) did not improve the result.
- **Morphology.** The store review covered LatinCy, the small Greek odyCy model,
  MACULA Hebrew and both DictaBERT joint models. Converted greCy models remain
  non-store downloads. In the [Arabic pilot](../tool/arabic_camelbert/README.md),
  retaining candidate lists helped coverage more than the encoder improved
  first choices. Marked case forms of `النبوة` became unknown tokens. The
  part-of-speech model suggested a tag for `من` absent from the candidate list.
- **Scholarly tools.** The shared work hierarchy connects the catalogue, installed
  texts and facsimiles. The reader gained multi-column links, dictionary citations,
  independent morphology suggestions, offline Arabic root search, aligner selection,
  on-device translation, edition expansion and phrase statistics.
  [Reader benchmarks](READING_BENCHMARKS.md) cover parallel search and word usage.
  Cited ranges and EpiDoc gained round-trip tests. The
  [metre checks](HEXAMETER.md#plato-and-printed-pauses) include suggested and
  alternative pauses.
- **Medieval witnesses.** The [acquisition inventory](MEDIEVAL_ACQUISITION.md),
  [publication log](MEDIEVAL_TEXTS.md) and [Munich audit](MED_MUNICH.md) record
  four codices, 1,344 scans and 34 fragment images. Clm 26897 has anchors at
  scans 92–93. MED-13/14 added 60 historical OCR files at revision
  `66d7ade7dfa9a2a1c9a4dc119eae75a3b9d42579` and verified three Latin Dionysius
  variants. [Albert XIII and XIV](MED_ALBERT.md) have 63 outline entries and
  17 reversible heading corrections. Sentences I has 46 checked openings and
  two entries after gaps. [MED-17–23](MEDIEVAL_ETEXTS.md) records edition-level
  evidence and pinned TEI for four additional sources.
- **OCR and contributions, phases 1 and 2a.** On-device and provider OCR,
  proofreading with protected bulk changes, contribution archives, the companion
  service and [OCR model integration](LECTOR_CRISPEMBED.md) are detailed in
  the dated entries above.
