# Sources and their terms

Checked in December 2026 against the publishers' own statements.

## In the catalogue

| Id | Source | Licence | Remarks |
|---|---|---|---|
| `sblgnt` | SBLGNT with MACULA Greek | CC BY 4.0 | UBS semantic domains (`domain`, `ln`) left out: "used with permission" |
| `wlc` | Leningrad Codex with MACULA Hebrew | CC BY 4.0 | Includes Open Scriptures morphology; UBS dictionary columns left out |
| `lxx-swete` | Swete, text from nathans/lxx-swete, analysis from QuantForgeSoftware/lxx | CC BY-SA 4.0 | The analysed text alone lacks 24,000 of 588,000 words, so only its analysis is used. Automatic (Morpheus), not checked by hand. Ecclesiastes is missing in both |
| `bdb` | Open Scriptures Hebrew Lexicon | CC BY 4.0 | More than half of the articles are outlines |
| `tbesg`, `lsj` | STEPBible | CC BY 4.0 | |
| `aquifer-dictionary`, `aquifer-notes` | Bible Aquifer | CC BY-SA 4.0 | |
| `masnavi-1` | Ganjoor | CC BY-NC-SA 4.0 | |
| `munqidh` | OpenITI | CC BY-NC-SA 4.0 | |

## Left out on purpose

- **STEPBible TBESH** (brief Hebrew lexicon): the file says that its
  definitions come from Online Bible and that permission is needed.
- **CenterBLC LXX, Rahlfs editions, LemmatizedAncientGreekXML**:
  non-commercial data that we can replace with open data.
- **The Trier character table** (`publex-allentities`): no licence stated. It
  can be loaded from the user's own copy.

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
