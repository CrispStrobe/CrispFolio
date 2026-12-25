# Sources and their terms

Checked in December 2026 against the publishers' own statements.

## In the catalogue

| Id | Source | Licence | Remarks |
|---|---|---|---|
| `sblgnt` | SBLGNT with MACULA Greek | CC BY 4.0 | Its copy of the UBS semantic domains is left out ("used with permission"); `ubs-greek` gives them under an open licence. Roles, subjects and references of pronouns are kept. The apparatus comes from Faithlife/SBLGNT, CC BY 4.0: 6,934 places where Westcott-Hort, Tregelles, Nestle-Aland 28 or Robinson-Pierpont differ |
| `wlc` | Leningrad Codex with MACULA Hebrew | CC BY 4.0 | Includes Open Scriptures morphology; UBS dictionary columns left out, see `ubs-hebrew` |
| `lxx-swete` | Swete, text from nathans/lxx-swete, analysis from QuantForgeSoftware/lxx | CC BY-SA 4.0 | The analysed text alone lacks 24,000 of 588,000 words, so only its analysis is used. Automatic (Morpheus), not checked by hand. Ecclesiastes is missing in both |
| `bdb` | Open Scriptures Hebrew Lexicon | CC BY 4.0 | More than half of the articles are outlines |
| `tbesg`, `lsj` | STEPBible | CC BY 4.0 | |
| `aquifer-dictionary`, `aquifer-notes` | Bible Aquifer | CC BY-SA 4.0 | Also `-fr`, `-es` and `-pt`. The notes in Spanish cover 44 books. Arabic, Chinese, Hindi, Indonesian, Russian and Swahili exist as well and are left out, since the app does not offer them as reading languages |
| `acai`, `acai-fr`, `acai-es`, `acai-pt` | Bible Aquifer, ACAI (Mission Mutual, BiblioNexus) | CC BY-SA 4.0 | Who and what each verse names: 5,700 people, places, groups, animals, plants, things and key terms. Made beforehand, on the site of the web app. The marks on single words are not taken over |
| `masnavi-1` | Ganjoor | CC BY-NC-SA 4.0 | |
| `munqidh` | OpenITI | CC BY-NC-SA 4.0 | |
| `ubs-greek`, `ubs-hebrew` | United Bible Societies, ubsicap/ubs-open-license | CC BY-SA 4.0 | Meanings with semantic domains and every place where they occur. Also in French, Spanish and Portuguese: `ubs-greek-fr` and so on |
| `ubs-things-greek`, `ubs-things-hebrew` | United Bible Societies, handbooks on animals, plants and human-made things | CC BY-SA 4.0 | 760 articles, each with the Greek or Hebrew words that it explains. Without the pictures, whose rights differ |
| `hottp`, `hottp-fr` | United Bible Societies, Hebrew Old Testament Text Project | CC BY-SA 4.0 | 4,515 places where the Hebrew text is in doubt, with the judgement of the committee, in English or French |
| `parallel-passages` | United Bible Societies, Parallel Passage Database | CC BY-SA 4.0 | Parallel accounts and quotations. Which words agree is not kept |
| `wikt-…` | English and German Wiktionary, extracted by kaikki.org (Wiktextract) | CC BY-SA 4.0 | 14 dictionaries. Entries that only name a form are left out |
| `odenet` | OdeNet 1.4 | CC BY-SA 4.0 | Partly made by machine: some meanings are mixed up |
| `oewn` | Open English WordNet 2025 | CC BY 4.0 | With German words from OdeNet, so the pack is CC BY-SA 4.0 |
| `bsb` | Berean Standard Bible, tables | Public domain | Every word linked to the Hebrew, Aramaic or Greek one |
| `luther`, `kjv`, `reina-valera` | eBible.org | Public domain | With Strong's numbers, usable as word links |
| `elberfelder`, `kautzsch`, `ylt`, `douay`, `vulgata`, `brenton`, `segond`, `vandyck`, `persian-bible` | eBible.org | Public domain | No word links; Segond's Strong's numbers are unreliable and left out |
| `quran` | Tanzil, from risan/quran-json | CC BY 3.0 | Unchanged, with a link to tanzil.net |
| `pickthall`, `rodwell` | risan/quran-json | Public domain | |
| `bubenheim` | QuranEnc.com | Own terms | Unchanged, with credit and version |
| `latin-forms` | Universal Dependencies: ITTB, PROIEL | CC BY-NC-SA 3.0 | Only word forms with their counts |
| `inflection-la`, `-grc`, `-ar`, `-fa`, `-de` | Inflection tables of the English Wiktionary, read out by Wiktextract | CC BY-SA 4.0 | Word forms for finding dictionary forms. Made beforehand, on the site of the web app |
| `greek-forms` | Universal Dependencies: PROIEL, Perseus | CC BY-NC-SA 3.0, 2.5 | |
| `arabic-forms` | Universal Dependencies: PADT | CC BY-NC-SA 3.0 | |
| `persian-forms`, `german-forms` | Universal Dependencies: Seraji, GSD | CC BY-SA 4.0 | |
| `tatoeba-en-de` | Tatoeba, per-language sentence and link files | CC BY 2.0 FR | The first 20,000 linked pairs; the translations follow their sentence: `123.en`, `123.de` |
| `whitaker-la` | Whitaker's WORDS, `DICTLINE.GEN` | Its own permissive notice | The source has stems. The dictionary forms are made from its codes for class and inflection; the inflection engine itself is not ported |
| `nestle1904` | Nestle 1904, biblicalhumanities/Nestle1904 | CC0 | Every word with lemma, form and Strong's number |
| `edh` | Epigraphic Database Heidelberg, dataset of the SDAM project, Zenodo 7303886 | CC BY 4.0 | 81,883 records; 260 MB to download, read in pieces |

## Collections

Corpora of many works. Each work is downloaded alone, from the address of one fixed version, and
has the reference system of its edition. `tool/generate_works.py` makes the index of the works,
and `packages/folio_import/tool/check_works.dart` builds them from checkouts of the sources. In
December 2026 all were built this way, and samples of GLAUx and Sefaria. Works that give no text
are listed in `tool/works_without_text.txt` and left out.

| Id | Source | Works | Licence | Remarks |
|---|---|---|---|---|
| `perseus-greek`, `perseus-latin` | PerseusDL/canonical-greekLit and canonical-latinLit | 1,612 and 520 | CC BY-SA 4.0 | Editions and English translations |
| `first1k` | OpenGreekAndLatin/First1KGreek | 1,203 | CC BY-SA 4.0 | Without the Coptic Mark, which has terms of its own |
| `glaux` | GLAUx, alekkeersmaekers/glaux | 1,241 | CC BY-SA 4.0; some CC BY-NC-SA 4.0 | Lemma, form and syntax, mostly by a program. The Septuagint is part of it. Each text also has the terms of its source: those with ND or GPL terms, and those taken from the NA text or OpenEdition, are left out |
| `diorisis` | The Diorisis Ancient Greek Corpus, figshare 6187256 | 820 | CC BY-SA 3.0 | 10.2 million words, converted from Beta Code. The page says CC BY 4.0, but every file says CC BY-SA 3.0 US, so that is what we name. Where the program could not decide, all analyses are kept. Figshare refuses web pages, so not in the web app |
| `patrologia-graeca` | Calfa and GREgORI, Zenodo 19915273 | 28 | CC BY 4.0 | Recognised and analysed by a program. Cited by page and line of the scan, not by Migne's columns |
| `patrologia-graeca-migne` | Internet Archive `pub_patrologia-graeca` (157 volumes), other public-domain Internet Archive copies for volumes 41–44, and clement315’s Greek text for 99 volumes (102 parts) at commit `7f6462d` | 164 works, covering all 161 volumes | Public domain; clement315 texts CC BY 4.0 | Complete Migne Series Graeca. clement315’s Greek-only text is used where available; the rest is raw Internet Archive OCR (microfilm and scans). Volumes 41–44 are from Google-digitised public-domain copies. OCR is not proofread |
| `csel`, `patrologia-latina`, `editions` | OpenGreekAndLatin: csel-dev, patrologia_latina-dev, cag-dev, fragmentary-dev, catenae-dev, philo-dev, libanius-dev, athenaeus-dev, church_fathers-dev, Latin, DigitalMarmorParium | 271, 1,278 and 96 | CC BY-SA 4.0 | Recognised by a program, corrected in part. `patrologia-latina` holds 1,278 machine-corrected selections; `editions` also has the two editions of the Library of Digital Latin Texts |
| `patrologia-latina-migne` | Internet Archive `pub_patrologia-latina` (218 volumes) and other public-domain copies for volumes 43, 76 and 86 | 221 volumes | Public domain | Complete Migne Series Latina (1844–1864), one volume per work. Raw OCR of microfilm and library scans; not proofread. The public-domain Migne volumes are also the source of the corrected selections in `patrologia-latina` |
| `dfhg` | Digital Fragmenta Historicorum Graecorum | 972 | CC BY-SA 4.0 | Greek with Müller's notes, and his Latin translation as texts of their own |
| `lacus-curtius` | LacusCurtius, through the Classical Language Toolkit | 126 | Public domain | Only pages that the site marks as in the public domain |
| `latin-library` | The Latin Library, through the Classical Language Toolkit | 1,025 | Public domain, as the site states | Modern authors and translators are left out, and so is the Vulgate, which is in the catalogue. The numbers of chapters are found by a program |
| `papyri` | papyri.info, papyri/idp.data | 1,050 volumes | CC BY 3.0 | Documentary (`ddb.`) and literary papyri (`dclp.`). Place, date and title come from the Heidelberg index, in German |
| `isicily` | I.Sicily | 58 | CC BY 4.0 | By place |
| `edcs` | Epigraphik-Datenbank Clauss/Slaby, dataset of the SDAM project, Zenodo 7072337 | 68 | CC BY 4.0 | Half a million inscriptions by province. Abbreviations are resolved |
| `syriac` | Digital Syriac Corpus, srophe/syriac-corpus | 632 | CC BY 4.0 | |
| `coptic` | Coptic Scriptorium, corpora | 74 | CC BY 4.0 | Lemma, class and syntax. The Sahidic New Testament (sahidica) has terms of its own and is left out |
| `sefaria` | Sefaria-Export | 139 | Public domain, CC BY-SA, CC BY | Mishnah (Romm, Vilna 1913), Babylonian Talmud (Wikisource), Jerusalem Talmud (Guggenheimer). The server refuses web pages, so not in the web app |
| `vetera-novis` | Vetera Novis, mirrored TEI exports (`cstr/crispfolio-sources/vetera-novis/works`) | 241 | Public domain, CC0 1.0 or CC BY 4.0 per work | Complete works from [Vetera Novis](https://veteranovis.org) whose source and transcription components are only PD/CC0/CC BY: Cajetan, Salmanticenses, John of St. Thomas, Billuart, Alan of Lille, Aquinas, Bonaventure and others. Original language only; translations stay on veteranovis.org. Per-work licence and attribution are in the TEI header and `manifest.jsonl`; mirrored 2026-12-25. API exports have no CORS, so the app reads the mirrored TEI |
| `vetera-novis-sa` | Vetera Novis, mirrored TEI exports (`cstr/crispfolio-sources/vetera-novis/works`) | 80 | CC BY-SA 4.0 | Complete works with CC BY-SA source/transcription components, mostly Greek (Plato, Aristotle, Plotinus and others). Downloadable only; omitted from store builds |
| `idealism-edition` | Edition Deutscher Idealismus, ten author sites (`idealismedition.com`), mirrored TEI from `cstr/crispfolio-sources/authors` | 305 volumes | CC BY 4.0 (transcription/markup/TEI); public-domain texts | Fichte (11), Schelling (14), Hegel (16), Jacobi (8), Reinhold (6), Maimon (7), Schulze (3), Herder (32), Goethe (143), Schiller (65). 305 DTABf TEI files, 306 MB; all downloadable individually from the edition sites. Attribution: Giuliano Infantino, respective edition and version, CC BY 4.0. Tools data not mirrored |
| `byzantine-nt` | [`byztxt/byzantine-majority-text`](https://github.com/byztxt/byzantine-majority-text) at commit `ec71074459e13b7ef9c3831fcc804d5e364f2dfc`, `editions/rp2018-2023/tei/unaccented/` | 27 books | Public domain / CC0 1.0 | Robinson–Pierpont *The New Testament in the Original Greek: Byzantine Textform* (RP2018 with 2023 adjustments), unaccented and unaspirated Greek TEI; 3.7 MB. Mirrored under `authors/new-testament/works/<book>/byztxt-rp2018-2023/grc-unaccented-tei.xml`; snapshot `tool/byztxt_works.json`; mirror script `tool/mirror_byztxt.py` |
| `ben-yehuda` | Project Ben-Yehuda `public_domain_dump` at commit `5e4277fead7b565f32cc4b352abd3565023a77d8`, with HeOCR/htext per-entry rights index at `dfd22d675b41a2f69730606c99980ed32d5d830b` | 715 works | Public domain | Unpointed (`txt_stripped`) Hebrew works public domain in Israel and the US: every author/translator has a recorded death year ≤1955, every source edition is dated 1856–1930, and PBY's dump licence is public domain. Mirrored under `authors/<author>/works/<pby-id>/project-ben-yehuda/he-plain.txt`; snapshot `tool/ben_yehuda_works.json`; mirror script `tool/mirror_ben_yehuda.py`. Credit: Project Ben-Yehuda volunteers, https://benyehuda.org |
| `greek-nt-editions` | [`byztxt`](https://github.com/byztxt): `greektext-westcott-hort`, `greektext-elzevir`, `greektext-stephens`, `greektext-scrivener`, `greektext-antoniades` at the commits in `tool/greek_editions_works.json` | 135 books (27 × 5) | Public domain | Five additional unaccented New Testament editions: Westcott–Hort (1881), Elzevir (1633), Stephanus (1550), Scrivener (1894), Antoniades (1904/1912). Textonly Beta Code converted to Unicode Greek; 8.3 MB; mirrored under `authors/new-testament/works/<book>/byztxt-<edition>/grc-unaccented-text.txt`; snapshot `tool/greek_editions_works.json`; mirror script `tool/mirror_greek_editions.py` |
| `tosefta` | Sefaria, Lieberman Edition (JTS 2001), via `Sefaria-Export` (pinned in `tool/sefaria_hebrew_works.json`) | 33 tractates | CC BY 4.0 | Unpointed Hebrew main text of the Tosefta from the Lieberman edition; mirrored under `authors/tosefta/works/<tractate>/sefaria-tosefta-lieberman/he-json.json`; snapshot `tool/sefaria_hebrew_works.json`; mirror script `tool/mirror_sefaria_hebrew.py`. Attribution: Saul Lieberman (ed.), *The Tosefta according to Codex Vienna*, 3rd augmented ed., JTS 2001, via Sefaria, CC BY 4.0 |
| `sefaria-classics` | Sefaria-Export (public-domain editions), per-version registry in `tool/sefaria_hebrew_works.json` | 10 works | Public domain | Unpointed Hebrew: Shulchan Arukh (Orach Chayim, Yoreh De'ah, Even HaEzer, Choshen Mishpat; Lemberg 1886–1898), Guide for the Perplexed (tr. Samuel ibn Tibbon), Eight Chapters, Akeidat Yitzchak (1849), The Wars of the Lord (1866), HaEmunot veHaDeot (1864), Ohr Hashem (1859); 26 MB; mirrored under `authors/<author>/works/<work>/<source>/he-json.json`. Seven files differed in SHA-256 from HeOCR's older registry (Sefaria regenerated the GCS/API JSON); the JSON licence fields were checked before writing |
| `midrash` | Sefaria-Export per-version registry (`data/sefaria/v3/sources.v3.json`, pinned in `tool/sefaria_hebrew_works.json`) | 21 works | Public domain, except Pesikta DeRav Kahana CC BY 4.0 | Unpointed Hebrew midrashim: Aggadat Bereshit, Bereshit Rabbah, Mekhilta DeRabbi Shimon Ben Yochai, Midrash Aggadah, six Midrash Lekach Tov books, Midrash Sekhel Tov, Midrash Shmuel, Midrash Tanchuma Buber, Midrash Tehillim, Pesikta DeRav Kahana (Mandelbaum ed.), Pesikta Rabbati, Seder Olam Zutta, Sefer HaYashar, Sifrei Aggadah on Esther, Tanna DeBei Eliyahu Rabbah/Zuta; 18.9 MB. Mirrored under `authors/midrash/works/<work>/sefaria-midrash/he-json.json` |
| `minor-tractates` | Sefaria-Export, Talmud Bavli Vilna 1883 edition | 13 works | Public domain | Unpointed Hebrew/Aramaic minor tractates: Avadim, Derekh Eretz Rabbah/Zuta, Gerim, Kallah, Kallah Rabbati, Kutim, Mezuzah, Sefer Torah, Semachot, Soferim, Tefillin, Tzitzit; 0.5 MB. Mirrored under `authors/talmud/works/<tractate>/sefaria-vilna-minor-tractates/he-json.json` |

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

## Worth adding

Checked in December 2026; the cleared rows are now in the catalogue and on Hugging Face.

| Source | Licence | What it would bring |
|---|---|---|
| SCTA, `scta/scta-corpus` 2026.10 | CC BY-NC-SA 4.0 | 391 texts, 1.4 GB. The LombardPress Reader lists 341 works on 2026-12-24: 214 marked download:true (205 in the 2026.10 HF corpus, 9 more from the API) and 127 download:false, left out. Implemented as the separate downloadable `scta` collection with 213 works (snapshot in `tool/scta_works.json`), fetched from the SCTA corpus API; Summa Halensis is held back until its older CC BY-NC-ND 3.0 notice is settled against the corpus CC BY-NC-SA 4.0 notice. Never bundled in the app binary |
| Bonaventure | Public domain (cleared items below) | Cleared and aggregated from Archive.org: Quaracchi *Opera omnia* vols I–X in 11 files (1882–1902); *Tria opuscula* (1911); *Opuscula duo* (1861, ed. Karl Joseph von Hefele 1809–1893); French Berthaumier *Œuvres spirituelles* vols 1–3 and 5–6 (Louis Berthaumier 1819–1870); German *Der Lebensbaum* 1888 (anonymous), *Geistesübungen* 1903 (Thomas Villanova Gerster 1869–1940), *Betrachtungen* 1896 (Johann Jakob Hansen 1840–1924; Pseudo-Bonaventure); English *Psalter* 1852 (John Cumming 1807–1881; traditional attribution) and *Life of Christ* 1881 (W. H. Hutchings 1835–1912; Pseudo-Bonaventure). Held back: *Seraphische Theologie* 1854 (Alix death dates unknown); *Holiness of Life* 1928 (editor Fr. Wilfrid b. 1877, death unknown); *Life of Saint Francis* 1904 (Emma Gurney Salter d. 1967, EU/UK copyright to 2038); *Mirrour* 1908 (ed. Lawrence F. Powell d. 1975, EU/UK editorial copyright to 2046); *Mystisches Leben* 1869 (derivative paraphrase). Exposed as the `bonaventure` collection: 24 works including SCTA’s Sentences commentary |
| Nicholas of Cusa, *Haec accurata recognitio trium voluminum operum* (Paris 1514) | Public domain | First collected edition, 3 volumes in 2, edited by Jacques Lefèvre d’Étaples, printed by Josse Badius Ascensius. Author died 1464; editor died c. 1536; printer died 1535; published 1514. Complete McGill University Library copy (630 scans) on Archive.org, raw OCR; the Seville copy lacks a title page. Contains *De docta ignorantia*, *Apologia*, *De coniecturis*, *De filiatione Dei*, *De genesi*, *Idiota*, *De visione Dei*, *De pace fidei*, *Cribratio Alchoran*, *De ludo globi*, *Compendium*, *Dialogus de possest*, *De beryllo*, *De dato patris luminum*, *De quaerendo Deum*, *De venatione sapientiae*, *De apice theoriae*, mathematical works and *De concordantia catholica*. Added to `cstr/crispfolio-sources` (38 files) and the `public-domain` collection |
| Bibliothek der Kirchenväter, bkv.unifr.ch | No formal licence; the site says the texts are no longer under copyright and may be used freely with a source note | Per-item audit: cleared and mirrored: German Benedict (tr. Pius Bihlmeyer 1876–1931, 1914) and French Jacobus de Voragine (tr. J.-B. M. Roze 1810–1899, 1902), converted from BKV EPUBs. Cleared but not yet mirrored: German Aquinas *Summa* (tr. Ceslaus Maria Schneider 1840–1908, 1886–92) and Latin Leonine *Summa* (1888), because BKV serves these only as division HTML. Held back: German John of Damascus 1923 (tr. Dionys Steinhofer, death unknown); German Boethius 1932 (tr. Eberhard Gothein 1853–1923; US copyright until 2028). The site statement is not a per-file licence; keep the BKV attribution |
| Project Gutenberg | US public domain; the Project Gutenberg licence and trademark apply to their files | Cleared and mirrored: Aquinas English *Summa theologica* parts I, I-II, II-II and III (Fathers of the English Dominican Province, corporate/anonymous, 1911–25); Boethius (Stewart/Rand 1918; James 1897; Chaucer/Morris 1868); Bernard, *Life of St Malachy* (Lawlor 1860–1938, 1920); à Kempis (Benham 1831–1910; Challoner 1691–1781; Lamennais 1782–1854, 1859 edition); Julian of Norwich (Warrack 1855–1932, 1901). PG e-texts are kept verbatim with their PG licence; PG 21152 (*On Loving God*) is audio only. These are exposed in the `public-domain` collection |

### Vetera Novis mirror

Vetera Novis (veteranovis.org) had 346 works on 2026-12-25. We mirrored the 321 complete works whose
components are only public domain, CC0 or CC BY 4.0 (241 works, collection `vetera-novis`) or also
include CC BY-SA 4.0 (80 works, collection `vetera-novis-sa`). Thirteen works with permission-only
components (display/redistribution permission; e.g. Suárez, Molina, some Cajetan and Báñez, Scotus)
and 15 incomplete works are left out. The snapshot is `tool/vetera_novis_works.json`; the TEI
files (204 MB) are mirrored under `authors/<author>/works/<work>/vetera-novis/<lang>-tei.xml`
in `cstr/crispfolio-sources` (commit `5406824` before the catalog move), with per-work rows in
`catalog/` and `manifest.jsonl`. `tool/mirror_vetera_novis.py`
refreshes the mirror. Could we integrate the API directly? `https://api.scholathomistica.com/api/works`
exports TEI, JSON, Markdown, TXT, EPUB and PDF, and its TEI imports through `importTei`, but the
API has no CORS headers and its robots file disallows `/api`, so the app uses the HF mirror. The
GitHub repository `julioalonzom/vetera-novis-diplomatic` (CC BY 4.0) has page-by-page diplomatic
Latin for 24 works only; `julioalonzom` on Hugging Face has the CC BY 4.0 `lector-bench` OCR
benchmark and Lector/Interpres models, not a full Vetera Novis corpus dataset.

### Unvocalized Greek and Hebrew

For live auto-diacritics, unvocalized collections were added on 2026-12-25:
`byzantine-nt` (27 unaccented, unaspirated Robinson–Pierpont Byzantine Greek NT books, CC0
1.0/public domain, 3.7 MB), `greek-nt-editions` (135 books across five more unaccented Greek NT
editions, public domain, 8.3 MB), `ben-yehuda` (715 unpointed Project Ben-Yehuda public-domain
Hebrew works, 22.8 MB), `tosefta` (33 unpointed Tosefta tractates, Lieberman edition, CC BY 4.0,
5.5 MB), `sefaria-classics` (10 unpointed public-domain Hebrew works, 26.0 MB), `midrash`
(21 unpointed midrashim, 18.9 MB) and `minor-tractates` (13 unpointed minor tractates, 0.5 MB).
All are mirrored in `cstr/crispfolio-sources` under the catalog hierarchy and are store-safe. The PBY
selection was audited per work from the HeOCR/htext rights index and its creator death-year
table; Sefaria works use its per-version registry and each JSON file's own `license` field.
Snapshots: `tool/byztxt_works.json`, `tool/greek_editions_works.json`,
`tool/ben_yehuda_works.json`, `tool/sefaria_hebrew_works.json`. Tests of the crisp-diacritics
fonts on the first two corpora and the problems found are recorded in
`CrispStrobe/crisp-diacritics/PLAN.md`.

### Catalog layout

The Hugging Face mirror is organized by **author → work → source → variant**:

```text
authors/<author>/works/<work>/<source>/<variant>.<ext>
catalog/authors.jsonl
catalog/works.jsonl
catalog/sources.jsonl
catalog/variants.jsonl
manifest.jsonl
```

`tool/build_hf_catalog.py` checks every file and writes the catalog tables, the root
`manifest.jsonl`, the dataset card and the audit snapshots. Multi-work editions are carried as
volume/collection works (for example Bonaventure *Opera omnia*, Migne volumes and the Idealism
Edition volumes) until they are split into individual works. The old source-first paths are no
longer used.

### Edition Deutscher Idealismus

All **305 TEI volumes** (DTABf) of the Edition Deutscher Idealismus were mirrored on 2026-12-25:
Fichte 11, Schelling 14, Hegel 16, Jacobi 8, Reinhold 6, Maimon 7, Schulze 3, Herder 32,
Goethe 143, Schiller 65; about 306 MB. The underlying texts are public domain, while
transcription, markup and TEI are CC BY 4.0 by Giuliano Infantino / the respective edition and
version. Each volume is one work at its edition version, for example
`authors/hegel/works/gw-1/idealism-edition/de-tei-1.13.xml`. Their analysis tools (five static
JSON tools covering only the seven authors Fichte, Schelling, Hegel, Jacobi, Reinhold, Maimon
and Schulze, about 22 MB) were **not** mirrored; we will build our own analyses. Snapshot:
`tool/idealism_works.json`; mirror script: `tool/mirror_idealism.py`.

### Cleared-source aggregation

Per-item dates, evidence links, verdicts and source hashes are in `tool/hf_clearance.json`.
`tool/aggregate_hf.py` verifies the hashes; `tool/build_hf_catalog.py` builds the author/work/source/variant catalog and dataset card for the Hugging Face dataset
[`cstr/crispfolio-sources`](https://huggingface.co/datasets/cstr/crispfolio-sources)
(published 2026-12-24; updated 2026-12-25 to 38 mirrored files, about 80 MB). The app exposes the Bonaventure and other
cleared texts through the `bonaventure` (24 works) and `public-domain` (15 works) collections, plus
the separate `scta` collection (213 works). Their readers use `importOcr`, which removes the known
Archive.org/Google digitisation boilerplate while preserving the printed OCR text and its warnings. A build with `--dart-define=FOLIO_STORE_BUILD=true`
omits every CC BY-NC or share-alike pack from the catalogue, collections and reading aids.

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

## greCy

The pipelines (Jacobo Myerston) are under the MIT licence, and so are our copies on the site,
in 8 bits. The transformers in `grc_proiel_trf` and `grc_perseus_trf` are based on LOGION
(Princeton), whose page names no licence for the weights. We rely on what greCy states; this
should be asked.
