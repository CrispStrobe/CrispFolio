# Sources and their terms

Checked in December 2026 against the publishers' own statements.

## In the catalogue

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
| `wikt-…` | English and German Wiktionary, extracted by kaikki.org (Wiktextract) | CC BY-SA 4.0 | 17 dictionaries. Entries that only name a form are left out. `wikt-tr`, `wikt-tr-de` and `wikt-ar-de` added 2026-12-31 (Tier B, packs at HF `31f83eb`) |
| `lsj-full`, `lewis-short` | Perseus Digital Library, `PerseusDL/lexica` at `1c34cdf` | CC BY-SA 4.0 | The complete Liddell-Scott-Jones (1940) and Lewis and Short (1879), as packs made beforehand in `cstr/crispfolio-sources`. Not in store builds |
| `odenet` | OdeNet 1.4 | CC BY-SA 4.0 | Partly made by machine: some meanings are mixed up |
| `oewn` | Open English WordNet 2025 | CC BY 4.0 | With German words from OdeNet, so the pack is CC BY-SA 4.0 |
| `bsb` | Berean Standard Bible, tables | Public domain | Every word linked to the Hebrew, Aramaic or Greek one |
| `luther`, `kjv`, `reina-valera` | eBible.org | Public domain | With Strong's numbers, usable as word links |
| `elberfelder`, `kautzsch`, `ylt`, `douay`, `vulgata`, `brenton`, `segond`, `vandyck`, `persian-bible` | eBible.org | Public domain | No word links; Segond's Strong's numbers are unreliable and left out |
| `quran` | Tanzil, from risan/quran-json | CC BY 3.0 | Unchanged, with a link to tanzil.net |
| `pickthall`, `rodwell` | risan/quran-json | Public domain | |
| `bubenheim` | QuranEnc.com | Own terms | Unchanged, with credit and version |
| `latin-forms` | Universal Dependencies: ITTB, PROIEL | CC BY-NC-SA 3.0 | Only word forms with their counts |
| `inflection-la`, `-grc`, `-ar`, `-fa`, `-de` | Inflection tables of the English Wiktionary, read out by Wiktextract | CC BY-SA 4.0 | Word forms for finding dictionary forms. Made beforehand, in `cstr/crispfolio-sources` |
| `greek-forms` | Universal Dependencies: PROIEL, Perseus | CC BY-NC-SA 3.0, 2.5 | |
| `lane-ar` | [Alpheios Lane TEI](https://github.com/alpheios-project/lan/tree/7dd04e1182c13a4b0883978867d2a3b04616542a), originally digitized by Perseus | [CC BY-SA 3.0 US](https://creativecommons.org/licenses/by-sa/3.0/us/) | Indexed by vocalized headword, with the original root heading and sense breaks. |
| `lisan-ar` | Ibn Manẓūr, Dār Ṣādir edition, [OpenITI Shamela0001687-ara1](https://github.com/OpenITI/0725AH/tree/1c14df8ff4ca37622d678a3a7e76f915848f3f88/data/0711IbnManzurIfriqi/0711IbnManzurIfriqi.LisanCarab) | [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/) | Indexed by explicitly marked root headings in this edition. |
| `arabic-chainbank` | [CAMeL Lab Arabic ChainBank 1.3](https://github.com/CAMeL-Lab/ArabicChainBank) | CC BY 4.0 | Derivational edges grouped by headword into dictionary articles. |
| `arabic-wordnet` | [Arabic WordNet v2 in Open Multilingual WordNet](https://omwn.org/omw1.html) | CC BY-SA 3.0 | Vocalized lemmas grouped by source synset into dictionary articles. |
| `arabic-verb-tables` | [Arabic Verbs Statistics Tables](https://github.com/M-Bakni/arabic-morphology) | CC BY 4.0 | Trilateral and quadriliteral verb patterns and transitivity grouped by root. |
| CAMeL readings | [CrispOffice's pinned Camel Morph database and context model](https://huggingface.co/cstr/camel-morph-msa-v1.0/tree/d5364e04af7a40b0c9044ed127606e585be15272/proofing-bin) | CC BY 4.0 database, CC BY-SA 4.0 context model | Local preparation with `packages/folio_tools/tool/arabic_camel.dart`. Readings are stored separately from editorial annotations. |
| `arabic-forms` | Universal Dependencies: PADT | CC BY-NC-SA 3.0 | |
| `persian-forms`, `german-forms` | Universal Dependencies: Seraji, GSD | CC BY-SA 4.0 | |
| `tatoeba-en-de` | Tatoeba, per-language sentence and link files | CC BY 2.0 FR | The first 20,000 linked pairs; the translations follow their sentence: `123.en`, `123.de` |
| `whitaker-la` | Whitaker's WORDS, `DICTLINE.GEN` | Its own permissive notice | The source has stems. The dictionary forms are made from its codes for class and inflection; the inflection engine itself is not ported |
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

### Dictionary sources audit (2026-12-31)

Machine-readable records with URLs, pinned commits, SHA-256 digests and counts are in
[`tool/lexicon_sources_audit.json`](../tool/lexicon_sources_audit.json). Tier A is
store-safe; Tier B is opt-in share-alike/non-commercial; ND, research-only and unclear
grants are excluded from both. Existing catalogue dictionaries (Wiktionary packs,
`lsj`, `lsj-full`, `lewis-short`, `tbesg`, `bdb`, `whitaker-la`, Lane, Lisān,
Arabic ChainBank/WordNet/verb tables and the bilingual Bible dictionaries) remain
authoritative for their exact revisions; the rows below record additional structured
files checked for the requested source → English/German/Latin pairs.

| Candidate | Direction and format | Rights and tier | Verified state |
|---|---|---|---|
| `abbott-smith` | Ancient Greek → English, TEI XML | Public domain per README (lexicon including markup); **Tier A** | **Mirrored** at HF `cf170f24` under `lexicons/a/abbott-smith/`; `translatable-exegetical-tools/Abbott-Smith` at `8c00cb24`; 5,698,817 bytes, SHA-256 `99821bee…`; 5,896 body articles (6,153 entry tags include non-body appendix entries). Catalogue id `abbott-smith` |
| `hebrew-strong` (`hebrewstrong`) | Hebrew/Aramaic → English, XML | CC BY 4.0 (Open Scriptures; underlying Strong's text PD); **Tier A** | **Mirrored** at HF `cf170f24` under `lexicons/a/hebrew-strong/`; `openscriptures/HebrewLexicon` at `21c9add1`; 2,749,042 bytes, SHA-256 `a628f4f8…`, 8,674 entries (`H1`–`H8674`), Aramaic and names preserved separately from `bdb`. Catalogue id `hebrew-strong` |
| `jastrow` | Hebrew/Aramaic → English, TEI XML + prebuilt pack | Public Domain (Sefaria edition metadata; London 1903 print PD); **Tier A** | **Mirrored and packed**: unchanged Sefaria TEI `Jastrow-1903.xml` (22,927,222 bytes, SHA-256 `05580005…`, 32,512 entries) and print-collated TEI `Jastrow-1903-collated.xml` (22,927,862 bytes, SHA-256 `9c12ece4…`), `collation.json` and README at HF `d5084d8` under `lexicons/a/jastrow/`; prebuilt `packs/jastrow.folio.gz` at HF `c34d9f86` (8,232,187 bytes, SHA-256 `06a32c03…`, 32,512 articles, 0 warnings). London 1903 collation: H00049 p. 418 and Q00078 pp. 774–775 definitions recovered; A01175 p. 45 and A01345 p. 51 equivalences verified; P01112 p. 1102 and U00622 p. 1545 are bare printed headings. Catalogue id `jastrow` |
| `thayer-grc` | Ancient Greek → English, JSONL | CC0 1.0 digitization; 1889 print PD; **Tier A** | **Mirrored** at HF `cf170f24` under `lexicons/a/thayer-grc/`; `nigelmsipa/thayers-greek-lexicon-dataset` at `e4a42b1c`; 15,789,792 bytes, SHA-256 `837eceef…`, 6,134 entries. Imported with `needs_review`, source-page and review layers; independent scan sample review remains DICT-10 |
| `dodson-greek-lexicon` | Ancient Greek → English, XML | CC0 1.0; **Tier A** | Catalogued here (`biblicalhumanities/Dodson-Greek-Lexicon` at `74f70358`; 1,315,372 bytes, SHA-256 `39c6cb80…`, 5,410 entries); source already mirrored at HF `b7d73c0e` under `learning/tier-a/dodson-greek-lexicon/` |
| `wikt-tr`, `wikt-tr-de`, `wikt-ar-de` | Turkish → English, Turkish → German, Arabic → German, kaikki JSONL gzip | CC BY-SA 4.0; **Tier B** | **Built and mirrored** as packs at HF `31f83ebe`: `packs/wikt-tr.folio.gz` (28,259 articles, 4,551,809 bytes, SHA-256 `7d813e75…`), `packs/wikt-tr-de.folio.gz` (682 articles, 84,860 bytes), `packs/wikt-ar-de.folio.gz` (335 articles, 52,173 bytes). Raw kaikki sizes: 38,129,580 / 232,983 / 155,843 gz bytes with 46,254 / 819 / 371 headwords. Existing `wikt-ota` is Ottoman, not modern Turkish |
| `elyot-1538` | Latin → English, TEI XML | CC0 1.0 keyed TEI; **Tier A** | **Mirrored** at HF `c78bed43` under `lexicons/a/elyot-1538/`; `textcreationpartnership/A21313` at `689a8012`; 4,289,921 bytes, SHA-256 `b2b6b3ee…`, 26,338 dictionary/addition entries; preserves early modern spelling and long s. Catalogue id `elyot-1538` |
| `elementary-lewis` | Latin → English, Perseus TEI XML | CC BY-SA 4.0; **Tier B** | **Mirrored and packed**: raw XML at HF `c78bed43` under `lexicons/b/elementary-lewis/` (`PerseusDL/lexica` `1c34cdf`, 14,537,285 bytes, SHA-256 `f6087b2f…`); built pack `packs/elementary-lewis.folio.gz` at HF `8861e760` (17,582 articles, 4,169,473 bytes, SHA-256 `5f054854…`). Separate from Lewis & Short and independently installable. Catalogue id `elementary-lewis` |
| `ramminger-nlw` | Neo-Latin → German, LiLa RDF/Turtle + compact JSONL | CC BY-NC-SA 4.0; **Tier B** | **Mirrored** at HF `ee82bef2` under `lexicons/b/ramminger-nlw/`: raw `ttl/NLW.ttl` from `CIRCSE/NeulateinischeWortliste@b71eea21` (45,793,720 bytes, SHA-256 `e9a6eff5…`), README, metadata and generated `nlw.jsonl` (4,639,845 bytes, SHA-256 `ea572975…`). 21,396 entries / 24,335 senses; `tool/import_ramminger.py` reproduces conversion. RDF `dct:license` Q42553662 is CC BY-NC-SA 4.0; README badge/link conflicts recorded and stricter licence used. Catalogue id `ramminger-nlw` |
| `autenrieth` | Ancient Greek (Homeric) → English, TEI XML | Perseus TEI CC BY-SA 4.0; 1891 print PD; **Tier B** | **Mirrored** at HF `be07fef1` under `lexicons/b/autenrieth/` (`alpheios-project/aut@7c6322e1`, `db/lexica/grc/aut/uautenrieth.xml`, 4,286,227 bytes, SHA-256 `c08cd0fc…`); 9,824 entries; `importAutenrieth` preserves headwords, glosses and Homer citations. Repository has no standalone LICENSE file; Perseus CC BY-SA 4.0 terms recorded. Catalogue id `autenrieth` |
| `georges-1843` (candidate OCR) | Latin → German, JSONL + TEI XML | ETH scans **PDM 1.0** (Tier A), derived extraction project-built | **Mirrored candidate corpus** at HF `579ba337` under `lexicons/a/georges-1843/`: `entries.jsonl` (42,432,174 bytes, SHA-256 `2b580738…`; 33,688 candidate articles / 63,646 senses / 54,454 snippets), `Georges-1843-OCR.xml` (25,760,612 bytes, SHA-256 `b5930964…`; 33,595 articles), reviewed sample `Georges-1843.xml` (27,496 bytes, SHA-256 `149b89b5…`; 12 articles) and `metadata.json`. 67 reviewed senses kept separate from OCR candidates; diagnostic sample baseline recorded in `tool/GEORGES.md`. **Not** an app catalogue entry and not verified translations; do not use as gold labels |
| `sophocles` | Ancient Greek → English, JSON list of HTML entries | Public domain print 1887; OCR/TEI by Ionian University / open-greek/dilemma; **Tier A** | **Mirrored** at HF `f9a556d7` under `lexicons/a/sophocles/`: `Sophocles.json` (9,631,282 bytes, SHA-256 `b920350c…`, 46,916 entries), PTA `README.md`, `SOURCES_README.md` and `metadata.json`; `PatristicTextArchive/pta_lexika@7697f2df`. Underlying print and faithful OCR/TEI are public domain; PTA has no standalone LICENSE file. Machine OCR retains errors (e.g. ΤΙ for II in references); entries carry `needs_review`. Catalogue id `sophocles` |

| Held or excluded source | Direction | Reason and next step |
|---|---|---|
| DSAL Steingass (1892) | Persian → English (with Arabic entries) | DSAL page declares **CC BY-NC-ND 2.0**; ND is excluded from both tiers, and theobeers SQLite/app inherits that data (MIT is code only). Do not copy. A fresh OCR/transcription of the 1892 public-domain scan would be independent |
| UZH Dictan Georges 1913 | Latin → German | Page links CC BY-SA 3.0 but German wording restricts to non-commercial use; transcription provenance incomplete. Hold pending clarification; continue ETH 1843 PDM extraction |
| Georges 1910 / Zeno-derived JSON | Latin ↔ German | PDM assessment exists, but transcription source and database-rights provenance unresolved; do not copy |
| Klein | Hebrew → English | Modern copyrighted dictionary; Sefaria availability is not a redistribution licence. Exclude without written permission |
| OMW `fas` and `heb` | Persian/Hebrew → English | Persian LICENSE is only an informal free-use note; Hebrew WordNet has a conditional permissive notice. No OMW Turkish, Ancient Greek or Latin wordnet file found at revision `406bf83`. Require explicit licence review before packaging |

**Scan extraction candidates (public-domain scans, not yet structured).** The Georges 1843
ETH ALTO workflow (PDM 1.0, page and line coordinates, candidate/review separation) is now
complete for both volumes and mirrored as a Tier A candidate corpus at HF `579ba337` under
`lexicons/a/georges-1843/` (see table above). Remaining candidates needing scan segmentation
and independent sampling: Pape 1864 Greek–German (independent OCR of Marburg PDM scans only;
Chaerephon/PTA Pape is **CC BY-NC-ND 4.0** and excluded); Wahrmund Arabic–German; Ingerslev
Latin–German and Göttingen Georges 1870 German→Latin (K–Z only, need A–J); Sen 1841 and
Steingass 1892 Persian–English (independent scan, not DSAL data); Vullers Persian–Latin;
Freytag Arabic–Latin; Gesenius German/Latin Hebrew lexica and Buxtorf; Zenker
Turkish–Arabic–Persian–German and Redhouse Turkish–English. Run heavy OCR/ALTO extraction
on Kaggle or Colab, not on this Mac.

**Corpus Corporum and UZH Dictan assessment (2026-12-31).**
- [`iaka.uzh.ch/.../mls.html`](https://www.iaka.uzh.ch/de/klph/it/mls.html) links **CC BY-SA 3.0** but its German sentence adds *„allerdings ausschließlich nicht-kommerziell“*. That is a custom/ambiguous grant, not a named CC BY-NC-SA licence. Under the tier rules, do not import as a clean licence without written clarification; if UZH/Philipp Roelli confirms non-commercial share-alike, the conversions may be used as **Tier B** (attribution, NC, share-alike, download-only, omitted from store builds) provided per-file source rights are checked. **Gaffiot 2016 must stay out**: the 2016 digital edition is © Gérard Gréco under **CC BY-NC-ND 4.0** (ND excluded), so UZH cannot relicense that file. Lewis & Short and LSJ are already held from Perseus under CC BY-SA 4.0. Worth importing from UZH only after clarification: Pape (Greek–German), Georges 1913 (Latin–German), Graesse *Orbis Latinus*; Du Cange is already present via CAMENA's 1710 edition; Catholic Encyclopedia and Heiligenlexikon are secondary candidates.
- [`mlat.uzh.ch`](https://mlat.uzh.ch) (Corpus Corporum) says only data transcribed by UZH/Roelli are offered under Creative Commons Share-Alike “but non-commercially”; most texts come from other online sources that are either public domain or used with permission, and some are restricted to UZH IP. There is no blanket CC BY-NC-SA grant for the whole corpus. Take only self-transcribed files after clarification and clear each third-party source from its original project; exclude IP-restricted texts. From the dictionary display, **Ramminger's Neulateinische Wortliste is now imported as `ramminger-nlw`** (Tier B; RDF licence CC BY-NC-SA 4.0, README conflict recorded), while Gaffiot 2016 is NC-ND and MLW/Novum Glossarium/Bohemorum/Köbler are modern permission-only works; **Autenrieth is now imported as `autenrieth`** from the Perseus/Alpheios TEI (Tier B CC BY-SA 4.0), while Schütz's Thomas-Lexikon still needs a separately cleared transcription/source (Corpus Thomisticum claims all rights reserved on its 2006 digital edition). `tool/import_dictan.py` converts user-supplied UZH `.fdb` files to TEI for private reading; public redistribution waits for written licence clarification.

**Coverage gaps after verification.** Persian → German has no cleared structured source;
Hebrew → German has no German Wiktionary dictionary and awaits Gesenius/PD scan extraction;
Arabic → Latin, Persian → Latin, Hebrew → Latin and Ancient Greek → Latin currently have
only public-domain scan candidates, not cleared structured transcriptions. Hebrew/Aramaic →
English is covered by Jastrow 1903, Strong's Hebrew, BDB and Wiktionary; Arabic → English
is covered by Lane, Wiktionary and Arabic lexical packs; Ancient Greek → English by LSJ,
STEPBible, Dodson, Abbott-Smith, Thayer, Sophocles OCR and Wiktionary; Latin → English by Lewis & Short,
Whitaker, Wiktionary, Elementary Lewis and Elyot 1538; Latin → German by Wiktionary plus the mirrored Georges 1843 candidate extraction (both ETH
volumes; unproofread OCR, not yet an installable dictionary). Turkish → English/German and
Arabic → German have the new Wiktionary packs; Persian → English still has `wikt-fa` while a
larger independent scan extraction remains open.

## Collections

Corpora of many works. Each work is downloaded alone, from the address of one fixed version, and
has the reference system of its edition. `tool/generate_works.py` makes the index of the works,
and `packages/folio_import/tool/check_works.dart` builds them from checkouts of the sources. In
December 2026 all were built this way, and samples of GLAUx and Sefaria. Works that give no text
are listed in `tool/works_without_text.txt` and left out.

| Id | Source | Works | Licence | Remarks |
|---|---|---|---|---|
| `perseus-greek`, `perseus-latin` | PerseusDL/canonical-greekLit and canonical-latinLit | 1,612 and 520 | CC BY-SA 4.0 | Editions and English translations; all work XML files in both upstream trees are included. Latin pin updated to latest `b90cd90b` (27 corrected files, no new works) |
| `first1k` | OpenGreekAndLatin/First1KGreek | 1,203 | CC BY-SA 4.0 | Without the Coptic Mark, which has terms of its own |
| `glaux` | GLAUx, alekkeersmaekers/glaux | 1,241 | CC BY-SA 4.0; some CC BY-NC-SA 4.0 | Lemma, form and syntax, mostly by a program. The Septuagint is part of it. Each text also has the terms of its source: those with ND or GPL terms, and those taken from the NA text or OpenEdition, are left out |
| `philosophy-translations` | Project Gutenberg and Internet Archive OCR | 27 works | Public domain | 21 PG e-texts (Aristotle, Epictetus, Marcus Aurelius, Seneca, Lucretius, Descartes, Spinoza, Kant, Hume, Nietzsche; PG License retained verbatim) plus Schleiermacher’s six-volume German Plato from public-domain Internet Archive OCR (not proofread, volume-level works without Stephanus alignment); snapshot `tool/philosophy_works.json`, mirrored under `authors/<author>/works/<work>/<source>/` |
| `political-philosophy` | Project Gutenberg | 13 works | Public domain | Machiavelli, Hobbes, Locke, Adam Smith, Mill, Marx and Engels, Paine and Wollstonecraft; PG e-texts kept verbatim with the PG License retained; snapshot `tool/political_philosophy_works.json`, mirrored under `authors/<author>/works/<work>/project-gutenberg/` |
| `early-modern-thought` | Project Gutenberg and EEBO-TCP (Text Creation Partnership) | 3640 works | Public domain; CC0 1.0 | Thirty-five Project Gutenberg e-texts (Montaigne, Descartes in Latin and English, Voltaire, La Rochefoucauld, Pascal, Calvin, Newman, Luther, Bunyan, Donne, Butler, Barclay, Derham, James I, Frith, Campion, Carey, Doddridge, Duché, Berkeley, Hume, Spinoza, Hobbes, Adam Smith; PG License retained) plus **3605 EEBO-TCP TEI P5 editions** (CC0 1.0), including: Hooker, Jewel, Andrewes, Hammond, Reynolds, Stillingfleet, Ussher, Joseph Hall, Thomas Adams, Hales, Henry More, Browne, Bacon, Locke, Hobbes; Perkins, Sibbes, Goodwin, Owen, Baxter, Flavel, Watson, Bunyan, Burroughs, Thomas Hooker, Preston, Cotton, Ames, Howe, Bates, Cotton Mather; Rutherford, Durham, Gillespie, Baillie, Dickson, Cartwright; Calvin, Bullinger, Bèze, Du Moulin, Mornay, Knox, Grotius; Keach, Helwys, Tombes; Penn, Margaret Fell Fox, George Fox, Penington; Harding, Parsons, Thomas White, Gother; Luther, Gerhard, Chemnitz, Böhme, Melanchthon. Snapshot `tool/early_modern_works.json`; `tool/mirror_early_modern.py` mirrors PG verbatim and EEBO-TCP TEI P5 verbatim from the original GitHub repositories. |
| `camena` | CAMENA Neo-Latin archive, `nevenjovanovic/camena-neolatinlit` at `771bb7f96826dfacdd920e48b8dfb2c33c52efe7` | 1508 works | CC BY-SA 4.0 (Tier B, share-alike; download-only) | 1,508 substantive Latin works (50,074,154 words) from 1,751 TEI P4 XML files: Poemata 808, Historica & Politica 325, Thesaurus Eruditionis 255, CERA 120. Front/back/index fragments and files under 300 words excluded. Verified archive SHA-256 `615af855…`; all 1,751 upstream XML files (including the 1,508 substantive works, 463.1 MB) are mirrored verbatim in `cstr/crispfolio-sources` under `camena/<source-path>` and read from that HF mirror; `camena/LICENSE.md` is mirrored as an asset. 506 files are ISO-8859-1 and decoded by `Loader.xml`. Snapshot `tool/camena_works.json`; audit and mirror script `tool/mirror_camena.py`. |
| `alcorpus` | [Arabic and Latin Corpus](https://doi.org/10.5281/zenodo.21065898) v0.4.0, Zenodo 21065898 | 209 editions (156 Latin, 53 Arabic) across 165 works | CC BY-SA 4.0, Tier B download-only | Complete: all 209 TEI editions mirrored under `alcorpus-v040-la` and `alcorpus-v040-ar`; audited 2026-12-30 against HF `fc75582` with exact path set, SHA-256, byte counts and licence match (zero missing or extra). Older Zenodo 18630254 is a v0.2.4 subset; no newer release was found. Credits are in the manifest; see [ALCORPUS.md](ALCORPUS.md) |
| `christian-commentaries` | Project Gutenberg | 116 works | Public domain | English biblical commentaries and expositions: 116 public-domain Project Gutenberg works, chiefly Expositor’s Bible volumes and classic commentaries (Dods, Blaikie, Chadwick, Findlay, Farrar, Bennett, Ball, Cox, Denney, Edwards, Gibson, Burton, Gore, Alexander, Maclaren, Horton, Kellogg, Maclear, Maurice, Meyer, Milligan, Moule, Plummer, Rainy, Skinner, George Adam Smith, Stokes, Watson, Lightfoot, Newton, Tyndale, Wellhausen, Spurgeon, MacRory, Lyman Abbott, Thomas Pelham Dale, John Boys, Andrew Harper, George Foot Moore, Louis Ginzberg, Robert Cleaver Chapman, S. Baring-Gould, Sylvester Bliss, Walter Richard Cassels, John Edgar McFadyen, Isaac Landman and William E. Barton). Authors, translators and editors died before 1956, editions before 1931; PG e-texts kept verbatim with PG License; snapshot `tool/commentary_works.json` |
| `christian-theology` | Project Gutenberg | 184 works | Public domain | Christian theology, devotion, church history and practical divinity from Project Gutenberg, by authors already cleared in CrispFolio (B. H. Roberts, Charles Henry Mackintosh, Daniel Defoe, Edward Hoare, Henry Drummond, John Wesley, Mary Baker Eddy, S. Baring-Gould, Walter Richard Cassels, Booker T. Washington, Charles Kingsley, Francis Aidan Gasquet, Jesse Lyman Hurlbut, John Stoughton, John Henry Newman and others). Authors died before 1956; editions appeared before 1931; PG metadata checked and any translator/editor/contributor credit verified to have died by 1955; PG License retained; snapshot `tool/theology_works.json` |
| `christian-sermons` | Project Gutenberg | 150 works | Public domain | English sermons and addresses: 150 public-domain Project Gutenberg works by Charles Kingsley, C. H. Spurgeon, D. L. Moody, Alexander Whyte, George MacDonald, John Henry Newman, J. B. Lightfoot, Isaac Barrow, Hugh Latimer, Martin Luther, John Wesley, Richard Hurd, W. G. T. Shedd, Phillips Brooks, Thomas Arnold, Joseph Butler, John Keble, J. H. Jowett, Hugh Binning, John Bunyan, George Whitefield, Henry Drummond, Henry Van Dyke, Henry Ward Beecher, Henry Alford, Edward Hoare, C. J. Vaughan, S. Baring-Gould, T. De Witt Talmage, Thomas Guthrie, Theodore Parker, Aelfric, the Paulist Fathers, Francis Asbury Baker, Frederick Temple, George Jackson, Henry Wace, J. Wilbur Chapman, James Stalker, John Percival, John William Burgon, Robert Hugh Benson, Andrew Snape, Daniel Defoe, E. H. Chapin, Francis Greenwood Peabody, Francis J. Grimké, Henry Benjamin Whipple, Isaac Watts, James Baldwin Brown, James Slade, James Walker, John Brown, John Stoughton, John Tulloch, Lyman Hotchkiss Atwater, Mark Hopkins, Minot J. Savage, Nathan Perkins, Newell Dwight Hillis, Robert Cushman, Robert Louis Stevenson, William Bengo' Collyer, William Dealtry, William Jennings Bryan, William Morley Punshon, William Osler, William Penn, H. J. Wilmot-Buxton, Arthur F. Winnington Ingram, Charles Beard, Frederic Rowland Marvin, Charles Edward Jefferson, Charles Reynolds Brown, Daniel Alexander Payne, Edward Meyrick Goulburn, Francis Aidan Gasquet, H. C. Beeching, John Codman, John Bovee Dods, Joseph Holden Pott, Norman Maclean, Philip H. Wicksteed, Ezra S. Gannett, C. A. Bartol, William Henry Furness, George Tybout Purves, Joseph F. Smith, Mary Baker Eddy, B. H. Roberts, Booker T. Washington, Albert Parker Fitch, Emilius Bayley, John Philip Newman and Richard De Courcy. Authors, translators and editors died before 1956, editions before 1931; PG e-texts kept verbatim with PG License; snapshot `tool/sermon_works.json` |
| `german-thought` | Project Gutenberg, Deutsches Textarchiv, BBAW/TELOTA Kant-Edition, BBAW schleiermacher digital, German Wikisource and Internet Archive | 797 works | Public domain; CC0 1.0; CC BY 4.0; CC BY-SA 4.0; CC BY-SA 3.0; CC BY-SA 2.0; CC BY-NC 3.0 DE (Bullinger, Leibniz, Rotth, Dohm, Kepler and Moritz, Bd. 1 Stück 1, Tier B); CC BY-NC-SA 4.0 (BBAW Kant-Edition and Busoni, Tier B); CC BY-SA 4.0 (BBAW schleiermacher digital, Tier B) | 218 PG e-texts (Kant, Schopenhauer, Nietzsche, Hartmann, Eucken, Fechner, Wundt, Leibniz, Fichte, Hegel, Martensen, Novalis, Angelus Silesius, Luther, Hermann Cohen, Frege, Cassirer, Simmel, Steiner, Reichenbach, Uphues, Eisler, Elsenhans, Andreas-Salomé, Hepner, Weininger, Meier, Weinstein, Zimmermann, de Boer, Cohn, Schlaf, Vorländer, Druskowitz, Bernoulli, Buchwald, Lavater, Freund, Wolff, Kiesewetter, Hensel, Huch, Musil, Romanes, Wirth, Cohausz, Grau, Golther, Ohorn, Aristotle/Gudemann, Book of Enoch/Hoffmann, Bhagavadgita/Schroeder, Reden Gotamo Buddhos/Neumann, Lessing, Marcus Aurelius, Descartes/Fischer, Schleich, Büchner, Köppen, Corvin, Tagore/Meyer-Franck, Kandinsky, Herrmann, Hippel, Conrad Hermann, Blumenbach, Bugenhagen/Paulsen, Tagore/Gothein Spengler, Lipps, Tagore/Meyer-Franck (*Nationalismus*), Haeckel (*Die Welträtsel*), Hanslick, Hecker, Liebermann, Scheffler, Deri, Bölsche, Garve, Humboldt, Henne am Rhyn, Grothe, Andreas-Salomé, Funke, Omar al Raschid Bey, Simmel (*Grundfragen der Soziologie*), Steiner (*Friedrich Nietzsche*), Bode (*Goethes Lebenskunst*), Huxley/Carus and Freud (*Die Traumdeutung*, *Massenpsychologie und Ich-Analyse*, *Totem und Tabu*, *Das Unheimliche* and *Jenseits des Lustprinzips*), further Freud works (*Über Psychoanalyse*, *Zur Psychopathologie des Alltagslebens*, *Drei Abhandlungen zur Sexualtheorie*, *Der Wahn und die Träume in W. Jensens Gradiva* and *Zeitgemäßes über Krieg und Tod*), Haeckel’s *Das Protistenreich* and Lessing’s *Hamburgische Dramaturgie*), Machiavelli’s *Buch vom Fürsten* in Rehberg’s translation (ed. Oberbreyer), Aristotle’s *Poetik* in Gomperz’s translation and Haeckel’s *Natur und Mensch* (ed. Neumann), Rathenau’s *An Deutschlands Jugend* and the first volume of the Engels–Marx correspondence (ed. Bebel)), Wilhelm von Humboldt’s *Briefe an eine Freundin* (ed. Huhnhäuser), Rochholz’s *Drei Gaugöttinnen*, Busch’s *Die Mormonen*, Soldan/Heppe’s *Geschichte der Hexenprozesse* Bd. 2, Salzmann’s *Ameisenbüchlein*, Wurzer’s *Versuch über die physische Erziehung der Kinder* and Gurlitt’s *Erziehung zur Mannhaftigkeit*), Bunyan’s *Pilgerreise zur seligen Ewigkeit* (1922), further Freud essays (*Der Witz und seine Beziehung zum Unbewußten*, *Der Moses des Michelangelo* and *Das Motiv der Kästchenwahl*), Bölsche’s *Von Wundern und Tieren*, Blumauer’s *Beobachtungen über Oesterreichs Aufklärung und Litteratur* and Krier’s *Springprozession in Echternach*), Kemmerich’s *Aus der Geschichte der menschlichen Dummheit*, Zell’s *Straußenpolitik*, Lindworsky’s *Experimentelle Psychologie*, Schröder’s *Vorlesungen über die Algebra der Logik* 4 parts, Gall’s *Philosophisch-Medicinische Untersuchungen*, Johannes Müller’s *Über die phantastischen Gesichtserscheinungen*, Busoni’s *Entwurf einer neuen Ästhetik der Tonkunst*, Hedwig Dohm’s *Erziehung zum Stimmrecht der Frau*, Helene Lange’s *Die höhere Mädchenschule*, Henriette Goldschmidt’s *Das Erziehungswerk Friedrich Fröbels*, Kepler’s *Antwort auf Röslini Diskurs* and *Tertius interveniens*, Seiler’s *Ueber das wahre thätige Christenthum* and Fabricius’s *Philosophische Oratorie*), Schubert’s *Reise in das Morgenland* (3 vols, 1838/1839)), Wengeroff’s *Memoiren einer Grossmutter* (2 vols, 1908/1910), Buschan’s *Die Sitten der Völker* (3 vols, 1914–1916) and Dannemann’s *Die Naturwissenschaften in ihrer Entwicklung und in ihrem Zusammenhange* (4 vols, 1911–1921)), Knigge’s *Ueber den Umgang mit Menschen* (1822), Einstein’s *Über die spezielle und die allgemeine Relativitätstheorie* (1917), Schubart’s *Ideen zu einer Ästhetik der Tonkunst* (1806), Aristotle’s *Lehre vom Schluss* and *Topik* (tr. Rolfes, 1921/1922)), Lippmann’s *Entstehung und Ausbreitung der Alchemie* (1919), Gräbner’s *Bilder der Wunderkunst und des Aberglaubens* (1834), Bücher’s *Die Frauenfrage im Mittelalter* (1910), Göhre’s *Drei Monate Fabrikarbeiter* (1891), Wettstein-Adelt’s *3½ Monate Fabrik-Arbeiterin* (1893), Houben’s *Hier Zensur – wer dort?* (1918), Holitscher’s *Ravachol und die Pariser Anarchisten* (1925), Diesel’s *Solidarismus* (1903), Grimm’s *Deutsche Sagen* (1816), Mogk’s *Germanische Mythologie* (1913), Kemmerich’s *Kultur-Kuriosa* 2 vols and *Prophezeiungen*, Volz’s *Der Graf von Saint-Germain* (1923), Wustmann’s *Allerhand Sprachdummheiten* (1912), Saltarino’s *Abnormitäten* (1900), Hasak’s *Die Predigtkirche im Mittelalter* (1893) and Daniel Hofmann’s *Zehen Starcke Anzeigungen* (1597)), Bölsche’s *Die Abstammung der Kunst* and *Im Bernsteinwald*, Carus’s *Briefe über Göthe’s Faust*, Max Simon’s *Geschichte der Mathematik im Altertum*, Faraday’s *Naturgeschichte einer Kerze* (ed. Richard E. Meyer), Steinhausen’s *Kulturgeschichte der Deutschen im Mittelalter*, Burckhardt’s *Geschichte der Zoologie*, Haupt’s *Die älteste Kunst*, Andree’s *Die Metalle bei den Naturvölkern* and *Die Anthropophagie*, Sybel’s *Entstehung des Deutschen Königthums*, Spiess’s *Aberglauben, Sitten und Gebräuche des sächsischen Obererzgebirges* and two further sermons by Peter Tuckermann), Hertwig’s *Die Zelle und die Gewebe* (2 vols, 1893/1898), Hirschfeld’s *Berlins Drittes Geschlecht* (1904), Bloch’s *Der Marquis de Sade und seine Zeit* (1922), Lyon’s *Kurzgefaßte Deutsche Stilistik* (1907), Oldenbourg’s *Buch und Bildung* (1925), Kotz’s *Im Banne der Furcht* (1922), Schultze’s *Irland* (1916), Nansen’s *Eskimoleben* (tr. Langfeldt, 1921) and Schletter’s edition of Heinroth’s *Gerichtsärztliche und Privat-Gutachten* (1847)), Darwin’s *Über die Entstehung der Arten* (tr. Bronn, 1863), Nansen’s *Auf Schneeschuhen durch Grönland* (2 vols, tr. Mathilde Mann, 1897/1898), Hedin’s *Im Herzen von Asien* (2 vols, 1919), Maeterlinck’s *Das Leben der Bienen* (tr. Oppeln-Bronikowski, 1901), Bölsche’s *Aus der Schneegrube* (1923), Pahl’s *Die Philosophen aus dem Uranus* (1796) and two further sermons by Peter Tuckermann (1616/1617)), Emil Fischer’s *Aus meinem Leben* (ed. Bergmann, 1922), Hedin’s *Bagdad, Babylon, Ninive* (1918), Bölsche’s *Von Sonnen und Sonnenstäubchen* (1906), Cohn-Wiener’s *Die Entwicklungsgeschichte der Stile in der bildenden Kunst* (2 vols, 1917), Lotze’s *Jahreszahlen der Erdgeschichte* (1922), the remaining DTA sermons of Peter Tuckermann (1613/1616/1621) and seven further sermons by Joachim Lütkemann (1644–1653); 487 Deutsches Textarchiv TEI editions — Kant’s DTA first editions (including the three Critiques and *Was ist Aufklärung?*), Fichte, Schelling (incl. *Philosophie der Kunst*), Hegel, Herder (24 works), Schiller (incl. *Über naive und sentimentalische Dichtung* and *Universalgeschichte*), Pufendorf (3 works), Dannhauer (*Catechismus-Milch*, 7 vols), Bullinger, Brenz, Bengel, Benner, Dilger, Pertsch, Wülfer, Wesenigk, Daumer, Luther (*Septembertestament*, *Elltern*, 95 Thesen, *Passional*, *Betbüchlein*), Leibniz, Treviranus (6 vols), Zeiller (4 vols), Bucer, Corvinus, the Corpus Doctrinae, Kirchenordnung, Vom Beruff der Prediger, Hanssen, Leyser, Lütkemann (4 works), Sattler (9 works), Thomasius (*Ernsthaffte Gedancken*, 4 vols), Szentiványi (2 works), Rempen, Hesshus (8 works), Selnecker (2 works), Kirchner (11 works), Magirus (6 works), Lambert (5 works), Haeckel (4 works), Schubert (2 works), Dilthey (2 works), Simmel (4 works), Schaumann (3 works), Arnold (2 works), Harenberg, Hilscher, Rotth (CC BY-NC 3.0 DE), Goethe (incl. *Farbenlehre*), Heine, Droste-Hülshoff, Eichendorff, Hölderlin, Mörike, Klopstock, Bürger, Hölty, Karsch, Fleming, Logau, Opitz, Platen, Rückert, Storm, Uhland, George, Trakl, Rilke, Meyer, Lenau, Fontane, Freiligrath, Herwegh, Hoffmann von Fallersleben, Körner, Arnim (*Des Knaben Wunderhorn*, 3 vols), Lessing, Mendelssohn, Hamann, Schleiermacher, Feuerbach, Strauß, Tetens, Wolff, Frege, Stirner, Büchner, Moritz, Rosenkranz, Du Bois-Reymond, Zeller, Druskowitz, Herzl, Erhard and Valentin Weigel, Lavater, Zinzendorf, Francke, Felgenhauer, Abraham a Sancta Clara, Sailer, Swedenborg, Angelus Silesius, Fessler, Nietzsche, Vischer (incl. *Poetik*), Alexander von Humboldt, Spener (incl. *Theologische Bedencken*, 4 vols), Scriver, Löhe, Zollikofer, Tiede, Sturm, Sander, Schmolck, Rosenmüller, Marezoll, Lerchenfeld, Niemeyer and Hecht; 14 BBAW/TELOTA Kant-Edition Abt. I, Bd. 1 TEI files (11 works + 3 German translations of Latin dissertations, CC BY-NC-SA 4.0, Tier B, download-only), 42 BBAW schleiermacher digital TEI files (22 lecture/transcript documents and all 20 surviving Tageskalender years, 1808–1811, 1817 travel report and 1820–1834, CC BY-SA 4.0, Tier B, download-only; facsimile images not mirrored); and 3 German Wikisource MHG editions (*Die alte Heidelberger Liederhandschrift*, a 201-poem Codex Manesse selection, and a 1,210-poem expanded-letter Codex Manesse supplement; 1,411 expanded-letter poems total), plus 33 Internet Archive OCR editions of Friedrich Schleiermacher (public-domain 19th-century editions; 17 raw OCR texts and 16 deterministically cleaned reading layers; all located Dialektik and Glaubenslehre editions; not proofread). Snapshot `tool/german_thought_works.json` |
| `plato` | The Plato Reader, `johnhboyer-sys/plato-reader` at `2042e5abe12b1db32bdecd5747a51032e20e5dd3` | 36 Greek, 36 primary English and 12 Jowett variants (84), and 31 of Schleiermacher in German | Greek CC0 1.0; English and aligned Jowett rows CC BY-SA 4.0 | Burnet’s Greek from the team’s CC0 release, with public-domain Loeb translations (Fowler, Lamb, Bury, Shorey) via Perseus TEI and Jowett 1892 for twelve works. Rows follow Stephanus sections (`17a`) and carry the printed speaker sigla; only text rows are mirrored, not the reader’s web app, morphology or LSJ data. Greek works are store-safe; the translations are download-only and omitted from store builds. For word analysis, add the matching GLAUx work as an aid Schleiermacher (Berlin 1804–1809, the Republic Berlin 1870 without the editor's notes, public domain) comes from Internet Archive scans, as finished packs that `tool/schleiermacher.sh` made. |
| `aristotle` | The Aristotle Reader, `johnhboyer-sys/aristotle-reader` at `82e392f93282ac0c16764129d475db1fe89d284c`, plus Project Gutenberg | 47 works, 96 offered variants (46 Greek, 47 English, 3 German); one Greek variant held | Greek line corpus CC0 1.0, De Plantis CC BY-SA 4.0; English public domain or CC BY-SA 4.0; German public domain | Greek from the Reader’s line corpus (including Porphyry’s Isagoge); all 47 works have English (Reader primaries where worldwide PD clearance was verified, Perseus TEI CC BY-SA 4.0 for Metaphysics, Politics and other non-PD primaries, and the Reader’s column-aligned public-domain secondaries: Owen for Categories, De Interpretatione and Posterior Analytics; Wallace for De Anima); German Project Gutenberg translations by Rolfes (Topik, Erste Analytik) and Gudemann (Poetik). One JSON row per Bekker column (or synthetic chapter column), with milestone annotations for canonical Bekker lines (`1094a1`, …). Individual licence determines availability; De Plantis Tier B, Rhetorica ad Alexandrum Greek held. Snapshot `tool/aristotle_works.json` |
| `diorisis` | The Diorisis Ancient Greek Corpus, figshare 6187256 | 820 | CC BY-SA 3.0 | 10.2 million words, converted from Beta Code. The page says CC BY 4.0, but every file says CC BY-SA 3.0 US, so that is what we name. Where the program could not decide, all analyses are kept. Figshare refuses web pages, so not in the web app |
| `patrologia-graeca` | Calfa and GREgORI, Zenodo 19915273 | 30 | CC BY 4.0 | Recognised and analysed by a program. Cited by page and line of the scan. Finished packs with Migne's columns and letters as marks, which we found by another scan of each volume ([how](DESIGN.md)) |
| `patrologia-graeca-migne` | Internet Archive `pub_patrologia-graeca` (157 volumes), other public-domain Internet Archive copies for volumes 41–43, and clement315’s Greek text for 99 volumes (102 parts) at commit `7f6462d`; the Greek of volumes 10, 19, 40, 131, 142 and 143 read from the pictures of the scans ([how](GREEK_OCR.md)) | 268 works, covering all 161 volumes; the Latin is there of all but 17, 41–44, 86.2, 87.1 and 88, and only in part of 50, 52, 55, 58 and 62–64 | Public domain; clement315 texts CC BY 4.0; Greek read with the [CLLG Polytonic Greek Model](https://doi.org/10.5281/zenodo.23999544), CC BY 4.0, which has to be named | Complete Migne Series Graeca. clement315’s Greek-only text is used where available. The rest is raw Internet Archive OCR, which took Greek letters for Latin ones in 59 volumes, and Latin ones for Greek ones in volumes 41–43 (from Google-digitised copies): only the columns of one language are legible. Not proofread |
| `patrologia-graeca-works` | clement315/Patrologiae-Graecae-Patris-Migne at commit `7f6462d` | 1,985 works from 102 volumes and parts | CC BY 4.0 | 21.9 million words, Greek only. Recognised by a program; volume 9 is corrected. Cited by Migne's columns: `585.2` is the second paragraph in column 585. Authors that the titles do not name come from `tool/generate_works.py` |
| `csel`, `patrologia-latina`, `editions` | OpenGreekAndLatin: csel-dev, patrologia_latina-dev, cag-dev, fragmentary-dev, catenae-dev, philo-dev, libanius-dev, athenaeus-dev, church_fathers-dev, Latin, DigitalMarmorParium | 271, 1,278 and 96 | CC BY-SA 4.0 | Recognised by a program, corrected in part. `patrologia-latina` holds 1,278 machine-corrected selections; `editions` also has the two editions of the Library of Digital Latin Texts |
| `patrologia-latina-migne` | Internet Archive `pub_patrologia-latina` (218 volumes) and other public-domain copies for volumes 43, 76 and 86 | 221 volumes | Public domain | Complete Migne Series Latina (1844–1864), one volume per work. Finished packs of the raw OCR, in which a program has corrected misread words (`tool/corrected_works.json`); not proofread. The scans of volumes 42 and 75 also have 43 and 76; that of volume 136 lacks columns 355 to 550. The public-domain Migne volumes are also the source of the corrected selections in `patrologia-latina` |
| `dfhg` | Digital Fragmenta Historicorum Graecorum | 972 | CC BY-SA 4.0 | Greek with Müller's notes, and his Latin translation as texts of their own |
| `lacus-curtius` | LacusCurtius, through the Classical Language Toolkit | 126 | Public domain | Only pages that the site marks as in the public domain |
| `latin-library` | The Latin Library, through the Classical Language Toolkit | 1,025 | Public domain, as the site states | Modern authors and translators are left out, and so is the Vulgate, which is in the catalogue. The numbers of chapters are found by a program |
| `papyri` | papyri.info, papyri/idp.data | 1,050 volumes | CC BY 3.0 | Documentary (`ddb.`) and literary papyri (`dclp.`). Place, date and title come from the Heidelberg index, in German |
| `persian` | Persian Digital Library, `PersDigUMD/PDL` at `1d9ec24` | 110 | CC BY-SA 4.0 | Poetry and prose from Rudaki to Iqbal, 8.8 million words. [Works, files and chapters](../tool/persian_works.json), see below |
| `church-fathers` | Schaff's *Ante-Nicene* and *Nicene and Post-Nicene Fathers*, ThML of the Christian Classics Ethereal Library in `kyle-mirich/church-fathers-schaff-set` at `7297825` | 372 | Public domain | English, 13.5 million words, 32 volumes made into one TEI file for each work. [Works, volumes and numbers](../tool/fathers_works.json), see [below](#church-fathers-in-english) |
| `early-writings` | Older English translations, from the volumes of SermonIndex's *Early Church Fathers*, Roger Pearse's collection, Project Gutenberg; TEI in `cstr/crispfolio-sources` at `0413d676` | 127 | Public domain | [below](#early-christian-and-jewish-writings-in-english) |
| `wikisource-translations` | Older English translations from en.wikisource.org, dump of 2026-12-01; TEI in `cstr/crispfolio-sources` at `796a786` | 118 | Public domain | [below](#ancient-and-medieval-works-in-english-wikisource) |
| `wikisource-french` | Older French translations from fr.wikisource.org, dump of 2026-12-01; TEI in `cstr/crispfolio-sources` at `03620ec7`, plus manuscript TEI of Porete, La Coche, the Livre des esperitz, the Chanson de Roland, La Grivoise, Villard’s plate list, a Vitae sanctorum excerpt and Le langaige du Bresil at `418596a` | 234 | Public domain | [below](#ancient-and-medieval-works-in-french-wikisource) |
| `isicily` | I.Sicily | 58 | CC BY 4.0 | By place |
| `aphrodisias` | Inscriptions of Aphrodisias 2007, KCL/Cambridge EpiDoc ZIP (`10.18742/28256156`; mirrored at HF `2bad884`) | 1 work (1,505 inscriptions) | CC BY 4.0 deposit; every XML also carries CC BY 2.5 | Greek and Latin inscriptions with EpiDoc editions; `supplied:yes` marks restored text. Full per-file audit and ZIP mirrored in `cstr/crispfolio-sources` (`aphrodisias/`, `audit/aphrodisias_works.json`); snapshot `tool/aphrodisias_works.json`; audit script `tool/mirror_aphrodisias.py` |
| `ittb` | Index Thomisticus Treebank, Universal Dependencies `UD_Latin-ITTB` r2.19 at `99da4cee` (upstream `CIRCSE/IT-TB`) | 3 files (dev/test/train) | CC BY-NC-SA 3.0 (Tier B, non-commercial share-alike; download-only) | 26,977 sentences / 450,517 tokens of Aquinas's *Summa contra Gentiles* and *forma* concordances, with lemmas, morphology, syntax and dependencies. All three CoNLL-U files (47.5 MB) are mirrored verbatim in `cstr/crispfolio-sources` under `ittb/la_ittb-ud-*.conllu` and read from that HF mirror; `ittb/LICENSE.txt` and `ittb/README.md` are mirrored as assets. Snapshot `tool/ittb_works.json`; mirror script `tool/mirror_ittb.py` |
| `ud` | Universal Dependencies r2.19: `UD_Latin-Perseus`, `UD_Latin-PROIEL`, `UD_Latin-LLCT`, `UD_Latin-UDante`, `UD_Ancient_Greek-Perseus`, `UD_Ancient_Greek-PROIEL`, `UD_Ancient_Greek-PTNK` | 7 treebanks (21 files) | CC BY-NC-SA 2.5 / 3.0 and CC BY-SA 4.0 (Tier B; download-only) | 64,285 sentences / 989,258 tokens of annotated Latin and Ancient Greek, each split into official train/dev/test files; per-work metadata and SHA-256 pins in `tool/ud_treebanks.json`; all files mirrored under `ud/<repository>/` in `cstr/crispfolio-sources` and read from that HF mirror |
| `classical-history` | Project Gutenberg eBooks 2848, 2850, 2849, 2846, 28587, 44125, 44126, 44884–44886, 19725, 10907, 12582, 2995, 44318, 2707, 2456, 7142, 10657, 7990, 7959, 65404, 1170/1174/2085/1177/1173/1181/1171/1176/1179/1180/1178, 57493/60230/59131/61113/60688/62704, 18047/11607/10162/10883/10890/12061, 2811, 1666, 6327/6585/6829/47242, 57342, 36921/65023/66508, 42930–42933, 77014, 63300/72815, 14959, 5225, 56075, 2808/2812/11080/14988/29247, 1169/1172/1175, 68946/68680, 50657, 15081/77336, 14484/77548, 8604/53174/59225, 2199/1727, 348, 10717, 11533, 830, 658, 14033/14114/14140/44315, 23639, 6878/9060/9061, 871/39855/45109, 15877/55317, 21200/54161/47001 10001/46058/57999, 22188, 7282, 12140, 9610, 18867/20732, 64024, 5419/5432, 21765/26073/47676/47677/47678, 228/232/22456/29358, 25512, 6130/3160, 59058, 7491/58418/50692/51403, 57513/58567/62618/62858, 64235, 74253/77393/78800, 48664/48768, 18590, 1949, 1972, 10828 and 64837 | 150 works | Public domain (Tier A) | English e-text translations of Josephus, Ammianus Marcellinus, Polybius, Strabo, Livy, Tacitus, Herodotus, Thucydides, Xenophon, Julius Caesar, Sallust, Procopius, Pliny the Elder, Cassius Dio, Pliny the Younger, Apuleius, Lucian, Diogenes Laertius, Athenaeus, Plotinus, Porphyry, Iamblichus, Prudentius, Petronius, Seneca, Cicero, Pausanias, Juvenal, Euripides, Sophocles, Aeschylus, Homer, Hesiod, Pindar, Theocritus, Apollonius Rhodius, Quintus Smyrnaeus, Plutarch, Demosthenes, Epictetus, Marcus Aurelius, Terence, Plautus, Cato, Varro, Tibullus, Catullus, Lucretius, Horace, Ovid, Virgil, Phaedrus, Aristotle, Cassiodorus, Gildas, Nennius and Julian by Whiston, Yonge, Shuckburgh, Hamilton/Falconer, Spillan/McDevitte/Edmonds, Gordon, Macaulay, Crawley, Dakyns, Watson, Stewart, Bostock/Riley, Foster, Melmoth/Bosanquet, Adlington, H. W. & F. G. Fowler, Guthrie, Taylor, Pope, Firebaugh, L'Estrange, Shilleto, Evans/Gifford, Buckley, Wodhull/Morley, Campbell, Sheridan, Morshead, Plumptre, Blackie, Butler, Evelyn-White, Myers, Calverley, Seaton, Way, Long, Kennedy, Pickard-Cambridge, Crossley, Rolleston, Higginson, Chrystal, Featherstonhaugh, Miller, Rouse, Harris, Riley, Fairfax Harrison, Williams, Ellis, Burton/Smithers, Trevelyan, Conington, Dryden, Rhoades, Mackail, Morris, Smart, Cresswell, Peabody, Winstedt, Holland/Jevons, Tucker, Prickard, Gollancz, Hodgkin, Giles, Brodribb/Church/Freese/Osborne and Thackeray; raw PG e-texts mirrored in `cstr/crispfolio-sources` under `authors/.../project-gutenberg/` and published at `adf20730`, `606abb41`, `ff50f814`, `e4cee5fe`, `47e070be`, `454ddede` and `ee81fc8d` (metadata correction `a5cb2ff2`); snapshot `tool/classical_history_works.json`; mirror script `tool/mirror_classical_history.py` |
| `edcs` | Epigraphik-Datenbank Clauss/Slaby, dataset of the SDAM project, Zenodo 7072337 | 68 | CC BY 4.0 | Half a million inscriptions by province. Abbreviations are resolved |
| `syriac` | Digital Syriac Corpus, srophe/syriac-corpus | 632 | CC BY 4.0 | |
| `coptic` | Coptic Scriptorium, corpora | 74 | CC BY 4.0 | Lemma, class and syntax. The Sahidic New Testament (sahidica) has terms of its own and is left out |
| `sefaria` | Sefaria-Export | 139 | Public domain, CC BY-SA, CC BY | Mishnah (Romm, Vilna 1913), Babylonian Talmud (Wikisource), Jerusalem Talmud (Guggenheimer). The server refuses web pages, so not in the web app |
| `vetera-novis` | Vetera Novis, mirrored TEI exports (`cstr/crispfolio-sources/authors/.../vetera-novis`) | 238 | Public domain, CC0 1.0 or CC BY 4.0 per work | Complete works from [Vetera Novis](https://veteranovis.org) whose source and transcription components are only PD/CC0/CC BY: Cajetan, Salmanticenses, John of St. Thomas, Billuart, Alan of Lille, Aquinas, Bonaventure and others. Original language only; translations stay on veteranovis.org. Per-work licence and attribution are in the TEI header and `manifest.jsonl`; mirrored 2026-12-25. API exports have no CORS, so the app reads the mirrored TEI |
| `vetera-novis-sa` | Vetera Novis, mirrored TEI exports (`cstr/crispfolio-sources/authors/.../vetera-novis`) | 80 | CC BY-SA 4.0 | Complete works with CC BY-SA source/transcription components, mostly Greek (Plato, Aristotle, Plotinus and others). Downloadable only; omitted from store builds |
| `idealism-edition` | Edition Deutscher Idealismus, ten author sites (`idealismedition.com`), mirrored TEI from `cstr/crispfolio-sources/authors` | 305 volumes | CC BY 4.0 (transcription/markup/TEI); public-domain texts | Fichte, Schelling, Hegel, Jacobi, Reinhold, Maimon, Schulze, Herder, Goethe and Schiller. 305 DTABf TEI files, 306 MB. Attribution: Giuliano Infantino and the respective edition/version. Tools data are not mirrored |
| `byzantine-nt` | `byztxt/byzantine-majority-text` at `ec71074459e13b7ef9c3831fcc804d5e364f2dfc`, `editions/rp2018-2023/tei/unaccented/` | 27 books | Public domain / CC0 1.0 | Robinson–Pierpont Byzantine Textform (RP2018 with 2023 adjustments), unaccented, unaspirated Greek TEI; mirrored under `authors/new-testament/works/<book>/byztxt-rp2018-2023/grc-unaccented-tei.xml`; snapshot `tool/byztxt_works.json` |
| `greek-nt-editions` | `byztxt` repositories `greektext-westcott-hort`, `-elzevir`, `-stephens`, `-scrivener`, `-antoniades` at the pins in `tool/greek_editions_works.json` | 135 books (27 × 5) | Public domain | Five unaccented New Testament editions (Westcott–Hort 1881, Elzevir 1633, Stephanus 1550, Scrivener 1894, Antoniades 1904/1912); textonly Beta Code converted to Unicode yet unaccented; mirrored under `authors/new-testament/works/<book>/byztxt-<edition>/grc-unaccented-text.txt`; snapshot `tool/greek_editions_works.json` |
| `ben-yehuda` | Project Ben-Yehuda `public_domain_dump` at `5e4277fead7b565f32cc4b352abd3565023a77d8`, per-entry rights audited via `HeOCR/htext@dfd22d6` | 715 works | Public domain | Unpointed (`txt_stripped`) Hebrew works public domain in Israel and the US: every author/translator died by 1955 and every source edition is 1856–1930. Mirrored under `authors/<author>/works/<pby-id>/project-ben-yehuda/he-plain.txt`; snapshot `tool/ben_yehuda_works.json`. Credit: Project Ben-Yehuda volunteers, https://benyehuda.org |
| `targums` | Sefaria-Export | 4 works | Public domain; Onkelos CC BY-SA 4.0 | Pointed Aramaic, 353,000 words. [Files and versions](../tool/sefaria_bible_works.json), see below |
| `bible-commentaries` | Sefaria-Export | 33 works | 27 public domain, five CC0, Rashi CC BY 4.0 | Hebrew commentaries with a passage for each verse, 11 million words, six of them with vowel points. Same list, see below |
| `sefaria-pointed` | Sefaria-Export | 10 works | Public domain, CC BY 4.0 and CC BY-SA 4.0 | Further pointed works. Same list, see below |
| `talmud-commentaries` | Sefaria-Export | 77 works | Public domain; Rashi and Tosafot on Sanhedrin CC BY-SA 4.0 | Rashi, Rashbam, Tosafot, Ran and Mefaresh on the Babylonian Talmud, 4.9 million words, unpointed. [Files and versions](../tool/sefaria_talmud_works.json), see below |
| `talmud-novellae` | Sefaria-Export | 140 works | Public domain | Rabbeinu Chananel, Rabbeinu Gershom, Ramban, Ritva, Tosafot Rid, Rosh, Ri Migash, Yad Ramah, Maharsha on the legends, and two tractates of Rashba, 5.3 million words, unpointed. A program found the lines. Same list, see below |
| `mishneh-torah` | Sefaria-Export | 15 works | CC BY-SA 4.0 | The introduction and the fourteen books of Maimonides' code after Hebrew Wikisource, 770,000 words, unpointed. Same list, see below |
| `mishnah-commentaries` | Sefaria-Export | 20 works | 20 public domain | Maimonides, Rash, Bartenura, *Melekhet Shelomoh*, *Tosafot Yom Tov*, *Yachin* and *Boaz*, and others, 7.3 million words, unpointed. [Files and versions](../tool/sefaria_library_works.json), see below |
| `yerushalmi-commentaries` | Sefaria-Export | 308 works | Public domain | Thirteen commentaries from the edition of Piotrków 1898–1900, a text for each tractate, 5.7 million words. [Files and versions](../tool/sefaria_yerushalmi_works.json), see below |
| `hebrew-law` | Sefaria-Export | 184 works | 177 public domain, 7 CC BY-SA 4.0 | The Rif and the Rosh with their commentaries, the Tur with *Beit Yosef*, *Bach* and others, more than 50 commentaries on the Shulchan Arukh, *Ohr Zarua*, *Mishnah Berurah*, *Arukh HaShulchan* and more, 48.7 million words. Same list, see below |
| `hebrew-responsa` | Sefaria-Export | 64 works | 64 public domain | From the Geonim, Maimonides and Rashba to *Noda BiYehudah* and the Chatam Sofer, 21 million words. Same list, see below |
| `hebrew-thought` | Sefaria-Export | 102 works | 92 public domain, 8 CC BY-SA 4.0, 1 CC BY 4.0, 1 CC0 | Philosophy, ethics, commentaries on the Midrash and the Haggadah, dictionaries, Josephus and Maccabees in Hebrew, prayers, 10.2 million words. Same list, see below |
| `hebrew-mysticism` | Sefaria-Export | 78 works | 75 public domain, 3 CC BY-SA 4.0 | *Sefer Yetzirah*, Gikatilla, Cordovero, Vital, commentaries on the Zohar, works of Hasidism, 15.1 million words. Same list, see below |
| `ben-yehuda-pointed` | Project Ben-Yehuda `public_domain_dump` at `5e4277fead7b565f32cc4b352abd3565023a77d8` | 392 works | Public domain | Hebrew with vowel points, 1.13 million pointed words. [Works, editions, reasons and digests](../tool/ben_yehuda_pointed_works.json), see below. Credit: Project Ben-Yehuda volunteers, https://benyehuda.org |
| `ben-yehuda-classics` | Project Ben-Yehuda `public_domain_dump` at `5e4277fead7b565f32cc4b352abd3565023a77d8` | 400 texts with 1,281 works | Public domain | Hebrew of authors and translators who died by 1925, 9.4 million words. [Works, editions, years of death and digests](../tool/ben_yehuda_classics.json), see below. Credit: Project Ben-Yehuda volunteers, https://benyehuda.org |
| `tosefta` | Sefaria, Tosefta Lieberman Edition (JTS 2001), via `Sefaria-Export` | 33 tractates | CC BY 4.0 | Unpointed Hebrew main text, mirrored under `authors/tosefta/works/<tractate>/sefaria-tosefta-lieberman/he-json.json`; snapshot `tool/sefaria_hebrew_works.json`. Attribution: Saul Lieberman (ed.), *The Tosefta according to Codex Vienna*, 3rd augmented ed., JTS 2001, via Sefaria, CC BY 4.0 |
| `sefaria-classics` | Sefaria-Export public-domain editions | 10 works | Public domain | Unpointed Hebrew: Shulchan Arukh (Lemberg 1886–1898), Guide for the Perplexed (tr. Samuel ibn Tibbon), Eight Chapters, Akeidat Yitzchak (1849), The Wars of the Lord (1866), HaEmunot veHaDeot (1864), Ohr Hashem (1859); mirrored under `authors/<author>/works/<work>/<source>/he-json.json` |
| `sefaria-vocalized` | [Sefaria editions on Hugging Face](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/d11db1a9ffda71abe68f26daa5afb88e03022364) | 37 works | 31 CC0 and six public-domain editions | Hebrew with niqqud. [Source files, editions, credits and digests](../tool/sefaria_vocalized_works.json) |
| `midrash` | Sefaria-Export per-version registry | 21 works | Public domain, except Pesikta DeRav Kahana CC BY 4.0 | Unpointed midrashim: Aggadat Bereshit, Bereshit Rabbah, Mekhilta DeRabbi Shimon Ben Yochai, Midrash Aggadah, six Midrash Lekach Tov books, Midrash Sekhel Tov, Midrash Shmuel, Midrash Tanchuma Buber, Midrash Tehillim, Pesikta DeRav Kahana (Mandelbaum ed.), Pesikta Rabbati, Seder Olam Zutta, Sefer HaYashar, Sifrei Aggadah on Esther, Tanna DeBei Eliyahu Rabbah/Zuta; mirrored under `authors/midrash/works/<work>/sefaria-midrash/he-json.json` |
| `minor-tractates` | Sefaria-Export, Talmud Bavli Vilna 1883 edition | 13 works | Public domain | Unpointed Hebrew/Aramaic minor tractates: Avadim, Derekh Eretz Rabbah/Zuta, Gerim, Kallah, Kallah Rabbati, Kutim, Mezuzah, Sefer Torah, Semachot, Soferim, Tefillin, Tzitzit; mirrored under `authors/talmud/works/<tractate>/sefaria-vilna-minor-tractates/he-json.json` |
| `hadith` | Open-Hadith-Data (`mhashim6/Open-Hadith-Data` at `1515f6cba21efed20d8916bf55acef1dffa0d2d5`) | 9 works | ODbL 1.0 / DbCL 1.0 | Unvocalized Arabic CSVs of Sahih al-Bukhari, Sahih Muslim, Sunan Abi Dawud, Jami' at-Tirmidhi, Sunan al-Nasa'i, Sunan Ibn Majah, Muwatta Malik, Musnad Ahmad ibn Hanbal and Sunan al-Darimi (62,169 hadiths); mirrored under `authors/<compiler>/works/<book>/open-hadith-data/ar-plain.csv`; snapshot `tool/hadith_works.json`. Share-alike database licence, download-only, omitted from store builds; Arabic texts public domain; original CSV from IslamWare via `ceefour/hadith-islamware`; vocalized versions with commentary upstream are not mirrored |

## Kant sources

A source audit of the Akademie-Ausgabe and alternative public-domain Kant editions (December 2026):

- **Bonner Kant-Korpus** (`korpora.org/Kant`, volumes 1–23 of the Akademie-Ausgabe): only for scientific, non-commercial purposes with citation and a commitment to send bibliographic data to the operators; **redistribution of the corpus is expressly forbidden**. Not mirrored.
- **BBAW / Kant digital** (`kant-digital.bbaw.de`): the new edition of Abteilung I is being released gradually, in TEI P5 under **CC BY-NC-SA 4.0**. The TEI dataset is on GitHub at `telota/kant` (main commit `1ff6cc0`, Version 1.5): it contains **Band 1, Schriften 1747–1756**, with 11 critical texts and 3 German translations of the Latin dissertations. We mirror all 14 TEI files as **Tier B** (download-only, omitted from store builds), with attribution to BBAW/TELOTA. The website also exposes **Band 6** (*Die Religion innerhalb der Grenzen der bloßen Vernunft*; *Metaphysik der Sitten*: Rechtslehre and Tugendlehre) as online text/PDF, but those files are not yet in the GitHub TEI repository (only the `main` and `Update_V1.5` branches exist); they can be added when BBAW publishes Band 6 TEI. The separate **Opus Postumum Online-Edition** (`telota.bbaw.de/kant_op`, Abt. III, Bde 21–22) is another BBAW CC BY-NC-SA digital edition but uses a page/transcription interface rather than the GitHub TEI dataset.
- **Deutsches Textarchiv** (`deutschestextarchiv.de`): six Kant first editions with TEI P5 and Double-Keying transcription. DTA full texts are **CC BY-SA 4.0** (and the DTA terms note that a pure plain-text version is public domain); the *Pädagogik* TEI header is **CC0 1.0**. We mirrored the two works not already in `german-thought`: *Allgemeine Naturgeschichte und Theorie des Himmels* (1755, CC BY-SA 4.0) and *Über Pädagogik* (1803, CC0 1.0); the other four DTA Kant texts (*Critik der reinen Vernunft* 1781, *Critik der practischen Vernunft*, *Critik der Urtheilskraft*, *Beantwortung der Frage: Was ist Aufklärung?*) duplicate titles already present from Project Gutenberg. Further DTA batches supplied 487 German philosophy/theology/aesthetics/devotional/poetry TEI editions (the final two, Bogatzky and Jung-Stilling, were identified via the Christian Open Library catalogue and taken from DTA in December 2026): Arndt, Thomasius, Spener (including the 4-volume *Theologische Bedencken*), Spalding, Hamann, Lessing, Mendelssohn, Schleiermacher, Feuerbach, Strauß, Dilthey, Tetens, Lambert, Wolff, Frege, Stirner, Büchner, Moritz, Rosenkranz, Du Bois-Reymond, Simmel, Zeller, Druskowitz, Haeckel, Herzl, Schubert, Erhard and Valentin Weigel, Lavater, Zinzendorf, Francke, Arnold, Felgenhauer, Abraham a Sancta Clara, Sailer, Swedenborg, Angelus Silesius, Luther (including the 95 Theses, *Passional* and *Betbüchlein*), Fessler, Nietzsche, Vischer, Alexander von Humboldt, Fichte, Schelling, Hegel, Herder, Schiller, Novalis, Scriver, Löhe, Zollikofer, Tiede, Sturm, Sander, Schmolck, Rosenmüller, Marezoll, Lerchenfeld, Niemeyer, Hecht, Goethe, Heine, Droste-Hülshoff, Eichendorff, Hölderlin, Mörike, Klopstock, Bürger, Hölty, Karsch, Fleming, Logau, Opitz, Platen, Rückert, Storm, Uhland, George, Trakl, Rilke, Meyer, Lenau, Fontane, Freiligrath, Herwegh, Hoffmann von Fallersleben, Körner, Arnim and the DTA first editions of Kant’s three Critiques and *Was ist Aufklärung?*. Licences vary: mostly CC BY-SA 4.0; Schiller’s *Briefe* and Luther’s *Passional* are CC BY-SA 2.0; Luther’s *Betbüchlein* is CC BY-SA 3.0; Simmel, Herder’s *Gedanke* and *Aehnlichkeit*, and Fontane’s *Männer und Helden* are CC BY 4.0; Luther’s *Enchiridion* and 95 Theses, Nietzsche’s *Homer* and *Messina*, Löhe’s sermons, Rilke’s *Advent* and Trakl’s *Gedichte* are CC0 1.0; Herzl’s TEI retains the Project Gutenberg License. Where a DTA first edition duplicates another edition already in `idealism-edition` or Project Gutenberg, it is kept as a separate edition with its own licence and attribution. Source selection for the Schleiermacher OCR editions: Internet Archive scans (BSB and Google digitizations) were chosen because they expose downloadable `_djvu.txt`; BSB/MDZ scans are high quality and often mirrored on IA; Google Books is useful for locating and checking editions but not for bulk text download; HathiTrust full-text access is restricted for bulk reuse; BBAW’s `schleiermacher-digital` texts/TEI are CC BY-SA 4.0 unless otherwise noted (Tageskalender facsimiles CC BY-NC-SA 3.0); Zeno.org prohibits automated copying and bulk database reuse and permits only private/non-commercial reuse of individual works with attribution, so it was not used. Another batch added 17 Internet Archive OCR editions of Friedrich Schleiermacher from public-domain 19th-century prints: *Reden über die Religion* (1799), *Der christliche Glaube* (1821/22, 2 vols), *Dialektik* (ed. Ludwig Jonas, 1839), *Monologen* (1835), *Kurze Darstellung des theologischen Studiums* (1811), *Die Weihnachtsfeier* (1806), *Die christliche Sitte* (1843), *Die praktische Theologie* (1850), *Das Leben Jesu* (1864), *Psychologie* (1862), *Vorlesungen über die Aesthetik* (1842), *Die Lehre vom Staat* (1845), *Erziehungslehre* (1849), *Grundlinien einer Kritik der bisherigen Sittenlehre* (1803), *Entwurf eines Systems der Sittenlehre* (1835) and *Geschichte der Philosophie* (1839). Schleiermacher’s *Hermeneutik und Kritik* (Lücke, 1838) was already present as DTA TEI. The IA texts come from BSB and Google scans; OCR is not proofread. In December 2026 the mirror added 42 BBAW schleiermacher-digital TEI files (22 lectures/transcripts and 20 Tageskalender years; CC BY-SA 4.0 unless the TEI says otherwise; linked facsimiles are not copied, since Tageskalender facsimiles are CC BY-NC-SA 3.0), 16 further Internet Archive OCR editions covering all located Dialektik and Glaubenslehre editions (Der christliche Glaube 1828 reprint, 1830/31 Bd. 1, 1835/36, 1842/43, 1861, 1884, 1889 in four parts, 1897 Hendel; the 1903 Dialektik edited by Isidor Halpern), and two DTA originals found via the Christian Open Library catalogue (Bogatzky 1739/1755; Jung-Stilling 1835). The 16 additions use `tool/ocr_clean.py`: a deterministic reading layer normalises combining umlauts and long s, maps the Fraktur hyphen U+2E17 to “-”, and removes page numbers, running headers and digitisation boilerplate; the raw IA OCR remains at the recorded source URL and no words are guessed or proofread. Another batch added 10 DTA works (the remaining sermons of Peter Tuckermann and seven further sermons by Joachim Lütkemann) and 6 Project Gutenberg works (Emil Fischer’s *Aus meinem Leben*, Hedin’s *Bagdad, Babylon, Ninive*, Bölsche’s *Von Sonnen und Sonnenstäubchen*, Cohn-Wiener’s *Die Entwicklungsgeschichte der Stile in der bildenden Kunst* 2 vols, and Lotze’s *Jahreszahlen der Erdgeschichte*). Another batch added 3 DTA works (Pahl’s *Die Philosophen aus dem Uranus*, and two further sermons by Peter Tuckermann) and 7 Project Gutenberg works (Darwin’s *Über die Entstehung der Arten* in Bronn’s translation, Nansen’s *Auf Schneeschuhen durch Grönland* 2 vols in Mathilde Mann’s translation, Hedin’s *Im Herzen von Asien* 2 vols, Maeterlinck’s *Das Leben der Bienen* in Oppeln-Bronikowski’s translation, and Bölsche’s *Aus der Schneegrube*). Another batch added 1 DTA work (Schletter’s edition of Heinroth’s *Gerichtsärztliche und Privat-Gutachten*, 1847) and 9 Project Gutenberg works (Hertwig’s *Die Zelle und die Gewebe* 2 vols; Hirschfeld’s *Berlins Drittes Geschlecht*; Bloch’s *Der Marquis de Sade und seine Zeit*; Lyon’s *Kurzgefaßte Deutsche Stilistik*; Oldenbourg’s *Buch und Bildung*; Kotz’s *Im Banne der Furcht*; Schultze’s *Irland*; and Nansen’s *Eskimoleben* in Langfeldt’s translation). Another batch added 2 DTA works (two further sermons by Peter Tuckermann) and 12 Project Gutenberg works (Bölsche’s *Die Abstammung der Kunst* and *Im Bernsteinwald*, Carus’s *Briefe über Göthe’s Faust*, Max Simon’s *Geschichte der Mathematik im Altertum*, Faraday’s *Naturgeschichte einer Kerze*, Steinhausen’s *Kulturgeschichte der Deutschen im Mittelalter*, Burckhardt’s *Geschichte der Zoologie*, Haupt’s *Die älteste Kunst*, Andree’s *Die Metalle bei den Naturvölkern* and *Die Anthropophagie*, Sybel’s *Entstehung des Deutschen Königthums* and Spiess’s *Aberglauben, Sitten und Gebräuche des sächsischen Obererzgebirges*). Another batch added 2 DTA works (Hasak’s *Die Predigtkirche im Mittelalter*, CC0 1.0; Daniel Hofmann’s *Zehen Starcke Anzeigungen*, CC BY-SA 3.0) and 16 Project Gutenberg works (Lippmann’s *Entstehung und Ausbreitung der Alchemie*, Gräbner’s *Bilder der Wunderkunst*, Bücher’s *Die Frauenfrage im Mittelalter*, Göhre’s *Drei Monate Fabrikarbeiter*, Wettstein-Adelt’s *3½ Monate Fabrik-Arbeiterin*, Houben’s *Hier Zensur – wer dort?*, Holitscher’s *Ravachol und die Pariser Anarchisten*, Diesel’s *Solidarismus*, Grimm’s *Deutsche Sagen*, Mogk’s *Germanische Mythologie*, Kemmerich’s *Kultur-Kuriosa* 2 vols and *Prophezeiungen*, Volz’s *Der Graf von Saint-Germain*, Wustmann’s *Allerhand Sprachdummheiten* and Saltarino’s *Abnormitäten*). Another batch added 30 DTA issues of Karl Philipp Moritz’s *Gnothi sauton oder Magazin zur Erfahrungsseelenkunde* (Bd. 1–10, 1783–1793; Bd. 1 Stück 1 CC BY-NC 3.0 DE Tier B, the rest CC BY-SA 4.0) and 5 Project Gutenberg works (Knigge’s *Ueber den Umgang mit Menschen*, Einstein’s *Über die spezielle und die allgemeine Relativitätstheorie*, Schubart’s *Ideen zu einer Ästhetik der Tonkunst*, and Aristotle’s *Lehre vom Schluss* and *Topik* in Rolfes’s translation). Another batch added 1 DTA work (the pseudonymous *Curieuse und sehr wunderbare Relation … von Vampyrs* of W. S. G. E., 1732) and 9 Project Gutenberg works (Wengeroff’s *Memoiren einer Grossmutter* 2 vols; Buschan’s *Die Sitten der Völker* 3 vols; and Dannemann’s *Die Naturwissenschaften in ihrer Entwicklung und in ihrem Zusammenhange* 4 vols). Another batch added 5 DTA works (Schmidt’s *Die gestriegelte Rocken-Philosophia* 2 vols, the pseudonymous *Freymüthige doch bescheidene Unterredungen* of Theophilus Modestinus and two responses by Peter Tuckermann) and 3 Project Gutenberg works (Schubert’s *Reise in das Morgenland in den Jahren 1836 und 1837*, 3 vols). Another batch added 15 DTA works (Schröder’s *Vorlesungen über die Algebra der Logik* 4 parts, Gall’s *Philosophisch-Medicinische Untersuchungen*, Johannes Müller’s *Über die phantastischen Gesichtserscheinungen*, Busoni’s *Entwurf einer neuen Ästhetik der Tonkunst*, Hedwig Dohm’s *Erziehung zum Stimmrecht der Frau*, Helene Lange’s *Die höhere Mädchenschule und ihre Bestimmung*, Henriette Goldschmidt’s *Das Erziehungswerk Friedrich Fröbels*, Kepler’s *Antwort auf Röslini Diskurs* and *Tertius interveniens*, Seiler’s *Ueber das wahre thätige Christenthum*, Fabricius’s *Philosophische Oratorie* and Schönaich’s *Die ganze Aesthetik in einer Nuß*). Another batch added 3 DTA works (Bremscheid’s *Der christliche Mann in seinem Glauben und Leben*, Zeller’s *Grundlinien der Turnkunst* and the 1569 Braunschweig-Wolfenbüttel *Kirchenordnung*) and 3 Project Gutenberg works (Kemmerich’s *Aus der Geschichte der menschlichen Dummheit*, Zell’s *Straußenpolitik* and Lindworsky’s *Experimentelle Psychologie*). Another batch added 4 DTA works (Fabricius’s *Wahrhaftiger Bericht*, Sonnemann’s *Kurtze und beständige Ablehnung*, Günther’s *Send-Schreiben an einen S. Theologum* and Niviandts’s *Güldenes Schwerd*) and 7 Project Gutenberg works (Bunyan’s *Pilgerreise* 1922 edition, Freud’s *Der Witz und seine Beziehung zum Unbewußten*, *Der Moses des Michelangelo* and *Das Motiv der Kästchenwahl*, Bölsche’s *Von Wundern und Tieren*, Blumauer’s *Beobachtungen über Oesterreichs Aufklärung und Litteratur* and Krier’s *Springprozession in Echternach*). Another batch added 6 DTA works (two parts of Anton Ulrich’s *Erneuerte Kirchen-Ordnung* 1709, the anonymous *Führer zum Himmel* 1921, anonymous *Schul-Gebete* 1792, the city ordinance of Braunschweig 1579 and the Württemberg *Landtsordnung* 1552) and 7 Project Gutenberg works (Wilhelm von Humboldt’s *Briefe an eine Freundin*, ed. Huhnhäuser; Rochholz’s *Drei Gaugöttinnen*; Busch’s *Die Mormonen*; Soldan’s *Geschichte der Hexenprozesse* Bd. 2, ed. Heppe; Salzmann’s *Ameisenbüchlein*; Wurzer’s *Versuch über die physische Erziehung der Kinder*; and Gurlitt’s *Erziehung zur Mannhaftigkeit*). Another batch added 8 DTA works (Alexander von Humboldt’s *Reise in die Aequinoktial-Gegenden des neuen Kontinents* 4 vols in Hermann Hauff’s translation, Feuerbach’s *Lehrbuch des gemeinen in Deutschland geltenden Peinlichen Rechts*, Mathilde Weber’s *Ein Besuch in Zürich bei den weiblichen Studierenden der Medizin* and *Über den heutigen Stand der Ärztinnenfrage*, and the *Refutatio Irenaei* of Marbach, Kirchner and Selnecker) and 2 Project Gutenberg works (Rathenau’s *An Deutschlands Jugend* and the first volume of the Engels–Marx correspondence, ed. Bebel). Another batch added 10 DTA works (Gallus Joseph Hug’s *Die christliche Familie im Kampfe gegen feindliche Mächte*, Johann Friedrich Oest’s *Versuch einer Beantwortung der pädagogischen Frage* and *Nöthige Belehrung und Warnung*, four anonymous sixteenth-century Lutheran confessional and church-order texts, Ideler’s *Neue Auswahl medicinisch-gerichtlicher Gutachten*, Cundisius’s *Der Geistreiche Prophet Haggaj* and Tuckermann’s *Lutherische JubelJahrs Predigt*) and 3 Project Gutenberg works (Machiavelli’s *Macchiavellis Buch vom Fürsten* after Rehberg’s translation, ed. Oberbreyer; Aristotle’s *Poetik*, tr. Gomperz; and Haeckel’s *Natur und Mensch*, ed. Neumann). Another batch added 20 DTA works (Marx and Engels’s *Manifest der Kommunistischen Partei*, Marx’s *Das Kapital* in four volumes and *Der achtzehnte Brumaire des Louis Bonaparte*, Augustin Egger’s *Der christliche Vater in der modernen Welt* and *Die christliche Mutter*, Franz Wilhelm Cramer’s *Der christliche Vater*, Koch’s *Die psychopathischen Minderwertigkeiten*, Heinroth’s *System der psychisch-gerichtlichen Medizin*, Campe’s *Theophron* 2 vols, Guts Muths’s *Spiele zur Übung und Erholung des Körpers und Geistes*, Jahn and Eiselen’s *Die deutsche Turnkunst*, Becher’s *Politischer Discurs* and *Närrische Weißheit und Weise Narrheit*, Olearius’s *Drei Predigten* and *Vorzeichnis* and Algermann’s *Geistliche Kirchengesänge*) and 7 Project Gutenberg works (further Freud works, Haeckel’s *Das Protistenreich* and Lessing’s *Hamburgische Dramaturgie*). Another batch added 14 DTA works (Max Weber’s *Wissenschaft als Beruf*, *Politik als Beruf* and *Der Nationalstaat und die Volkswirtschaftspolitik*, Tönnies’s *Gemeinschaft und Gesellschaft*, Steinthal’s *Grammatik, Logik und Psychologie*, Mendelssohn’s *Ueber die Frage: was heißt aufklären?*, Mach’s *Die Mechanik in ihrer Entwicklung*, Helmholtz’s *Über die Erhaltung der Kraft*, Wilhelm von Humboldt’s *Ideen zu einem Versuch, die Gränzen der Wirksamkeit des Staats zu bestimmen* and *Ueber die Buchstabenschrift und ihren Zusammenhang mit dem Sprachbau*, Herbart’s *Erinnerung an die Göttingische Katastrophe*, Diesterweg’s *Ueber das Verderben auf den deutschen Universitäten* and two sermons by Alexius Crosner) and 10 Project Gutenberg works (Omar al Raschid Bey’s *Aranada Upanishad*, Simmel’s *Grundfragen der Soziologie*, Steiner’s *Friedrich Nietzsche*, Bode’s *Goethes Lebenskunst*, Huxley’s *Zeugnisse für die Stellung des Menschen in der Natur* in Carus’s translation, and Freud’s *Die Traumdeutung*, *Massenpsychologie und Ich-Analyse*, *Totem und Tabu*, *Das Unheimliche* and *Jenseits des Lustprinzips*). Another batch added 18 DTA works (Wundt’s *Grundriss der Psychologie*, Herbart’s *Psychologie als Wissenschaft* 2 vols and *Lehrbuch zur Psychologie*, Natorp’s *Sozialpädagogik*, Niethammer’s *Philanthropinismus und Humanismus*, Salzmann’s *Ueber die heimlichen Sünden der Jugend*, Schreber’s *Kallipädie*, Basedow’s *Philanthropinum*, Rochow’s *Schulbuch*, Breuer and Freud’s *Studien über Hysterie*, Kraepelin’s *Compendium der Psychiatrie*, Wernicke’s *Aphasischer Symptomencomplex*, Becher’s *Psychosophia*, Jacobi’s *Heilkunde der Gemüthskrankheiten* Bd. 3, Kerner’s *Geschichten Besessener neuerer Zeit*, Bleuler’s *Lehrbuch der Psychiatrie* and Ideler’s *Der religiöse Wahnsinn*) and 16 Project Gutenberg works (Theodor Lipps’s *Komik und Humor* and *Der Streit über die Tragödie*, Tagore’s *Nationalismus*, Haeckel’s *Die Welträtsel*, Hanslick’s *Vom Musikalisch-Schönen*, Hecker’s *Physiologie und Psychologie des Lachens*, Liebermann’s *Die Phantasie in der Malerei*, Scheffler’s *Der Geist der Gotik*, Deri’s *Naturalismus, Idealismus, Expressionismus*, Bölsche’s *Die naturwissenschaftlichen Grundlagen der Poesie*, Garve’s *Vertraute Briefe*, Humboldt’s *Ideen zu einer Physiognomik der Gewächse*, Henne am Rhyn’s *Symbolik der Freimaurerei*, Grothe’s *Leonardo da Vinci als Ingenieur und Philosoph*, Andreas-Salomé’s *Narzißmus als Doppelrichtung* and Funke’s *Grundzüge der Geschichte der Pädagogik*). Another batch added 19 Project Gutenberg works: Lessing’s *Laokoon*, *Gespräche für Freimaurer* and *Abhandlungen über die Fabel*; Marcus Aurelius’s *Selbstbetrachtungen* in F. C. Schneider’s translation (ed. Gleichen-Rußwurm); Schleich’s *Von der Seele*; Descartes’s *Betrachtungen über die Grundlagen der Philosophie* in Ludwig Fischer’s translation; Büchner’s *Darwinismus und Sozialismus*; Köppen’s *Der Teufel und die Hölle*; Corvin’s *Pfaffenspiegel*; Tagore’s *Persönlichkeit* and *Gitanjali* (translations by Meyer-Franck and Gothein); Kandinsky’s *Über das Geistige in der Kunst*; Herrmann’s *Chad Gadja*; Hippel’s *Über die bürgerliche Verbesserung der Weiber*; Conrad Hermann’s *Aesthetische Farbenlehre*; Blumenbach’s *Über den Bildungstrieb*; Bugenhagen’s Low German New Testament (ed. Paulsen); and Spengler’s *Untergang des Abendlandes* (2 vols). Another batch added 12 DTA works (Simmel’s *Philosophie des Geldes* and *Über sociale Differenzierung*, Schaumann’s *Psyche* 2 vols and *Kriminalpsychologie*, Arnold’s *Kirchen- und Ketzer-Historie* Bd. 2, Harenberg’s *Vampirs*, Goethe’s *Farbenlehre* 2 vols, Schiller’s *Universalgeschichte*, Hilscher and Rotth) and 5 German Project Gutenberg religious texts (Book of Enoch tr. Hoffmann, Bhagavadgita tr. Schroeder, and Neumann’s *Reden Gotamo Buddhos* 3 vols). A previous batch added 10 more Project Gutenberg works (Steiner’s *Kernpunkte der sozialen Frage*, Huch’s *Luthers Glaube*, Musil’s *Beitrag zur Beurteilung der Lehren Machs*, Romanes/Dennert’s *Gedanken über Religion*, Wirth’s *Pharisäer*, Cohausz’s *Moral ohne Religion*, Grau’s *Grundriß der Logik*, Golther’s *Germanische Mythologie*, Ohorn’s *Mein Weg zu Martin Luther* and Aristotle’s *Über die Dichtkunst* in Gudemann’s translation) and 17 DTA works (Vischer’s *Poetik*, Jacobi’s *Betrachtungen* 3 vols, Lavater’s prayers, Münter, Schmolck 2 works, Cramer 2 works, Bauller’s *Laster-Spiegel*, Sattler 2 works, Thomasius’s *Discours*, Goethe’s *Metamorphose der Pflanzen*, Hesshus 2 works). A further Project Gutenberg batch added 29 German philosophy/theology works: Goswin Uphues, Ernst Cassirer, Georg Simmel (*Kant und Goethe*), Rudolf Eisler, Theodor Elsenhans, Hermann Cohen (*Der Begriff der Religion im System der Philosophie*), Gottlob Frege (*Die Grundlagen der Arithmetik*), Lou Andreas-Salomé, Adolf Hepner, Otto Weininger (*Geschlecht und Charakter*, *Über die letzten Dinge*), Georg Friedrich Meier, Max B. Weinstein, Rudolf Steiner (*Die Philosophie der Freiheit*, *Goethes Weltanschauung*), Robert Zimmermann, T. J. de Boer, Jonas Cohn, Hans Reichenbach, Johannes Schlaf, Karl Vorländer, Helene von Druskowitz, Carl Albrecht Bernoulli, Georg Buchwald, Johann Caspar Lavater, Jacob Freund, A. A. Wolff, Karl Kiesewetter and Paul Hensel. The last philosophy/theology batches added Pufendorf (3 works), seven volumes of Dannhauer’s *Catechismus-Milch* and *Index Catecheticus*, Bullinger’s *Haußbuoch* (CC BY-NC 3.0 DE, Tier B), two Brenz church orders, Bengel, Beneke, Dilger, Pertsch, Wülfer, Wesenigk, Benner (5 works), Daumer, Luther’s *Septembertestament* and *Elltern*, Leibniz’s language essay (CC BY-NC 3.0 DE, Tier B), Treviranus’s *Biologie* (6 vols), Zeiller’s *Centuriae* (4 vols), Bucer, Corvinus, the *Corpus Doctrinae*, *Kirchenordnung* (1564), *Vom Beruff der Prediger*, Hanssen, Leyser, Lütkemann (4 works), Sattler (7 works), Thomasius’s *Ernsthaffte Gedancken* (4 vols), Szentiványi (2 works), Rempen, Hesshus (6 works), Selnecker (2 works), Kirchner (11 works), Magirus (6 works), Lambert’s *Neues Organon* (2 vols), Haeckel (4 works), Schubert (2 works), Dilthey (2 works), Schelling’s *Philosophie der Kunst*, Schiller’s *Über naive und sentimentalische Dichtung*, plus from Project Gutenberg Schopenhauer, five German Nietzsche works, Eduard von Hartmann, Rudolf Eucken (4 works), Gustav Theodor Fechner, Wilhelm Wundt, Leibniz’s *Monadologie*, Fichte’s *Versuch einer Kritik aller Offenbarung* and *Sämmtliche Werke* Bd. 8, Hegel’s *Rede zum Schuljahresabschluß 1809*, and Martensen’s *Meister Eckart*. Nicolai’s *Frewden Spiegel* (NoC-NC) and the DTA *Cherubinischer Wandersmann* (CC BY-NC 3.0 DE, already represented by the PG selection) were left out because their DTA headers carry non-commercial terms rather than the open licences used here.
- **German Wikisource**: the Kant author page offers five works, but all duplicate the DTA/PG texts above; no net-new work.
- **Groundlaying** (`groundlaying.appspot.com`): TEI of the *Grundlegung zur Metaphysik der Sitten* (1785, 1786, 1903) under **CC BY-NC-SA**; not added earlier, but this is now a Tier B candidate if needed.
- **SLUB Dresden / Sachsen.digital**: public-domain scans (PDM 1.0) such as the 1792 third edition of the *Grundlegung zur Metaphysik der Sitten*; the METS record has images but no OCR/TEI. Candidate for a future OCR lane; rights of later Akademie-Ausgabe volumes and their editorial matter also need a volume-by-volume audit.
- **Older Akademie-Ausgabe volumes (1–23)** are available as scans via HathiTrust/Google Books/Internet Archive in many cases; the edition spans 1900–1980, so US and EU/UK rights differ by volume and by editors/contributors. They are a possible OCR source only after a volume-by-volume rights audit; De Gruyter’s print/e-book Neuedition is paid and not mirrored.

## Christian Open Library (christianopenlibrary.org)

Checked 29 December 2026. The catalogue exposes 62,336 work rows (the homepage says 62,390 works) in a public `catalog.json` with fields for author, title, year, type, original source URL, licence, subject, tradition, id and OCR flag. It is a discovery catalogue, not an independent rights grant: its terms (last changed 25 December 2026) forbid bulk copying or mirroring its copies, using its lists or page matches for datasets/AI training, and putting more than 10 of its books into an app, website or other project without a written licence (Miller Advisory LLC; `hello@christianopenlibrary.org`). About 62,000 rows are books; many are short sermons, pamphlets, articles or church records, not standalone philosophical works. About three quarters (47,929 rows) are marked as clean transcriptions rather than OCR; 14,407 carry the OCR flag.

| Origin in the OCL catalogue | Rows | OCL licence label | What it means for CrispFolio |
|---|---:|---|---|
| EEBO-TCP (`quod.lib.umich.edu`, `textcreationpartnership.org`) | 29,586 | CC0 1.0 / public domain | The largest usable pool, mostly early modern English theology, controversy, devotion, sermons and philosophy. Use the EEBO-TCP originals, not OCL copies. |
| Project Gutenberg | 16,063 | Public domain | Pick missing titles and download from Gutenberg with its licence retained, as our existing PG pipeline does. |
| Internet Archive | 8,778 | Public domain | Mostly OCR; choose high-quality witnesses and use the IA originals. |
| Library of Congress | 5,690 | Public domain | Mostly OCR church records/minutes and 19th-century books; lower priority for philosophy/theology. |
| GitHub (Open Greek and Latin and others) | 957 | CC BY-SA 4.0 (588), CC0 (294), CC BY (45) | Mostly Church Fathers/Philo and Puritan texts; most patristic material duplicates our Perseus/Migne collections. |
| CCEL | 694 | Public domain in OCL, but CCEL forbids sale | Non-commercial restriction; avoid in app/store builds and prefer the original CCEL page if ever needed. |
| Documenting the American South | 292 | Public domain, but UNC asks permission before commercial use | Skip unless separately cleared. |
| Sefaria | 150 | CC BY / public domain | Already covered by our Sefaria collections. |
| Deutsches Textarchiv | 19 | CC BY-SA 4.0 | Already mostly in `german-thought`; Bogatzky and Jung-Stilling were the two gaps and were taken directly from DTA. |

**Method used and recommended for scoping:** (1) treat the OCL catalogue only as a discovery index and do not copy its files, database or full catalogue into the repository; (2) resolve every candidate to its original source URL (EEBO-TCP, Gutenberg, IA, DTA, OGL, etc.) and apply that source’s terms and licence; (3) filter by subject/tradition/date/type before ingestion, excluding present-day church documents, OCR church records unless a separate collection is intended, fiction and duplicates; (4) deduplicate against CrispFolio by author, normalised title, year and source URL, then review a small batch manually; (5) ingest from the original source with per-item rights metadata, SHA-256 and smoke tests. **Pilot completed (29 December 2026):** the two DTA works plus 61 EEBO-TCP works by 60 named authors across Anglican, Puritan, Presbyterian, Reformed, Baptist, Quaker, Catholic and Lutheran traditions were selected using these filters and fetched from the Text Creation Partnership originals (TEI headers checked for CC0 1.0). Twelve further EEBO-TCP batches added further works by additional authors, bringing the EEBO selection to 1045 works by 1044 authors; a Project Gutenberg batch added 21 public-domain editions (Bunyan, Donne, Butler, Barclay, Derham, James I, Frith, Campion, Carey, Doddridge, Duché, Berkeley, Hume, Spinoza, Hobbes and Adam Smith). A new automated, fail-closed intake pipeline, `tool/ocl_eebo_intake.py`, discovers named works in OCL, rejects corporate/anonymous or non-CC0 rows, fetches the original EEBO-TCP TEI files, checks their CC0 headers and pins exact bytes/SHA-256 in `tool/early_modern_eebo_batches/`. `ocl-sermons-b01.json` added 100 EEBO-TCP sermons by 100 named authors (13.3 MB); `ocl-controversy-b01.json` added 100 CC0 controversy/apologetics works (27.1 MB); `ocl-controversy-b02.json` added a further 100 CC0 controversy/apologetics works (21.4 MB), `ocl-controversy-b03.json` added another 100 (27.1 MB), and `ocl-catholic-reformed-b01.json` added 100 works prioritizing Catholic (87) then Reformed (13) theology and moral philosophy across theology, devotion, creeds, church order, biblical helps and Christian life (44.3 MB), `ocl-catholic-reformed-b02.json` added 74 more Catholic (43) and Reformed (31) works including church history and lives (37.0 MB), and `ocl-controversy-b04.json` added 100 further CC0 controversy/apologetics works from Anglican, Puritan, Quaker, Presbyterian, Congregational and Baptist traditions (21.5 MB), `ocl-core-theology-b01.json` added 97 remaining core theology, church-order, creedal and Bible-study works (49.2 MB), `ocl-sermons-b02.json` added 100 further CC0 sermons (20.0 MB), `ocl-devotional-lives-b01.json` added 100 CC0 devotional, moral and religious-life works (22.0 MB), `ocl-moral-philosophy-b01.json` added 100 CC0 moral and social philosophy works (21.1 MB), `ocl-remaining-thought-b01.json` added 149 CC0 moral, social and religious-life works (33.9 MB); `ocl-hymns-b01.json` added 56 CC0 hymns and devotional poems (13.9 MB); `ocl-remaining-core-b01.json` added 23 remaining CC0 works (4.4 MB), and `ocl-hymns-b02.json` added 57 further CC0 hymns and devotional poems (8.9 MB), `ocl-hymns-b03.json` added 104 further CC0 hymns and poems (17.4 MB), `ocl-repeat-authors-b01.json` added 200 further works by already-used named authors (112.5 MB) `ocl-repeat-authors-b02.json` added 200 more with Catholic/Reformed priority (89.2 MB), `ocl-repeat-authors-b03.json` added another 200 works by cleared authors (75.9 MB) `ocl-repeat-authors-b04.json` added 200 further works (68.9 MB) `ocl-repeat-authors-b05.json` added another 200 works (89.8 MB) `ocl-repeat-authors-b06.json` added another 200 works (99.0 MB) and `ocl-repeat-authors-b07.json` added another 200 works (131.2 MB), bringing the shelf to 3640 works. `early-modern-thought` now has 3640 works. Next phases can extend the EEBO-TCP slice and add selected public-domain PG/IA commentaries or sermons; OCL copies and its catalogue remain unmirrored. If OCL’s own cleaned/converted files or its catalogue are wanted beyond the 10-book free-project exception, request a written licence first.

On 30 December 2026 the `christian-commentaries` collection added 93 public-domain Project Gutenberg English expositions (mostly Expositor’s Bible volumes, plus Abbott, Dale and Boys), selected from OCL commentary discovery and fetched from Project Gutenberg with author death dates and edition years recorded per work.

A fourth `christian-commentaries` batch added 23 further public-domain Project Gutenberg works, bringing the collection to 116: Andrew Harper’s Expositor’s Bible Deuteronomy, George Adam Smith, George Foot Moore, Louis Ginzberg’s *Legends of the Jews* vols. 1–2 (tr. Henrietta Szold), Martin Luther’s *Manual of the Book of Psalms* (tr. Henry Cole), Robert Cleaver Chapman, S. Baring-Gould, Sylvester Bliss, Walter Richard Cassels, John Edgar McFadyen, Isaac Landman, William E. Barton, Carl Safford Patton, Ellen G. White, Emile Joseph Dillon, James Hudson Taylor, James White, Josiah Blake Tidwell, James Oscar Boyd and Arno Clemens Gaebelein.

On 30 December 2026 the new `christian-sermons` collection added 30 public-domain Project Gutenberg sermon collections and addresses (Kingsley, Spurgeon, Moody, Whyte, MacDonald, Newman, Lightfoot, Barrow, Latimer, Luther, Wesley, Hurd, Shedd, Brooks, Arnold, Butler, Keble, Jowett, Binning, Bunyan and Whitefield), selected from OCL sermon discovery and fetched from Project Gutenberg with author, translator and editor dates recorded per work.

A second `christian-sermons` batch added 30 further public-domain Project Gutenberg works, bringing the collection to 60 works: further volumes by Alexander Whyte (2), Charles Kingsley (6), D. L. Moody (3), George Whitefield (2), Richard Hurd (2), Henry Van Dyke (2), Henry Ward Beecher (2), Henry Alford (2), Edward Hoare (2) and C. J. Vaughan (2), plus George MacDonald, Henry Drummond, S. Baring-Gould, T. De Witt Talmage and Thomas Guthrie.

A third `christian-sermons` batch added 30 further public-domain Project Gutenberg works, bringing the collection to 90 works: further volumes by D. L. Moody (3), George Whitefield (3), Edward Hoare (7), the Paulist Fathers (3) and Theodore Parker (4), plus Aelfric’s Anglo-Saxon homilies (translated by Benjamin Thorpe), Francis Asbury Baker, Frederick Temple, George Jackson, Henry Wace, J. Wilbur Chapman, James Stalker, John Percival, John William Burgon and Robert Hugh Benson.

A fourth `christian-sermons` batch added 30 further public-domain Project Gutenberg works, bringing the collection to 120: Andrew Snape, Daniel Defoe, E. H. Chapin, Edward Hoare (3), Francis Greenwood Peabody, Francis J. Grimké, Henry Benjamin Whipple, Isaac Watts, James Baldwin Brown, James Slade, James Walker, John Brown, John Stoughton, John Tulloch, Lyman Hotchkiss Atwater, Mark Hopkins, Minot J. Savage, Nathan Perkins, Newell Dwight Hillis, Robert Cushman, Robert Louis Stevenson, William Bengo' Collyer, William Dealtry, William Jennings Bryan, William Morley Punshon, William Osler, William Penn and H. J. Wilmot-Buxton.

A fifth `christian-sermons` batch added 30 further public-domain Project Gutenberg works, bringing the collection to 150: Arthur F. Winnington Ingram (2), Charles Beard (2), Frederic Rowland Marvin, Charles Edward Jefferson, Charles Reynolds Brown, Daniel Alexander Payne, Edward Meyrick Goulburn, Francis Aidan Gasquet, H. C. Beeching, John Codman, John Bovee Dods, Joseph Holden Pott, Norman Maclean, Philip H. Wicksteed, Ezra S. Gannett, C. A. Bartol, William Henry Furness, George Tybout Purves, the Paulist Fathers, the Reformation pulpit authors (Welch, Knox and Latimer), Joseph F. Smith, Mary Baker Eddy, B. H. Roberts, Booker T. Washington, Albert Parker Fitch, Emilius Bayley, John Philip Newman and Richard De Courcy.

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

Checked in December 2026; the cleared rows are now in the catalogue and on Hugging Face. What is still open (rows already mirrored are marked):

| Source | Licence | State |
|---|---|---|
| Church Fathers in German, English and French, bkv.unifr.ch | The site: "can therefore be used freely", with a word on the origin | On 2026-12-27: 443 German, 396 English and 238 French translations and 111 Greek and Latin texts of 817 works, most under their numbers in the *Clavis*, so that they can stand beside the originals here. Its robots file (2026-08-06) lets AI programs read the texts, a page every 10 seconds, but no files. EPUBs for a first batch were downloaded separately with 11-second waits (`tool/download_bkv.py`, run by the user) and converted with `tool/import_bkv.py`; the printed volumes also come from the Internet Archive (next row). The date of death of each translator is checked item by item (see the BKV row below) |
| Church Fathers in German, scans of the *Bibliothek der Kirchenväter* 1869–1888, archive.org | Printed before 1889, so public domain | On 2026-12-27: about 80 volumes open to all, whole. The text there reads the long ſ of most of them as f: 68 % of the words of Ambrose's *De fuga saeculi* are right. The page images, read again with Tesseract and Mannheim's model `frak2021`, give 98.8 %. To be marked as read by machine |
| Political Philosophy Reader (Noah Levin, LibreTexts) | LibreTexts page: CC BY; ASCCC list says CC BY-SA; check original PDF and per-chapter acknowledgements | Optional OER study companion of excerpts and editorial framing, largely duplicate of primary texts we already hold. Not mirrored; link only |
| Open Book Publishers and Open Humanities Press | Mixed CC BY, CC BY-NC, CC BY-NC-SA and CC BY-NC-ND per book/chapter | Modern scholarly monographs, not primary texts. Could be a separate studies collection if selected CC BY titles are cleared; ND excluded, NC/SA Tier B only. Not mirrored |
| OpenLearn, *Reading Political Philosophy: From Machiavelli to Mill* | CC BY-NC-SA 4.0; the Routledge book is all rights reserved | Audio/discussion course with acknowledgement exceptions; Tier B at best and not primary texts. Link only |
| The *Halachot* of the Rosh and the commentaries on the Rif, from Sefaria | To be checked for each file | Texts to read by themselves |
| Medieval Hebrew poets, Project Ben-Yehuda | The poems are free, the modern editions perhaps not | To be checked for each edition |
| *Croatiae auctores Latini*, `nevenjovanovic/croatiae-auctores-latini-textus` | CC BY | Latin from Croatia, TEI. Already present: 148 works mirrored under source `croala` on HF at `fc75582` (audited 2026-12-30) |
| Old translations of the Persian poets (Whinfield, Arnold, Bell, FitzGerald) | Public domain by date, to be checked for each | On Project Gutenberg and in the Internet Archive; numbers of the couplets to be matched |
| Digital Library of late-antique Latin, digiliblt.uniupo.it | Not read yet | Late Latin prose. Already present: 349 works mirrored under `digiliblt-open-*` sources on HF at `fc75582` (audited 2026-12-30) |
| CAMENA Neo-Latin texts, `nevenjovanovic/camena-neolatinlit` | CC BY-SA 4.0 (repository and README); 1,751 TEI XML files, 50.5 million words | Added to the reader as 1,508 substantive works in the separate Tier B `camena` collection; all 1,751 upstream TEI P4 XML files (including the 1,508 substantive works) are now mirrored verbatim in `cstr/crispfolio-sources` and the reader reads the substantive works from that HF mirror. Front/back/index fragments and short files excluded; source pinned at `771bb7f`; see the `camena` row above |
| Inscriptions of Aphrodisias 2007, King's College London (Figshare DOI `10.18742/28256156`) | CC BY 4.0 (2025 deposit); original XML files CC BY 2.5 and original site CC BY 2.0 UK | Already present: the Tier A `aphrodisias` collection (1,505 inscriptions). ZIP and per-file audit mirrored in `cstr/crispfolio-sources` at `2bad884`; see the `aphrodisias` row above |

| Source | Licence | What it would bring |
|---|---|---|
| SCTA, `scta/scta-corpus` 2026.10 | CC BY-NC-SA 4.0, with some CC BY-SA 4.0 components | 391 texts, 1.4 GB. The LombardPress Reader listed 341 works on 2026-12-24: 214 marked download:true (205 in the 2026.10 HF corpus, 9 more from the API) and 127 download:false, left out. Implemented as the separate downloadable `scta` collection fetched from the SCTA corpus API. Audit against remote HF `fc75582` (2026-12-30): 220 SCTA manifest rows (187 `scta-reading`, 9 `scta-reading-by`, 7 `scta-reading-pd`, 4 `scta-reading-by-sa`, 9 `scta-research-reading` files for 7 works, 4 `scta-source` audit paths) covering 209 works. On 2026-12-31 four missing works were reverified from the live XML and added to `tool/medieval_followup_acquisition.json`: `guqs8x` (2,115 bytes; 1 component), `turrettinusinstitutio` (172,505; 13), `x53goz` (25,245; 1) and `summahalensis` (31,148,517; 2,389, zero held). All components are CC BY-NC-SA 4.0; the obsolete `summahalensis` exclusion was removed. They were staged with exact hashes by `mirror_medieval_followup.py --stage ... --only scta` and published at commit `e2b1e0497e6daa1f7fa1d74789a034e33b383e53` (receipt `audit/medieval_f31be625b35e6476d0688dc5fb3c0df2c7a4e7042d823b4b7aace38de58f0c4a.json`, 15 payload rows verified by independent read-back); remote now has 224 SCTA-source manifest rows across 213 work records (225 rows across 213 works if one unrelated OpenITI work matched by an ID substring is included). The seven remote `scta-research-reading` works (nine language variants) were separately audited from live XML on 2026-12-31: `glossaordinaria` (15 CC BY-NC-SA), `da-3` (1 CC BY-SA), `UD1xh4` (4 German + 2 English + 44 Latin CC BY-NC-SA), `zef3dd` (64 CC BY-NC-SA), `da-28` (8 CC BY-SA), `candiasentcommentary` (2 CC BY-NC-SA) and `P8h6b5` (1 CC BY-NC-SA), 141 draft components in all and zero held. Their audit metadata is under `scta_research` in `tool/medieval_followup_acquisition.json`; the nine remote variant pins were verified at revision `63167d63524d9b3913e9d940604723d6752b368c` against the Hallberg/SCTA publication receipt. Local `scta.g.dart` now has 222 reader works (`guqs8x` remains a 5-word placeholder excluded from the reader; `x53goz` has text and the seven research works contribute nine language-variant rows). Eight ND works and empty `ddbrugescommentary` are still held. Never bundled in the app binary |
| Bonaventure | Public domain (cleared items below) | Cleared and aggregated from Archive.org: Quaracchi *Opera omnia* vols I–X in 11 files (1882–1902); *Tria opuscula* (1911); *Opuscula duo* (1861, ed. Karl Joseph von Hefele 1809–1893); French Berthaumier *Œuvres spirituelles* vols 1–3 and 5–6 (Louis Berthaumier 1819–1870); German *Der Lebensbaum* 1888 (anonymous), *Geistesübungen* 1903 (Thomas Villanova Gerster 1869–1940), *Betrachtungen* 1896 (Johann Jakob Hansen 1840–1924; Pseudo-Bonaventure); English *Psalter* 1852 (John Cumming 1807–1881; traditional attribution) and *Life of Christ* 1881 (W. H. Hutchings 1835–1912; Pseudo-Bonaventure). Held back: *Seraphische Theologie* 1854 (title page confirmed compilers Abbé Célestin Alix and Acc. Alix; death dates still unknown); *Holiness of Life* 1928 (title page shows 1923/1928 B. Herder edition, translator Laurence Costello O.F.M. d. 1909, editor Fr. Wilfrid O.F.M. b. 1877, death unknown); *Life of Saint Francis* 1904 (Emma Gurney Salter d. 1967, EU/UK copyright to 2038); *Mirrour* 1908 (ed. Lawrence F. Powell d. 1975, EU/UK editorial copyright to 2046); *Mystisches Leben* 1869 (derivative paraphrase). Exposed as the `bonaventure` collection: 24 works including SCTA’s Sentences commentary |
| Nicholas of Cusa, *Haec accurata recognitio trium voluminum operum* (Paris 1514) | Public domain | First collected edition, 3 volumes in 2, edited by Jacques Lefèvre d’Étaples, printed by Josse Badius Ascensius. Author died 1464; editor died c. 1536; printer died 1535; published 1514. The McGill University Library copy (630 scans) on Archive.org, raw OCR, has volumes 1 (leaves 1 to 221) and 3 (1 to 76), but not 2; the Seville copy (`ARes38417`) has volume 3 and the second part of volume 2 (letters, mathematics), whose text recognition is too poor to use. The *Excitationes* are in neither. Contains *De docta ignorantia*, *Apologia*, *De coniecturis*, *De filiatione Dei*, *De genesi*, *Idiota*, *De visione Dei*, *De pace fidei*, *Cribratio Alchoran*, *De ludo globi*, *Compendium*, *Dialogus de possest*, *De beryllo*, *De dato patris luminum*, *De quaerendo Deum*, *De venatione sapientiae*, *De apice theoriae* and *De concordantia catholica*. Added to `cstr/crispfolio-sources` (38 files) and the `public-domain` collection |
| Bibliothek der Kirchenväter, bkv.unifr.ch | No formal licence; the site says the texts are no longer under copyright and may be used freely with a source note | Per-item audit in `tool/hf_clearance.json`. On 2026-12-31: 507 cleared and mirrored BKV EPUB texts (468 published at `055366174dbc22ba61a1a995ec8bf017877b524d`, 28 Genoude Tertullian texts at `0469c7f7c6ae4e20d20b96196caca62acc10b4bc`, and 11 Schermann 1912 introductions at `2369e42c98577ec21137ba211421b6804857095b`), plus two cleared but unmirrored Aquinas *Summa* editions served only as division HTML. The earlier parser/refresh pass added 138 newly mirrored items: 29 1838 French Jerome/Matougues volumes, 15 Schade, 23 Kellner, 14 Euringer, 11 Weiß/Stolz, 6 Koetschau, 5 Braun, 5 Cohn, verified smaller groups and John of Damascus 1923 (Dionys Stiefenhofer 1881–1953). The Genoude batch verified Antoine-Eugène de Genoude (1792–1849; GND `117536032`, Wikidata `Q2853923`) and cleared 27 dated French Tertullian EPUBs plus `bkv-a-scapula` (1852 translation); `bkv-de-loraison-dominicale-2` remains pending because of two modern `[Note d’Internet]` annotations. The Band 5 review separated Storf's nine liturgies (still pending because Storf's death date is unverified) from Theodor Schermann's eleven introductions (1878–1922; GND `117221295`, cleared and published), Krottenthaler's four Palladius/Gerontius pieces (born 1874; pending), and the joint Storf/Schermann preface (pending). The 150 remaining pending BKV EPUBs break down as 41 published 1931 or later (US copyright still in force), 13 missing publication years (12 Theresia Alkofer volumes and the Thomas *Arbeitsübersetzung*), 1 Genoude modern-notes hold, 3 Hörmann identity-conflict holds, and 92 pre-1931 items with unverified contributor death dates or known blockers (Stegmann 1974, Mitterer 1968, Landersdorfer 1971, Haeuser 1960, Baur 1962, Bigelmair 1962, Fendt 1957); Baer, Storf, Krottenthaler, Lucot, Hartl, Steeger, Geh, Kozelka, Stoderl and Anselm Eberhard still lack verified dates, and the three Epiphanius items attributed to Josef Hörmann are blocked by conflicting authority records (GND `1181396190` 1888–1969 vs `1055493719` 1881–1951). Four Palladius/Melania items are attributed to Stephan Krottenthaler (born 1874; death date unverified) rather than the BKV's Remigius Storf. The two Aquinas editions remain unmirrored pending extraction from thousands of division pages. Boethius 1932 and the 1932 Gothein *Nachwort* remain excluded until 2028 in the US. The site statement is not a per-file licence; keep the BKV attribution |
| Project Gutenberg | US public domain; the Project Gutenberg licence and trademark apply to their files | Cleared and mirrored: Aquinas English *Summa theologica* parts I, I-II, II-II and III (Fathers of the English Dominican Province, corporate/anonymous, 1911–25); Boethius (Stewart/Rand 1918; James 1897; Chaucer/Morris 1868); Bernard, *Life of St Malachy* (Lawlor 1860–1938, 1920); à Kempis (Benham 1831–1910; Challoner 1691–1781; Lamennais 1782–1854, 1859 edition); Julian of Norwich (Warrack 1855–1932, 1901). PG e-texts are kept verbatim with their PG licence; PG 21152 (*On Loving God*) is audio only. These are exposed in the `public-domain` collection |

### Persian Digital Library

The Roshan Institute of the University of Maryland made this TEI in 2015 and 2016 from the texts of Ganjoor, "with permission", and
its README puts it under CC BY-SA 4.0. Neither says which printed editions the texts follow, and the app says so with each work.

- **Two files of one work.** 58 of the works are there twice: with punctuation and signs such as `ۀ`, and without. We take the first.
- **Left out**: Shahriar, Rahi Moʿayyeri and Khalili, who died in 1988, 1968 and 1987. Attar's *Conference of the Birds*,
  Khayyam and the divans of Saadi, Jabali and Kesayi have a folder there, but no text.
- **Only the verses of the *Golestan*** are in its file, so it is called that. Amir Khusrow's masnavis are the selections that Ganjoor
  had. The titles of single poems and sections are not in the files.
- **Order.** The three prose works have their sections in the order of the alphabet (1, 10, 11, 2), and *Kalileh va Demneh* its
  chapters too. We put them right. Two sections of the *Safarnameh* are there twice, and come once.
- **Places.** Chapters have codes such as `15sohrab` in the files, and kinds of poems `Gh` or `Tj`. The titles and numbers of
  Ganjoor stand for them here: `ghazal.22.3` is the third couplet of ghazal 22. Where a divan has two groups of ghazals, the second is
  `ghazal-g2`. The *Masnavi* is cited by book and couplet, as in `masnavi-1`: its first book has 4,013 couplets in both,
  so they stand side by side.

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

`tool/wikisource_tei.py` makes a TEI file for each of 118 works from the wikitext of en.wikisource.org and the scanned pages it includes;
`tool/wikisource_works.json` says from which pages and how its passages are numbered.

- **Terms.** Only translators who are known to have died before 1956, so that the texts are in the public domain in Europe as well as in the United States.
  Left out for that reason: the *Sixth Ennead* in MacKenna's Plotinus, translated with B. S. Page (died 1993), Mozley's Statius (1928), Jamil-ur-Rehman's
  Averroes (1921) and Cardew's *Eclogues* (1908), the years of whose deaths we did not find.
  Procopius waits until 2027, because H. B. Dewing died in 1956. The Aristophanes of 1912 names no translator, only the Athenian Society that printed it.
- **How exact.** The volunteers of Wikisource compared 80 works with the printed pages, but of Chinnock's *Anabasis* only half. 38 stand there wholly or in part without scans:
  nine comedies of Aristophanes, most of the *Heimskringla*, Julian, Dionysius the Areopagite, Williams's *Aeneid*, Longus, most of Proclus, Sallustius, Demophilus, Geoffrey and Nennius. The notes of the collection tell the reader so.
- **Places** are those of the originals where the print has them: Plotinus, Iamblichus, Arrian and Sallustius by chapters, Juvenal, Persius,
  Seneca, Sophocles, Euripides and Swanwick's Aeschylus by lines of the originals, every tenth, the *Gesta Romanorum* by tales. Where the translation counts chapters and the original sections, they are `c1`, `c2`; otherwise `p1`, `p2`
  count the paragraphs. A program compared 74 of these texts with originals of the catalogue, to see that equal numbers mean the same text.
- **Left out**: introductions, summaries and notes of the editors; works that Wikisource has only in part, as Booth's Diodorus, and of Way's Euripides the *Ion*, the *Suppliants* and *Hippolytus*.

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

`python3 tool/sefaria_talmud_works.py` chooses the files and writes `tool/sefaria_talmud_works.json`; then run
`python3 tool/generate_works.py . talmud-commentaries talmud-novellae mishneh-torah`.

- **`talmud-commentaries`**: a text for each commentator and tractate, such as `talmud-commentaries.rashi.berakhot`. `2a.3` has
  what is said on line 3 of leaf 2a in `sefaria.bavli.berakhot`, a line for each comment. All 84,858 places exist in the
  tractates. Taken are only files that number the lines. Pictures, in 152
  comments that describe a shape, are left out, too, with a warning.
- **`talmud-novellae`**: the same for commentaries whose files number only the comments on a page. The import reads the
  tractate, too, and finds the line that each comment quotes ([how, and how often it is right](DESIGN.md#commentaries-on-the-lines-of-the-talmud)).
  All 43,928 places exist in the tractates. Left out are commentaries on Rashi and Tosafot (Maharsha's *Chidushei Halachot*, Maharam)
  and on the Rif (Ran, *Nimukei Yosef*), and Meiri on Eruvin, since the program finds too few of their lines; the *Halachot* of the
  Rosh, which have chapters, not pages (they are in `hebrew-law`); and 17 tractates of Rashba in the new edition of Oraita ("Gerlitz"), which Sefaria
  gives as in the public domain without a reason.
- **`mishneh-torah`**: a text for each book, `Repentance.1.1`, with its treatises in the order of Maimonides.
- **Midrash Rabbah**: only *Bereshit Rabbah* is free, and in `sefaria` already. Sefaria gives the other parts as CC BY-NC.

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
`tool/build_hf_catalog.py` combines them with all other mirrored collections
(1,835 files at `f6bef50`; 507 cleared/mirrored BKV EPUB texts, including 138 published on 2026-12-31 at `05536617`, 28 Genoude Tertullian texts at `0469c7f7`, and 11 Schermann Liturgien introductions at `2369e42c`).
The app exposes the Bonaventure and other cleared texts through the `bonaventure` (24 works) and
`public-domain` (520 works) collections, plus the separate `scta` collection
(222 locally generated works; `guqs8x` remains a 5-word placeholder excluded from the reader;
the four new SCTA works were published at `e2b1e049`, and the seven remote research works are pinned at `63167d63`). Their readers use `importOcr`, which removes the known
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

### Scholarly medieval e-texts (MED-17–23)

See [MEDIEVAL_ETEXTS.md](MEDIEVAL_ETEXTS.md) for per-edition admission, high-quality TEI download inventory, publication verification and remaining discovery-only sources. The new catalogues use the reviewed openMGH and School of Salamanca edition headers, not raw OCR.
