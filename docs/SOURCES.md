# Sources and their terms

Checked in December 2026 against the publishers' own statements.

## In the catalogue

| Id | Source | Licence | Remarks |
|---|---|---|---|
| `sblgnt` | SBLGNT with MACULA Greek | CC BY 4.0 | Its copy of the UBS semantic domains is left out ("used with permission"); `ubs-greek` gives them under an open licence. Roles, subjects and references of pronouns are kept |
| `wlc` | Leningrad Codex with MACULA Hebrew | CC BY 4.0 | Includes Open Scriptures morphology; UBS dictionary columns left out, see `ubs-hebrew` |
| `lxx-swete` | Swete, text from nathans/lxx-swete, analysis from QuantForgeSoftware/lxx | CC BY-SA 4.0 | The analysed text alone lacks 24,000 of 588,000 words, so only its analysis is used. Automatic (Morpheus), not checked by hand. Ecclesiastes is missing in both |
| `bdb` | Open Scriptures Hebrew Lexicon | CC BY 4.0 | More than half of the articles are outlines |
| `tbesg`, `lsj` | STEPBible | CC BY 4.0 | |
| `aquifer-dictionary`, `aquifer-notes` | Bible Aquifer | CC BY-SA 4.0 | |
| `masnavi-1` | Ganjoor | CC BY-NC-SA 4.0 | |
| `munqidh` | OpenITI | CC BY-NC-SA 4.0 | |
| `ubs-greek`, `ubs-hebrew` | United Bible Societies, ubsicap/ubs-open-license | CC BY-SA 4.0 | Meanings with semantic domains and every place where they occur |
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
| `greek-forms` | Universal Dependencies: PROIEL, Perseus | CC BY-NC-SA 3.0, 2.5 | |
| `arabic-forms` | Universal Dependencies: PADT | CC BY-NC-SA 3.0 | |
| `persian-forms`, `german-forms` | Universal Dependencies: Seraji, GSD | CC BY-SA 4.0 | |
| `syriac` | Digital Syriac Corpus, srophe/syriac-corpus | CC BY 4.0 | 632 TEI texts, passages numbered by text |
| `coptic-ap` | Coptic Scriptorium: Apophthegmata Patrum in Sahidic, CoNLL-U | CC BY 4.0 | English translations are notes; refs are the corpus sentence ids |
| `tatoeba-en-de` | Tatoeba, per-language sentence and link files | CC BY 2.0 FR | The first 20,000 linked pairs, both languages |
| `words-la` | Whitaker's WORDS, `DICTLINE.GEN` | Its own permissive notice | Headwords are the source's stems: the inflection engine is not ported |
| `diorisis` | The Diorisis Ancient Greek Corpus, figshare 6187256 | CC BY 4.0 | 820 texts and 10.2M words, lemmatised and tagged; forms converted from Beta Code; the pack is made beforehand |

## Word-aligned translations

What can be had with an open licence:

- **Bible**: the Berean tables (English, public domain), MACULA glosses (CC BY 4.0),
  STEPBible TAGNT and TAHOT (CC BY 4.0), Strong's numbers in Luther 1912, KJV and
  Reina-Valera 1909 (public domain), Clear-Bible/Alignments (CC BY 4.0; no German).
- **Qur'an**: word by word in Tajik, Russian and Persian (SakinaDevGroup/quran-data). For
  English and German no data with a clear licence was found, so our own aligner does it.
- **Greek and Latin classics**: only small samples made for testing (Ugarit, CC BY-SA 4.0).
- **Rumi, Ghazali, Cusanus**: nothing found.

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

## Worth adding

Checked in December 2026, not in the catalogue yet.

| Source | Licence | What it would bring |
|---|---|---|
| Duke Databank of Documentary Papyri (papyri.info) | CC BY 3.0 | Greek and Latin documents on papyrus, of a kind we have none |
| Eulogikon (github.com/eulogikon/ancient-greek-texts) | Public Domain Mark 1.0; metadata CC0 | 4,060 works and 44M words of Greek, Homer to late antiquity; the bulk archive is 799 MB |

Not cleared or not open: Open Greek Corpus (81.9M tokens, layer licences to check),
GLAUx (not yet cleared), First1KGreek and Perseus canonical Greek (CC BY-SA),
Nestle 1904 annotations, MorphGNT (mixed), STEP Bible datasets
(individual licences), Quranic Arabic Corpus (GPL), Sefaria's Miqra according to
the Masorah (CC BY-SA). Models with MIT or Apache-2.0 licences are listed in
PLAN.md, as each needs its own conversion.

## Perseus

Texts (`canonical-greekLit`, `canonical-latinLit`), First1KGreek and lexica are
CC BY-SA 4.0, the treebanks and Morpheus CC BY-SA 3.0 US: usable as downloaded
packs, not inside the app. Their TEI imports without changes; tried with the
Aeneid, the Republic and the Persian Hafez.

## Trier (TCDH)

- Wörterbuchnetz has an open JSON interface to 48 dictionaries. No licence for
  the data was found, so articles are linked, not stored.
- FuD exchanges TEI and TSV, so the TEI importer covers it.
- Transcribo's XML is not documented. No published TEI schema was found.

## greCy

The pipelines (Jacobo Myerston) are under the MIT licence, and so are our copies on the site,
in 8 bits. The transformers in `grc_proiel_trf` and `grc_perseus_trf` are based on LOGION
(Princeton), whose page names no licence for the weights. We rely on what greCy states; this
should be asked.
