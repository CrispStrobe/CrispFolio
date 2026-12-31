# Jastrow local import

The [version record](https://www.sefaria.org/api/texts/versions/Jastrow) names the English **London, Luzac, 1903** edition, marks it Public Domain and credits digitization to Sefaria. The [lexicon documentation](https://developers.sefaria.org/docs/lexicon-docs) links this edition to the Jastrow Dictionary record type. The [dictionary schema](https://storage.googleapis.com/sefaria-export/schemas/Jastrow.json) identifies the first and last words and 22 Hebrew sections.

## Source availability

The [public export](https://github.com/Sefaria/Sefaria-Export) had a schema but no file under [the Jastrow JSON prefix](https://storage.googleapis.com/storage/v1/b/sefaria-export/o?prefix=json/Reference/Dictionary/Jastrow/&fields=items%28name,size%29) on 2026-12-31. A [maintainer explains the dictionary export gap](https://github.com/Sefaria/Sefaria-Data/issues/128#issuecomment-507574282). The two older merged XML files in [Sefaria-Data history](https://github.com/Sefaria/Sefaria-Data/tree/947c1b91684df9f8b92f14cf0d281b5d4f29bfc7/dictionaries/Jastrow/data/01-Merged%20XML) carry 1971 and 2004 copyright notices on page iv and were [removed in 2018](https://github.com/Sefaria/Sefaria-Data/commit/2151151c70752bd6853658a20f2c86061f0462b7). The 1903 metadata cannot establish permission for those files. Exclude both from redistribution.

## Convert a lawfully obtained local snapshot

Use Python 3.11 or later with an ordered JSON Lines export of the standard Sefaria `lexicon_entry` collection restricted to `parent_lexicon` equal to `Jastrow Dictionary` and sorted by `rid`. Keep the original file, its origin, edition and digest. Verify the input actually belongs to the named edition. Metadata alone cannot validate a third-party copy. The converter reads files only and never contacts the network.

```sh
curl -fLsS https://www.sefaria.org/api/texts/versions/Jastrow -o versions.json
curl -fLsS https://storage.googleapis.com/sefaria-export/schemas/Jastrow.json -o schema.json
python3 tool/jastrow/convert.py entries.jsonl jastrow.xml versions.json schema.json
python3 -m unittest discover -s tool/jastrow
```

Open the new XML in CrispFolio as a personal TEI dictionary. The script checks edition metadata, ordered identifiers, unique labels, both directions of the headword chain, the alphabet and endpoints. These structural checks cannot prove completeness against a printed or independently counted reference. The converter retains homograph labels and IDs, variants, plurals, grammatical forms, nested senses, prose and citation labels. It strips HTML and records citation targets as text. Hebrew is the primary lookup language for the mixed Hebrew and Aramaic headwords. The original codes stay visible. A new file is created only after all checks pass.

## Reproduce the 31 December 2026 audit

The [database archive](https://developers.sefaria.org/docs/the-sefaria-developer-community-archive) is a separate distribution channel. The [small dump, generation 1798681000843629](https://storage.googleapis.com/sefaria-mongo-backup/dump_small.tar.gz?generation=1798681000843629) contains a lexicon record with index title Jastrow, version London, Luzac, 1903, and 32,512 linked entries in the corresponding collection. The publisher rotates dumps. A later generation may contain changes.

Run this on a remote CPU with the archive available as `dump_small.tar.gz`. Install PyMongo for its BSON reader. The script reads two collections in memory and writes only the selected dictionary after matching its edition, count and digest. Do not redistribute the database archive.

```sh
python3 tool/jastrow/snapshot.py dump_small.tar.gz entries.jsonl
```

The sorted UTF-8 JSONL without Mongo object IDs has SHA-256 `c5279f64eda1f7fd6bf68c6d4f75a3a193b06dea34f403d4e3872913e4cc2622`. Convert it using the commands above. All 32,511 adjacent pairs agree in both directions. Two records contain equivalences without definitions (A01175, A01345). Four have no definition (H00049, P01112, Q00078, U00622). The TEI marks these gaps. Roman numerals and superscripts stay in the printed label so a query for ברא can retrieve the separate articles.

The resulting XML has SHA-256 `055800054db19571724b0ab17f2069bb1be919237374f95ddf82d1b5fb98bf2b`. The reader’s TEI importer reopened all 32,512 articles. Lookup found nine entries for א, three for ברא including the creation sense, four for אבא and the closing article תתנא.

## Print collation and mirrored files (31 December 2026)

The six audited records were checked against the London 1903 print scans (`dictionaryoftarg01jastuoft` and `dictionaryoftarg02jastuoft` at the Internet Archive); the page-level findings are in `tool/jastrow/collation.json`.

- `A01175` (p. 45) and `A01345` (p. 51): printed equivalences match the Sefaria `<xr>` fields.
- `H00049` (p. 418): recovered definition `Hăbay. Yeb. 115ᵇ bot. (a name of frequent occurrence in Mahuza). — B. Kam. 72ᵃ Ms. M. (ed. חביבי); Erub. 57ᵃ Ms. M. (ed. חֲנִינָא).`
- `Q00078` (pp. 774–775): recovered definition `(μέλαν, τό) black pigment, ink. — Pl. פִּגְמִינִין. Gen. R. s. 1; Yalk. Num. 766; Y'lamd. to Num. XXIII, 9.`
- `P01112` (p. 1102) and `U00622` (p. 1545): the printed entries are bare headword pairs without a gloss; no definition was manufactured, and the source-gap marker is retained with a collation note.

`python3 tool/jastrow/collate.py Jastrow-1903.xml Jastrow-1903-collated.xml` verifies the source digest and writes the print-collated TEI (SHA-256 `9c12ece49ea8f8d7754721e13d7ba24df76615d19f71c5af393fc4a04a6b2afe`, 32,512 entries). Both the unchanged Sefaria XML and the collated XML, the collation record and this README are mirrored under `lexicons/a/jastrow/` in `cstr/crispfolio-sources`; the installable `packs/jastrow.folio.gz` is built with `packages/folio_tools/tool/jastrow_pack.dart` and pinned in the app catalogue. See `docs/HISTORY.md` for the exact HF revisions and hashes.

## Variant and citation checks

The TEI keeps variant and plural forms in `<orth>` elements and citation targets in `<note type="references">`. In the mirrored collated XML, the article for H00049 carries the recovered print definition; Q00078 carries the black-pigment definition and citations; A01175 and A01345 retain their cross-references; P01112 and U00622 explain the print's bare headings. The importer preserves all 32,512 headwords, including homograph labels (`I`, `II`, `*`) in the article text, and nine entries remain reachable under `א`.
