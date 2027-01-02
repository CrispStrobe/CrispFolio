# English Quran opening letters and gaps

These are reading corrections in newly imported catalogue packs. Reimport a previously downloaded copy to see them. The original source URLs, catalogue IDs and ayah numbering stay unchanged. No remote file is rewritten.

Each rule in [the collation table](../packages/folio_import/lib/src/quran_english_collation.dart) specifies the edition, reference and observed fragment. A complete fragment must match exactly. Where prose follows, the rule also checks the beginning of that prose, then retains all the prose verbatim. Private excerpts and other editions bypass the table. The packed verse note stores the full provider string in `original`, the reference in `in`, and the checkable `witness` and `url`. Original variants in those notes are excluded from the translated word stream. A changed provider reading that no longer matches is left alone.

## Witnesses

- **E. H. Palmer** — *The Qur’ân*, Oxford 1880, Sacred Books of the East [VI](https://en.wikisource.org/wiki/Index:Sacred_Books_of_the_East_-_Volume_6.djvu) and [IX](https://en.wikisource.org/wiki/Index:Sacred_Books_of_the_East_-_Volume_9.djvu). Check the beginning of each chapter in the [scanned volumes](https://archive.org/details/SacredBooksEast.varorsch.50VolumesWithIndexMaxMuller.Oxford.1879.1910). The 27 restorations cover 7, 10–15, 19, 20, 26–29, 31, 32, 36, 38, 40–46, 50 and 68, including 42:2. Spacing and apostrophes are regularized. Preserve the final M at [14:1](https://en.wikisource.org/wiki/The_Qur%27an_(Palmer)/Ibrahim) and the unusual rendering of the two groups at [42:1–2](https://commons.wikimedia.org/wiki/File:Sacred_Books_of_the_East_-_Volume_9.djvu?page=221).
- **George Sale** — [*The Koran*, Project Gutenberg 7440](https://www.gutenberg.org/cache/epub/7440/pg7440.txt), chapter openings after the invocation. The 30 restorations cover the 29 chapters with initials and 42:2. Preserve Sale’s distinctions between AL. and A. L. and his K in chapters XLII and L. Footnote markers are omitted.
- **Abdullah Yusuf Ali** — [*The Meanings of the Holy Qur’an*, The Islamic Computing Centre, London](https://www.biharanjuman.org/Quran/Quran-yusufali.pdf). Only the presence of the leading A was checked and supplied at 2, 3, 10–15 and 29–32, retaining the feed’s spaced style. The London text also omits the initials at 27:1. A verse note records the discrepancy with the Arabic. No wording is supplied. This comparison does not date the underlying digital transcription to a particular print run.

## Palmer’s seven gaps

The 1880 witness has no separate translation for the following modern references. Even the opening of chapter XXX goes straight to the Greeks’ defeat. Each missing passage retains its bracketed provider label and a page-specific note with no searchable word tokens. The notes use the explicit passage reference so adjacent empty verses cannot acquire one another’s notes.

| Modern reference | Edition and printed page |
| --- | --- |
| 16:85 | [VI, 259](https://en.wikisource.org/wiki/Page:Sacred_Books_of_the_East_-_Volume_6.djvu/385) |
| 23:95 | [IX, 71](https://commons.wikimedia.org/wiki/File:Sacred_Books_of_the_East_-_Volume_9.djvu?page=87) |
| 24:42 | [IX, 79](https://commons.wikimedia.org/wiki/File:Sacred_Books_of_the_East_-_Volume_9.djvu?page=95) |
| 30:1 | [IX, 124](https://commons.wikimedia.org/wiki/File:Sacred_Books_of_the_East_-_Volume_9.djvu?page=140) |
| 54:16–17 and 54:21 | [IX, 256](https://commons.wikimedia.org/wiki/File:Sacred_Books_of_the_East_-_Volume_9.djvu?page=272) |

Run `dart test test/quran_english_collation_test.dart` in `packages/folio_import`. Set `FOLIO_LIVE=1` to check the three current DataTins payloads. A changed count warrants collation against the corresponding edition.
