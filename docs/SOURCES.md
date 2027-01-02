# Sources and their terms

Checked in December 2026 against the publishers' own statements.

## In the catalogue

The [Latin Dux neutrorum witness release](DUX_WITNESS_PIPELINE.md#read-and-edit-the-published-witnesses) records the source, coverage, edition-specific terms and pinned downloads for the complete print and manuscript e-texts.

| Id | Source | Licence | Remarks |
|---|---|---|---|
| `sblgnt` | SBLGNT with MACULA Greek | CC BY 4.0 | Its copy of the UBS semantic domains is left out ("used with permission"); `ubs-greek` gives them under an open licence. Roles, subjects and references of pronouns are kept. The apparatus comes from Faithlife/SBLGNT, CC BY 4.0: 6,934 places where Westcott-Hort, Tregelles, Nestle-Aland 28 or Robinson-Pierpont differ |
| `wlc` | Leningrad Codex with MACULA Hebrew | CC BY 4.0 | Includes Open Scriptures morphology; UBS dictionary columns left out, see `ubs-hebrew` |
| `mishnah` | Mishnah after the Kaufmann manuscript, ed. Dan Be'eri, from Sefaria-Export | The catalogue lists public domain. The current exports label 61 tractates that way. | The 63-tractate download also requests Ta’anit and Pirkei Avot. Their Sefaria versions report `unknown` as of 26 December 2026. Keep these out of new mirrors pending clarification. |
| `rashi` | Rashi on the Pentateuch, ed. Rosenbaum and Silbermann, London 1929-1934, from Sefaria-Export | Public domain | A commentary, shown with each verse. Pointed, but for the words of the Bible that it explains. Numbers is the version "corrected vocalization"; nobody is named for the corrections |
| `iahlt-knesset` | [IAHLT Hebrew Knesset treebank](https://github.com/IAHLT/UD_Hebrew-IAHLTKnesset/tree/604cb05eacc95e2fc83a5b7b888815f22953b829) | [CC BY 4.0](https://github.com/IAHLT/UD_Hebrew-IAHLTKnesset/blob/604cb05eacc95e2fc83a5b7b888815f22953b829/COPYING) | Modern Hebrew parliamentary text with lemmas, morphology, dependencies and named entities. Passage references preserve the split and sentence ID. |
| `lxx-swete` | Swete, text from nathans/lxx-swete, analysis from QuantForgeSoftware/lxx | CC BY-SA 4.0 | The analysed text alone lacks 24,000 of 588,000 words, so only its analysis is used. Automatic (Morpheus), not checked by hand. Ecclesiastes is missing in both |
| `bdb` | Open Scriptures Hebrew Lexicon | CC BY 4.0 | More than half of the articles are outlines |
| `tbesg`, `lsj` | STEPBible | CC BY 4.0 | |
| `aquifer-dictionary`, `aquifer-notes` | Bible Aquifer | CC BY-SA 4.0 | Also `-fr`, `-es` and `-pt`. The notes in Spanish cover 44 books. Arabic, Chinese, Hindi, Indonesian, Russian and Swahili exist as well and are left out, since the app does not offer them as reading languages |
| `acai`, `acai-fr`, `acai-es`, `acai-pt` | Bible Aquifer, ACAI (Mission Mutual, BiblioNexus) | CC BY-SA 4.0 | Who and what each verse names: 5,700 people, places, groups, animals, plants, things and key terms. Made beforehand, in `cstr/crispfolio-sources`. The marks on single words are not taken over |
| `masnavi-1` | Ganjoor | CC BY-NC-SA 4.0 | |
| `munqidh` | OpenITI | CC BY-NC-SA 4.0 | |
| `transmission-*` | [Sefaria archive](TRANSMISSION.md) | Five public domain, one CC BY 3.0, one CC BY-SA 3.0 | Seven mirrored editions in Hebrew, Judaeo-Arabic and Arabic. Share-alike edition in Tier B only. |
| `openiti-*` | [25 Arabic reading editions](OPENITI_READINGS.md) | CC BY-NC-SA 4.0 | Tier B, direct downloads in non-store builds |
| `ubs-greek`, `ubs-hebrew` | United Bible Societies, ubsicap/ubs-open-license | CC BY-SA 4.0 | Meanings with semantic domains and every place where they occur. Also in French, Spanish and Portuguese: `ubs-greek-fr` and so on |
| `ubs-things-greek`, `ubs-things-hebrew` | United Bible Societies, handbooks on animals, plants and human-made things | CC BY-SA 4.0 | 760 articles, each with the Greek or Hebrew words that it explains. Without the pictures, whose rights differ |
| `hottp`, `hottp-fr` | United Bible Societies, Hebrew Old Testament Text Project | CC BY-SA 4.0 | 4,515 places where the Hebrew text is in doubt, with the judgement of the committee, in English or French |
| `parallel-passages` | United Bible Societies, Parallel Passage Database | CC BY-SA 4.0 | Parallel accounts and quotations. Which words agree is not kept |
| `cross-references` | OpenBible.info, `a.openbible.info/data/cross-references.zip` | CC BY | 341,506 places for 29,321 verses, most from the Treasury of Scripture Knowledge (public domain), with the votes of readers. The 3,293 that most readers found wrong, or that have no votes, are left out. A finished pack is in `cstr/crispfolio-sources`, since the server refuses web pages |
| `wikt-…` | English and German Wiktionary, extracted by kaikki.org (Wiktextract) | CC BY-SA 4.0 | 14 dictionaries. Entries that only name a form are left out |
| `lsj-full`, `lewis-short` | Perseus Digital Library, `PerseusDL/lexica` at `1c34cdf` | CC BY-SA 4.0 | The complete Liddell-Scott-Jones (1940) and Lewis and Short (1879), as packs made beforehand in `cstr/crispfolio-sources`. Not in store builds |
| `odenet` | OdeNet 1.4 | CC BY-SA 4.0 | Partly made by machine: some meanings are mixed up |
| `oewn` | Open English WordNet 2025 | CC BY 4.0 | With German words from OdeNet, so the pack is CC BY-SA 4.0 |
| `bsb` | Berean Standard Bible, tables | Public domain | Every word linked to the Hebrew, Aramaic or Greek one |
| `luther`, `kjv`, `reina-valera` | eBible.org | Public domain | With Strong's numbers, usable as word links |
| `elberfelder`, `kautzsch`, `ylt`, `douay`, `vulgata`, `brenton`, `segond`, `vandyck`, `persian-bible` | eBible.org | Public domain | No word links; Segond's Strong's numbers are unreliable and left out |
| `quran`, `quran-uthmani`, `quran-simple-clean`, `quran-uthmani-min` (local files) | Tanzil, from risan/quran-json | CC BY 3.0 | Unchanged, with a link to tanzil.net |
| `quran-wikisource` | Arabic Wikisource via `fawazahmed0/quran-api` (`cstr/crispfolio-sources` @ `65d952e7`) | CC BY-SA 4.0 | Tier B opt-in vocalized Arabic (6,236 ayahs); excluded from store builds |
| `pickthall`, `rodwell` | `cstr/crispfolio-sources` @ `65d952e7` | Public domain | Verified against the pinned file digests |
| `quran-en-palmer`, `quran-en-sale`, `quran-en-yusuf-ali` | risan/quran-json | Public domain | [Collated opening initials and seven documented Palmer gaps](QURAN_COLLATION.md). |
| `qac-standoff` | Quranic Arabic Corpus v0.4 (Kais Dukes) via `mustafa0x/quran-morphology`, mirrored in `cstr/crispfolio-sources` @ `65d952e7` | GPL-3.0-or-later | Tier B decoupled stand-off morphology (130,030 segments, surface Arabic stripped) + 1,651-root lexicon; excluded from store builds |
| Sablukov, Krachkovsky, Kanzul Iman, Mahmud ul Hasan, Keyzer | [risan/quran-json](https://quran.datatins.com/translations/index.json) | Public domain | |
| 26 QuranEnc translations in BS, DE, ES, FA, FR, HI, HR, ID, JA, NL, PT, SQ, SR, SV, TL, TR, UR and ZH (local files) | [QuranEnc](https://quranenc.com/en/home/about/publishing) | Publisher terms | Unchanged, with credit and version. See [Quran imports](#quran-imports) |
| `latin-forms` | Universal Dependencies: ITTB, PROIEL | CC BY-NC-SA 3.0 | Only word forms with their counts |
| `inflection-la`, `-grc`, `-ar`, `-fa`, `-de` | Inflection tables of the English Wiktionary, read out by Wiktextract | CC BY-SA 4.0 | Word forms for finding dictionary forms. Made beforehand, in `cstr/crispfolio-sources` |
| `greek-forms` | Universal Dependencies: PROIEL, Perseus | CC BY-NC-SA 3.0, 2.5 | |
| `lane-ar` | [Alpheios Lane TEI](https://github.com/alpheios-project/lan/tree/7dd04e1182c13a4b0883978867d2a3b04616542a), originally digitized by Perseus | [CC BY-SA 3.0 US](https://creativecommons.org/licenses/by-sa/3.0/us/) | Indexed by vocalized headword, with the original root heading and sense breaks. |
| `lisan-ar` | Ibn Manẓūr, Dār Ṣādir edition, [OpenITI Shamela0001687-ara1](https://github.com/OpenITI/0725AH/tree/1c14df8ff4ca37622d678a3a7e76f915848f3f88/data/0711IbnManzurIfriqi/0711IbnManzurIfriqi.LisanCarab) | [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/) | Indexed by explicitly marked root headings in this edition. |
| `arabic-chainbank` | [CAMeL Lab Arabic ChainBank 1.3](https://github.com/CAMeL-Lab/ArabicChainBank) | CC BY 4.0 | Derivational edges grouped by headword into dictionary articles. |
| `hebrew-wordnet` | [Hebrew WordNet in Open Multilingual WordNet](https://github.com/omwn/omw-data/tree/406bf83b3c507a3d1f26e88252d5d66893fd36bf/wns/heb) | [Hebrew WordNet licence](https://github.com/omwn/omw-data/blob/406bf83b3c507a3d1f26e88252d5d66893fd36bf/wns/heb/LICENSE) | Modern Hebrew definitions and synonyms. The pack carries the full notice. ≈ marks an approximate English synset mapping. |
| `arabic-wordnet` | [Arabic WordNet v2 in Open Multilingual WordNet](https://omwn.org/omw1.html) | CC BY-SA 3.0 | Vocalized lemmas grouped by source synset into dictionary articles. |
| `arabic-verb-tables` | [Arabic Verbs Statistics Tables](https://github.com/M-Bakni/arabic-morphology) | CC BY 4.0 | Trilateral and quadriliteral verb patterns and transitivity grouped by root. |
| CAMeL readings | [CrispOffice's pinned Camel Morph database and context model](https://huggingface.co/cstr/camel-morph-msa-v1.0/tree/d5364e04af7a40b0c9044ed127606e585be15272/proofing-bin) | CC BY 4.0 database, CC BY-SA 4.0 context model | Local preparation with `packages/folio_tools/tool/arabic_camel.dart`. Readings are stored separately from editorial annotations. |
| `arabic-forms` | Universal Dependencies: PADT | CC BY-NC-SA 3.0 | |
| `persian-forms`, `german-forms` | Universal Dependencies: Seraji, GSD | CC BY-SA 4.0 | |
| `tatoeba-en-de` | Tatoeba, per-language sentence and link files | CC BY 2.0 FR | The first 20,000 linked pairs; the translations follow their sentence: `123.en`, `123.de` |
| `whitaker-la` | [Whitaker’s WORDS](https://github.com/mk270/whitakers-words/tree/e958a5bbc17327884dacfcfe8ec5df789a30eaa4), `DICTLINE.GEN` | Its own permissive notice | The downloader checks SHA-256 `8f6c0fc84d12859abc863eac84ddd49b7e039503855ca34c1d44a6e78abf7569`. Lookup joins continuation lines and uses the source’s frequency codes to order homographs. The reader’s short English, German and French hints are original and work without the dictionary download. |
| `nestle1904` | Nestle 1904, biblicalhumanities/Nestle1904 | CC0 | Every word with lemma, form and Strong's number |
| `edh` | Epigraphic Database Heidelberg, dataset of the SDAM project, Zenodo 7303886 | CC BY 4.0 | 81,883 records; 260 MB to download, read in pieces |

For training on `iahlt-knesset`, use the pinned IAHLT repository above and keep the train, dev
and test splits of 996, 268 and 131 sentences. The `he_iahltknesset-ne-ud-*.conllu` files
carry the syntactic annotations.
The paired `.biose` files label syntactic tokens, with `|` between overlapping labels. The
`.jsonl` files supply character spans for the original Hebrew text. The CrispFolio pack keeps
the BIOSE values in its `ner` layer where they can be represented exactly. If several syntactic
tokens must be displayed as one differently spelled word and an entity boundary could change,
the sentence's `ner` values are empty. The pinned original files preserve the full annotations.

## Collections

Corpora of many works. Each work is downloaded alone, from the address of one fixed version, and
has the reference system of its edition. `tool/generate_works.py` makes the index of the works,
and `packages/folio_import/tool/check_works.dart` builds them from checkouts of the sources. In
December 2026 all were built this way, and samples of GLAUx and Sefaria. Works that give no text
are listed in `tool/works_without_text.txt` and left out.

| Id | Source | Works | Licence | Remarks |
|---|---|---|---|---|
| `perseus-greek`, `perseus-latin` | PerseusDL/canonical-greekLit and canonical-latinLit | 1,612 and 520 | CC BY-SA 4.0 | Editions and English translations |
| `classical-history` | Project Gutenberg public-domain e-texts (translator death dates individually checked) | 224 works (147.1 MB) | Public domain / Project Gutenberg License retained | Greek and Roman, late-antique, patristic and early medieval literature/history in English translation; raw e-texts mirrored under `authors/.../project-gutenberg/` and pinned at HF `03a33ab5e5992528bb486abc1169ea474763e070`; snapshot `tool/classical_history_works.json`, mirror script `tool/mirror_classical_history.py`; no PDFs/scans |
| `world-literature` | Project Gutenberg public-domain e-texts (translator death dates individually checked) | 80 works (74.9 MB) | Public domain / Project Gutenberg License retained | Medieval and world classics in English translation, including Beowulf, Song of Roland, Arthurian romances, Dante, Tasso, Ariosto, Cervantes, Arabian Nights (Scott, Lane, Burton), Hammurabi, Confucius, Laozi, Bhagavad Gita, Somadeva, Benjamin of Tudela, Omar Khayyam, Marco Polo, the Mahabharata, Gilgamesh, Babylonian texts, Upanishads, Dhammapada, Quran, Persian literature, Eddas, Heimskringla, Njal, Kalevala, Decameron, Kalidasa, Jataka Tales, Gesta Romanorum, Hindu Literature, Marie de France and the Egyptian Book of the Dead; raw e-texts mirrored at HF `21c6a4f6c7e94c19b7cb9f78a64f607a0c858589`; snapshot `tool/world_literature_works.json`, mirror script `tool/mirror_world_literature.py`; no PDFs/scans |
| `first1k` | OpenGreekAndLatin/First1KGreek | 1,203 | CC BY-SA 4.0 | Without the Coptic Mark, which has terms of its own |
| `glaux` | GLAUx, alekkeersmaekers/glaux | 1,241 | CC BY-SA 4.0; some CC BY-NC-SA 4.0 | Lemma, form and syntax, mostly by a program. The Septuagint is part of it. Plays and dialogues have their speakers from the edition in Perseus, and Athenaeus those whom he quotes. Each text also has the terms of its source: those with ND or GPL terms, and those taken from the NA text or OpenEdition, are left out |
| `philosophy-translations` | Project Gutenberg and Internet Archive OCR | 130 works | Public domain | 95 PG e-texts (Aristotle, Epictetus, Marcus Aurelius, Seneca, Lucretius, Descartes, Spinoza, Kant, Hume, Nietzsche; Schopenhauer, Berkeley, Grotius, Erasmus, Vico; Whitehead, William James, Royce, Dewey, Bergson, Peirce, Hegel, Maimon, Feuerbach, Strauss; PG License retained verbatim) plus 35 Internet Archive OCR volumes: Schleiermacher’s six-volume German Plato and *On Religion* (1893, tr. John Oman), Yonge’s four-volume English Philo, Dewey’s *Experience and Nature* (1925) and *The Quest for Certainty* (1929), six English Fichte volumes (1847–1906, tr. William Smith / A. E. Kroeger), six Royce volumes (1892–1913), Hegel’s *Philosophy of History* and *Lectures on the Philosophy of Religion* I–III (tr. Sibree; Speirs/Sanderson), and six Whitehead volumes including *Process and Reality*, *Religion in the Making*, *The Aims of Education* and *The Function of Reason* (raw OCR, not proofread, no aligned sections); snapshot `tool/philosophy_works.json`, mirrored under `authors/<author>/works/<work>/<source>/` |
| `philosophy-originals` | Internet Archive OCR | 15 works (15.0 MB) | Public domain | Original-language first editions: Husserl’s *Logische Untersuchungen* I–II (1900–1901), *Philosophie der Arithmetik* (1891), *Ideen* (1922 printing; first 1913) and *Formale und transzendentale Logik* (1929); Scheler’s *Der Formalismus in der Ethik* (1916), *Vom Umsturz der Werte* (1919), *Vom Ewigen im Menschen* I (1921), *Wesen und Formen der Sympathie* (1926) and *Die Wissensformen und die Gesellschaft* (1926); Bergson’s French *Le Rire* (1922), *L’Évolution créatrice* (1909), *L’Énergie spirituelle* (1920) and *Durée et simultanéité* (1922); and Damascius’s Greek *Quaestiones de primis principiis* (ed. Joseph Kopp, 1826). Raw OCR, not proofread, no aligned sections; snapshot `tool/philosophy_originals_works.json`, mirror script `tool/mirror_philosophy_originals.py` |
| `political-philosophy` | Project Gutenberg | 13 works | Public domain | Machiavelli, Hobbes, Locke, Adam Smith, Mill, Marx and Engels, Paine and Wollstonecraft; PG e-texts kept verbatim with the PG License retained; snapshot `tool/political_philosophy_works.json`, mirrored under `authors/<author>/works/<work>/project-gutenberg/` |
| `christian-commentaries` | Project Gutenberg | 116 | Historical public-domain editions, with the Project Gutenberg licence retained in the original download | English biblical commentaries and expositions. References use the printed editions’ headings and paragraphs. |
| `christian-sermons` | Project Gutenberg | 150 | Historical public-domain editions, with the Project Gutenberg licence retained in the original download | English sermons, homilies and addresses. Edition details link to the immutable original text. |
| `early-modern-thought` | Project Gutenberg and EEBO-TCP (Text Creation Partnership) | 4553 works | Public domain; CC0 1.0 | Thirty-five Project Gutenberg e-texts plus **4518 EEBO-TCP TEI P5 editions** (CC0 1.0). Snapshot `tool/early_modern_works.json`; `tool/mirror_early_modern.py` mirrors PG verbatim and EEBO-TCP TEI P5 verbatim from the original GitHub repositories. Includes `ocl-repeat-authors-b12.json` (115 works, 87.9 MB) and all prior EEBO batches; total 2002 MB. |
| `plato` | The Plato Reader, `johnhboyer-sys/plato-reader` at `2042e5abe12b1db32bdecd5747a51032e20e5dd3` | 36 Greek, 36 primary English and 12 Jowett variants (84), and 31 of Schleiermacher in German | Greek CC0 1.0; English and aligned Jowett rows CC BY-SA 4.0 | Burnet’s Greek from the team’s CC0 release, with public-domain Loeb translations (Fowler, Lamb, Bury, Shorey) via Perseus TEI and Jowett 1892 for twelve works. Rows follow Stephanus sections (`17a`) and carry the printed speaker sigla; only text rows are mirrored, not the reader’s web app, morphology or LSJ data. Greek works are store-safe; the translations are download-only and omitted from store builds. For word analysis, add the matching GLAUx work as an aid. Schleiermacher (Berlin 1804–1809, the Republic Berlin 1870 without the editor's notes, public domain) comes from Internet Archive scans, as finished packs that `tool/schleiermacher.sh` made. 25 of them say who speaks, by the Greek (`packages/folio_tools/tool/name_speakers.dart` does only that). |
| `aristotle` | The Aristotle Reader, `johnhboyer-sys/aristotle-reader` at `82e392f93282ac0c16764129d475db1fe89d284c`, plus Project Gutenberg | 47 works, 96 offered variants (46 Greek, 47 English, 3 German); one Greek variant held | Greek line corpus CC0 1.0, De Plantis CC BY-SA 4.0; English public domain or CC BY-SA 4.0; German public domain | Greek from the Reader’s line corpus (including Porphyry’s Isagoge); all 47 works have English (Reader primaries where worldwide PD clearance was verified, Perseus TEI CC BY-SA 4.0 for Metaphysics, Politics and other non-PD primaries, and the Reader’s column-aligned public-domain secondaries: Owen for Categories, De Interpretatione and Posterior Analytics; Wallace for De Anima); German Project Gutenberg translations by Rolfes (Topik, Erste Analytik) and Gudemann (Poetik). One JSON row per Bekker column (or synthetic chapter column), with milestone annotations for canonical Bekker lines (`1094a1`, …). Individual licence determines availability; De Plantis Tier B, Rhetorica ad Alexandrum Greek held. Snapshot `tool/aristotle_works.json` |
| `diorisis` | The Diorisis Ancient Greek Corpus, figshare 6187256 | 820 | CC BY-SA 3.0 | 10.2 million words, converted from Beta Code. The page says CC BY 4.0, but every file says CC BY-SA 3.0 US, so that is what we name. Where the program could not decide, all analyses are kept. Figshare refuses web pages, so not in the web app |
| `patrologia-graeca` | Calfa and GREgORI, Zenodo 19915273 | 30 | CC BY 4.0 | Recognised and analysed by a program. Cited by page and line of the scan. Finished packs with Migne's columns and letters as marks, which we found by another scan of each volume ([how](DESIGN.md)) |
| `patrologia-graeca-migne` | Internet Archive `pub_patrologia-graeca` (157 volumes), other public-domain Internet Archive copies for volumes 16.3, 17 (Latin), 41–43 and 44, 86.2 and 87.1 (Latin), and clement315’s Greek text for 99 volumes (102 parts) at commit `7f6462d`; the Greek of volumes 10, 16 part 3, 18, 19, 23, 24, 34, 39, 40, 41, 42, 43, 65, 66, 105, 106, 108, 110, 127, 128, 129, 130, 131, 132, 133, 135, 136, 137, 138, 140, 141, 142, 143, 144, 145, 147, 149, 150, 152, 154, 156, 159, 160 and 161 read from the pictures of the scans ([how](GREEK_OCR.md)) | 312 works, covering all 161 volumes, all with their Latin | Public domain; clement315 texts CC BY 4.0; Greek read with the [CLLG Polytonic Greek Model](https://doi.org/10.5281/zenodo.23999544), CC BY 4.0, which has to be named | Complete Migne Series Graeca. clement315’s Greek-only text is used where available. The rest is raw Internet Archive OCR, which took Greek letters for Latin ones in 59 volumes: only the columns of one language are legible. Not proofread |
| `patrologia-graeca-works` | clement315/Patrologiae-Graecae-Patris-Migne at commit `7f6462d` | 1,985 works from 102 volumes and parts | CC BY 4.0 | 21.9 million words, Greek only. Recognised by a program; volume 9 is corrected. Cited by Migne's columns: `585.2` is the second paragraph in column 585. Authors that the titles do not name come from `tool/generate_works.py` |
| `csel`, `patrologia-latina`, `editions` | OpenGreekAndLatin: csel-dev, patrologia_latina-dev, cag-dev, fragmentary-dev, catenae-dev, philo-dev, libanius-dev, athenaeus-dev, church_fathers-dev, Latin, DigitalMarmorParium | 271, 1,278 and 96 | CC BY-SA 4.0 | Recognised by a program, corrected in part. `patrologia-latina` holds 1,278 machine-corrected selections; `editions` also has the two editions of the Library of Digital Latin Texts |
| `patrologia-latina-migne` | Internet Archive `pub_patrologia-latina` (218 volumes) and other public-domain copies for volumes 43, 76 and 86 | 221 volumes | Public domain | Complete Migne Series Latina (1844–1864), one volume per work. Finished packs of the raw OCR, in which a program has corrected misread words (`tool/corrected_works.json`); not proofread. The scans of volumes 42 and 75 also have 43 and 76; that of volume 136 lacks columns 355 to 550. The public-domain Migne volumes are also the source of the corrected selections in `patrologia-latina` |
| `dfhg` | Digital Fragmenta Historicorum Graecorum | 972 | CC BY-SA 4.0 | Greek with Müller's notes, and his Latin translation as texts of their own |
| `lacus-curtius` | LacusCurtius, through the Classical Language Toolkit | 126 | Public domain | Only pages that the site marks as in the public domain |
| `latin-library` | The Latin Library, through the Classical Language Toolkit | 1,025 | Public domain, as the site states | Modern authors and translators are left out, and so is the Vulgate, which is in the catalogue. The numbers of chapters are found by a program |
| `papyri` | papyri.info, papyri/idp.data | 1,050 volumes | CC BY 3.0 | Documentary (`ddb.`) and literary papyri (`dclp.`). Place, date and title come from the Heidelberg index, in German |
| `persian` | Persian Digital Library, `PersDigUMD/PDL` at `1d9ec24` | 110 | CC BY-SA 4.0 | Poetry and prose from Rudaki to Iqbal, 8.8 million words. [Works, files and chapters](../tool/persian_works.json), see below |
| `ganjoor` | Ganjoor, `ganjoor/ganjoor-data` at `2cdd834`; TEI in `cstr/crispfolio-sources` at `43effa70` | 55 | CC BY-NC-SA 4.0 | What the Persian Digital Library lacks, 6.3 million words. [Works, folders and numbers](../tool/ganjoor_works.json), see [below](#persian-classics-from-ganjoor) |
| `persian-translations` | Redhouse, Nicholson, Bell, Ross, Whinfield and FitzGerald from Project Gutenberg (61724, 57317, 74883, 13060, 38511) and the Internet Archive (`masnavi-i-manavi-jalaluddin-rumi`), Clarke and Hammer-Purgstall from `PerseusDL/canonical-farsiLit`, the *Bustan* of Clarke and of Rückert and FitzGerald's *Bird-Parliament* and Field's *Alchemy of Happiness* from scans; TEI in `cstr/crispfolio-sources` at `7cfe14e1` | 13 | Public domain; from Perseus CC BY-SA 3.0 US | English beside the Persian of `persian` and `ganjoor`, see [below](#persian-poets-in-english-and-german) |
| `church-fathers` | Schaff's *Ante-Nicene* and *Nicene and Post-Nicene Fathers*, ThML of the Christian Classics Ethereal Library in `kyle-mirich/church-fathers-schaff-set` at `7297825` | 372 | Public domain | English, 13.5 million words, 32 volumes made into one TEI file for each work. [Works, volumes and numbers](../tool/fathers_works.json), see [below](#church-fathers-in-english) |
| `early-writings` | Older English translations, from the volumes of SermonIndex's *Early Church Fathers*, Roger Pearse's collection, Project Gutenberg; TEI in `cstr/crispfolio-sources` at `0413d676` | 127 | Public domain | [below](#early-christian-and-jewish-writings-in-english) |
| `wikisource-translations` | Older English translations from en.wikisource.org, dump of 2026-12-01; TEI in `cstr/crispfolio-sources` at `e44c6ef` | 121 | Public domain | [below](#ancient-and-medieval-works-in-english-wikisource) |
| `wikisource-french` | Older French translations from fr.wikisource.org, dump of 2026-12-01; TEI in `cstr/crispfolio-sources` at `03620ec7`, plus manuscript TEI of Porete, La Coche, the Livre des esperitz, the Chanson de Roland, La Grivoise, Villard’s plate list, a Vitae sanctorum excerpt and Le langaige du Bresil at `418596a` | 234 | Public domain | [below](#ancient-and-medieval-works-in-french-wikisource) |
| `wikisource-german` | Older German translations from de.wikisource.org, dump of 2026-12-01; TEI in `cstr/crispfolio-sources` at `b99645e3` | 111 | Public domain | [below](#ancient-and-medieval-works-in-german-wikisource) |
| `german-fathers` | PDF files of etgladium.de with the proofread text of the *Bibliothek der Kirchenväter*, Fribourg; TEI in `cstr/crispfolio-sources` at `c44e74cc` | 9 | Public domain | [below](#church-fathers-in-german) |
| `german-fathers-scans` | Scans of the first *Bibliothek der Kirchenväter* (Kempten 1869–1888) in the Internet Archive, read by machine; TEI in `cstr/crispfolio-sources` at `e571fac5` | 336 | Public domain | [below](#church-fathers-in-german-from-scans) |
| `isicily` | I.Sicily | 58 | CC BY 4.0 | By place |
| `edcs` | Epigraphik-Datenbank Clauss/Slaby, dataset of the SDAM project, Zenodo 7072337 | 68 | CC BY 4.0 | Half a million inscriptions by province. Abbreviations are resolved |
| `syriac` | Digital Syriac Corpus, srophe/syriac-corpus | 632 | CC BY 4.0 | |
| `coptic` | Coptic Scriptorium, corpora | 74 | CC BY 4.0 | Lemma, class and syntax. The Sahidic New Testament (sahidica) has terms of its own and is left out |
| `sefaria` | Sefaria-Export | 139 | Public domain, CC BY-SA, CC BY | Mishnah (Romm, Vilna 1913), Babylonian Talmud (Wikisource), Jerusalem Talmud (Guggenheimer). The server refuses web pages, so not in the web app |
| `vetera-novis` | Vetera Novis, mirrored TEI exports (`cstr/crispfolio-sources/authors/.../vetera-novis`) | 238 | Public domain, CC0 1.0 or CC BY 4.0 per work | Complete works from [Vetera Novis](https://veteranovis.org) whose source and transcription components are only PD/CC0/CC BY: Cajetan, Salmanticenses, John of St. Thomas, Billuart, Alan of Lille, Aquinas, Bonaventure and others. Original language only; translations stay on veteranovis.org. Per-work licence and attribution are in the TEI header and `manifest.jsonl`; mirrored 2026-12-25. API exports have no CORS, so the app reads the mirrored TEI |
| `vetera-novis-sa` | Vetera Novis, mirrored TEI exports (`cstr/crispfolio-sources/authors/.../vetera-novis`) | 80 | CC BY-SA 4.0 | Complete works with CC BY-SA source/transcription components, mostly Greek (Plato, Aristotle, Plotinus and others). Downloadable only; omitted from store builds |
| `reformed-library-a` | [Reformed Books Online](https://reformedbooksonline.com/) cleared exclusives (19 PDFs) and [EEBO/Evans/ECCO-TCP](https://github.com/textcreationpartnership) hand-keyed TEI XML (331 works); TEI in `cstr/crispfolio-sources` at `b9db5272`, `01a9f4e4`, `08f88bea` and `2d5a8c19` | 350 | 331 CC0 1.0, 18 public domain, 1 CC BY 4.0 | Tier A store-eligible Reformed & Puritan library (59.8M words): Westminster Confession/Catechisms, Savoy Declaration, Second London Confession, Matthew Poole (*Annotations* Vols. 1–2), John Trapp (5 vols.), William Greenhill (*Ezekiel* Vols. 1–3), Thomas Manton (*Psalm 119*, *James*, Vols. 2, 4–5), Robert Leighton (*1 Peter* Vols. 1–2), Jonathan Edwards (15), John Owen (23 incl. full *Hebrews*), Richard Baxter (18), Samuel Rutherford (13), William Perkins (14), John Calvin (12 incl. 1561 Norton *Institution*, *Psalms*, *Harmony*), Martin Luther (*Galatians*, *Psalms of Degrees*, *Sermons*), John Bunyan (12), John Flavel (13), Richard Sibbes (12), Thomas Watson (10), Thomas Goodwin (6), Thomas Brooks (9), Jeremiah Burroughs (9), Anthony Burgess (8), James Durham (6), David Dickson (7), George Hutcheson (3), James Fergusson (3), Robert Baron (*Metaphysica Generalis*, Latin), Stephen Charnock, William Gurnall, William Gouge, Zacharias Ursinus, Peter Martyr Vermigli, Richard Hooker (*Lawes* Books 1–5), John Foxe (*Actes and Monuments* 1583), Samuel Willard, Thomas Boston, George & Patrick Gillespie, John Brown of Wamphray, Henry Scougal, Philip Doddridge, Thomas Halyburton, Archibald Alexander (1818 notes), Robert L. Dabney, Juan Pérez de Pineda and more; all `CC BY-ND 4.0` and unlicensed AI PDFs excluded; see [`REFORMED_SOURCES.md`](REFORMED_SOURCES.md) |
| `reformed-library-b` | Cotton Mather, *Biblia Americana* Vols. 1–5, 9–10 (Mohr Siebeck OA ebooks, mirrored via RBO); TEI in `cstr/crispfolio-sources` at `b9db5272` | 7 volumes | CC BY-SA 4.0 | Tier B optional download (2.3M words, Part 2 *The Text* by publisher chapter bookmarks), omitted from store builds; licensed CC BY-SA 4.0 since 05/2026 with Mohr Siebeck § 44b UrhG TDM reservation (`commercial_training_candidate: false`); see [`REFORMED_SOURCES.md`](REFORMED_SOURCES.md) |
| `early-modern-tcp` | [EEBO/ECCO/Evans-TCP](https://github.com/textcreationpartnership) hand-keyed TEI XML (261 English + 10 Latin works); TEI in `cstr/crispfolio-sources` at `5b47dcd1`, `a06b4111` and `2b064abb` | 271 | CC0 1.0 | Tier A store-eligible Early Modern & Scholastic philosophy, natural philosophy & theology (22.2M words): Thomas Bradwardine (*De Causa Dei*, 1618 Latin), William of Ockham (*Disputatio* Latin & English), Julian of Norwich (1670), Walter Hilton (*Scala Perfectionis* 1494), Richard Rolle, Nicholas Love (*Speculum Vite Cristi* 1494), Thomas More (*Dialogue of Comfort*), Tyndale/Frith/Barnes (*Whole Workes* 1573), Ridley & Latimer, Richard Hooker (complete 8 books 1666), Lancelot Andrewes (*XCVI Sermons*, *Devotions*), John Donne (*LXXX Sermons*, *Fifty Sermons*, *Devotions*, *Biathanatos*, *Pseudo-Martyr*, *Poems*), George Herbert (*The Temple*, *Country Parson*), Thomas Traherne (*Christian Ethicks*), Joseph Hall (*Contemplations* 1–4), Johann Gerhard (*Meditations*), Edmund Spenser (*Faerie Queene*), Galileo (*Systema Cosmicum* & *Sidereus Nuncius* with Kepler *Dioptrice*, Latin), Francis Bacon (7), John Locke (11), George Berkeley (9 incl. *The Analyst*, *Querist*), David Hume (15 incl. *Treatise* 1–3, *Enquiries*, *Dialogues*, *History of England* 1–4), Thomas Hobbes (11 incl. 1651 *Leviathan* & Latin *Problemata Physica*), Adam Smith (*Moral Sentiments* 1759 & *Wealth of Nations* 1776), Edward Gibbon (*Decline and Fall* Vols. 1–6 & *Vindication*), Samuel Johnson (*The Rambler* 1–6 & *Rasselas*), James Boswell (*Life of Johnson* 1–2), Robert Hooke (*Micrographia*, *Of Spring*), William Harvey, Robert Boyle (13), Isaac Newton (*Principia* 1687 Latin), John Ray, Wilkins, Sprat, Grew, Digby, Charleton, Cudworth, Henry More, Norris, Glanvill, Conway, Astell, Cavendish, Wollstonecraft, Herbert of Cherbury (Latin), Stillingfleet, Burnet, Bentley, Chillingworth, Hales, Jeremy Taylor (5), Barrow, Tillotson, Sanderson, Selden (*Fleta* Latin, *Table-Talk*, *Mare Clausum*), Erasmus, Grotius, Pufendorf, Milton (8), Burke, Kames, Samuel Johnson (CT), Price, Priestley, Paine, *The Federalist* (1788), Bentham, Addison, Robertson, Wesley, William Law, Pope and Paley |
| `creeds-and-councils` | [Internet Archive](https://archive.org/details/enchiridionsymbo00denz) (1911 Denzinger–Bannwart scan) and [EEBO-TCP](https://github.com/textcreationpartnership) hand-keyed TEI XML; TEI in `cstr/crispfolio-sources` at `a06b4111` and `2b064abb` | 12 | 1 public domain, 11 CC0 1.0 | Tier A store-eligible creedal, liturgical and conciliar sources (1.42M words): Heinrich Denzinger & Clemens Bannwart *Enchiridion Symbolorum* (11th ed., Herder, 1911, Latin, 100% public domain worldwide — Denzinger d. 1883, Bannwart d. 1934; unproofread IA DjVu OCR; excludes post-1963 Schönmetzer DS additions), Council of Trent *Roman Catechism* (1687, `A31329`), Paolo Sarpi *The Historie of the Councel of Trent* (1629, `A11516`), Synod of Dort *Collegiat Suffrage* (1629, `A20668`), Salnar & Simon Goulart *An Harmony of the Confessions* (1586, `A18640`), Melanchthon *Augsburg Confession and Apology* (1536, `A22612`), Zwingli *Fidei Ratio* (1548, `A15877`), *Book of Common Prayer* (1549 First Prayer Book, `A72693`), *Thirty-Nine Articles* (1571, `A72013`), *First Book of Homilies* (1547, `A03519`), *Second Tome of Homilies* (1571, `A03549`), and *Constitutions and Canons Ecclesiasticall* (1640, `A00089`) |
| `idealism-edition` | Edition Deutscher Idealismus, ten author sites (`idealismedition.com`), mirrored TEI from `cstr/crispfolio-sources/authors` | 305 volumes | CC BY 4.0 (transcription/markup/TEI); public-domain texts | Fichte, Schelling, Hegel, Jacobi, Reinhold, Maimon, Schulze, Herder, Goethe and Schiller. 305 DTABf TEI files, 306 MB. Attribution: Giuliano Infantino and the respective edition/version. Tools data are not mirrored |
| `german-thought` | [Deutsches Textarchiv](https://www.deutschestextarchiv.de), all files of 2026-02-10; copies in `cstr/crispfolio-sources` at `95eae205` | 245 | CC BY-SA 4.0 (166 volumes), 3.0 (31) or 2.0 (2), CC BY 4.0 (2), CC0 1.0 (16); the New Testament CC BY-SA 3.0 | German philosophy (87 volumes) and theology (130) from 1521 to 1900, and Luther's New Testament of 1522 in 27 books with his prefaces; [below](#german-philosophy-and-theology-deutsches-textarchiv) |
| `french-thought` | [French Wikisource](https://fr.wikisource.org), Wikimedia dump of 2026-12-01; copies in `cstr/crispfolio-sources` at `550e14d1` | 254 volumes | Public domain | French philosophy and theology from Montaigne to Bergson and older translations into French, whole volumes with their pages and notes; [below](#french-philosophy-and-theology-wikisource) |
| `italian-thought` | [Italian Wikisource](https://it.wikisource.org), Wikimedia dump of 2026-12-01; copies in `cstr/crispfolio-sources` at `9438ae51` | 159 volumes | Public domain | Italian philosophy, theology and political thought from the *Fioretti* to Mamiani and older translations into Italian, whole volumes with their pages and notes; [below](#italian-philosophy-and-theology-wikisource) |
| `spanish-thought` | [Spanish Wikisource](https://es.wikisource.org), Wikimedia dump of 2026-12-01; copies in `cstr/crispfolio-sources` at `9438ae51` | 38 volumes | Public domain | Spanish philosophy, theology and political thought from Teresa of Ávila to Rizal and older translations into Spanish, whole volumes with their pages and notes; [below](#spanish-philosophy-and-theology-wikisource) |
| `byzantine-nt` | `byztxt/byzantine-majority-text` at `ec71074459e13b7ef9c3831fcc804d5e364f2dfc`, `editions/rp2018-2023/tei/unaccented/` | 27 books | Public domain / CC0 1.0 | Robinson–Pierpont Byzantine Textform (RP2018 with 2023 adjustments), unaccented, unaspirated Greek TEI; mirrored under `authors/new-testament/works/<book>/byztxt-rp2018-2023/grc-unaccented-tei.xml`; snapshot `tool/byztxt_works.json` |
| `greek-nt-editions` | `byztxt` repositories `greektext-westcott-hort`, `-elzevir`, `-stephens`, `-scrivener`, `-antoniades` at the pins in `tool/greek_editions_works.json` | 135 books (27 × 5) | Public domain | Five unaccented New Testament editions (Westcott–Hort 1881, Elzevir 1633, Stephanus 1550, Scrivener 1894, Antoniades 1904/1912); textonly Beta Code converted to Unicode yet unaccented; mirrored under `authors/new-testament/works/<book>/byztxt-<edition>/grc-unaccented-text.txt`; snapshot `tool/greek_editions_works.json` |
| `ben-yehuda` | Project Ben-Yehuda `public_domain_dump` at `5e4277fead7b565f32cc4b352abd3565023a77d8`, per-entry rights audited via `HeOCR/htext@dfd22d6` | 715 works | Public domain | Unpointed (`txt_stripped`) Hebrew works public domain in Israel and the US: every author/translator died by 1955 and every source edition is 1856–1930. Mirrored under `authors/<author>/works/<pby-id>/project-ben-yehuda/he-plain.txt`; snapshot `tool/ben_yehuda_works.json`. Credit: Project Ben-Yehuda volunteers, https://benyehuda.org |
| `targums` | Sefaria-Export | 4 works | Public domain; Onkelos CC BY-SA 4.0 | Pointed Aramaic, 353,000 words. [Files and versions](../tool/sefaria_bible_works.json), see below |
| `bible-commentaries` | Sefaria-Export | 33 works | 27 public domain, five CC0, Rashi CC BY 4.0 | Hebrew commentaries with a passage for each verse, 11 million words, six of them with vowel points. Same list, see below |
| `sefaria-pointed` | Sefaria-Export | 10 works | Public domain, CC BY 4.0 and CC BY-SA 4.0 | Further pointed works. Same list, see below |
| `talmud-commentaries` | Sefaria-Export | 77 works | Public domain; Rashi and Tosafot on Sanhedrin CC BY-SA 4.0 | Rashi, Rashbam, Tosafot, Ran and Mefaresh on the Babylonian Talmud, 4.9 million words, unpointed. [Files and versions](../tool/sefaria_talmud_works.json), see below |
| `talmud-novellae` | Sefaria-Export | 140 works | Public domain | Rabbeinu Chananel, Rabbeinu Gershom, Ramban, Ritva, Tosafot Rid, Rosh, Ri Migash, Yad Ramah, Maharsha on the legends, and two tractates of Rashba, 5.3 million words, unpointed. A program found the lines. Same list, see below |
| `talmud-acharonim` | Sefaria-Export | 227 works | Public domain | *Shita Mekubetzet*, *Chokhmat Shlomo*, Maharsha on the laws, Maharam, Maharam Schiff, *Be'er Sheva*, *Penei Yehoshua*, *Gevurat Ari*, Akiva Eiger, Chatam Sofer and Rashash, 9.7 million words, unpointed. A program found the lines. [Files and versions](../tool/sefaria_acharonim_works.json), see below |
| `mishneh-torah` | Sefaria-Export | 15 works | CC BY-SA 4.0 | The introduction and the fourteen books of Maimonides' code after Hebrew Wikisource, 770,000 words, unpointed. Same list, see below |
| `mishneh-torah-commentaries` | Sefaria-Export and Hebrew Wikisource | 308 works | 291 public domain, 17 CC BY-SA 4.0 | Joseph Karo's *Kessef Mishneh*, some chapters of *Maggid Mishneh*, and forty other commentaries on Maimonides' code from *Migdal Oz* to *Ohr Sameach*, a text for each book, 12 million words, unpointed. [Files and versions](../tool/sefaria_maimonides_works.json), see below |
| `mishnah-commentaries` | Sefaria-Export | 20 works | 20 public domain | Maimonides, Rash, Bartenura, *Melekhet Shelomoh*, *Tosafot Yom Tov*, *Yachin* and *Boaz*, and others, 7.3 million words, unpointed. [Files and versions](../tool/sefaria_library_works.json), see below |
| `yerushalmi-commentaries` | Sefaria-Export | 308 works | Public domain | Thirteen commentaries from the edition of Piotrków 1898–1900, a text for each tractate, 5.7 million words. [Files and versions](../tool/sefaria_yerushalmi_works.json), see below |
| `hebrew-law` | Sefaria-Export | 184 works | 177 public domain, 7 CC BY-SA 4.0 | The Rif and the Rosh with their commentaries, the Tur with *Beit Yosef*, *Bach* and others, more than 50 commentaries on the Shulchan Arukh, *Ohr Zarua*, *Mishnah Berurah*, *Arukh HaShulchan* and more, 48.7 million words. Same list, see below |
| `hebrew-responsa` | Sefaria-Export | 64 works | 64 public domain | From the Geonim, Maimonides and Rashba to *Noda BiYehudah* and the Chatam Sofer, 21 million words. Same list, see below |
| `hebrew-thought` | Sefaria-Export | 102 works | 92 public domain, 8 CC BY-SA 4.0, 1 CC BY 4.0, 1 CC0 | Philosophy, ethics, commentaries on the Midrash and the Haggadah, dictionaries, Josephus and Maccabees in Hebrew, prayers, 10.2 million words. Same list, see below |
| `hebrew-mysticism` | Sefaria-Export | 78 works | 75 public domain, 3 CC BY-SA 4.0 | *Sefer Yetzirah*, Gikatilla, Cordovero, Vital, commentaries on the Zohar, works of Hasidism, 15.1 million words. Same list, see below |
| `hebrew-wikisource` | Hebrew Wikisource, by Wikimedia's [dump](https://huggingface.co/datasets/wikimedia/wikisource) of December 2023 | 59 works | CC BY-SA 4.0 | *Yalkut Shimoni*, *Menorat HaMaor* (pointed), four works of the Maharal, *Nefesh HaChayim*, *Meshekh Chokhmah*, *Kedushat Levi*, *Torah Or*, *Noam Elimelech*, *Likkutei Etzot*, *Likkutei Halakhot* (36.4 MB), *Responsa Radvaz* (1,351 responsa), *Yefeh Toar* on Bereshit Rabbah, vocalized *Zohar Chadash*, Rashba's *Torat HaBayit*, *Chavot Yair*, *Shitah Mekubetzet* on Ketubot, Rabbeinu Chananel on Shabbat, Abarbanel on the Torah, *Derashot HaRan*, *Yesod Mora* and eight texts of pointed poems. [Pages and digests](../tool/hebrew_wikisource.json), see below |
| `arabic-wikisource` | Arabic Wikisource, by Wikimedia's [dump](https://huggingface.co/datasets/wikimedia/wikisource) of December 2023 | 259 works | CC BY-SA 4.0 | al-Ṭabarī's *History*, Ibn Kathīr's *al-Bidāya wa-l-nihāya* & *Qiṣaṣ al-anbiyāʾ*, al-Ḏahabī's *Siyar aʿlām al-nubalāʾ*, Ibn Khaldūn's *Muqaddima*, the *Fihrist*, Sībawayh's *Kitāb*, *Kalīla wa-Dimna*, *al-ʿIqd al-farīd*, al-Idrīsī, Ibn Jubayr, al-Šāfiʿī's *Kitāb al-Umm*, al-Ghazālī's *Iḥyāʾ*, *al-Iqtiṣād* & *al-Wasīṭ*, Ibn Sīnā's *al-Naǧāt* & *Canon*, Ibn Ḥazm's *al-Faṣl*, al-Bāqillānī's *al-Intiṣār*, Ibn ʿAbd al-Barr's *al-Tamhīd*, ʿAbd al-Razzāq al-Ṣanʿānī's *al-Muṣannaf*, al-Ḫaṭṭābī's *Maʿālim al-Sunan*, al-Ḥumaydī, al-Hayṯamī's *Maǧmaʿ al-zawāʾid*, Isḥāq ibn Rāhawayh's *al-Musnad*, Ibn Taymiyya's *al-Fatāwā l-kubrā*, *Darʾ taʿāruḍ*, *al-Ǧawāb al-ṣaḥīḥ*, *Šarḥ al-ʿUmda*, *Maǧmūʿat al-rasāʾil* & *Iqāmat al-dalīl*, Ibn Abī l-ʿIzz's *Šarḥ al-Ṭaḥāwiyya*, Ibn al-Qayyim's *Madāriǧ al-sālikīn*, *Badāʾiʿ al-fawāʾid*, *al-Ṣawāʿiq al-mursala* & *Iʿlām*, Ibn Ḥaǧar's *Hady al-sārī* & *Taqrīb al-Tahḏīb*, Ṣiddīq Ḥasan Ḫān's *al-Rawḍa al-nadiyya*, al-Šawkānī, Ibn al-Ǧazarī, al-Yaʿqūbī, al-Sarakhsī's *Mabsūṭ*, al-Bīrūnī and others. [Pages and digests](../tool/arabic_wikisource.json), see below |
| `persian-wikisource` | Persian Wikisource, by Wikimedia's [dump](https://huggingface.co/datasets/wikimedia/wikisource) of December 2023 | 13 works | CC BY-SA 4.0 | ʿAṭṭār's *Tadhkirat al-Awliyāʾ*, Naṣrullāh Munshī's *Kalīla wa Dimna*, *Tafsīr-i Qurʾān-i Pāk*, Narshakhī's *Tārīkh-i Bukhārā*, *Zinat al-Majales* (1595), Shah Waliallah's *Ezalat al-Khafaʾ*, Shah ʿAbd al-ʿAziz's *Tohfeh-ye Esna ʿAshariyyeh*, Shaykh Aḥmad al-Aḥsāʾī's *Ḥayāt al-Nafs*, Nasafī's *Insān-i Kāmil*, Kātib Çelebi, Astarābādī, al-Bayḍāwī and Bībī Khānum. [Pages and digests](../tool/persian_wikisource.json), see below |
| `greek-wikisource` | Greek Wikisource, by Wikimedia's [dump](https://huggingface.co/datasets/wikimedia/wikisource) of December 2023 | 62 works (55 `el`, 7 `grc`) | CC BY-SA 4.0 | Modern Greek (`el`): Polylas' & Pallis' *Iliad*, Eftaliotis' *Odyssey*, Venizelos' *Thucydides*, Aeschylus, *Georgics*, *Erotokritos*, *Chronicle of the Morea*, Machairas' *Chronicle of Cyprus*, Gospels of Pallis, Shakespeare, Molière, Makrygiannis, Papadiamantis, Vizyinos, Roidis, Psycharis, Penelope Delta (7 works), Palamas and others; plus 7 Patristic & Byzantine Greek (`grc`) works in clean polytonic Unicode: John Skylitzes *Synopsis*, Michael Psellos *Chronographia*, Symeon the New Theologian *Catecheses*, St. Isaac the Syrian *Ascetica*, Maximus the Confessor *Quaestiones ad Thalassium*, Cosmas Indicopleustes *Christian Topography*, and Theodoret of Cyrus *Commentary on the Psalms* (Pss 1–70). [Pages and digests](../tool/greek_wikisource.json), see below |
| `latin-wikisource` | Latin Wikisource, by Wikimedia's [dump](https://huggingface.co/datasets/wikimedia/wikisource) of December 2023 | 115 works | CC BY-SA 4.0 | Servius on the *Aeneid*, Hyginus' *Fabulae*, Justinian's *Codex* & *Institutiones*, Pope Gregory IX's *Decretales*, Ockham's *Summa logicae*, Abelard's *Ethica* & *Theologia scholarium*, Aquinas' *Compendium theologiae*, Grosseteste & Valla's *De libero arbitrio*, Dante's *De monarchia*, Oresme's *De monetis*, Pomponazzi's *De immortalitate animae*, Kepler's *Somnium*, Geoffrey of Monmouth, Henry of Huntingdon, Peter Comestor, Petrarch, Boccaccio, Nicholas of Cusa, Alberti, Pontano, Erasmus' *Moriae encomium*, Melanchthon's *Confessio Augustana*, Luther's *Catechismus minor*, Castellio's 1551 Latin New Testament, Bridget's *Revelationes*, Polydore Vergil's *Anglica Historia*, Descartes' *Principia philosophiae* & *Meditationes* (Adam & Tannery), Spinoza, Herberstein, Cantemir and others. [Pages and digests](../tool/latin_wikisource.json), see below |
| `ben-yehuda-pointed` | Project Ben-Yehuda `public_domain_dump` at `5e4277fead7b565f32cc4b352abd3565023a77d8` | 392 works | Public domain | Hebrew with vowel points, 1.13 million pointed words. [Works, editions, reasons and digests](../tool/ben_yehuda_pointed_works.json), see below. Credit: Project Ben-Yehuda volunteers, https://benyehuda.org |
| `ben-yehuda-classics` | Project Ben-Yehuda `public_domain_dump` at `5e4277fead7b565f32cc4b352abd3565023a77d8` | 400 texts with 1,281 works | Public domain | Hebrew of authors and translators who died by 1925, 9.4 million words. [Works, editions, years of death and digests](../tool/ben_yehuda_classics.json), see below. Credit: Project Ben-Yehuda volunteers, https://benyehuda.org |
| `tosefta` | Sefaria, Tosefta Lieberman Edition (JTS 2001), via `Sefaria-Export` | 33 tractates | CC BY 4.0 | Unpointed Hebrew main text, mirrored under `authors/tosefta/works/<tractate>/sefaria-tosefta-lieberman/he-json.json`; snapshot `tool/sefaria_hebrew_works.json`. Attribution: Saul Lieberman (ed.), *The Tosefta according to Codex Vienna*, 3rd augmented ed., JTS 2001, via Sefaria, CC BY 4.0 |
| `sefaria-classics` | Sefaria-Export public-domain editions | 10 works | Public domain | Unpointed Hebrew: Shulchan Arukh (Lemberg 1886–1898), Guide for the Perplexed (tr. Samuel ibn Tibbon), Eight Chapters, Akeidat Yitzchak (1849), The Wars of the Lord (1866), HaEmunot veHaDeot (1864), Ohr Hashem (1859); mirrored under `authors/<author>/works/<work>/<source>/he-json.json` |
| `sefaria-vocalized` | [Sefaria editions on Hugging Face](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/d11db1a9ffda71abe68f26daa5afb88e03022364) | 37 works | 31 CC0 and six public-domain editions | Hebrew with niqqud. [Source files, editions, credits and digests](../tool/sefaria_vocalized_works.json) |
| `midrash` | Sefaria-Export per-version registry | 21 works | Public domain, except Pesikta DeRav Kahana CC BY 4.0 | Unpointed midrashim: Aggadat Bereshit, Bereshit Rabbah, Mekhilta DeRabbi Shimon Ben Yochai, Midrash Aggadah, six Midrash Lekach Tov books, Midrash Sekhel Tov, Midrash Shmuel, Midrash Tanchuma Buber, Midrash Tehillim, Pesikta DeRav Kahana (Mandelbaum ed.), Pesikta Rabbati, Seder Olam Zutta, Sefer HaYashar, Sifrei Aggadah on Esther, Tanna DeBei Eliyahu Rabbah/Zuta; mirrored under `authors/midrash/works/<work>/sefaria-midrash/he-json.json` |
| `minor-tractates` | Sefaria-Export, Talmud Bavli Vilna 1883 edition | 13 works | Public domain | Unpointed Hebrew/Aramaic minor tractates: Avadim, Derekh Eretz Rabbah/Zuta, Gerim, Kallah, Kallah Rabbati, Kutim, Mezuzah, Sefer Torah, Semachot, Soferim, Tefillin, Tzitzit; mirrored under `authors/talmud/works/<tractate>/sefaria-vilna-minor-tractates/he-json.json` |
| `hadith` | Open-Hadith-Data (`mhashim6/Open-Hadith-Data` at `1515f6cba21efed20d8916bf55acef1dffa0d2d5`) | 9 works | ODbL 1.0 / DbCL 1.0 | Unvocalized Arabic CSVs of Sahih al-Bukhari, Sahih Muslim, Sunan Abi Dawud, Jami' at-Tirmidhi, Sunan al-Nasa'i, Sunan Ibn Majah, Muwatta Malik, Musnad Ahmad ibn Hanbal and Sunan al-Darimi (62,169 hadiths); mirrored under `authors/<compiler>/works/<book>/open-hadith-data/ar-plain.csv`; snapshot `tool/hadith_works.json`. Share-alike database licence, download-only, omitted from store builds; Arabic texts public domain; original CSV from IslamWare via `ceefour/hadith-islamware`; vocalized versions with commentary upstream are not mirrored |

## Modern Hebrew government morphology

The Israel National Digital Agency and the Academy of the Hebrew Language publish a tagged corpus of modern government writing. Version 7 contains about 350,000 words and has document-level source metadata. Data.gov.il lists the corpus as Other (Open). Its dataset terms allow adaptation and commercial use with attribution and exclude third-party rights. [Dataset](https://data.gov.il/datasets/cio/corpus) · [Data license](https://data.gov.il/he/terms-of-use)

CrispEmbed’s full source snapshot projects 94,011 written-word POS targets and 37,024 labelled literal splits from 667 first-party documents. The projection leaves multiword forms unlabelled when the annotations give no unique lexical representative. The modern Hebrew evaluation reserves complete documents and uses separate Knesset and historical Hebrew checks. [Pinned resources, projection and benchmarks](https://github.com/CrispStrobe/CrispEmbed/blob/main/docs/validation/nlp/hebrew-government/README.md)

The second government reservation is evaluation-only. It holds out 107 documents from agriculture research and strategy, forestry, agricultural planning, the open statute book, and the transport and environment ministries’ websites. Overlap screening leaves 44,066 labelled words. On those words, spelling and context reranking raises government POS from 80.95% to 88.00%. It lowers accuracy on Knesset and Rashi and Maharil. [Reservation and comparison](https://github.com/CrispStrobe/CrispEmbed/blob/main/docs/validation/nlp/hebrew-government/README.md#reranking-the-top-three-pos-tags)

The contextual continuation reserves another 18 government documents with 12,989 written-word POS labels. These include agriculture offices, environmental policy, a science ministry booklet, a statute and a culture ministry notice. Keep the reservation outside training alongside the earlier panels. [Source selection and native evaluation](https://github.com/CrispStrobe/CrispEmbed/blob/main/docs/validation/nlp/hebrew-government/README.md#contextual-encoder-continuation)

The science ministry’s research-abstract register adds an evaluation-only panel of 169 documents and 30,545 written-word POS labels. Its catalogue records do not establish reuse terms for each author’s abstract. The experiment screens the abstracts against the four earlier government selections, Knesset and PostRab replay. [Research-abstract audit](https://github.com/CrispStrobe/CrispEmbed/blob/main/docs/validation/nlp/hebrew-government/README.md#mixed-source-reranking)

The Knesset website register adds 91 held-out documents with 6,163 written-word POS labels. It is a separate sample from the IAHLT Knesset test. Screening checks all IAHLT Knesset splits, earlier government projections and historical Hebrew replay. The website sample is reserved for evaluation. [Knesset website audit](https://github.com/CrispStrobe/CrispEmbed/blob/main/docs/validation/nlp/hebrew-government/README.md#nonlinear-residual-reranking)

The generic website source group adds an evaluation-only panel of 72 documents and 35,621 written-word POS labels. The catalogue places most documents under the Aliyah and Integration and Environmental Protection ministry domains. The audit screens the texts against the six earlier projections and the modern and historical Hebrew replay. [Website source and benchmark](https://github.com/CrispStrobe/CrispEmbed/blob/main/docs/validation/nlp/hebrew-government/README.md#sentence-level-pos-decoding)

## Hebrew Wikipedia POS cross-check

CrispEmbed reserves the official Universal Dependencies r2.18 IAHLT Wiki test split for evaluation. The CC BY-SA 4.0 annotations stay outside permissive training. Exact and four-word screening against the earlier Hebrew material leaves 7,370 written-word POS labels from seven articles. [Treebank and annotation credits](https://universaldependencies.org/treebanks/he_iahltwiki/index.html) · [Pinned license](https://github.com/UniversalDependencies/UD_Hebrew-IAHLTwiki/blob/35a1fafbc0d848ecc5fb62b1f82616a0524bc6aa/LICENSE.txt) · [CrispEmbed comparison](https://github.com/CrispStrobe/CrispEmbed/blob/main/docs/validation/nlp/hebrew-government/README.md#focused-token-context)

The proper-name audit reserves the official IAHLT Wiki development file for evaluation and screens out overlap with the earlier test. It retains 6,317 written-word tags across seven separate articles. The pinned evidence list contains 15,564 distinct Hebrew spellings from Wikidata given and family names, GeoNames place aliases and STEPBible headwords. The list supplies lexical features alongside permissive POS training. [Source credits and proper-name comparison](https://github.com/CrispStrobe/CrispEmbed/blob/main/docs/validation/nlp/hebrew-government/README.md#proper-name-evidence)

The entity-supervision audit uses 16 separate articles from the IAHLT Wiki r2.18 upstream training file as evaluation-only material. It retains 58,198 written-word tags after screening against both earlier Wiki files and the existing Hebrew sources. The auxiliary targets come from the separate CC BY 4.0 IAHLT Knesset BIOSE training annotations. [Pinned Knesset license](https://github.com/IAHLT/UD_Hebrew-IAHLTKnesset/blob/604cb05eacc95e2fc83a5b7b888815f22953b829/COPYING) · [Source and benchmark](https://github.com/CrispStrobe/CrispEmbed/blob/main/docs/validation/nlp/hebrew-government/README.md#entity-supervised-pos)

## Historical Hebrew POS research

Rachel Tal and colleagues released the original post-Rabbinic Hebrew treebank under CC BY 4.0. CrispEmbed pins the authors’ August 2025 CoNLL-U file for manual POS annotations from *Shulchan Arukh*, *Sefer HaChinuch* and *Igeret Orhot Olam*. Its held-out comparison uses *Rashi on the Torah* and *Sefer Maharil*. Whole-passage and four-word screening keeps passages shared with the existing Biblical and modern POS panels out of this training input. [Corpus paper and license grant](https://aclanthology.org/2025.tlt-1.11.pdf#page=5) · [Pinned source](https://github.com/ERC-Midrash/UD_Hebrew-PostRab/blob/6642425ebc6e1bff5bf51d57d0c6ae124a6aabb3/he_postrab-ud.conllu) · [CrispEmbed training and results](https://github.com/CrispStrobe/CrispEmbed/blob/main/docs/validation/nlp/hebrew-clitics/README.md#manually-annotated-post-rabbinic-hebrew)

## Word-aligned translations

What can be had with an open licence:

- **Bible**: the Berean tables (English, public domain), MACULA glosses (CC BY 4.0),
  STEPBible TAGNT and TAHOT (CC BY 4.0), Strong's numbers in Luther 1912, KJV and
  Reina-Valera 1909 (public domain), Clear-Bible/Alignments (CC BY 4.0; no German).
- **Qur'an**: word by word in Tajik, Russian and Persian (SakinaDevGroup/quran-data). For
  English and German no data with a clear licence was found, so our own aligner does it.
- **Greek and Latin classics**: only small samples made for testing (Ugarit, CC BY-SA 4.0).
  We measure our own aligner with them, and they are not part of the app.
- **Rumi, Ghazali**: nothing found.

## Quran imports

Open builds also offer Arabic Wikisource. CrispFolio recognises ten public-domain translations, four Tanzil text forms
and twenty-six QuranEnc translations. The latter two sets are private imports.
For every local file the importer checks the SHA-256 of the original JSON
and all 6,236 ayahs. It retains the source notice when present. The file,
translator, version and digest are recorded together in `_quranEnc` in
`packages/folio_import/lib/src/catalogue/corpora.dart`.

For the Albanian, Bosnian, Croatian, Dutch, Japanese, Serbian, Swedish and
Tagalog editions, every reference, translation and footnote matches the
publisher CSV. The app restores the publisher’s original information header
from `_quranEncHeaders` because the JSON mirror omits it. To recheck the
eight mirrors against the current publisher releases without saving the texts,
run `FOLIO_LIVE=1 python3 -m unittest tool.test_quran_live.QuranLiveTests.test_quranenc_mirrors_against_publisher`.
The English Saheeh mirror differs from the publisher CSV and is excluded.

Check new [mirror releases](https://quran.datatins.com/translations/index.json)
against the [publisher’s version list](https://quranenc.com/api/v1/translations/list/).
Four older local files remain recognisable for compatibility. German Bubenheim
and German Rowwad have newer upstream releases. German Abu Rida and French
Hamidullah were absent from the publisher list at review. None of the
private files are published in the catalogue downloads.

The [Quranic Arabic Corpus](https://corpus.quran.com/download/) morphology
file requires attribution and carries restrictions on changes alongside
its GPL notice. Import the original locally. The reader matches editions
by ayah, since segmentation differs between editions. Links to the
[syntax treebank](https://corpus.quran.com/treebank.jsp?chapter=2&verse=255)
and individual word analyses open on request in online mode.

[SinaLab](https://sina.birzeit.edu/resources/) lists QuranMorph as CC BY 4.0.
The [download](https://sina.birzeit.edu/quran/) requires registration.
Review the release and its Qabas links before adding this source.
[UD Arabic PADT](https://universaldependencies.org/treebanks/ar_padt/)
covers modern Arabic and carries a noncommercial share-alike licence.
It supplies no ayah-level treebank here.

## Translation services

None is used unless the user sets it up. Their terms apply to what is sent.

- **Lingva** (AGPL-3.0, we only call its interface) passes texts on to Google Translate,
  without an agreement with Google. The user names the server, best an own one: of the eight
  public ones listed by the project none answered our test from a cloud computer in December
  2026. Two showed a bot check of Cloudflare, which may only concern such computers; the others
  were out of order. The project itself is open to programs and documents an interface for them.

## Left out on purpose

- **ConceptNet** (CC BY-SA 4.0): what it knows of our languages comes mostly from
  Wiktionary and the wordnets, which are here in full.
- **UniMorph** word lists (CC BY-SA 3.0): with the treebanks at hand they
  improve less than one word in a hundred.

- **STEPBible TBESH** (brief Hebrew lexicon): the file says that its
  definitions come from Online Bible and that permission is needed.
- **CenterBLC LXX, Rahlfs editions, LemmatizedAncientGreekXML**:
  non-commercial data that we can replace with open data.
- **The Trier character table** (`publex-allentities`): no licence stated. It
  can be loaded from the user's own copy.

- **Corpus Grammaticorum Latinorum** in the copy of the Classical Language Toolkit:
  no licence stated.
- **Eulogikon** (4,061 Greek works, Public Domain Mark): it does not say where its
  transcriptions come from. Its notice reckons with "source contamination" and with material from
  proprietary databases, and argues against claims by an institution with subscribers.
- **Swete's Septuagint of Open Greek and Latin** (`septuagint-dev`): `lxx-swete` has the same
  edition, corrected and analysed.
- **ghazali.org**: no text hosted there has a real permissive licence. Its Acceptable Use Policy
  says all material is offered for academic study only, forbids publishing or redistribution without
  express written permission, and claims copyright even where no copyright symbol is displayed; the
  Copyright Information page claims all text, compilations, selections and arrangements as the
  property of ghazali.org or its licensors. Individual underlying works by al-Ghazālī are old, but
  the site's digital editions, translations, introductions and PDFs are claimed as copyrighted; no
  CC, public-domain or other redistribution grant was found. Nothing is mirrored from ghazali.org.
  The existing catalogue text `munqidh` comes from OpenITI (`CC BY-NC-SA 4.0`), not from this site.

## Worth adding

Checked in December 2026; the cleared rows are now in the catalogue and on Hugging Face. What is still open:

| Source | Licence | State |
|---|---|---|
| Church Fathers in German, English and French, bkv.unifr.ch | The site: "can therefore be used freely", with a word on the origin | On 2026-12-27: 443 German, 396 English and 238 French translations and 111 Greek and Latin texts of 817 works, most under their numbers in the *Clavis*, so that they can stand beside the originals here. Its robots file (2026-08-06) lets AI programs read the texts, a page every 10 seconds, but no files. EPUBs for a first batch were downloaded separately with 11-second waits (`tool/download_bkv.py`, run by the user) and converted with `tool/import_bkv.py`; the printed volumes also come from the Internet Archive (next row). The date of death of each translator is checked item by item (see the BKV row below) |
| Church Fathers in German, scans of the *Bibliothek der Kirchenväter*, archive.org | 1869–1888: public domain by age. From 1911 on: volume by volume, if printed before 1931 and the translator is known to have died before 1956 (Oskar Braun † 1931, Sebastian Euringer † 1943, Adolf Rücker † 1948, Joseph Stiglmayr † 1934) | On 2026-12-27: about 80 volumes open to all, whole. The text there reads the long ſ of most of them as f: 68 % of the words of Ambrose's *De fuga saeculi* are right. The page images, read again with Tesseract and Mannheim's model `frak2021`, give 98.8 %. [Seventy-four volumes are in](#church-fathers-in-german-from-scans). The images in the TIFF archives of the second of Ephrem and the second of Gregory the Great lack parts of many pages; the PDFs of the same scans have them whole. The letters of Gregory and the hymns of Ephrem were completed from the PDFs. Of the seven volumes of papal letters the first is left out: nearly all of it is the forged letters of Pseudo-Isidore |
| Political Philosophy Reader (Noah Levin, LibreTexts) | LibreTexts page: CC BY; ASCCC list says CC BY-SA; check original PDF and per-chapter acknowledgements | Optional OER study companion of excerpts and editorial framing, largely duplicate of primary texts we already hold. Not mirrored; link only |
| Open Book Publishers and Open Humanities Press | Mixed CC BY, CC BY-NC, CC BY-NC-SA and CC BY-NC-ND per book/chapter | Modern scholarly monographs, not primary texts. Could be a separate studies collection if selected CC BY titles are cleared; ND excluded, NC/SA Tier B only. Not mirrored |
| OpenLearn, *Reading Political Philosophy: From Machiavelli to Mill* | CC BY-NC-SA 4.0; the Routledge book is all rights reserved | Audio/discussion course with acknowledgement exceptions; Tier B at best and not primary texts. Link only |
| The *Halachot* of the Rosh and the commentaries on the Rif, from Sefaria | To be checked for each file | Texts to read by themselves |
| Medieval Hebrew poets, Project Ben-Yehuda | The poems are free, the modern editions perhaps not | To be checked for each edition |
| *Croatiae auctores Latini*, `nevenjovanovic/croatiae-auctores-latini-textus` | CC BY | Latin from Croatia, TEI. Not looked at closely |
| More old translations of the Persian poets (Arnold, Edwards) | Public domain by date, to be checked for each | On Project Gutenberg and in the Internet Archive; numbers of the couplets to be matched, as for [those we have](#persian-poets-in-english-and-german) |
| Digital Library of late-antique Latin, digiliblt.uniupo.it | Not read yet | Late Latin prose |

| Source | Licence | What it would bring |
|---|---|---|
| SCTA, `scta/scta-corpus` 2026.10 | CC BY-NC-SA 4.0 | 391 texts, 1.4 GB. The LombardPress Reader lists 341 works on 2026-12-24: 214 marked download:true (205 in the 2026.10 HF corpus, 9 more from the API) and 127 download:false, left out. Implemented as the separate downloadable `scta` collection with 213 works (snapshot in `tool/scta_works.json`), fetched from the SCTA corpus API; Summa Halensis is held back until its older CC BY-NC-ND 3.0 notice is settled against the corpus CC BY-NC-SA 4.0 notice. Never bundled in the app binary |
| Bonaventure | Public domain (cleared items below) | Cleared and aggregated from Archive.org: Quaracchi *Opera omnia* vols I–X in 11 files (1882–1902); *Tria opuscula* (1911); *Opuscula duo* (1861, ed. Karl Joseph von Hefele 1809–1893); French Berthaumier *Œuvres spirituelles* vols 1–3 and 5–6 (Louis Berthaumier 1819–1870); German *Der Lebensbaum* 1888 (anonymous), *Geistesübungen* 1903 (Thomas Villanova Gerster 1869–1940), *Betrachtungen* 1896 (Johann Jakob Hansen 1840–1924; Pseudo-Bonaventure); English *Psalter* 1852 (John Cumming 1807–1881; traditional attribution) and *Life of Christ* 1881 (W. H. Hutchings 1835–1912; Pseudo-Bonaventure). Held back: *Seraphische Theologie* 1854 (Alix death dates unknown); *Holiness of Life* 1928 (editor Fr. Wilfrid b. 1877, death unknown); *Life of Saint Francis* 1904 (Emma Gurney Salter d. 1967, EU/UK copyright to 2038); *Mirrour* 1908 (ed. Lawrence F. Powell d. 1975, EU/UK editorial copyright to 2046); *Mystisches Leben* 1869 (derivative paraphrase). Exposed as the `bonaventure` collection: 24 works including SCTA’s Sentences commentary |
| Nicholas of Cusa, *Haec accurata recognitio trium voluminum operum* (Paris 1514) | Public domain | First collected edition, 3 volumes in 2, edited by Jacques Lefèvre d’Étaples, printed by Josse Badius Ascensius. Author died 1464; editor died c. 1536; printer died 1535; published 1514. The McGill University Library copy (630 scans) on Archive.org, raw OCR, has volumes 1 (leaves 1 to 221) and 3 (1 to 76), but not 2; the Seville copy (`ARes38417`) has volume 3 and the second part of volume 2 (letters, mathematics), whose text recognition is too poor to use. The *Excitationes* are in neither. Contains *De docta ignorantia*, *Apologia*, *De coniecturis*, *De filiatione Dei*, *De genesi*, *Idiota*, *De visione Dei*, *De pace fidei*, *Cribratio Alchoran*, *De ludo globi*, *Compendium*, *Dialogus de possest*, *De beryllo*, *De dato patris luminum*, *De quaerendo Deum*, *De venatione sapientiae*, *De apice theoriae* and *De concordantia catholica*. Added to `cstr/crispfolio-sources` (38 files) and the `public-domain` collection |
| Bibliothek der Kirchenväter, bkv.unifr.ch | No formal licence; the site says the texts are no longer under copyright and may be used freely with a source note | Per-item audit in `tool/hf_clearance.json`. On 2026-12-27: 197 cleared and mirrored BKV texts in `public-domain`, including the 2026-12-27 batch of 195 newly converted EPUBs: German translations of Alexander of Alexandria, Ambrose (Schulte 1833–1891; Niederhuber 1870–1932), Aristides (Julius 1867–1940), Arnobius (Besnard 1796–1854), Athanasius (1836/37 SWKV; Fisch 1875), Armenian Fathers (Weber 1866–1929), Oden Salomos (Flemming 1859–1914; Harnack 1851–1930), Augustine (Hoffmann 1883–1929), plus the 1860s–70s French *Oeuvres complètes de Saint Augustin* (Raulx edition, with 19th-century translators) and the earlier Benedict (Bihlmeyer 1876–1931, 1914) and Jacobus de Voragine (Roze 1810–1899, 1902). Held back pending (59 EPUBs): Athanasius BKV 1st series bands 13 and 31 (Anton Stegmann 1885–1974; Hans Mertel death unknown), Augustine BKV band 49 and Enchiridion (Sigisbert Mitterer 1891–1968), Basilius BKV bands 46–47 (Stegmann 1974), Athenagoras and the Aristides introduction (P. Anselm Eberhard, death unverified), the modern Thomas Gospel working translation (no publication year), German Cyprian translations by Julius Baer (death unverified), and 1930s–1940s volumes still in US copyright (Augustine De Trinitate 1935, Clemens von Alexandrien 1934–1938, Boethius 1932, Benedict 1947). Cleared but not yet mirrored: German Aquinas *Summa* (tr. Ceslaus Maria Schneider 1840–1908, 1886–92) and Latin Leonine *Summa* (1888), because BKV serves these only as division HTML. Also held back: German John of Damascus 1923 (tr. Dionys Steinhofer, death unknown); German Boethius 1932 (tr. Eberhard Gothein 1853–1923; US copyright until 2028). The site statement is not a per-file licence; keep the BKV attribution |
| Project Gutenberg | US public domain; the Project Gutenberg licence and trademark apply to their files | Cleared and mirrored: Aquinas English *Summa theologica* parts I, I-II, II-II and III (Fathers of the English Dominican Province, corporate/anonymous, 1911–25); Boethius (Stewart/Rand 1918; James 1897; Chaucer/Morris 1868); Bernard, *Life of St Malachy* (Lawlor 1860–1938, 1920); à Kempis (Benham 1831–1910; Challoner 1691–1781; Lamennais 1782–1854, 1859 edition); Julian of Norwich (Warrack 1855–1932, 1901). PG e-texts are kept verbatim with their PG licence; PG 21152 (*On Loving God*) is audio only. These are exposed in the `public-domain` collection |

### Persian Digital Library

The Roshan Institute of the University of Maryland made this TEI in 2015 and 2016 from the texts of Ganjoor, "with permission", and
its README puts it under CC BY-SA 4.0. Neither says which printed editions the texts follow, and the app says so with each work.

- **Two files of one work.** 58 of the works are there twice: with punctuation and signs such as `ۀ`, and without. We take the first.
- **Left out**: Shahriar, Rahi Moʿayyeri and Khalili, who died in 1988, 1968 and 1987. Attar's *Conference of the Birds*,
  Khayyam and the divans of Saadi, Jabali and Kesayi have a folder there, but no text. Attar, Khayyam and Saadi come [from Ganjoor](#persian-classics-from-ganjoor).
- **Only the verses of the *Golestan*** are in its file, so it is called that. Amir Khusrow's masnavis are the selections that Ganjoor
  had. The titles of single poems and sections are not in the files.
- **Order.** The three prose works have their sections in the order of the alphabet (1, 10, 11, 2), and *Kalileh va Demneh* its
  chapters too. We put them right. Two sections of the *Safarnameh* are there twice, and come once.
- **Places.** Chapters have codes such as `15sohrab` in the files, and kinds of poems `Gh` or `Tj`. The titles and numbers of
  Ganjoor stand for them here: `ghazal.22.3` is the third couplet of ghazal 22. Where a divan has two groups of ghazals, the second is
  `ghazal-g2`. The *Masnavi* is cited by book and couplet, as in `masnavi-1`: its first book has 4,013 couplets in both,
  so they stand side by side.

### Persian Classics from Ganjoor

[Ganjoor](https://ganjoor.net) publishes its data as a repository under CC BY-NC-SA 4.0. `tool/ganjoor_tei.py` makes one TEI file for each of 55 works
that the Persian Digital Library lacks; `tool/ganjoor_works.json` lists them.

- **Terms.** Not for commercial use. Builds for Apple's App Store leave them out, like everything under share-alike terms.
- **Which edition.** Ganjoor seldom says. It names who gave it each text, mostly the free library *Wikidorj* and an online library of Sufism, and
  the file says so.
- **Places** are chapter, section and passage as Ganjoor divides the works: `1.2.3` in the *Golestan* is the third paragraph or couplet of the second tale in
  chapter 1. In Meybodi's commentary the first number is the sura. Divans count the poems within their kind: `ghazal.22.3`.
- **The *Golestan* is there twice**, whole and, in the other collection, only its verses. Their numbers mean different things, so the two do not stand beside each other.
- **Left out**: the summaries and tags that programs of Ganjoor made, lists of chapters, and works named after the modern scholar who edited or chose the
  poems, such as Khayyam's quatrains by Mirafzali.

### Persian Poets in English and German

`tool/persian_tei.py` makes TEI of thirteen translations, six of which volunteers transcribed for Project Gutenberg;
`tool/persian_translations_works.json` says which couplet renders which Persian one, or names the table that does.

- **Terms.** James William Redhouse died in 1892, Gertrude Bell in 1926, Reynold Nicholson in 1945, James Ross in 1831, Edward Whinfield in 1922, Edward FitzGerald in 1883 and Claud Field in 1941; the books are from 1881, 1897, 1920, 1823, 1883, 1898 and 1910, and FitzGerald's *Rubaiyat* in its last form from 1879. Joseph von Hammer-Purgstall died in 1856, Henry Wilberforce Clarke in 1905, Friedrich Rückert in 1866 and Wilhelm Pertsch, who edited his *Bostan*, in 1899. We take the text
  without the licence and the name of Project Gutenberg, as that licence allows for texts in the public domain.
- **Rumi, *Masnavi*, book 1 (Redhouse).** 4,111 rhymed couplets for 4,013 Persian ones. A program compared them by a list of words and by
  the beginnings of the stories. We then read all 84 places where the counts drift apart, and those where a neighbour
  seemed to fit better. What Redhouse has beyond a Persian couplet stands with the one before; for
  nine Persian couplets he has none of his own. Now and then he changes the order of two couplets, and the numbers follow the English order.
- **Rumi, *Masnavi*, selections from all six books (Whinfield).** 6,900 verses with 3,289 numbered entries for 3,288 distinct Persian couplets. Two entries share the reference `3.188`.
  Between them he tells in prose what happens (`1.s1`, `1.s2` and so on, 126 pieces). Somebody typed the edition of 1898 for the Internet Archive. We compared every word with
  a scan of the printed book and restored its spelling of 74 words and, in 185 places,
  its wording, headings and marks of notes ([list](../tool/whinfield_masnavi.json)). A language model (LaBSE) proposed the couplets, in the order of the text; each of the 181 sections
  was then looked for on its own in the whole book, and we read all sections that were found elsewhere, had low values or skipped couplets.
  Of 60 verses drawn at random 59 have the right couplet, one the next. What the Persian text lacks stands with the couplet before; a motto in book 1
  and the conclusion by Rumi's son in book 6 are `1.w1` and `6.w1`.
- **Iqbal, *Secrets of the Self* (Nicholson).** Line by line. The prologue is section 2 of the Persian text, whose section 1 is a motto from Rumi. 18 couplets
  on time (19.26 to 19.43) are not in the edition of 1920.
- **Hafez, the whole Divan (Clarke, Hammer-Purgstall).** Clarke's literal English of 1891 and the first German Divan, of 1812, the one that Goethe read, were transcribed
  at Leipzig for the [Perseus Digital Library](https://github.com/PerseusDL/canonical-farsiLit) (Maryam Foradi and Saeed Majidi, CC BY-SA 3.0 US). There each poem has the number
  of a Persian one, but the verses are counted in the order of each book, and 219 of Hammer's 498 poems have the number of another poem. So we looked for all of them again
  with a language model (LaBSE): for the poems, among those with the same rhyme letter, once by the Persian and once by Clarke's English, which agreed for 481; then for the verses within the poems.
  We read the poems where the two ways disagreed and all verses with low values. 4,158 of Clarke's 4,625 verses and 3,884 of Hammer's 4,233 have the number of one of
  the 4,192 Persian couplets; of 40 drawn at random from each, all were right, one of them only in half. What Qazvini and Ghani's text lacks is called `w1` and so on, also 13 poems of Hammer and one of Clarke.
  Verses that have moved to another poem stand there, as 354.8. The poems keep the order of the books. We corrected some 200 misread places
  ([Clarke](../tool/clarke_hafez.json), [Hammer](../tool/hammer_hafez.json)) and left out a poem that was there twice. Clarke's notes are not in the transcription.
- **Hafez independent print witnesses (Tier A raw OCR, not an aligned edition).** The two Clarke 1891 Toronto volumes, Internet Archive `thedivan01hafiuoft` and `thedivan02hafiuoft`, report `NOT_IN_COPYRIGHT` (US); Clarke died 1905. Both exact raw OCR files were acquired independently of Perseus and matched the provider SHA-1 and our SHA-256. The [source audit](../tool/hafez_independent_ocr.json) records the digests and held German sources. No Perseus data or its passage links may be reused to produce a public-domain reading. The English OCR is unproofread, includes the historical notes, and is not an authoritative or verse-aligned text. The German PDM Naples volume has severe Fraktur OCR errors and incomplete coverage; the two BSB copies declare NoC-NC, and HAAB displays In Copyright. Do not recast these as a Tier A full e-text. The free publisher `tool/publish_hafez_ocr.py` published both witnesses and the audit at [HF revision ae862780](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/ae8627801277c4f4b55cc5edad6aaea3f4c880cc). Independent readback matched the exact audit and both SHA-256 digests, and the two volume-specific reader variants are pinned to that revision.
- **Hafez (Bell).** 43 poems, 39 of them beside their ghazal. She translates freely, so the couplets are found by their sense when the app divides a poem.
  Four are not in our Persian text, or we did not recognise them: they are called `poem.10`, `poem.27`, `poem.36` and `poem.41`.
- **Saadi, *Golestan* (Ross).** 230 of the 290 tales and maxims; the edition of 1900 leaves out the others and Saadi's preface. In chapters
  1, 4 and 6 its numbers are those of our text; in the others they drift, so we read the beginnings of all tales in both languages. Two tales that Ganjoor lacks are `2.28b` and `3.4b`.
- **Saadi, *Bustan* (Clarke).** Clarke's literal prose of 1879, a line for each half-verse. Nobody had typed it, so three readings of two scans in the Internet Archive
  ([Toronto](https://archive.org/details/bstnbyshaikh00sadiuoft), [Digital Library of India](https://archive.org/details/in.ernet.dli.2015.110309)) were compared: for each word the majority
  counts, and what no dictionary knows was read again, some of it in the image of the page. A wrong word may still stand here and there; the
  [table](https://huggingface.co/datasets/cstr/crispfolio-sources/blob/main/persian/sources/bustan-clarke.tsv) names the page for each couplet, so that it can be corrected.
  Clarke follows Graf's edition of 1858, in nearly the same order as our text. A language model (LaBSE) proposed the couplets and we read the weakest pairs: 3,979 of his 4,092 have the number of
  one of the 4,015 Persian couplets, and all of 60 drawn at random were right. The other 113 are called `w1` and so on. He left out some couplets that he found indecent. His footnotes and the accents on names are not there.
- **Saadi, *Bostan* (Rückert).** Friedrich Rückert's German alexandrines, printed from his papers in 1882. Nobody had typed them, so we read the
  [scan](https://archive.org/details/bostanausdempers00sadiuoft) in Fraktur three times, with two models for the letters and two ways to cut the page. Where the readings differ or no dictionary knows
  a word we looked again, often in the image. The verse helped: each line has twelve or thirteen syllables and each couplet rhymes, which showed eight lost or broken words
  that no dictionary could have found. The [table](https://huggingface.co/datasets/cstr/crispfolio-sources/blob/main/persian/sources/bostan-rueckert.tsv) names the page for each couplet.
  Rückert's editor says that he used the first printed text, Harington's of Calcutta. A language model proposed the couplets, with Clarke's English as a bridge, and we read the weakest
  pairs: 3,664 of the 3,895 have the number of a Persian couplet, and all of 60 drawn at random were right. The other 231 are called `w1` and so on, among them whole tales.
  For 351 Persian couplets he has none, among them the praise of the Prophet and three tales in chapter 7. The notes are left out.
- **Khayyam, *Quatrains* (Whinfield).** Whinfield translated 500 quatrains from several manuscripts and editions, Ganjoor has the 178 of the selection of Forughi and Ghani. A language model (LaBSE) proposed
  the most similar ones, with the prose of Nicolas as a bridge, and we read every pair: 109 are the same quatrain and have its number; the other 391 follow as `w1` and
  so on, with Whinfield's own numbers. Those that only begin alike or say something similar were not joined.
- **Khayyam, *Rubaiyat* (FitzGerald).** He made one poem of what he found in Khayyam, so the stanzas keep his order. Edward Heron-Allen's analysis names the Persian
  sources of each stanza, with the numbers of Whinfield, which lead from 45 stanzas to our text. We read them: 41 have the number of a Persian quatrain, the others are
  `f1`, `f2` and so on. Where he names several, or a stanza has more of another quatrain, we took the closest.
- **Attar, *Bird-Parliament* (FitzGerald).** FitzGerald retold the *Manteq al-Teyr* in 1,438 verses, printed after his death in 1889. Nobody had typed them, so we took the text that
  programs had read from two printings, [1889](https://archive.org/details/lettersliteraryr02fitziala) and [1903](https://archive.org/details/lettersliteraryr0007unse), and
  compared them word by word; the first decides. He left out most of the 189 tales, moved others and wrote transitions of his own. We divided his poem into 114 passages and
  gave each the number of the Persian tale (`7.2`) or couplets (`19.2.38-47`) that it retells; three have no counterpart and are `w1` to `w3`. So 1,198 of the 4,697 couplets have his
  English beside them. The passages stand in his order, and this [table](https://huggingface.co/datasets/cstr/crispfolio-sources/blob/main/persian/sources/bird-parliament-fitzgerald.tsv) names the page of
  each verse. His notes are there, but for the long Latin quotation from Tholuck in the one on the valleys. The assignments are ours, and in the bird's sermon on the vanities of the world, which gathers images from many tales, others could be defended.
- **Ghazali, *The Alchemy of Happiness* (Field).** Claud Field's book of 1910 is an abridgement of 23,000 words, made from a Hindustani version of the *Kimiya-ye Saʿadat*. We took the
  text that programs had read from three scans of the printed book ([this one](https://archive.org/details/alchemyofhappine00algh) decides) and a modern typed one, and compared the four word by word.
  The copy that the volunteers of Wikisource typed, without the introduction, served as a last check: it differed in 20 places, and one of these was a word that we had lost.
  Field divides his text otherwise than the Persian editions, so we cut his 158 paragraphs where the Persian paragraph changes: 261 passages, each with the number of the paragraph
  (`rokn.2.67.8`) or paragraphs (`onvan.1.8.1-5`) that it renders or sums up. They cover 439 of the 3,355 paragraphs: most of the four preliminary chapters, and from the pillars the chapters on
  music, marriage, self-examination and the love of God. We set the places by reading, a language model pointed out doubtful ones, and we read these again; all of 45 drawn at random were right. Where he condenses several pages, the
  limits of a passage could be set otherwise. The passages stand in his order, his 25 footnotes in the text, and this
  [table](https://huggingface.co/datasets/cstr/crispfolio-sources/blob/main/persian/sources/alchemy-of-happiness-field.tsv) names the page of each.
- **Left out**: the prefaces, and the anecdotes from Eflaki that Redhouse put before the poem. The notes of the translators are there.

### Church Fathers in English

The three series that Alexander Roberts, James Donaldson, Philip Schaff, Henry Wace and others edited from 1867 to 1900 are in the public domain, and each of
the ThML files of the [Christian Classics Ethereal Library](https://ccel.org/fathers) (CCEL) says so. `tool/fathers_tei.py` makes one TEI file
for each work out of them; `tool/fathers_works.json` says which divisions of which volume it takes.

- **Terms.** The CCEL asks those who publish its editions again, or use them for money, to write to it first. We take only the old text, not its
  introductions or design, name it with each work, and link to it.
- **Left out**: the introductions, elucidations, essays, tables and indexes of the editors, which the program lists with their length (`--report`), and
  those letters of Jerome of which the volume gives only a summary. Footnotes are kept. Volumes 1 to 4 and 14 of the second
  post-Nicene series are in the catalogue as whole volumes ([church history and councils](CHURCH_SOURCES.md)); volume 10 of the first series is only an index.
- **Places** are those of the Latin or Greek, so that both stand side by side. Where the translators count otherwise, `fathers_works.json` has
  the difference: Augustine on the Psalms follows Migne's sections, found by the verses that both quote; Hippolytus the chapters of the Greek;
  Augustine's shorter works have the chapters of the Maurists beside the sections. We compared the lengths of the passages with those of 497 texts in the
  catalogue, and beginnings where they disagreed. Some numbers of Cyprian's letters, Leo's letters and Irenaeus follow another edition than
  ours, and stay as printed.
- `p1`, `p2` are paragraphs of long chapters without sections. The program counts them, and nobody cites them.
- **277 works have a Greek, Latin or Syriac original in the catalogue** and stand beside it. The others have none there, or are collections of
  fragments of many authors.

### Early Christian and Jewish Writings in English

[SermonIndex](https://sermonindex.net) publishes 117 volumes of early Christian writings as EPUB, with a note on where each text comes from and under which terms.
Of what Schaff's volumes do not have, `tool/early_tei.py` makes a TEI file for each of 127 works; `tool/early_works.json` says from which volume and how its
passages are numbered.

- **Terms.** Books printed from 1711 to 1928, public domain in the United States by date, and Easton's *Apostolic Tradition* of 1934, which Project Gutenberg
  has as public domain there. Eleven translations are from after 2000, by Roger Pearse, Andrew Eastbourne, Mark DelCogliano and one without a name. The volumes say of
  each that it was given to the public domain.
- **How exact.** Three in five were read from the printed pages by a program, and nobody has compared them with the pages again. So a letter or the number of a verse
  can be wrong or missing, and the notes of the collection tell the reader so. The others come from Roger Pearse's collection (46), Project Gutenberg (4) and the Christian Classics Ethereal Library (1).
- **Places** are the chapters and verses of the print, where the program found them in an unbroken order; otherwise `p1`, `p2` count the paragraphs. A
  passage of more than 600 words is divided at its paragraphs: 38, 38b, 38c.
- **Left out**: introductions and notes of the editors; books where text and notes could not be told apart, as in James's fragments of gospels and
  acts, Morris's rhythms of Ephrem and the *Cave of Treasures*; and what is in the catalogue already.
- **23 works have an original or another translation in the catalogue** and stand beside it, among them Enoch, the *Odes of Solomon* in Syriac, Gildas, Bede and Patrick.

### Ancient and Medieval Works in English (Wikisource)

`tool/wikisource_tei.py` makes a TEI file for each of 121 works from the wikitext of en.wikisource.org and the scanned pages it includes;
`tool/wikisource_works.json` says from which pages and how its passages are numbered.

- **Terms.** Only translators who are known to have died before 1956, so that the texts are in the public domain in Europe as well as in the United States.
  Left out for that reason: the *Sixth Ennead* in MacKenna's Plotinus, translated with B. S. Page (died 1993), Mozley's Statius (1928), Jamil-ur-Rehman's
  Averroes (1921) and Cardew's *Eclogues* (1908), the years of whose deaths we did not find.
  Procopius waits until 2027, because H. B. Dewing died in 1956. The Aristophanes of 1912 names no translator, only the Athenian Society that printed it.
- **How exact.** The volunteers of Wikisource compared 83 works with the printed pages, but of Chinnock's *Anabasis* only half. 38 stand there wholly or in part without scans:
  nine comedies of Aristophanes, most of the *Heimskringla*, Julian, Dionysius the Areopagite, Williams's *Aeneid*, Longus, most of Proclus, Sallustius, Demophilus, Geoffrey and Nennius. The notes of the collection tell the reader so.
- **Megasthenes.** McCrindle counts the fragments as Schwanbeck did, the Greek of Müller has its own numbers. Each fragment names the ancient author who quotes it, and so all 55 Greek passages but one, `7~2`,
  have their English: `18` is Schwanbeck's XX. Fragments that Müller does not have keep Schwanbeck's number, `S57`, and a letter where the print has one, `S15B`. Where McCrindle only refers to his
  *Indica* of Arrian, the sentences are taken from there; the heading tells both numbers and the author.
- **Misprints of the transcriptions.** A program compared the words of all works with each other. Whatever stands in one place only and is one letter from a common word was read,
  and `tool/wikisource_corrections.json` mends some 500 certain mistakes: *withoat*, *peopie*, *there- fore*, a long s read as f. More than a hundred of them stood in Geoffrey of Monmouth, whose text has
  no scans. Old spellings and doubtful words are as they were. We did not look at the printed pages for them; the converter stops when a correction no longer finds its words.
- **Places** are those of the originals where the print has them: Plotinus, Iamblichus, Arrian and Sallustius by chapters, Juvenal, Persius,
  Seneca, Sophocles, Euripides and Swanwick's Aeschylus by lines of the originals, every tenth, the *Gesta Romanorum* by tales. Where the translation counts chapters and the original sections, they are `c1`, `c2`; otherwise `p1`, `p2`
  count the paragraphs. A program compared 74 of these texts with originals of the catalogue, to see that equal numbers mean the same text.
- **Left out**: introductions, summaries and notes of the editors; works that Wikisource has only in part, and of Way's Euripides the *Ion*, the *Suppliants* and *Hippolytus*.

### English Translations Printed before 1701

`tool/early_english_tei.py` makes a TEI file for each of 319 works, 19.3 million words, from the books of the [Early English Books Online Text Creation Partnership](https://textcreationpartnership.org);
[`tool/early_english_works.json`](../tool/early_english_works.json) says from which book and how its passages are numbered.

- **Terms.** CC0 1.0, as the header of each file says.
- **How exact.** Two people typed each book from pictures of the print, and what they could not read is marked: `•` for a letter, `[…]` for a word or more. We do not guess these places.
  Most books have fewer than five in a thousand words; Saltonstall's *Ex Ponto* has 40, Twyne's Dionysius 23, Warr's *Declamations* 19, the *Morals of Confucius* 15, Le Grys's Velleius 14 and Speed's Valerius Maximus 13;
  of the second batch Chaucer's Boethius 33, Heywood's *Ars* 21, Burnaby's Petronius 19 and Sandys's Ovid 17. Of the books of later times Innocent III's *Mirror of Man's Life* has 35 and More's *Utopia* 26.
  In Holland's *Domitian* eleven places in a thousand words lack a word or more.
- **Spelling** is that of the print. Only the long s, `vv` for w, large first letters and the strokes for n and m are written out, where the words of all the books leave one reading.
- **Places** are those of the originals where the print has them. A program compared the names in each chapter with those in the originals of the catalogue. So Martial, *De viris illustribus*,
  *Tristia* 1 and *Ex Ponto* 1 have the numbers in use today and not those of the old editions, and the *Heroides* those of Ovid's poems although the print has another order (`2b` and `7b` are second versions).
  Where the translation counts chapters and the original is cited otherwise, they are `c1`, `c2`; Florus' four old books are `b1` to `b4`, because editions of today have two. `p1`, `p2` count paragraphs or groups of verses.
  Holland's Suetonius numbers only some of its paragraphs; the others got their chapters by comparing names and lengths with the Latin, and all numbers that he prints agreed, but in *Vespasian* and *Titus*, where
  he is one behind from some place on. Hanmer's Eusebius joins some chapters and splits others; it has the numbers in use today, and the *Martyrs of Palestine*, which he prints within book 8, are `8.m1` to `8.m11`.
  Tasso and Ariosto have the numbers of the stanzas in the English, which Harington did not keep as the Italian has them. *Don Quixote* counts its chapters through the first part, `1.1` to `1.52`, as editions of today do.
  Caxton's *Golden Legend* counts its legends, `c1` to `c252`.
- **Not whole**: Diodorus has books 1–5 and 11–20, all that survive whole, and the fragments that were known in 1700; the *Thebaid* books 1–5; Philostratus books 1–2; Martial a choice of 588 poems; Theodoret extracts; Polybius books 1–5 and extracts; Surrey's *Aeneid* books 2 and 4; Trevisa's Higden from chapter 5 of book 1. Barksdale's Grotius and Langley's Polydore Vergil are shortened by their translators.
- **Left out**: prefaces, summaries, marginal notes and indexes of the translators; Killigrew's own poems behind his Martial; Ross's continuation of Silius; Douglas's prologues to the books of the *Aeneid*;
  of North's Plutarch the lives of Hannibal and Scipio, which are not Plutarch's.
- **Not taken**: Healey's *City of God* (18 places in a thousand words lack a word or more) and Chapman's *Hero and Leander* (one word in sixteen is damaged); of Holland's *Moralia* the *Sayings of Kings*,
  whose pages are missing in the typed copy.

### Ancient and Medieval Works in French (Wikisource)

`python3 tool/wikisource_tei.py --french` does the same with fr.wikisource.org, whose templates `tool/wikisource_french.py` knows;
[`tool/wikisource_french_works.json`](../tool/wikisource_french_works.json) lists the 234 works, 6 million words.
[`tool/wikisource_manuscripts.py`](../tool/wikisource_manuscripts.py) makes TEI editions of proofread Wikisource manuscripts from
[`tool/wikisource_manuscripts_works.json`](../tool/wikisource_manuscripts_works.json); it checks page quality, expands manuscript templates
and supports chaptered prose, continuous verse with folio references, page-by-page prose and gallery lists. It has built:

- **Marguerite Porete**, *Mirouer des simples ames anienties* (Chantilly, Musée Condé, Ms 157): table of contents, opening poem,
  Prologue and 138 chapters, closing poem. Porete died in 1310; the manuscript is of the 15th century.
- **Marguerite de Navarre**, *La Coche* (Chantilly, Musée Condé, Ms 522, 1542): the 1,402-line love-debate poem, in 88 sections
  referenced by manuscript folio (2r–45v). Marguerite de Navarre died in 1549; the manuscript is dated 1542.
- **Anonymous**, *Le Livre des esperitz* (Cambridge, Trinity College, MS O.8.29, mid-15th century): eight page sections p1–p8
  of the French grimoire; one page is proofread and seven are validated on Wikisource.
- **Turold**, *La Chanson de Roland* (Oxford, Bodleian Library, MS Digby 23, part 2, 12th century): 143 folio sections (1r–72r),
  29,000 words, with laisse and every-fifth-line milestones. Wikisource proofreading is mixed: 65 pages level 3 and 78 level 1.
- **Anonymous** (attributed to Louise-Anne de Bourbon-Condé), *La Grivoise du temps ou la Charoloise* (manuscript dated 1747,
  Châteauroux): 610 page sections, 69,500 words, Wikisource level 3 throughout.
- **Villard de Honnecourt**, *Carnet — liste des planches* (Paris, BnF fr. 19093, 13th century): 66 modern editorial plate
  captions from the Wikisource gallery. This is a finding aid only; the drawings and Old French captions are not transcribed.
- **Anonymous**, *Vitae sanctorum* (Clermont-Ferrand, MS 149, 12th–15th century): partial Latin transcription of pages 9–19
  (11 pages, 2,265 words) from Latin Wikisource; the rest of the manuscript is untranscribed.
- **Anonymous** (attributed to Jehan Lamy), *Le langaige du Bresil* (Paris, BnF fr. 24269, fol. 53r–54r, c. 1540):
  3 folio sections, 322 words, a French-Tupi vocabulary proofread on French Wikisource.

All are public domain in the US and EU/UK. `tool/porete_tei.py` remains as a wrapper for the Porete work.

- **What is there.** Cousin's Plato (25 dialogues), Talbot's Xenophon, Aristophanes and Lucian, Pierron's *Lives* of Plutarch and *Metaphysics*, Ruelle's *Rhetoric* and *Poetics*, Larcher's Herodotus,
  Leconte de Lisle's Homer, Aeschylus, Hesiod, Theocritus and Horace, Artaud's Sophocles and Euripides, Bouillet's Plotinus, Daremberg's Galen, Burnouf's Tacitus, Virgil and Ovid of Nisard's collection,
  Lefèvre's Lucretius, Savary's Qur'an, Defrémery and Sanguinetti's Ibn Battuta beside the Arabic, Guizot's Gregory of Tours, Langlois's *Rigveda*, Senart's *Bhagavadgītā*, Julien's Laozi, the *Edda* and the *Nibelungenlied*.
- **Terms.** Printed before 1931, by translators who died before 1956. Who of the four translators named in Nisard's Ovid did which book, and who translated two of the speeches of Cicero, the prints of 1850 do not say.
- **How exact.** Only works whose pages the volunteers compared with the print. Not taken for that reason: most of Genoud's Tertullian, Gréard's Abelard, the last two books of Couat's Marcus Aurelius, de Sacy's Pliny, which has only the first books.
- **Places** are those of the originals where the print has them: Stephanus' pages for eleven dialogues of Plato, chapters for Herodotus, Tacitus, Aristotle, Plotinus, Marcus Aurelius and Lucian, verses for the Qur'an, every
  tenth line for the *Aeneid*. The others are divided at their paragraphs and stand beside the original by their sentences. A program compared 145 with originals of the catalogue.
- **The Qur'an** counts its verses as Savary did, in some suras a few more or fewer than the edition of Cairo.
- **Left out**: introductions, summaries of the plays and notes.

### Ancient and Medieval Works in German (Wikisource)

`python3 tool/wikisource_tei.py --german` does the same with de.wikisource.org, whose templates and pages `tool/wikisource_german.py` knows;
[`tool/wikisource_german_works.json`](../tool/wikisource_german_works.json) lists the 111 works, 786,000 words.

- **What is there.** All of Lucian, with the doubtful works, by August Friedrich Pauly (1827–1832); Dante's *Divine Comedy* by Karl Streckfuß, his *Monarchia* and *De vulgari eloquentia* by Karl Ludwig
  Kannegießer, the *Vita nuova* by Karl Förster, eleven letters and the *Quaestio de aqua et terra*; both Eddas by Karl Simrock; Einhard's *Life of Charlemagne* by Otto Abel; eight
  *Demonstrations* of Aphrahat, nine pieces of Isaac of Nineveh and six of Rabbula by Gustav Bickell; Schiller's stanzas after *Aeneid* 2 and 4, his *Iphigenia in Aulis* and part of the *Phoenician Women*.
- **Terms.** Printed 1789–1922. The last of the translators died in 1931.
- **How exact.** The volunteers compared the texts with the prints. Einhard has no scan there; its text still has a few misread letters.
- **Places.** Lucian has the chapters of the Greek, compared by a program: in 53 of the 68 works that the catalogue has in Greek too, each number is there. The dialogues of the dead, the gods, the sea gods and the courtesans go by the older
  order, that of `grc2`. In the prints of *Hermotimus* 26–46, some chapters begin a few sentences earlier or later. The *Comedy* goes by canto and every twelfth line, *Monarchia* by the
  chapters of the Latin, the Eddas by songs and stanzas; Schiller's stanzas are `s1`, `s2`.
- **Left out**: introductions and notes; Schlegel's Dante, which has summaries between its verses; the *Heliand*, whose translator Wikisource does not name.

### German Philosophy and Theology (Deutsches Textarchiv)

`tool/german_thought.py` takes 217 volumes and Luther's New Testament of September 1522 from the archive's file of all texts, 19.6 million words;
[`tool/german_thought_works.json`](../tool/german_thought_works.json) says which, with the licence and the SHA-256 of each.

- **Terms.** Each file's header names its licence, and the tool refuses any but CC0, CC BY and CC BY-SA. About 1,560 files of the archive are not for commercial use and were left alone.
- **How exact.** The archive copied the prints letter by letter, most of them by two people. Spelling, `ſ`, `uͤ` and the printers' errors stay. A search for `geporn` finds `gepoꝛn`.
- **Places** are the pages of the print and the paragraphs that begin on them. Where the number of a page is misprinted, the right one that the archive gives counts.
  Some prints number their pages anew in each part, and then a page is there more than once.
- **Verses of 1522.** The print has none. The archive marks where each begins; 13 places that it leaves out and 3 wrong numbers are set right in `tool/september_testament.py`.
  Luke 17:36, Mark 11:26 and Revelation 21:26 are not in the print.
- **Formulas** in TeX become a line of text, as `m/(c + v)`. The archive left 158 formulas empty in eight volumes, 79 of them in the three volumes of *Das Kapital*. They are marked as gaps, and the app says so.
- **Notes in the margin** that stand within a word of the text come before the word.
- **Left out**: works that are in the Edition Deutscher Idealismus; Mach's *Mechanik* and Herbart's *Psychologie als Wissenschaft*, which lack hundreds of formulas; prints with many gaps;
  pamphlets whose author is in doubt; funeral sermons; sets with missing volumes.

### French Philosophy and Theology (Wikisource)

`tool/french_thought.py` makes TEI of 254 scanned volumes from the [dump](https://dumps.wikimedia.org) of French Wikisource of 1 December 2026: 18.7 million words, and the notes besides.
[`tool/french_thought_works.json`](../tool/french_thought_works.json) says which, with the name of the scan, the pages left out and the SHA-256 of each. Test: `python3 tool/test_french_thought.py`.

- **Terms.** Authors, translators and editors died by 1955, most of them by 1925, and the latest prints are from 1929. A volume whose translator could not be dated was left out, such as Lasvignes' Stirner, Remy's Marx of 1900
  and Tremesaygues' Kant. The preface to Ménard's *Rêveries* and Boulenger's study of Francis de Sales were left out for the same reason, but not the texts.
- **How exact.** The volunteers compared the pages with the scans; nine pages are not compared yet. The spelling is that of the prints, `ſ` included, and what the volunteers marked as a misprint is set right as they propose.
  A comparison of every page found no lost text. Left out are running heads, pictures, a musical example, the tables of contents, and what the scanner read of covers and booksellers' lists.
- **Places** are the pages of the print and the paragraphs that begin on them. The numbers come from the running heads; where several are misprinted, as 335 for 435, the right ones count. Some prints number their pages anew in each part.
- **Notes** of the authors, translators and old editors are at their words, also those that go on under the next page. 31 pieces of notes begin on a page that is not there or has no sign for them; they stand as notes of their own.
- **Facing pages.** Of Spinoza's *Éthique* and Tertullian's *Prescription* only the French pages are here; the Latin of both is in `latin-library`. Kant's antinomies stand in two columns, as printed.
- **Not complete:** Diderot (volumes 2 and 4), Descartes (1 and 5), Hume (without 2), Bacon (1 and 15), Leibniz (1), Genoude's *Pères de l'Église* (without 4), Ozanam (without 3), Montaigne (books 2 and 3 of the Bordeaux copy).
  Volumes with more than three missing pages in a row were left out, with four exceptions.
- **Not taken:** the *Manuel d'Épictète* of 1875, which `wikisource-french` has already.

### Italian Philosophy and Theology (Wikisource)

`tool/italian_thought.py` makes TEI of 159 scanned volumes from the [dump](https://dumps.wikimedia.org) of Italian Wikisource of 1 December 2026: 8.7 million words, and 17,000 notes besides.
[`tool/italian_thought_works.json`](../tool/italian_thought_works.json) says which, with the name of the scan, the pages left out and the SHA-256 of each. Test: `python3 tool/test_italian_thought.py`.

- **Terms.** Authors and translators died by 1955, most of them long before, and the latest print is from 1930. Left out because nobody could date the translator: *Zarathustra* of 1915 (Renato Giani) and Mill's *Libertà* of 1911
  (Arnaldo Agnelli). Three translations name nobody or only initials: Nietzsche's *Contro Wagner* (1914), *L'Anticristo* (1917, P. C.) and *Il crepuscolo degli idoli* (1924).
- **Twentieth-century editors.** Of thirteen volumes of the *Scrittori d'Italia* (Vico, Galiani, Cuoco, Gioberti, Alfieri, Leopardi's *Operette*, Leone Ebreo, Jacopone, Catherine's *Dottrina*, the moralists of the Seicento) only the author's
  text and notes are here: the editor's closing note, variants, indexes, headings and notes in brackets, and Nicolini's paragraph numbers in Vico are left out. In the second volume of the *Scienza nuova* so are the drafts he printed after it.
- **How exact.** The volunteers compared every page with the scan, more than half of them twice. The spelling is that of the prints, and what the volunteers marked as a misprint is set right as they propose.
  A comparison of every page found 2,400 letters of 41.8 million that are not in the files, nearly all from indexes and formulas.
- **Marked gaps.** `[testo greco]` stands 478 times where nobody has typed the Greek, mostly in Lechi's notes to Diogenes Laertius. `[pagina mancante]` stands for page 230 of Beccaria's *Opere*, volume 1, and pages LIII and LIV of Villa's *Elena*:
  the transcription has the words of the page before there.
- **Places** are the pages of the print and the paragraphs that begin on them. Leopardi's own page numbers in the *Zibaldone* stand in the text in brackets.
- **Not complete:** Catherine's letters (volume 2 of Misciattelli's), Brunetto Latini's *Tesoro* (1), Galileo's *Opere* (5 and 7), Gioberti's *Introduzione* (1), Seneca's letters by Annibal Caro (the first ones, as printed).

### Spanish Philosophy and Theology (Wikisource)

`tool/spanish_thought.py` makes TEI of 38 scanned volumes from the [dump](https://dumps.wikimedia.org) of Spanish Wikisource of 1 December 2026: 1.5 million words, and 1,900 notes besides.
[`tool/spanish_thought_works.json`](../tool/spanish_thought_works.json) says which, with the name of the scan, the pages left out and the SHA-256 of each. Test: `python3 tool/test_spanish_thought.py`.

- **Terms.** Authors died by 1929 and translators by 1940, as far as they are named; the latest print is from 1927 (Teresa's *Vida*, whose text and letter of Luis de León are of the sixteenth century).
  Nobody is named as translator of the *Príncipe* (1854), of Rousseau's *Contrato* (1819 and 1836), of Darwin (1880) and of Engels' *Origen de la familia*; *Desigualdad* (1820) is by "M***".
- **How exact.** The volunteers compared every page with the scan, a fifth of them twice. A comparison of every page found some 200 letters of 7 million that are not in the files, all of them formulas and layout.
  On some forty pages of Rousseau's *Desigualdad* and on part of the *Príncipe* the volunteers wrote the accents of today; the words are those of the print.
- **Places** are the pages of the print and the paragraphs that begin on them. In the Bible every verse is a paragraph with its number; the second of its volumes counts its pages anew after 1 Corinthians: `XV.194`.
- **Not complete.** Torres Amat's Bible: the four Gospels, Acts, Romans, 1 Corinthians, James to Revelation. Azcárate's Plato: *Eutifrón*, *Apología*, *Critón* and *El Banquete*. First volumes only: the *Republic* of 1805, Pi y Margall's
  *Reacción*, Confucius, Voltaire's novels; the second only: Rousseau's *Pensamientos*. Nobody has transcribed Goya y Muniain's notes to the *Poetics*. `[página no corregida]` stands for eleven pages of notes to the *Republic*.
- **Not taken:** Diogenes Laertius by Ortiz y Sanz (1792), because most of the transcription does not have the spelling of the print; Astete's catechism (1787), with many errors of the scanner; Balmes' *La relijión demostrada*, half of which is missing;
  Saco's history of slavery, because the edition is of 1938. Feijoo, Gracián and Donoso Cortés have no finished volume there.

### Church Fathers in German

First and Second Clement, the seven letters of Ignatius and the *Shepherd of Hermas*, translated by Franz Zeller († 1953, printed 1918);
Justin's two Apologies and the letter to Diognetus by Gerhard Rauschen († 1917), Tatian by R. C. Kukula († 1919) and Aristides by Kaspar Julius († 1940), all printed 1913.
etgladium.de offers the files whole; its editor, Sachariy Mark, revised the text of the Fribourg site lightly.
`python3 tool/german_fathers_tei.py FOLDER OUT` makes TEI of them. The numbers are those of the Greek texts, checked against First1KGreek: seven verses of First Clement
(16.3, 26.3, 35.12, 36.3, 38.2 and chapter 65, which the file lacks) and one each of Second Clement (2.5) and Hermas (3.3.5) have no number of their own.
Justin's *Dialogue with Trypho* and Eusebius are there too, but their translator Philipp Haeuser died in 1960, so they stay out until 2031.

### Church Fathers in German, from scans

8,157,000 words from seventy-four volumes, printed 1869–1884 and five of 1911–1928: fourteen works of Tertullian (Heinrich Kellner), Irenaeus *Against Heresies* whole (Heinrich Hayd),
ten works of Ambrose (Franz Xaver Schulte), Leo's 96 sermons (M. M. Wilden), 128 sermons of Peter Chrysologus (Marcellus Held), the letters of the popes from Julius I to Anastasius II (Severin Wenzlowsky), Origen *Against Celsus* (Johann Röhm), *On Prayer* and *To the Martyrs* (Joseph Kohlhofer), the *Octavius* of Minucius Felix (Aloys Bieringer), Lactantius *On the Deaths of the Persecutors*, the *Epitome* (P. H. Jansen) and *On the Anger of God* (Remigius Storf), Sulpicius Severus's *Life of Martin*, three letters and *Dialogues* (Bieringer), Rufinus on the Creed (Heinrich Brüll), Cassian's *Institutes* (Antonius Abt), 24 *Conferences* and *On the Incarnation* (Karl Kohlhund), the *Commonitorium* of Vincent of Lérins (Ulrich Uhl), Theodoret's *Church History* (Ludwig Küpper) and *On Providence* (G. M. Schuler), Salvian *On the Government of God* (Albert Helf), John of Damascus *On the Orthodox Faith* (Heinrich Hayd), 88 tractates of Zeno of Verona (Peter Leipelt), the *Ecclesiastical Hierarchy* of Dionysius the Areopagite (also with the *Celestial Hierarchy* by Joseph Stiglmayr) and the Greek liturgies of James, Mark, Chrysostom, Basil and the Presanctified Gifts (Remigius Storf), the Mozarabic and the Ambrosian liturgy (Theodor Kranzfelder), Basil's nine homilies on the *Hexaemeron*, 21 of his sermons, his rules, 97 letters and three short ascetic pieces
(Valentin Gröne), of Gregory of Nyssa the *Life of Macrina*, the *Great Catechism*, *On the Making of Man* and *On the Soul and the Resurrection* (Heinrich Hayd) and twenty works of sermons and eulogies (Joseph Fisch), and of Athanasius *Against the Heathen*, *On the Incarnation*, the four orations *Against the Arians*, the *Life of Antony*, two defences, two letters and the exposition of the Psalms (Joseph Fisch),
Hilary *On the Trinity* (Joseph Fisch), of Jerome 72 letters, the lives of Paul, Hilarion and Malchus and the books against Helvidius, Jovinian and Vigilantius (Peter Leipelt), the Apostolic Fathers with Hermas,
the *Letter to Diognetus* and the martyrdoms of Ignatius and Polycarp (Joseph Chrysostomus Mayer), of Clement *Who is the Rich Man*, the *Exhortation* (Lorenz Hopfenmüller) and the *Instructor* (J. Wimmer),
all catecheses of Cyril of Jerusalem (Joseph Nirschl), Tatian (Valentin Gröne), Theophilus (J. Leitl), eleven treatises of Cyprian and all 81 letters (Ulrich Uhl and Joseph Niglutsch with Anton Egger), the *Fifty Spiritual Homilies*, the *Great Letter*, the *Letter to His Sons* and two prayers of Macarius of Egypt (Magnus Jocham), the seven dialogues *On the Trinity*, *On the Incarnation of the Only-Begotten* and *Against Those Who Do Not Confess the Holy Virgin to Be the Mother of God* of Cyril of Alexandria (Heinrich Hayd),
Eusebius's *Church History* and *Martyrs of Palestine* (Marzell Stigloher), his *Life of Constantine* and Constantine's *Oration* (Joseph Molzberger), Epiphanius's *Ancoratus* and the *Anacephalaeosis*, the summary of his *Panarion* (Cölestin Wolfsgruber), 25 orations of Gregory of Nazianzus (Johann Röhm), the *Dialogues*, the *Pastoral Rule* and 217 letters of Gregory the Great (Theodor Kranzfelder), 21 homilies, 59 hymns and four treatises of Ephrem (Pius Zingerle), his 56 *Hymns against Heresies* and 16 of the *Nisibene Hymns* (Adolf Rücker), his three *Sermons on Faith*, four other sermons, the homilies on Jonah, Lazarus and the Transfiguration and the four hymns against Julian (Sebastian Euringer), 21 acts of Persian martyrs and the rules of Abraham of Kashkar and Dadisho for the monastery on Mount Izla (Oskar Braun), all of Cyrillonas, poems of Balai, Isaac of Antioch and Jacob of Sarug, and the *Life of Rabbula* (Gustav Bickell), of Augustine the *City of God* (Ulrich Uhl), all 124 tractates on John (Heinrich Hayd), 77 selected letters (Theodor Kranzfelder), *On Christian Doctrine* and *Faith and Works* (Remigius Storf), the *Enchiridion* and *On the Catechising of the Uninstructed* (Joseph Molzberger) and four sermons on the Creed, three of them by Quodvultdeus (Remigius Storf), and of John Chrysostom *On the Priesthood*, *On Virginity*, the *Homilies on the Statues* and nine *Homilies on Repentance* (Johannes Chrysostomus Mitterrutzner), the *Exhortation to Theodore* (Joseph Rupp), twenty sermons and series of sermons and letters, among them those to Olympias (Mathias Schmitz), the homilies on Romans (Josef Wimmer), First Corinthians (Johannes Chrysostomus Mitterrutzner) and Second Corinthians (Alois Hartl), Thessalonians (Bonifaz Sepp), Timothy, Titus and Philemon (Josef Wimmer) and Hebrews (Johannes Chrysostomus Mitterrutzner), Galatians (Joseph Schwertschlager), Ephesians (Narcissus Liebert), and Philippians and Colossians (Wenzel Stoderl, † 1953; printed in 1924). The text of the Internet Archive was not good enough, so the page images were read again:
see [tool/fraktur_scans](../tool/fraktur_scans/README.md). [Works, pages and numbers](../tool/german_scans_works.json).

- **Not proofread.** 98.8 % of the words of *De fuga saeculi* were right against a proofread text. Notes that run on from one page to the next were taken out by their smaller type; a few may still stand in the text.
- **Numbers** were checked against the English and Latin editions: all chapters are there. Sections without a number of their own: two in Irenaeus, three in Ambrose's
  *De officiis*, three in Leo, one in Basil's letters, one in *On the Incarnation*. They stand with the section before.
- **Basil.** The volume holds a choice of the letters; they have the numbers of the Benedictine edition, as in the English and Greek. Four of the longer rules have
  lost their headings.
- **Athanasius.** The exposition of the Psalms goes by psalm and verse, after the Greek count. The number of a psalm was checked against the running heads.
- **Gregory of Nyssa.** The *Catechism* and *On the Making of Man* have the chapters of the Greek. The speeches have no numbers in the print; they are divided at their paragraphs and stand beside the Greek by their sentences.
- **Long passages**, over 600 words, are divided: 38, 38b, 38c.
- **Gregory the Great's letters** have the numbers of the Benedictine edition, as the English do; where the English has the letter, the person addressed was compared. The volume is a choice of the letters. Of those it prints, II 46 and 47, IX 52 and 110 and XI 45 are not there, because the only open scan lacks pages 110–111, 464–465, 510–511 and 580–581. Letter III 38 ran on through III 48 until 2026-12-28. The corrections printed at the end of the volume are made.
- **Pages at two scales.** Gregory's volume was scanned at two scales, and pages a tenth smaller than their neighbours were taken for notes in part. Such a volume is marked `uneven` in the list of works; its pages are brought to one scale by the length of their lines.
- **Hilary.** The scanned copy is misbound: pages 577–592 stand twice and pages 609–624 are missing; these (11.43–49 and 12.1–5) come from the copy of the Bavarian State Library (`11376815bsb`). Without a number of their own: 4.4, 10.53 and 11.17.
- **First and Second Clement** have the chapters that were found in 1875, from the supplement. The two chapters after them are 64 and 65, as today.
- **Read twice.** Pages with many words that are in no dictionary were read again with a threshold for every part of the page; the better reading stands.
- **Unknown words.** Words that stand neither in a German dictionary nor on a proofread page of German Wikisource (129 million words, as of 2026-12-28) were looked over one by one, in the scan where it was not plain; about two thousand misreadings in all volumes were corrected so, and old words such as *Liede*, *Haufe* and *Thal* that a rule had changed were restored. All corrections made by hand are in the dataset, in `fathers-de-scans-by-hand`.
- **Chrysostom.** Not in the print: the numbers of Romans 19.6 and 25.2, First Corinthians 21.4, Second Thessalonians 2.3 and 3.3, Second Timothy 8.2 and Hebrews 2.2 and 25.2; these sections stand with the one before. The first two homilies on First Thessalonians have no numbers at all.
- **Augustine.** Not in the print, or without a number: *City of God* 14.9.5, tractates 39.5, 45.14 and 51.8, letters 35.3 and 55.34.
- **Eusebius.** The print divides books 2–5 and 7 of the *Church History* into more chapters than today's editions. They have the usual numbers here, so that they stand beside the Greek and the English; a chapter that the print divides goes on as 18b, 19b.
- **Cyprian's letters** have the numbers of the Oxford edition and Hartel's, as the English and the Latin here do. The letter to Caecilius on the cup, 63, was offered as 62 until 2026-12-28.
- **Cyril of Alexandria.** Every speech of the dialogues is a paragraph; A and B are the speakers, as in the print. The print has no numbers in them. The pages were drawn from the PDF of the Internet Archive, since its TIFF images are small and lack the edge of some pages. In *Against Those Who Do Not Confess …*, the print has no numbers 13 and 14; that text stands with 12.
- **Macarius.** The print joins 15.13 and 15.15 with the sections before them.
- **Persian martyrs.** The names have the marks of the print (*Schâpûr*, *Gûhaschtazâd*), which no model reads; they were looked up in the images. The translator leaves out parts of the acts of Karkâ de Bêt Slôk and of Mâr Gîwargîs, so numbers are missing there.
- **Dionysius by Stiglmayr.** His summaries in italics before every paragraph are left out, his division into paragraphs is kept.
- **Roman type.** The volumes from 1911 on were read with Tesseract's German model `deu`, which knows its letters and italics. Where it read a comma, but the Fraktur model a full stop, the full stop stands. The two corrections printed in the volume of 1924 are made.
- **Marks of notes read as quotation marks.** A closing mark that nothing has opened (*Im nächsten Jahre“ stirbt*) is dropped by rule, about 500 places in all volumes; in a sample of 45 all were marks of notes.
- **Origen, *Against Celsus*, VII 1–8.** The only open copy of the volume lacks the printed pages 289 to 304, so the seventh book begins with chapter 9.
- **Lactantius, *Epitome*.** The volume prints no chapters 15 to 18, which its manuscript lacked.
- **Zeno.** The tractates II 20, 41, 47, 58 and 67 are not there: the translator left them out, since they repeat others nearly word for word.
- **Liturgies.** Every rubric, prayer and answer is a paragraph of its own. The print has no numbers for the great parts; they are counted here, and the numbered headings within them are the sections. The signs of the cross (†) were looked for in the pictures of the two western liturgies, since the program reads them as figures or not at all.
- **The popes.** Fourteen popes from 337 to 498, with the letters written to them, under the numbers of the edition the translator followed (Coustant, the Ballerini, Thiel); Leo's stand beside the English ones. The letters of Gelasius from the *Collectio Britannica* are a work of their own, since they are counted anew. Left out are the translator's introductions and notes, his reports of lost letters, and the letters he counts as forged. The six treatises of Gelasius, among them the one against the Lupercalia, and 48 fragments of his letters are works of their own; of the third fragment the volume has only the heading. The letters of Boniface I and Celestine I come from a cleaner text already here.
- **Peter Chrysologus.** The volume prints the sermons by subject. Here they have the numbers of the Latin edition, which the print gives below each heading, and stand beside the Latin. Three of these numbers are misprints and were put right after the Latin: 153 for 163, 132 for 134, 98 for 93.
- **Commas and quotation marks.** A comma read as a full stop before a small letter (*Ich denke. daß*) and a closing quotation mark read as a second stop (*Brod werden.. Der*) are mended by rule, about 6,000 places in all volumes.
- **Pages cut in the scan.** The last page of the twelfth catechesis of Cyril has no left edge in the scan and was missing; it is supplied from the copy of the Bavarian State Library (`11287526bsb`). The line ends cut in Irenaeus, Clement and Tertullian (one page each) are completed, and the reckoning with Greek letters in Irenaeus I, 14-16 is corrected after the print.
- **Leo.** The volume prints the first two sermons as one; here they are two, as in Migne. The headings of the sermons are shortened.
- **Left out**: introductions, notes, and for now Ambrose's *De excessu fratris*, which has no numbers in this print.

### Vetera Novis mirror

Vetera Novis (veteranovis.org) had 346 works on 2026-12-25. We mirrored the 321 complete works whose
components are only public domain, CC0 or CC BY 4.0 (241 works, collection `vetera-novis`) or also
include CC BY-SA 4.0 (80 works, collection `vetera-novis-sa`). Three of the 241, Augustine’s
*City of God*, *Confessions* and *On the Trinity*, are there in English only; their Latin files hold
nothing but headings, so the collection leaves them out. Thirteen works with permission-only
components (display/redistribution permission; e.g. Suárez, Molina, some Cajetan and Báñez, Scotus)
and 15 incomplete works are left out. The snapshot is `tool/vetera_novis_works.json`; the TEI
files (204 MB) are mirrored under `vetera-novis/works/` in `cstr/crispfolio-sources` (first in commit
`5406824`), with `vetera-novis/manifest.jsonl` and `README.md`. The app names this
commit in its addresses, since the folders on `main` were moved later that day. `tool/mirror_vetera_novis.py`
refreshes the mirror. Could we integrate the API directly? `https://api.scholathomistica.com/api/works`
exports TEI, JSON, Markdown, TXT, EPUB and PDF, and its TEI imports through `importVeteraNovis`, but the
API has no CORS headers and its robots file disallows `/api`, so the app uses the HF mirror. The
GitHub repository `julioalonzom/vetera-novis-diplomatic` (CC BY 4.0) has page-by-page diplomatic
Latin for 24 works only; `julioalonzom` on Hugging Face has the CC BY 4.0 `lector-bench` OCR
benchmark and Lector/Interpres models, not a full Vetera Novis corpus dataset.

The [independent Greek commentary review](VETERA_NOVIS_COMMENTARIES.md) reconciles
21 listed works with the pinned 20-pair release, including a missing Michael of Ephesus
*Ethics V* pair and source-declared commentary references.

### Augustine in Latin (Latin Wikisource)

The pages marked "(ed. Migne)" have the edition of J.-P. Migne (Paris 1841, public domain), encoded by
Corpus Corporum of the University of Zurich. Wikisource offers them under CC BY-SA 4.0, and so do
we; the terms of Corpus Corporum itself could not be read on 2026-12-25, as its server did not
answer. `tool/migne_works.json` names page, version and division of each of the 97 works. All were
compared with the CSEL and Patrologia Latina files where these have the work.

Left out: pages whose source is augustinus.it (no open licence); *De consensu evangelistarum* and
*De vera religione*, which contain another work; *Enchiridion*, *Soliloquia*, *Sermones de scripturis*
and *Ad Simplicianum*, which are incomplete; *De octo Dulcitii quaestionibus*, whose questions have no
regular numbers. The collections `csel` and `patrologia-latina` have most of these.

### Latin church fathers (Latin Wikisource)

The same source and terms as Augustine: 38 works of Ambrose, 30 of Jerome, 27 of Bede, 21 of Boethius, 16 of
Isidore of Seville, 12 of Fulgentius of Ruspe, 10 of Marius Victorinus, 9 each of Hilary of Poitiers and Rufinus of
Aquileia, 6 of Gregory the
Great and 3 of Leo the Great, only from
pages that name Corpus Corporum as their source. `tool/migne_fathers.json` has pages, versions and
divisions. The packs for browsers are in `cstr/crispfolio-sources` on Hugging Face, folder `packs/`. **After a change of `importMigne`** make them again with
`dart run tool/dictionaries.dart <folder> <ids>` (Wikisource answers 429 if asked for all at once), upload
them with `tool/publish_assets.py`, and put the new commit into `madeAt` of the collection.

Commentaries of Jerome are cited by chapter and verse of the Bible (*In Matth.* 1.18), with the book of the
commentary before it in the longer ones. In most of Bede, and in Ambrose's *De Iacob*, *Explanatio symboli* and
Jerome's *In Ecclesiasten*, Migne has no numbers below the chapter: we count the paragraphs, and divide those
of more than 500 words. The page numbers of Vallarsi and of the Maurists are marks, like the columns.

Left out: Bede's *Martyrologium* (two editions mixed), *De
orthographia* (another source); his *Historia ecclesiastica* is not Migne's text
there; Plummer's edition of 1896 is in the collection of Perseus. Jerome's *Contra Pelagianos*, *De viris illustribus*, *Quaestiones in Genesim* and
the lives of Paul, Malchus and Hilarion (no source named, or another one) and *In Titum* (its page has the text
of *In Philemonem*). Ambrose's *Hexaemeron* (no source named) and his 21st sermon on Psalm 118, whose page
repeats the 20th.

Boethius' *In Categorias* is not from the page "(Migne)", [whose Latin is damaged](#mended-pages), but from an older one with
Migne's columns (`[159A]`); the second number is Aristotle's chapter, which counts through the four books. Of the later five are left out: Boethius' *De consolatione* and *Geometria* and the works not his; Gregory's *Moralia*, *Registrum* and *In I
Regum* and Hilary's *De Trinitate* (only tables of contents there; Hilary's is in `patrologia-latina`), and
Gregory's liturgical books; the second book of Gregory's *Dialogi*, which Migne prints in another volume;
Isidore's *Sententiae* (empty; in the collection of The Latin Library) and *Historia Gothorum* (no source named).
Boethius' translations of Aristotle (*Topica*, both *Analytica*, *Elenchi sophistici*) are as Migne prints them;
modern editors give parts of them to James of Venice and others. Three works under the name of Marius Victorinus
are marked as doubtful. `~Mang.` are the pages of the Fulgentius of Paris 1684 (Mangeant).

Migne prints Pope Zacharias's Greek translation beside the *Dialogi*: `!grc` in the division leaves it out.
Hilary's Psalms have the number of the page, as some headings are misprinted. A second version of a letter of Leo, or its
translation into Greek, has `/2` after its number.

Of Rufinus: the two books that continue Eusebius, the *Historia monachorum*, *De benedictionibus patriarcharum* and the
*Libellus de fide*, and, marked as of an uncertain author, the commentaries on Hosea, Joel and Amos (cited by chapter
and verse), a *Liber de fide* and the *Verba seniorum*. Left out: the *Confessio fidei*, which has the same text as the
*Libellus*, and two prefaces of a few lines.

Of Cassiodorus: *Variae* (`1.10`: book and letter; the edicts and formulae have only a number, hence `EPISTOLA|%`), *De
anima*, *Chronicon*, *De orthographia*, *Complexiones* (parts and numbers are headings of the wiki, `=,=#`), *De
institutione divinarum litterarum* and the preface to his Psalms, whose commentary is not there. Their Latin is
sound: *Variae* and *De anima* were compared word by word with the critical text in The Latin Library, and differ only in
spelling and readings. An earlier note here said otherwise. Left out: *Institutiones*, which is the edition of Mynors.
`~Gar.` are the pages of Garet's edition.

Of the writers before and beside them, 51 works: 13 of Cyprian, his *Life* by Pontius, 2 of Novatian, 3 of Lactantius, 4 each of Sulpicius
Severus, Prosper and Gregory of Tours, 3 each of Cassian and Eucherius, 2 each of Maximus of Turin, Sidonius and Venantius
Fortunatus, one each of Minucius Felix, Arnobius, Vincent of Lérins, Peter Chrysologus, Salvian, Paulinus of Nola, Caesarius and Orosius. Some 20
of Cyprian's letters, to and from Cornelius and on baptism (such as 73), have only the summary, since Migne prints them in another volume; the spurious ones
after letter 83 are left out. The four letters of
Augustine among those of Paulinus are left out as well (`!without`), so that Paulinus is cited as usual. The fifth letter of each
book of Sidonius had lost its heading. The chapters of Gregory's *Historia Francorum* are Migne's: 1.43 is 1.48 in
modern editions, and 4.52 is 4.51.

Then 67 works of 38 writers up to the 8th century: 12 commentaries of Ambrosiaster on Paul, 4 works each of Vigilius of Thapsus,
Julian of Toledo and Ildefonsus, 3 of Columbanus, two each of Pacian, Arnobius the Younger, Salonius, Faustus, Eugippius, Aldhelm and Boniface, and one each of
Optatus, Philastrius, Gaudentius, Chromatius, Phoebadius, Possidius, Tyconius, Juvencus, Sedulius, Paulinus of Nola (his poems), Dracontius, Claudianus Mamertus,
Valerian, Ruricius, Pomerius, Ennodius, Facundus, Liberatus, Primasius, Justus of Urgell, Taio, Braulio, Jonas of Bobbio, Defensor,
Adamnan and Paul the Deacon. `~Chiffl.` are the pages of Chifflet's edition, `~Du Pin` of Du Pin's, `~Ben.` of the Benedictines',
and `~ed. ant.` of an earlier edition that we have not identified. Left out: Ambrosiaster on Philemon, where Wikisource has the commentary on
Philippians once more; Gildas and Fredegar, whose chapters have no numbers that count through; Aldhelm's riddles, which are not from Migne; the later
version of Julian's *Historia rebellionis Pauli* and what follows it. Chapters whose numbers Wikisource
has lost (Adamnan 1.10, 1.21, 1.22, 3.16, 3.30 and 3.32, Aldhelm *De laudibus virginitatis* 28, 39 and 58) belong to the one before.

Since 26 December 2026 also 39 works of the monks and of the Merovingian time. 26 are of the *Vitae patrum* in Rosweyde's edition, reprinted in volumes 73 and 74: Evagrius'
translation of the life of Antony, the *Verba seniorum* of Pelagius, John and Paschasius (that of Rufinus was here), Palladius' *Historia Lausiaca* and *Paradisus
Heraclidis*, Theodoret's *Philotheus*, Moschus' *Pratum spirituale*, Barlaam and Josaphat, and the lives of Pachomius, Simeon, Mary of Egypt and others. The
author named is that of the Greek work, or the translator where that is unknown. The others: Gregory of Tours on the martyrs and on Julian, the Rule of Basil in Rufinus' translation, the *Regula
Magistri*, that of Donatus, Audoin's life of Eligius and the homilies under his name, Marculf's formulae, Valerius of Bierzo with his letter on Egeria, the *Gesta regum
Francorum* and *Gesta Dagoberti*, Willibald on Boniface, Pirmin and Cogitosus. `~Rosw.` are the pages of Rosweyde. The page of the *Philotheus* lacks the
chapters 3, 4, 10 and 17 and all after 20.
Also since then 27 smaller works of the 7th and 8th centuries from volumes 87 to 103: Egbert's penitential and *Excerptiones*, both versions of
Chrodegang's Rule, Cummian, sermons of Ambrose Autpert, Paul the Deacon on the bishops of Metz, the chronicle under the name of Isidore of Beja (the
Mozarabic Chronicle of 754), letters of Elipandus, Lull and Desiderius, Wigbod on the Octateuch, Cresconius' *Breviarium*, the rules of Fructuosus and
his life, the *Hisperica famina*, Horsiesius' *Doctrina* in Jerome's translation, and the *Admonitio* under Basil's name.
Since 27 December 2026 also 54 works from volumes 90 to 95. 46 are Bede's or stand under his name: on time and the moon, numbers, music, grammar and the
heavens, on Genesis to Kings, Matthew and John, his hymns, prayers and *De die iudicii*. Where modern scholars give a work to others, the title says *auctor
dubius*; *De elementis philosophiae* has its author, William of Conches. Then Turgot's life of Bede and an anonymous one, Paul the Deacon's letters and poems, and the homilies for the
church year under his name, as Migne prints them: where he has a homily elsewhere, he gives only its beginning and the place. Festus is cited by the pages that Migne's text names
(`Pag\.`): 1 to 164 of the *Fragmentum*, and 167 to 196 of the leaves of Pomponius Laetus.
Bede's *Homiliae* came later, from [mended pages](#mended-pages): 49 genuine ones (`1.5.3`: book, homily, paragraph), and the 109 *subdititiae*, which are not his.
So did the commentary *De libro Psalmorum* (volume 93, 16 subpages; not by Bede either): `118.5.2` is the second paragraph in the fifth part of Psalm 118. A psalm's parts are
argument, explanation and commentary; Psalms 94 to 100, 118 and 122 to 150 have no commentary.
Left out: his *Martyrologium* (versions side by side); *De loquela per gestum digitorum*, a
chapter of *De temporum ratione* after a letter of the 16th century; tables of Easter;
Cassiodorus on Psalms 1 to 30, whose pages have remains of the apparatus of a modern edition (*SHOW LINKS TO MANUSCRIPTS*); and works that another collection has complete.

Roman numbers are corrected if the next goes on as if they were right (`XXI`, `XII`, `XXIII`). Lists of chapters
before each book are left out.

**Where the pages come from.** Wikisource soon refuses many requests. To look for works and try them, take the whole site as one file:
`dumps.wikimedia.org/lawikisource/latest/lawikisource-latest-pages-articles.xml.bz2` (207 MB). It has the numbers of the versions
too. In December 2026 it had 3,890 pages after Corpus Corporum. Of the 2,700 not here yet, 1,100 are of volumes 1 to 80, where Open Greek and Latin has most works, and 1,100 of volumes 81 to 139: the *Glossa ordinaria* (volumes 113 and 114, under the name of Anselm of Laon; our Vulgate has it as notes), works wrongly given to Bede, the Mozarabic books, letters of popes, and charters and other pieces of a page or two. 490 name no volume; most of these are letters of later popes. The popes have been here since 26 December 2026, and the Mozarabic books, councils and
*Ordines Romani* since 27 December.

### Carolingian writers (Latin Wikisource)

The same source, terms and importer: 35 works of Rabanus Maurus, 23 of Alcuin, 19 of Agobard, 18 of Hincmar of
Reims, 11 of Haymo, 10 of Paschasius Radbertus, 8 each of Florus of Lyon and John Scotus Eriugena, 7 of Gerbert (Pope Silvester
II), 6 each of Remigius of Auxerre and Odo of Cluny, 5 each of Ratramnus, Prudentius of Troyes and Lupus of
Ferrières, 3 of Remigius of Lyon, in `tool/migne_carolingian.json`. Since 26 December 2026 also 79 works of 33 other writers up to
the early 11th century: 8 each of Walafrid Strabo and Ratherius of Verona, 6 of Atto of Vercelli, 5 of Flodoard, 4 of Amalarius, 3 each of
Smaragdus, Angelomus, Sedulius Scotus, Regino, Einhard, Theodulf, Liutprand and Hucbald, 2 each of Christian of Stavelot (whom Migne calls Druthmar), Notker,
Hrotsvitha and Abbo of Fleury, and one each of Freculf, Benedict of Aniane, Thietmar, Widukind, Nithard, Amulo, Heterius,
Dungal, Abbo of Saint-Germain, Aimoin, Grimlaicus, Rimbert, Heiric, Ruotger, John the Deacon and John of Salerno. Then 55 more, most of writers not here before:
4 of Paul Alvarus and 3 of Eulogius of Córdoba, the *Libri Carolini* and the letters of Charlemagne, Notker's *De gestis Caroli* (Migne's
*Monachus Sangallensis*), the Astronomer, the Poeta Saxo and the annals of 741 to 829, Paulinus of Aquileia, Claudius of Turin on Galatians and Kings, Dhuoda, Ado's
chronicle and Usuard's martyrology, Aeneas of Paris, Auxilius, Alcuin's poems and grammar, the other poems of Hrotsvitha, and lives and miracles of saints. And 91 more
from volumes 96 to 139, of 40 writers not here before: the *Capitularia* of Charlemagne and those of Benedict the Levite, Anastasius the Librarian's Latin
of the councils of 787 and 869 with his *Collectanea*, the martyrologies of Ado, Wandalbert and Notker, letters of Frothar, Amulo, Charles the Bald, Leidrad and
Adalbero of Reims, Hincmar of Laon, Isaac of Langres' canons, Adalard's statutes of Corbie, Walafrid's verse, Rabanus' hymns, Gerbert's acts of
the synod of Reims (991), the *Gesta Aldrici* and those of the bishops of Auxerre (which go on to 1593), the chronicles of Sebastian of Salamanca and Benedict of
Sant’Andrea, and some fifty lives, miracles and translations of saints (Adso, Aimoin, Hucbald, Letaldus, Osbern, Byrhtferth, Wulfstan). Introductions of Mabillon and Pertz are left out with `!skip` and
`!from`. The numbers of the *Gesta Aldrici* go on past a list within chapter 43, so its division begins with `^`. Eriugena's
translation of Dionysius has four parts: 1 *De caelesti hierarchia*, 2 *De ecclesiastica hierarchia*, 3 *De divinis
nominibus*, 4 *De mystica theologia*, and after its last chapter the letters. *De divisione naturae* is cited by book, number and
paragraph (`LIBER,#,¶`), Remigius *In Genesim* and Odo's *Moralia in Job* by chapter and verse of the Bible, and like all of them by the columns of Migne (`122.441`). The pages of Froben's Alcuin
(1777), Sirmond's Paschasius (1618) and Hincmar (1645) and Baluze's Lupus (1664) are marks. The packs for browsers are in our mirror too, and are made
again like those of the church fathers after a change of the importer.

From [mended pages](#mended-pages): Jonas of Orléans *De institutione laicali*, *De institutione regia*, *De cultu imaginum* and the translation of
St Hubert; Hilduin's *Passio S. Dionysii*; Rabanus' *De ecclesiastica disciplina*, *De videndo Deum*, *De vitiis et virtutibus*, *Liber poenitentium*, letters and the
*Vita* of Mary Magdalene ascribed to him; Agobard's *De correctione antiphonarii*; Eriugena's *Expositiones* on the
*Celestial Hierarchy*, cited by chapter and section of Dionysius (chapters 4 to 6 are not in Migne); the poems of Theodulf, by book, poem and verse; and Candidus *De passione* and Dhuoda, which were here
with those faults before.

Left out: Odo's *Opuscula de musica* (tables and several treatises mixed), the *Capitularia* of Lothar and Louis (editions mixed), the
*Commentarius historicus de S. Jonato*, which is not by Hucbald but by the Bollandists, and what openMGH or The Latin Library has complete (Agnellus, Erchempert, Richer, the *Liber pontificalis*),
and the abridged life of Gerald which Mabillon added after Odo's. Smaragdus' *Summarium* is the same text as his
*Collectiones*. Since 27 December 2026 also 15 smaller works from volumes 99 to 140: Alcuin's *Officia per ferias*, *Liber sacramentorum*, *De incarnatione* and *De cursu et saltu lunae*,
Adso on the Antichrist, Theodore's penitential, the hymns of Paulinus of Aquileia, both lives of Eigil by Candidus, Eriugena's translation of the *Ambigua* of Maximus, a *Liber de computo* in 155 chapters,
the martyrology of Auxerre, Abbo on King Edmund, Adalbold on Henry II, and the second text of Atto's *Polypticum*. The commentaries that Migne prints under the name of Haymo of
Halberstadt are now mostly given to Haimo of Auxerre.

Haymo's *Homiliae* are on seven pages that have most of them several times. Four are enough: `!again WORDS` ends each where it
goes back to what another has. Part 1 is *De tempore* (`1.20`), 2 *De sanctis*, 3 on letters of Paul. The homilies 125 to 134 are on none of them.

### Mended pages

An automatic translation into Italian has gone over some pages of Wikisource before they were first saved there. It
turned words into Italian (*resurrezione*, *CAPITOLO*, *Giovanna* for *Joan.*) or into another word that is Latin too
(*voce* for *item*, *in suo* for *in his*), and dropped whole sentences after the word *est*.

**No earlier version is better.** Wikimedia's [full history](https://dumps.wikimedia.org/other/mediawiki_content_history/lawikisource/)
of 1 December 2026 has 181 versions of these pages. In each page the first version with the text already has the faults,
and so has the older page of all of Bede's homilies, before they were divided. None of the places that we mended was right in a version before.
We also looked for other copies under any title, by eight phrases from each work. Two were found and helped. Boethius' *In Categorias* stands
undamaged on a page of 2007, *In categorias Aristotelis commentaria*, from which we now have it. And the *Vita secunda sancti Huberti* contains Jonas'
translation of St Hubert after another edition. Compared with it, two errors were left in the 1,174 words of our mended text; they are corrected.

Nineteen pages, 595,000 words, are mended in [`mended/`](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/main/mended) of our mirror. A page with
`"mended": true` in `tool/migne_*.json` comes from there (`m227785` in the place of the work). They were compared word by word with a scan of the
volume (94, 104, 105, 106, 112, 122), which has faults of its own. So a word of the scan is taken only where that of the page is rare in 4,600 undamaged
pages, or is what a translator makes of it, and where that of the scan is known from them. Doubtful places
were decided by hand. On a page without damage the program changed 9 of 86,778 words. In all 8,784 places
changed, about 11,000 words, and some 80 lost sentences came back. Each change is listed there beside the text, with the programs, and
our texts have them too: *Readings* below a passage shows what stood there, and `folio states` the whole page as it was.
Only 226 changes in headings and titles are in the list alone. Nobody has compared the pages with the
print word for word: some errors remain, and a note in the texts says so. Two lost sentences are illegible in the scan.

In Theodulf's poems the translator took Latin for English: *eat* had become *mangia*, *famine* had become *carestia*. From the end of the first book on, the page also
had up to a dozen verses on one line. A program divided these 237 lines into 2,649 verses, by the number of their syllables and by the capitals. On the 1,516 verses
that the page had kept, it made some six mistakes. In Eriugena the Greek words are those of the page, since the scan cannot be read there, and two short passages (in 10.3 and around the
beginning of 12) could not be compared.

**What the later writers need.** `!skip WORDS>WORDS` leaves out a list of chapters or the preface of an editor, from a line that
begins with the first words to the next one with the others (Liutprand, Widukind, John the Deacon; Pertz on Einhard). `!heads A|B` makes headings of
the lines in capitals that begin like this: the years in the annals of Flodoard and in Regino's chronicle from 818 on, the readings in Smaragdus.
Regino's chronicle is so cited by its place in this row, not by the year itself. `!speakers`
joins the name of a speaker to the words, in Hrotsvitha's plays, whose arguments and scenes are counted from 1 to 91 through all six.

**Pages that are not what they say.** *Vita Joannis Gorziensis* has the *Historia translationis S. Glodesindis* and is here under that name. The first page of Usuard has four months twice. The questions on Kings in volume 92 (version 241178, not used here) have nonsense of a visitor in the
middle of a sentence (*tralaler tralala … hipopotamo*): **look for words that no other page has** before taking one. None of the pages used here has such.

**Lost headings.** The pages of Wikisource after Corpus Corporum have lost most headings with the number `V` alone, and
some with `L`: *De Trinitate* had no chapter 5 in any of its 15 books. `+CAPUT V:WORDS` in a division puts one back
before the words it stood before. The places are known from the first verse of the chapter in commentaries on the Bible,
from Migne's summaries, and for *De Trinitate* from the critical text in The Latin Library, which has `[V 8]`. Not
restored, for want of a second text: *De perfectione iustitiae hominis* 5, Hincmar's *De divortio* (5th question),
Prudentius' *Annales* 5 and single chapters in letters and sermons of Leo and in Haymo's *Epitome*.

Where a chapter of Augustine begins within a numbered paragraph, both have its number, as he is cited: *trin.* 5.4.6 and
5.5.6, *lib. arb.* 2.19.50.

### Popes and later writers (Latin Wikisource)

The same source, terms and importer: 79 works in `tool/migne_popes.json` from volumes 87 to 217. 57 popes (one of them, Anacletus II, an antipope) from Martin I (649)
to Innocent III (1216), most with one work, *Epistolae et privilegia*, whose letters have the numbers of Migne, by which they are cited (`%,¶`: letter and paragraph). 4,200
letters are found so. Some sixty more have lost their number on the wiki and stand at the end of the letter before. Paul I and Gregory III have no numbers there: their letters
are counted. Innocent III has nine more works, among them *De contemptu mundi*, the *Mysteria* on the mass and the register on the empire. Two later writers are Eckbert
of Schönau and Bernard of Cluny; more may follow.

**What is missing there.** Eugene III's letters 50 to 99 and 240 to 299: two pages of the wiki repeat the first one instead, and the page with 240 to 299 does not exist. The *Registrum* of
Gregory VII: only his councils are there. Of Innocent III's register, books 12 and 13 up to letter 99. Migne's introductions and the notes of Binius and Labbe between the councils are part of
the text.

**What the letters need.** Roman numbers above 500; numbers that have lost their point (`XVIII Privilegium`), which is put back only where the number before or
after them fits; a letter that begins in the line of the last, after its source in square brackets; the year before the number (`(Anno 863.) XXXVI.`). The lists of contents that
the wiki puts first (`- I. Ad Hugonem...`) are left out.

**Left out**: Simon Aurea Capra *De excidio Troiae* and Eberhard's *Graecismus*, which are not Migne's but after modern editions, and pieces of a page or two.

### Councils and liturgy (Latin Wikisource)

The same source, terms and importer: 47 works in `tool/migne_councils.json` from volumes 56 to 142, 1.46 million words.

- **Canon law**: the *Hispana* with its 73 councils (`%CONCILIUM,%,¶`: council, canon, paragraph; *46.1* is the first canon of the first
  council of Toledo) and 103 decretals, and the *Excerpta canonum* by book and title; the *Codex canonum* that Quesnel edited; the old Latin of the canons of
  Nicaea and Sardica; the acts of Cividale (796), Paris (825) and Limoges (1031); Irish canons, Edgar's canons, the *Liber diurnus*, and formularies for letters and elections.
- **Rules for monks**: of Tarnat, of Paul and Stephen, and of two unnamed fathers.
- **Liturgy**: the *Missale mixtum* and the *Breviarium Gothicum* of Cardinal Ximénez by feasts and days, the breviary in eight works (its psalter
  by psalms, its hymns by hymns); *Ordines Romani* I to XV, the first ten in one work; the *Missa Illyrica*, Mone's Gallican masses, the mass of the
  Ethiopians, prayers of Grimald of St. Gall, and orders for baptism, ordination, dedication and penance.

**What to know.** Feasts, days and hymns have no numbers in Migne and are counted. Where a heading was lost on the wiki, the next text stands in the feast or council before.
The spelling of the hymns and psalms (*ymnus*, *triumfus*, *pulbis*) is that of the old manuscript they are printed from. The orders of volume 138
are after manuscripts of Vienna, Rheinau and other places, which the headings name; that of penance has a confession in Old High German. The *Liber diurnus* has Garnier's introductions to the chapters.

**Left out**: the page `Missale mixtum/II`, which has the pages 4 to 13 once more; the second half of the hymns, which is the first once more; Bellarmine's treatise before
the acts of Paris; the eighth-century councils of Germany (volume 89), where the wiki has lines in the wrong order; and the *Prisca*, whose councils cannot be told apart there.

**The *Glossa ordinaria*.** The text of volumes 113 and 114 is the same as the notes of our Vulgate, which contain 95 to 99 of a hundred of its passages in
each book. The gaps are short (some 900 words in Exodus, 700 in Numbers). So it is not here a second time. Only the commentaries on the first twenty psalms and on the four gospels,
which Migne prints with it as Walafrid's, are not among those notes; they are with the Carolingian writers.

### Catalog and unvocalized texts

[`cstr/crispfolio-sources`](https://huggingface.co/datasets/cstr/crispfolio-sources) now uses
an author/work/source/variant catalog:

```text
authors/<author>/works/<work>/<source>/<variant>.<ext>
catalog/authors.jsonl, works.jsonl, sources.jsonl, variants.jsonl
manifest.jsonl
audit/
```

At HF commit `8e8c39816eb9d2313b17e2af9f448aaf472d17e8` it holds 1,738 files (744.0 MB, 160 authors,
1,533 works, 1,674 sources, 1,738 variants). `tool/build_hf_catalog.py` checks every file and writes
the catalog, manifest, dataset card and audit snapshots; the old source-first paths were removed.
Existing app collections still name the fixed commit `ddcb489`; new catalog collections name
`8e8c39816eb9d2313b17e2af9f448aaf472d17e8`. `tool/mirror_vetera_novis.py` and
`tool/aggregate_hf.py` now follow the catalog paths and leave the root catalog files to
`build_hf_catalog.py`.

Unvocalized test collections (all store-safe): `byzantine-nt` (27 CC0/public-domain Byzantine
Greek NT books, 3.7 MB), `greek-nt-editions` (135 books across five public-domain unaccented
Greek NT editions, 8.3 MB), `ben-yehuda` (715 unpointed Project Ben-Yehuda Hebrew works, 22.8 MB),
`tosefta` (33 unpointed Lieberman tractates, CC BY 4.0, 5.5 MB), `sefaria-classics` (10
public-domain Hebrew works, 26.0 MB), `midrash` (21 works, 18.7 MB) and `minor-tractates` (13
works, 0.7 MB). The PBY selection was audited per work from the HeOCR/htext rights index and
creator death-year table; Sefaria works use its per-version registry and each JSON file's own
`license` field (17 registry hashes differed because Sefaria regenerated JSON; licences checked).
Tests of the crisp-diacritics fonts on these corpora and the problems found are recorded in
`CrispStrobe/crisp-diacritics/PLAN.md`.

### Pointed Hebrew from Sefaria

The **sefaria-vocalized** collection keeps the vowel points of the supplied editions. Bahya ibn
Paquda’s *Duties of the Heart* is Judah ibn Tibbon’s Hebrew translation. The translator of
Maimonides’ *Guide* in the separate unpointed collection is Samuel ibn Tibbon. The collection also includes *Sefer HaChinukh*, *Sha’arei Teshuvah*, *Mesillat Yesharim*, *Pirkei DeRabbi
Eliezer* and *Sifrei Devarim*. Sefaria credits Louis Finkelstein’s edition and Dan Beeri’s 2026
punctuation for *Sifrei Devarim*. The pointing may contain errors.

All 37 downloads are pinned to the same mirror revision and verified against the Sefaria export digests.
The 24 CC0 Bible commentaries cover all five Torah books for Kli Yakar, Or HaChaim, Ramban
and Sforno, plus Radak on Genesis and Rashi on Amos, Jonah and Job.

Solomon ibn Gabirol’s *Azharot* and *Keter Malkhut*, Saadia Gaon’s *Sefer Hamitzvot*,
*Bnei Machshava Tova*, *Mei HaShiloach*, the Warsaw 1885 Hebrew *Wisdom of Solomon*
and the *Pesach Haggadah* extend the selection to poetry, Hasidic writing, the Apocrypha
and liturgy. Some Haggadah passages are in Aramaic and some rubrics lack points.

The [Sefaria export index](https://github.com/Sefaria/Sefaria-Export/blob/b271cadec2cb978599a7742a7626eefc37a41cfa/books.json)
identifies each version by name and URL. We checked the licence in each Hebrew JSON against
the corresponding versions API on 26 December 2026. The current *Sha’arei Teshuvah* file and
API both give CC0, resolving a discrepancy in the older registry. *Pirkei DeRabbi Eliezer* is
labelled public domain. The download checks each file against its SHA-256 digest before
importing. A new mirror revision can be pinned independently of the unpointed collections.

To stage the original JSONs before running the full catalog builder, run
`python3 tool/mirror_sefaria_vocalized.py --download --check-versions`. To verify a local
snapshot without network access, run the command without flags. The files are staged
under `build/hf-crispfolio-sources`. This step does not publish them. Changes to source
bytes or rights require a new review. Regenerate the app index with
`python3 -I tool/generate_works.py . sefaria-vocalized` after updating the snapshot.

### Targums, commentaries on the Bible and further pointed works from Sefaria

On 26 December 2026, we read the start of all 7,278 Hebrew files of the export, with their licences and points.
`python3 tool/sefaria_bible_works.py` chooses from them and writes `tool/sefaria_bible_works.json`; then run
`python3 tool/generate_works.py . targums bible-commentaries sefaria-pointed`.

- **`targums`**: Onkelos after the Yemenite Taj, Jonathan on the Prophets, the fragments of the Yerushalmi, and the
  Targums on the Writings. They have the references of the Bible, and stand beside it. The Targum on the Torah that is
  ascribed to Jonathan is left out, see Torat Emet below.
- **`bible-commentaries`**: each commentary is one text, `GEN.1.1`, put together from its books; `rashi` has the Torah
  already. All but 15 of 122,101 places exist in the Hebrew Bible; the others are errors of the files. Introductions are chapter 0.
  Footnotes stand at their words: *Torah Temimah* consists mostly of them. Malbim lacks Leviticus, where he comments on the
  Sifra. For Radak, only Genesis (in `sefaria-vocalized`) and Psalms are free.
- **`sefaria-pointed`**: Ein Yaakov, Ben Sira, the Kuzari, Bechinat Olam, Orchot Tzadikim, Kav HaYashar,
  Sefer HaHiggayon, tales of Nachman of Breslov, laments and a prayer book.

Taken are files that Sefaria gives as public domain, CC0, CC BY or CC BY-SA; a work has the licence of its most bound
part. Files from Torat Emet are left out: Sefaria gives most of them as CC BY-NC, and some as public domain, without a
reason for the difference. Nobody says who pointed the files called “Sefaria Vocalized Edition”.

### Commentaries on the Talmud and the Mishneh Torah from Sefaria

`python3 tool/sefaria_talmud_works.py` chooses the files and writes `tool/sefaria_talmud_works.json` and
`tool/sefaria_acharonim_works.json`; then run
`python3 tool/generate_works.py . talmud-commentaries talmud-novellae talmud-acharonim mishneh-torah`.

- **`talmud-commentaries`**: a text for each commentator and tractate, such as `talmud-commentaries.rashi.berakhot`. `2a.3` has
  what is said on line 3 of leaf 2a in `sefaria.bavli.berakhot`, a line for each comment. All 84,858 places exist in the
  tractates. Taken are only files that number the lines. Pictures, in 152
  comments that describe a shape, are left out, too, with a warning.
- **`talmud-novellae`**: the same for commentaries whose files number only the comments on a page. The import reads the
  tractate, too, and finds the line that each comment quotes ([how, and how often it is right](DESIGN.md#commentaries-on-the-lines-of-the-talmud)).
  All 43,928 places exist in the tractates. Left out are commentaries
  on the Rif (Ran, *Nimukei Yosef*), and Meiri on Eruvin, since the program finds too few of their lines; the *Halachot* of the
  Rosh, which have chapters, not pages (they are in `hebrew-law`); and 17 tractates of Rashba in the new edition of Oraita ("Gerlitz"), which Sefaria
  gives as in the public domain without a reason.
- **`talmud-acharonim`**: later commentaries, from prints of 1861 to 1908 and the Talmud of Vilna. They explain Rashi and the Tosafists
  as well, so the import finds their lines there, too. All 227 were imported: 92,549 comments, no letters lost. *Shita Mekubetzet* on
  Berakhot has the numbers of the lines itself. Chatam Sofer's second series on Chullin and Ketubot has places such as
  `Mahadurah Tanina.2a.3`, which do not stand beside the tractate. Left out are *Haflaah* and *Chiddushei HaRim*, since too many
  lines are wrong; Azulai (editions of 1959 and 1960) and Yosef Chaim of Baghdad (2019), which are new; and *Arukh LaNer*, Jacob
  Emden, *Shita Mekubetzet* on Ketubot and others whose licence Sefaria does not know.
- **`mishneh-torah`**: a text for each book, `Repentance.1.1`, with its treatises in the order of Maimonides.
  Sefaria's copy of Wikisource lacks 86 sections of eight treatises, such as chapter 8 of *Damages to Property*, chapter 3 of *Virgin Maiden* and
  most of chapter 2 of *Vows*. Inside chapter 8 of *Appraisals* and chapter 17 of *Forbidden Intercourse*, sections are lost, so the numbers after them are
  wrong. `tool/mishneh_torah_gaps.py` takes these sections and the two chapters from Hebrew Wikisource itself, by Wikimedia's dump of
  December 2023, and writes them (CC BY-SA 4.0, 127 sections, 6,100 words) to `packages/folio_import/lib/src/mishneh_torah_gaps.g.dart`. The import fills
  them in.
- **`mishneh-torah-commentaries`**: `python3 tool/sefaria_maimonides_works.py` chooses them and writes
  `tool/sefaria_maimonides_works.json`; then run `python3 tool/generate_works.py . mishneh-torah-commentaries`. A text for each commentary
  and book, `mishneh-torah-commentaries.migdal-oz.nashim`, with the places of `mishneh-torah`, such as `Divorce.2.5`, and a line for each
  comment. Most files are of Sefaria's “Friedberg Edition”, without the year of a print, so the rules are those of the
  [library](#jewish-law-thought-and-mysticism-and-the-mishnah-from-sefaria). All 291 were imported: 10.8 million words at 35,048 places,
  no letters lost. 24 places are not in `mishneh-torah`, mostly since the prints count the sections otherwise. Left out are Ra'avad, *Maggid Mishneh*, *Kessef Mishneh* and
  *Lechem Mishneh*, which are after Torat Emet or have no known licence; *Even HaAzel*, *Avodat HaMelekh*, *Chemdat Yisrael*, *Ma'asai
  LaMelekh*, *Kevod Melakhim* and *Yekhahen Pe'er*, which are too late; *Yad David* and Zalman of Vilna, whose authors we could not
  tell; and Steinsaltz (CC BY-NC).

  *Kessef Mishneh* (14 texts, 1.1 million words) is from Hebrew Wikisource, which has all 83 treatises, by Wikimedia's dump of December
  2023. The app gets each page from Hugging Face's interface to that dump, and checks its SHA-256. `python3 tool/wikisource_maimonides.py`
  finds the pages. They have only the chapters, so the import finds the halakhah by the words that a comment quotes
  ([how, and how often it is right](DESIGN.md#kessef-mishneh-and-maggid-mishneh)). The dump lacks what Wikisource makes with templates: about 1,450 references, mostly pages
  of the Talmud, 609 of them in *Shoftim*. The import warns of these.

  *Maggid Mishneh* (3 texts, 90,000 words) is from there too, but only some chapters: *Shabbat* 1–10, the whole of *Rest on the Tenth of
  Tishrei*, *Fasts*, *Megillah and Hanukkah*, *Plaintiff and Defendant* and *Inheritances*, *Leavened Bread* 1–5, 7 and 8, *Creditor and Debtor* 1–9,
  and single chapters of others. Four lines on *Forbidden Intercourse* are left out.
- **Midrash Rabbah**: only *Bereshit Rabbah* is free, and in `sefaria` already. Sefaria gives the other parts as CC BY-NC.

### Hebrew books from Wikisource

`hebrew-wikisource` has books that Sefaria lacks, or gives only without a clear licence. `python3 tool/hebrew_wikisource.py FOLDER` finds
their pages in Wikimedia's dump, which it keeps in the folder, and writes `tool/hebrew_wikisource.json`; then run
`python3 tool/generate_works.py . hebrew-wikisource`. The tool has the pages of each book in the order for reading. The app gets up to a
hundred pages at once from Hugging Face's interface to the dump, and checks the SHA-256 of the whole book. A paragraph is a
passage: `Genesis.4.2` in *Yalkut Shimoni* is paragraph 2 of section 4.

- **Chosen** are books that are whole or nearly so. Their authors died by 1933; *Meshekh Chokhmah*, the latest, came out in 1927, and *Chafetz Chaim on Sifra* about 1911. The books say
  nothing of another site as their source, and have no notes or brackets of an edition of our time.
- **Not chosen**, for the time being: the Maharal's *Netzach Yisrael*, which has the brackets of a new edition; Parts 2, 4 and 5 of the *Tanya*, since the points of
  Part 2 are from Torat Emet, and the page does not say whose those of the other two are; books of Rabbi Nachman's circle from the site
  breslev.eip.co.il; *Torah Or*, without *Bo*, *Beshalach* and *Yitro*; the Rashba on the Talmud, whose edition is not known.
  *Gur Aryeh*, *Magid Meisharim* and *Gevurot Ari* have additions of our time. In *Tur Bareket* and *Sefer Karnayim* Wikisource puts names and quotations into
  templates, so words are missing in one place of twenty. *Parashat Derakhim* and *Yikkavu HaMayim* are full of errors from a scan. *Midrash LePerushim* has 43 of
  70 sermons, *Ayil Meshulash* none of its 102 drawings, and the page of the Zohar does not say where its text is from.
- **Gaps in the source**: 47 numbers of *Yalkut Shimoni* have no page (19 of 966 in the Torah, 28 of 1,085 in the Prophets and Writings). Some
  may be with the section before. *Menorat HaMaor* lacks rule 6 of lamp 3, on marriage, and *Chavot Yair* responsum 34, and *Derekh Chaim* Avot 1:7, 9 and 11 and
  5:3 and 16. About 4,600 references are lost,
  since the dump has nothing of what a template makes. The import warns of these.
  Abarbanel lacks Genesis 50, Exodus 5, 11, 36 and 37, and Numbers 18, 30, 34 and 36; some of these he may have explained with the chapter before. *Tochachat Chayim* lacks
  the portions from *Shemot* to *Yitro*, *Chana Ariel* six portions, and *Berit Menuchah* the ninth way. *Asarah Maamarot* has Part 1 only, *Tosafot Yeshanim*
  Yoma, Keritot and most of Yevamot.
- **Left out**: names of categories, tables of contents, and indexes with the pages of a print. In *Tzurat HaOlam*, what Wikisource says about its author, too.
- **On the Talmud**: *Shitah Mekubetzet* on Ketubot (1.1 million words) and Rabbeinu Chananel on Shabbat (103,000), which our copies from Sefaria lack.
  `Chapter 3 Leaf 39.17` is paragraph 17 of leaf 39; from chapter 9 on there is a page for the chapter only, and the leaf stands in the text. Rabbeinu Chananel
  passes over some leaves with legends, such as 88b to 90a. Meiri on Eruvin, Berakhot, Shevuot and Makkot is not chosen: no page says which edition it is.
- **Poems**: 56 pointed poems by Solomon ibn Gabirol, Judah Halevi, Abraham and Moses ibn Ezra, Simeon ben Zemah Duran, Israel Najara, Shalom
  Shabazi and five others, 6,700 words. `3.2` is line 2 of poem 3. Each is a page of its own with notes and links around it. These have no points,
  so the import takes the pointed lines only. *Keter Malkhut*, the dirges, the penitential prayers and those for the feasts are in the library from Sefaria already.
  Not chosen are songs whose author is not named or not known by date.

### Arabic lexical and morphology benchmarks

The Arabic Gazetteer and Arabic Entity Atlas supply reusable spelling evidence. The public NoorGhateh sample supplies a small manual morphology reference reserved for evaluation. [Pinned versions, license terms and annotation scope](ARABIC-RESOURCE-REVIEW.md#arabic-name-and-morphology-evidence)

### Arabic books from Wikisource

`python3 tool/arabic_wikisource.py FOLDER` finds the pages of `arabic-wikisource` in the same dump, in its Arabic part, and writes
`tool/arabic_wikisource.json`; then run `python3 tool/generate_works.py . arabic-wikisource`. A paragraph is a passage: `3.12` is
paragraph 12 of page 3, and `345` paragraph 345 of a book on a single page.

- **Chosen** are books by authors who died before 1800, whole or nearly so. Six have vowel points throughout: *Muḫtār al-Ṣiḥāḥ*,
  *al-Miṣbāḥ al-munīr*, *al-Mustaṣfā*, *Kitāb al-miḥan*, al-Ǧaṣṣāṣ's *Fuṣūl* and ʿIzz al-Dīn's *Qawāʿid al-aḥkām*. Others, such as *Fiqh al-luġa* and *al-Muqtaḍab*, have some. Mostly Wikisource does not say which print a text is from.
- **74 treatises**, 545,000 words, of 1,400 to 15,000 words each: al-Kindī's *On First Philosophy* and three others, al-Ġazālī's *Munqiḏ min al-ḍalāl* and four others,
  Averroes' *Decisive Treatise*, Abū Bakr al-Rāzī, al-Ḫūnaǧī and Mullā Ṣadrā on logic, al-Samawʾal and Ibn Ḥazm against Judaism, al-Ǧāḥiẓ against Christianity, creeds and
  letters of Ibn Qudāma, Ibn Taymiyya and others, 27 booklets on hadith, Ibn al-Kalbī's *Idols*, Ibn Faḍlān's travels.
- **Also from elsewhere**: the *Fihrist*, *Miʿyār al-ʿilm*, *Tahāfut al-falāsifa*, *al-Mustaṣfā*, *Bidāyat al-muǧtahid* and the *Iḥyāʾ*, whole, from OpenITI. Those copies may
  not be used commercially and are not in the versions for app stores; these are free. The *Canon*, al-Battānī's astronomical book and Averroes on the *Prior Analytics* are in `alcorpus` as well.
- **Not chosen**: books of which Wikisource has only parts, such as Yāqūt's *Muʿǧam al-buldān* (3 of 5), al-Muqaddasī, al-Qazwīnī and
  *ʿUyūn al-anbāʾ*; al-Yaʿqūbī's *History*, full of errors from a scan; texts from a site or a modern editor or translator, such as
  Avicenna's *Naǧāt* and Nāṣir-i Ḫusraw; what the library has already.
  Nor these: *Darʾ taʿāruḍ al-ʿaql*, *al-Ǧawāb al-ṣaḥīḥ* and *Badāʾiʿ al-fawāʾid*, with headings that seem to be of a modern editor; *Taqrīb al-Tahḏīb*, *al-Rūḥ*,
  *al-Furūsiyya*, *al-ʿUṯmāniyya*, al-Naǧāšī and Ibn Ḥibbān's *Sīra*, with many words that an editor added in brackets; *al-Muġnī*, the *Muṣannaf* of ʿAbd al-Razzāq,
  *Madāriǧ al-sālikīn*, *Kitāb al-ʿayn*, *al-Tīǧān* and Ibn al-Hayṯam's *Optics*, of which much is missing; *Miftāḥ dār al-saʿāda*, copied from another site.
  Of the treatises not these: al-Fārābī on politics, *al-Adab al-ṣaġīr*, *ʿAqīdat al-Ṭaḥāwī*, *Lumʿat al-iʿtiqād*, Aḥmad ibn Ḥanbal against the Ǧahmiyya, Ibn Ḥazm's
  *Nubaḏ* and others, with headings of a modern editor; al-Abharī's *Īsāġūǧī*, al-Ṣābūnī and al-Siǧzī, with an editor's words in brackets.
- **Verses are missing** where a template held them, since the dump has no templates. For this *Kitāb al-zahra*, an anthology that was here for a short time without its poems, is gone,
  and Ibn Šuhayd's *al-Tawābiʿ wa-l-zawābiʿ* and al-Sīrāfī on the grammarians of Basra were not taken. The *Iḥyāʾ* lacks about 14 verses. Two arithmetic books, *Ḫulāṣat al-ḥisāb* and
  *Raqāʾiq al-ḥaqāʾiq*, were not taken either, since tables or numbers are missing.
- **Ibn Kathīr's *al-Bidāya wa-l-nihāya*** is in 14 volumes, and the book on the end times is a work of its own. Wikisource has each volume twice, as sections
  and on a single page; the library takes the sections. About 900 words are only on the single pages, such as the year 537 and some lives of the
  year 74 and after. The year 317, out of place there, stands between 316 and 318 here.
  `[ص:401]` is the number of a printed page in this work and is left out; in other books, and twice here, it cites sura 38.
- **Gaps in the source**: al-Idrīsī lacks climate 7, part 1, and Ibn Khaldūn his preface. *Fiqh al-luġa* is the first of
  two parts. Of al-Ġazālī's *Iḥyāʾ* there are the preface and books 1 to 28 of 40, of Avicenna's *Canon* books 1 and 3 of 5, and of Ibn Isḥāq parts 1 to 4.
  The manuscript of Ibn Ḫuzayma ends in the book on the pilgrimage. The blessings after the names of the Prophet and his companions are templates at Wikisource and so are not in the dump; the import
  warns of about 108,000 places.
- **Left out**, with a warning: the numbers of printed pages (6,100 in *al-Mabsūṭ* and 1,500 in *al-Muwāfaqāt* stand within a sentence; a passage begins there), names of categories, and what a typist or a modern editor says of the book, such
  as the introduction to al-Ḏahabī's *Taḏkirat al-ḥuffāẓ*, and 28 headings in Averroes' *Decisive Treatise*.
- **Headings** are the names of the pages, and short lines without a stop that begin with words such as *bāb*, *faṣl* or *ḏikr*, about 7,300 of them. In a book without
  such words, for example *al-Buḫalāʾ*, they stay ordinary lines.

### Persian books from Wikisource

`python3 tool/persian_wikisource.py FOLDER` finds the pages of `persian-wikisource` in the same dump, in its Persian part, and writes
`tool/persian_wikisource.json`; then run `python3 tool/generate_works.py . persian-wikisource`. `3.12` is paragraph 12 of page 3.

- **Three books**, whole: *Zinat al-Majales* of Majd al-Din Mohammad Hoseyni, called Majdi, in nine parts of ten chapters each; and two Sunni works of controversy from Delhi,
  *Ezalat al-Khafaʾ* on the caliphs and *Tohfeh-ye Esna ʿAshariyyeh* on the Twelver Shia. Wikisource names no edition. The first lines of *Zinat al-Majales* seem to be out of order there.
- **Not chosen**: what is here from Ganjoor, such as *Kalileh va Demneh* and Attar's *Tazkerat al-Owliya*; books of which only the first part is there, such as Narshakhi's *History of Bukhara*, *Jahangosha-ye Naderi*
  and the *Nezam al-Tavarikh*; and what seem to be editions of our time, with notes, such as *Tafsir-e Qorʾan-e Pak*, the *Taqvim al-Tavarikh* and the Shah's journey to Mazandaran.
- **Left out**, with a warning: the words "translation […]" that someone put after Arabic quotations in the *Tohfeh*. The blessings after the names of the Prophet and his companions were
  templates in the *Ezalat al-Khafaʾ* and are missing, in about 5,400 places.

### Modern Greek works from Wikisource

`python3 tool/greek_wikisource.py FOLDER HOMER` finds the pages of `greek-wikisource` in the same dump, in its Greek part, and writes
`tool/greek_wikisource.json`; then run `python3 tool/generate_works.py . greek-wikisource`. HOMER is the folder `data/tlg0012` of
[canonical-greekLit](https://github.com/PerseusDL/canonical-greekLit). `3.12` is paragraph, verse or speech 12 of page 3.

- **Verses of Homer.** `4.393` of the *Iliad* and the *Odyssey* is the line that renders verse 4.393 of the Greek, so that the translation stands beside it. Wikisource does not number the lines, and in 30 of the 45 books
  their count is not Homer's. The tool compares the words and names of both texts and finds the verse that the translator passed over, or made two lines of. Some fifteen of these places were compared by eye.
- **12 translations**: the *Iliad* of Polylas, the *Odyssey* of Eftaliotis (books 1–21, he did not finish it), *Agamemnon* and *Eumenides* of Gryparis, *Prometheus* of Zervos, Lucian's *Alexander* of Kondylakis,
  the *Georgics* of Theotokis, the Gospels of Pallis, *Hamlet* of Polylas, *Macbeth* and *Romeo and Juliet* of Vikelas, Molière's *Bourgeois gentilhomme* of Polemis. In plays, each word has its speaker.
- **35 works written in modern Greek**, from the *Ellinikí Nomarchía* of 1806 to the first decades of the 20th century. All writers and translators whose names are known died by 1955.
- **Incomplete**: Psycharis' *Το ταξίδι μου* lacks the prologue and chapters 1–8 in the dump, Anninos' *Αττικαί ημέραι* the last 6 of 25 pieces, *Το δαχτυλίδι του Γύγη* two pages of the print.
- **Not chosen**: Pallis' *Iliad*, whose book 13 is missing; Gryparis' *Seven against Thebes* and a *Lysistrata* with many wrong signs; Aristotle's *Parva naturalia* of Gratsiatos, whose dates we did not find;
  Venizelos' Thucydides, which came out in 1940; the *Erotokritos* and the *Chronicle of the Morea*, which follow editions of our time; the *Old and New Testament* and *Η κατάκτηση του ψωμιού*; unfinished pages of Delta, Palamas and others.
- **Left out**, with a warning: categories, links to other languages, tables of contents, numbers of verses in Palamas and of notes in Andreadis. The names of chapters come from the tables of contents.
  Lines of a print are put together to paragraphs, and words that were divided at their ends.

### Latin works from Wikisource

`python3 tool/latin_wikisource.py FOLDER` finds the pages of `latin-wikisource` in the same dump, in its Latin part, and writes
`tool/latin_wikisource.json`; then run `python3 tool/generate_works.py . latin-wikisource`. A paragraph is a passage, and so is a verse of
a poem: `3.12` is paragraph 12 of page 3, and `345` paragraph or verse 345 of a work on a single page.

- **Chosen** are works that the library lacked, by authors who died long ago, whole or as far as they were written or are preserved: four ancient ones, and medieval
  and early modern philosophy, history, letters, poetry and science up to Linnaeus, and the thesis of Jean Jaurès (1892). Mostly Wikisource does not say which print a text is from.
- **Not chosen**, since they seem to come from the *Philological Museum*, whose editions are of our time: Polydore Vergil's *Anglica historia*, Bernard André on Henry VII, the trial of Henry
  Garnet, Campion's epigrams and elegies, Gentili's *Solymeis*, Fletcher's *Locustae*, Buchanan's *Detectio* and other plays and poems. For a like reason not these: Aquinas *De unitate intellectus* and *De regno*, the
  *Chronica Rotensis*, Xenophon of Ephesus in Latin, the *Summa dictaminis* of Thomas of Capua, and the commentary on *De anima* III published in 2013.
- **Nor these**: the decrees of Trent, with gaps; Rheticus' *Narratio prima* and the *Compendium maleficarum*, full of errors from a scan; Birgitta's *Revelationes*, whose pages are mostly markup;
  Boccaccio's *De mulieribus claris*, Salutati *De laboribus Herculis* and *Ysengrimus*, of which there are only parts; Abelard's logic, with many words added in brackets; what `latin-library`,
  `scta` or the collections from Migne have already.
- **Gaps in the source**: the *Epistolae obscurorum virorum* are the first part only, and Nestor's chronicle ends in 1050. Rows of dots in Henry of Huntingdon, 82 paragraphs with them, seem to mark what an
  editor left out, mostly beside words of Bede and Eutropius. Philoponus is the part on *De anima* III 4 to 9 that Moerbeke translated. Hyginus lacks the fables that the manuscript lacked. On a few title pages words run together, where a line ended.
- **Left out**, with a warning: names of categories and links to Wikisource in other languages, lists of the pages, the numbers of verses in the margin and of printed pages or leaves, and the
  notes on the editions below Cardano's life and above *De Paulino et Polla*.
- **Joined lines**: Ockham, Cajetan and two treatises of Grosseteste have the lines of a print or a screen. The import joins them, and words that a hyphen divided.
- **Headings** are the names of the pages, lines in capitals, numbers alone, and lines that begin with *Liber*, *Caput*, *Ad v.* and the like, or, in Peter Comestor, *De*.

### Jewish law, thought and mysticism, and the Mishnah, from Sefaria

`python3 tool/sefaria_library_works.py` chooses the files of `mishnah-commentaries`, `hebrew-law`, `hebrew-responsa`, `hebrew-thought`
and `hebrew-mysticism`, 448 texts with 102 million words, and writes `tool/sefaria_library_works.json`. Then run
`python3 tool/generate_works.py . mishnah-commentaries hebrew-law hebrew-responsa hebrew-thought hebrew-mysticism`.

The rules, by the years in Sefaria's catalogue and a few that the script adds:

- The licence of the file is public domain, CC0, CC BY or CC BY-SA. It is not after Torat Emet, Oraita, or an edition with notes of
  our time, such as those of the Maharal.
- All authors died by 1955. The edition is of 1930 or earlier; where the file names none, the authors died by 1925, or the
  work was out by 1910, as *Mishnah Berurah* was. Philo, Amiel, Rav Kook's *Orot* and *Kaf HaChayim* are left out by this.
- A file for each volume makes a text of its own, `hebrew-law.tur-orach-chayim`; one for each tractate or book, a text together,
  `hebrew-law.rosh` with `Berakhot.1.1.1`, `hebrew-thought.etz-yosef-on-midrash-rabbah`.

A comment on the Mishnah has the place that it explains, `Berakhot.1.1`, so that it can stand beside the pointed Mishnah (`mishnah`).
*Yachin* and *Boaz* have numbers of their own. The commentaries on the Rif only say the page, so they are texts to read by themselves.

Thirty-six texts in `hebrew-law` stand beside the four parts of the Shulchan Arukh in `sefaria-classics`: *Magen Avraham*, Taz, Shakh,
Sma, *Mishnah Berurah*, *Biur Halacha*, *Be'er HaGolah*, the Vilna Gaon and others. The files number the comments on a chapter only, but the
Lemberg edition of the Shulchan Arukh has each number as a mark (`data-commentator`) at the words that it explains, and the import takes the
section from there: `1.2.3` is comment 3 on chapter 1, whose mark is in section 2. In the same way, *Beit Yosef*, *Bach*, *Drisha*,
*Prisha* and *Darkhei Moshe* stand beside the first three parts of the Tur (`hebrew-law.tur-orach-chayim`), where nearly every chapter
is one section. In *Choshen Mishpat* the marks have other numbers than the comments, but the comments have those of the sections: their first
three words stand in the section with the same number in 50 to 58 % of the cases, in the one before or after it in 4 to 6 %. 179 of the 11,584 are at
sections that this print does not have. *Darkhei Moshe* only counts its comments there, and most of them have no mark, so it is a text by itself.
353 of the 189,479 comments with marks have none, and `0` in place of the section.
Eighteen more only say in words what they explain: the glosses of Akiva Eiger, Chatam Sofer, *Chokhmat Shlomo*, *Levushei Serad*, *Yad
Ephraim* and others. The import reads the section from that ([how](DESIGN.md#glosses-on-the-shulchan-arukh)); 1,187 of the 16,751 do not
tell it, and have `0`. *Dagul MeRevava*, *Eliyah Rabbah* and others whose sections are not found are texts to read by themselves. *Mishnah Berurah* begins with chapter 187, since Sefaria has the chapters before it only without a known licence.

`yerushalmi-commentaries` has *Penei Moshe* and *Mareh HaPanim*, *Korban HaEdah* and *Sheyarei Korban*, the Ridbaz and his *Tosafot
HaRid*, and glosses of the Vilna Gaon, Azulai, Lonzano, David Oppenheim, Moses Sofer, Elijah Guttmacher and Mordechai Yafeh Margaliyot.
The script writes them to `tool/sefaria_yerushalmi_works.json`. `1.1.1` is the place in `sefaria.yerushalmi.berakhot`; ten of the 31,666
places are not in the tractates. Sefaria does not know the licence of *Noam Yerushalmi* and Sirilio, so they are left out.

Every Hebrew letter of the files is in the texts or their notes, but for 219 that number things. The import warns of 238 pictures.

### Pointed Hebrew from Project Ben-Yehuda

The **ben-yehuda-pointed** collection has 392 works with the points of their printed editions, as the volunteers
typed them: *Sefer HaAggadah* by Bialik and Ravnitzky in six parts (368,000 pointed words), legends by Levner, the
fables of Berechiah ha-Nakdan after Mantua 1557, poetry by Wessely and Abraham Dov Ber Lebensohn, and Hebrew
translations of Byron, Schiller, Heine and the Grimms.

All authors and translators died by 1955, and the project says that the works are in the public domain in Israel.
For the United States, each work has one of these reasons in its entry:

- All authors and translators died by 1925 (684,000 words). Israel protects works for 70 years after death, so these were
  free there on 1 January 1996, and the United States restored no copyright in them.
- The edition is of 1930 or earlier (60,000 words), or of 1557 (19,000 words).
- *Sefer HaAggadah* first came out in Odessa in 1908–1911.

Left out are works whose edition the dump does not name, and editions by scholars and publishers of our time, such as
those of the poems of Ibn Gabirol and Judah Halevi: their points can be an editor's own work.

The import takes each file from the pinned commit of the dump and checks its SHA-256 digest. Notes at the end of a
file go to the word that has their number; all 25,429 have found theirs. To choose the works anew, run
`python3 tool/pointed_ben_yehuda.py`, then `python3 tool/generate_works.py . ben-yehuda-pointed`.

### Authors of Project Ben-Yehuda who died by 1925

The **ben-yehuda-classics** collection has 1,281 further works, most without points: novels by Smolenskin and Braudes, histories by
Schulman and Fuenn, Krochmal's *Guide of the Perplexed of the Time*, *Paradise Lost* and *Othello* in Salkinson's Hebrew,
*Daniel Deronda*, *Uncle Tom's Cabin*, the *Life of Judah* by Leon Modena, and 50 poems by Abraham ibn Ezra. Works of less
than 5,000 words stand together, a text for each author, with their titles above them.

All authors and translators died by 1925, so that the reason in the section before holds for all: free in Israel before 1996, and
therefore in the United States. Left out are

- editions of our time, some 400 works. Many have notes or introductions by an editor whom the dump does not name. We found them by
  the years they mention: an introduction to Berdyczewski of 1984, notes of the 1930s in the history of Yavetz;
- works without a named edition, 1,676 of authors since 1740;
- 11 works by Sholem Aleichem and a few by others who also wrote in Yiddish or German: the dump names no translator;
- almost all medieval poets. The dump has their poems after editions by Habermann, Jarden, Schirmann, Levin and others, and for many
  names none. Ibn Ezra's are after Kahana, Warsaw 1894.

The import checks one digest for all files of a text. All 9,420,697 words of the files are in the texts and their notes. To choose the
works anew, run `python3 tool/ben_yehuda_classics.py`, then `python3 tool/generate_works.py . ben-yehuda-classics`.

### Hadith (unvocalized Arabic)

`hadith` contains the nine Open-Hadith-Data collections (62,169 hadiths, 36.9 MB) in clean
unvocalized Arabic CSV, one passage per hadith. The database is under ODbL 1.0 and its contents
under DbCL 1.0; it is therefore download-only and omitted from store builds. The underlying
Arabic hadith texts are public domain; the CSV was originally prepared by IslamWare
(`ceefour/hadith-islamware`). The upstream repository's vocalized files with commentary were not
mirrored. The new `LicenseRef-ODbL-1.0` entry in `folio_core` carries the share-alike flag.

### The Plato Reader

The `plato` collection follows [The Plato Reader](https://plato.johnhboyer.com) by John H. Boyer
(code MIT, `johnhboyer-sys/plato-reader`, commit `2042e5abe12b1db32bdecd5747a51032e20e5dd3`).
It carries the 36-work Thrasyllan canon in Burnet's Oxford text (released CC0 1.0 in the project's
`corpus/greek`), the facing public-domain Loeb translations by Fowler, Lamb, Bury and Shorey
(taken through Perseus TEI encoding, CC BY-SA 4.0), and Jowett's third edition (1892, public
domain) for twelve works with aligned rows distributed under CC BY-SA 4.0. Rows are Stephanus
sections (`2a`, `17a`, …) with the printed Greek sigla and English speaker lead-ins; one JSON row
list per work and variant lives under
`authors/plato/works/<work>/plato-reader/{grc,eng,jowett}.json`. Snapshot and per-book source hashes:
`tool/plato_works.json`. Only text rows are mirrored: the reader's Morpheus/LSJ morphology is not,
and the texts have no lemma or morphology layers themselves. Add the GLAUx edition of the same work
as a reading aid for word analysis (the Greek work IDs are `tlg0059.tlgNNN.plato-grc`, so the app
finds `glaux.0059-NNN` automatically). The Greek texts are store-safe; the English and Jowett
variants are download-only and omitted from store builds.

### Aristotle

The `aristotle` collection follows [The Aristotle Reader](https://aristotle.johnhboyer.com) by
John H. Boyer (code MIT, `johnhboyer-sys/aristotle-reader`, commit
`82e392f93282ac0c16764129d475db1fe89d284c`), together with Project Gutenberg German
translations. It contains 47 works (including Porphyry's *Isagoge*): the Greek line corpus
released CC0 1.0 (De Plantis instead CC BY-SA 4.0; Rhetorica ad Alexandrum Greek held); an English facing translation for every work — the Reader's primary where
worldwide public-domain clearance was verified, Perseus TEI under CC BY-SA 4.0 for works whose
primary was not clearable or is the same Perseus translation (Metaphysics, Politics,
Nicomachean Ethics, Poetics, Rhetoric), and the Reader's column-aligned public-domain
secondaries where needed (Owen for Categories, De Interpretatione and Posterior Analytics;
Wallace for De Anima); and three Project Gutenberg German translations by Eugen Rolfes
(*Topik*, *Lehre vom Schluss / Erste Analytik*) and Alfred Gudemann (*Über die Dichtkunst*).
Rows are JSON objects with `ref`, `text` and optional `lines` (`{n, offset}`), one per Bekker
column (for example `1094a`) or synthetic chapter column; `importAristotle` turns the line
offsets into milestone annotations (`1094a1`, `1094a2`, …), so canonical line citations resolve
to their column. German Project Gutenberg files are parsed at their printed Bekker marginalia
and the raw e-texts are mirrored alongside the aligned JSON. Snapshot:
`tool/aristotle_works.json`. Each edition has its own tier. See [edition review](ARISTOTLE_EDITIONS.md) for updated rights, citation evidence and planned extra translations.

### Cleared-source aggregation

Per-item dates, evidence links, verdicts and source hashes are in `tool/hf_clearance.json`.
`tool/aggregate_hf.py` verifies the hashes of the cleared sources and writes them into the
catalog tree of [`cstr/crispfolio-sources`](https://huggingface.co/datasets/cstr/crispfolio-sources);
`tool/build_hf_catalog.py` combines them with all other mirrored collections (1,835 files at
`f6bef50`, plus the 2026-12-27 BKV batch of 195 converted texts). The app exposes the Bonaventure and other
cleared texts through the `bonaventure` (24 works) and `public-domain` (210 works) collections, plus
the separate `scta` collection (210 works; three of its files hold no text). Their readers use `importOcr`, which removes the known
Archive.org/Google digitisation boilerplate while preserving the printed OCR text and its warnings. The Latin
Bonaventure volumes and the Cusanus of 1514 come instead, like all of `patrologia-latina-migne`, as finished packs whose misread words a program has corrected
(`tool/corrected_works.json`, made by `folio_tools/tool/corrected.dart`); the raw OCR stays in the mirror. A build with `--dart-define=FOLIO_STORE_BUILD=true`
(only for Apple's App Store; all other builds have everything) omits every CC BY-NC or share-alike
pack from the catalogue, collections and reading aids.

Not cleared or not open: Open Greek Corpus (81.9M tokens, layer licences to check),
MorphGNT (mixed), STEP Bible datasets (individual licences), Quranic Arabic Corpus (GPL),
Sefaria's Miqra according to the Masorah (CC BY-SA). Models with MIT or Apache-2.0 licences are listed in
PLAN.md, as each needs its own conversion.

## Perseus

Texts and lexica are CC BY-SA 4.0, the treebanks and Morpheus CC BY-SA 3.0 US: usable as downloaded
packs, not inside the app.

## Münster (INTF)

The New Testament Virtual Manuscript Room gives the readings of the manuscripts verse by verse, for
Matthew, Mark, Acts and Revelation in December 2026. Contributions to it are CC BY; the images have
terms of their own and are not used. The readings are asked for when a reader wants them, and not stored.

## Trier (TCDH)

- Wörterbuchnetz has an open JSON interface to 48 dictionaries. No licence for
  the data was found, so articles are linked, not stored.
- FuD exchanges TEI and TSV, so the TEI importer covers it.
- Transcribo's XML is not documented. No published TEI schema was found.

## Names in Greek

`UGARIT/grc-ner-xlmr` by Chiara Palladino and Tariq Yousef is under the MIT licence. It is loaded
from its own page when a reader wants it and converted on the device; we keep no copy.

Names in Latin, German, English and French come from the pipelines that analyse the words
(LatinCy and spaCy).

## greCy, Morpheus and LSJ

- **greCy** (`jmyerston/greCy`, forked at `CrispStrobe/greCy`): the code is MIT, but the models are
  not. The upstream `LICENSE` (since 3.8.2) states that `grc_proiel_*` and `grc_perseus_*` models
  are **CC BY-NC-SA 4.0** because they were trained on the UD Ancient Greek PROIEL (CC BY-NC-SA
  3.0) and Perseus (CC BY-NC-SA 2.5) treebanks; `grc_ner_trf` is CC BY-SA 4.0. The earlier 3.7.5
  release we converted (CrispStrobe's `v1.0-models`) had only the MIT code licence in its repository,
  but the same treebank-derived weights, so we now label those copies CC BY-NC-SA 4.0 too. They are
  download-only, from `models/` in `cstr/crispfolio-sources`, and omitted from builds for Apple's App
  Store. The LOGION pre-training weights have no separate
  licence statement.
- **What CrispFolio already uses:** odyCy (`grc_odycy_joint_sm`, MIT) for fast Greek analysis, and
  three converted greCy pipelines: `grc_perseus_trf` (classical), `grc_proiel_trf` (Koine/NT) and
  `grc_proiel_sm` (small). They supply tokenisation, POS tagging, UD morphology, lemmas and
  dependency parsing; the `names-grc` model is Ugarit's `grc-ner-xlmr` (MIT). The newer Morpheus
  lemmatizer (`morpheus_lemmatizer`/`propn_lemmatizer` in greCy 3.8.2), the `_lg` vector models,
  `grc_perseus_sm` and greCy's own NER model are not ported yet.
- **Morpheus:** `perseids-tools/morpheus` (C) and `jmyerston/ikelos` (pure-Python) are MPL-2.0,
  including the Greek stem library bundled by ikelos; the older `PerseusDL/morpheus` is under
  CC BY-SA 3.0 US; `defense-humanites/libmorpheus` mixes MPL-2.0 with AGPL-3.0-or-later and is not
  used. The old Diogenes copy is GPLv3. MPL-2.0 is allowed for unmodified files, but no Morpheus
  engine is bundled yet; it would need a Dart port or an ikelos-style service. Automatically
  derived analyses from a licensed Morpheus engine are not copied from The Plato Reader, whose
  attribution simply says "Open".
- **LSJ and Lewis and Short:** the complete dictionaries of Perseus (`PerseusDL/lexica`, TEI P4) are
  **CC BY-SA 4.0**, attribution to the Perseus Digital Library with a link required; `lsj-full` and
  `lewis-short` are made of them and left out of store builds. In the Greek file some words have a
  capital Χ by mistake (about 5 % of those with this letter); we keep them as they are. The addresses of
  cited places come from the same files. The `lsj` entry is
  STEPBible's *TFLSJ* selection of full articles for biblical headwords, **CC BY 4.0**, and is
  store-safe. Perseids' `lsj-js` code is MIT, but its vendored LSJ JSON comes from an Archive.org
  upload whose own rights statement is not enough to treat the text as cleared; use Perseus's
  `lexica` terms for any full LSJ distribution.

### Scholarly medieval e-texts

See [MEDIEVAL_ETEXTS.md](MEDIEVAL_ETEXTS.md) for per-edition admission, high-quality TEI download inventory, publication verification and remaining discovery-only sources. The new catalogues use the reviewed openMGH and School of Salamanca edition headers, not raw OCR.

## Greek and English commentary editions

The [Vetera Novis register](VETERA-COMMENTARIES.md) covers 20 paired works.
The [source records](../tool/vetera_commentaries.json) identify the source,
credit, terms, language and translation status of each witness. Greek and
English sections share identifiers. Word links require separate review.

## Cross-Tradition Reception Corpora

See [INTERTEXT_RECEPTION.md](INTERTEXT_RECEPTION.md) for the 4-layer reception pipeline and methodological guardrails:

- **Oxford–BYU Digital Syriac Corpus (`srophe/syriac-corpus`)**: Explicitly **CC BY 4.0** (Tier A, store-safe). Supported via `syriaca-tei` (`importSyriacaTei`), preserving Syriac Unicode text and `http://syriaca.org/work/...` linked-data URIs. **15 landmark witnesses** (Aphrahat Demonstrations 1/3/17/22, Narsai on Jonah/Creation/Flood/Moses/David & Saul/Solomon/Three Children, Peshitta Gospels of Matthew & Luke, Ephrem Nisibis 46 & Nativity 2) are mirrored, independently SHA-256 read-back verified, and pinned in `cstr/crispfolio-sources` @ `72188f7c0ea240887ba5bc413cbd70577e3e393d` (`tool/cross_tradition_release_receipt.json`).
- **Corpus Coranicum — *Texte aus der Umwelt des Korans* (TUK, `telota/corpus-coranicum-tei`)**: Supported for private local import via `tuk-tei` (`parseCorpusCoranicumTukTei` / `importCorpusCoranicumTukTei`). Held from the `cstr/crispfolio-sources` mirror because the upstream GitHub TEI export currently omits an explicit `<licence>` element in `<teiHeader>`.
- **Sefaria Open Data (`Sefaria/Sefaria-Export`) & ETCBC (BHSA)**: Intertextual link CSV/JSON tables (`parseSefariaLinks`, Tier B `CC-BY-SA-4.0` / per-version PD) alongside Text-Fabric (`.tf`) morphology.
- **First1KGreek & BIBLINDEX**: Patristic quotation/allusion tables (`parseBiblindexCsv`) and CTS-URN Greek TEI editions.
- **OpenITI & KITAB Project (`passim`)**: Classical Arabic *tafsīr* and *qiṣaṣ al-anbiyāʾ* corpora (`openiti` + `parsePassimReuse`, Tier B `CC-BY-NC-SA-4.0`).
