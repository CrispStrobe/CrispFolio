# Independent Dicta sources for the Judaica reader

The [Dicta download project](https://github.com/Dicta-Israel-Center-for-Text-Analysis/Dicta-Library-Download/blob/992e6b563afa15a504fba9c05a1c622dbc592dbe/README.md) identifies two text downloads per title, warns of automated OCR and vowel errors and links to [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/). The [pinned catalogue](https://github.com/Dicta-Israel-Center-for-Text-Analysis/Dicta-Library-Download/blob/992e6b563afa15a504fba9c05a1c622dbc592dbe/books.json) and each volume's identity, title, author, place, year, exact download links and archive bytes were checked. These are Tier B OCR witnesses. The optional second variant adds machine-generated pointing. No scans or OCR HTML are included.

| Author and volume | Print according to Dicta | Source pages present | Missing source IDs | Hebrew word count | Words marked in pointed file |
|---|---|---:|---|---:|---:|
| Pinchas Halevi Horowitz, *Panim Yafot*, Genesis | Kleinwardein (Kisvarda), 1941 | 106 | 1, 2 | 75,193 | 64,846 |
| Mordechai ha-Kohen of Safed, *Siftei Kohen*, Genesis | Warsaw, 1884 | 150 | 1, 2 | 120,859 | 108,774 |
| *Siftei Kohen*, Exodus | Warsaw, 1884 | 249 | 1, 2 | 196,835 | 177,078 |
| *Siftei Kohen*, Leviticus | Warsaw, 1884 | 140 | 1, 2 | 110,915 | 101,424 |
| *Siftei Kohen*, Numbers | Warsaw, 1884 | 177 | 1, 2 | 137,659 | 126,106 |
| *Siftei Kohen*, Deuteronomy | Warsaw, 1884 | 174 | 1, 2, 175, 176 | 137,823 | 126,022 |
| Total | | 996 | | 779,284 | 704,250 |

Each plain/pointed pair shares the same source IDs and Hebrew-letter sequence on every page. The conversion retains source text and numerical gaps. Original contents of missing pages are unknown. Mark counts measure the presence of vowels. Pointing accuracy and print completeness require separate review. The Genesis volume is the only *Panim Yafot* record identified in this Dicta release.

The [Sefaria version catalogue](https://www.sefaria.org/api/texts/versions/Siftei_Kohen_on_Torah) separately describes *Siftei Kohen* as Warsaw 1883 and reports Dicta OCR. The source labels differ by one year. Per book, 98.88–99.74% of the distinct contiguous sequences of 48 Hebrew letters in that Sefaria body also occur in the corresponding Dicta download after removing markup and non-letter characters. This suggests close textual dependence. It cannot resolve the print date or establish identical pagination. Treat the two sources as overlapping for deduplication and evaluation. The five Dicta volumes use their own CC BY-SA 4.0 labels.

## Remaining sources

[Otzaria](https://github.com/Otzaria/otzaria-library) identifies Sefaria as its source for *Paaneach Raza* and *Chomat Anakh*, and Dicta for its Genesis *Panim Yafot*. The [repository licence](https://github.com/Otzaria/otzaria-library/blob/main/LICENSE) excludes third-party books. No Otzaria assets were incorporated. The original Sefaria Hebrew editions continue to lack explicit grants. The [AlHaTorah reader](https://mg.alhatorah.org/Editions) lists *Paneach Raza*, but its [terms](https://mg.alhatorah.org/Terms_of_Use) do not establish an open redistribution grant. [Wikisource's Yalkut Reuveni](https://he.wikisource.org/w/index.php?oldid=3086108) lists just one [explicitly incomplete Leviticus fragment](https://he.wikisource.org/w/index.php?oldid=3086109). The Dicta *Torat Chaim* is by Avraham Chaim Shor, a different author from the Chabad target.

## Reproduction

Run from the repository root with Python 3 and curl. These checks use the shared OTZ page reader and catalogue implementation.

```sh
python tool/tc_dicta_ocr.py --output /tmp/tc-dicta
python tool/tc_dicta_collation.py --dicta /tmp/tc-dicta
python -m unittest discover -s tool -p test_tc_dicta_ocr.py
dart run tool/verify_torahcloud_packs.dart tool/tc_dicta_ocr_editions.json /tmp/tc-dicta
```

All twelve variants reproduced from live sources (18,277,306 reader bytes) and imported through Dart, yielding 1,992 passages. The three offline tests exercise title and year drift, page numbering, Hebrew-letter comparison, Tier B eligibility and repeated catalogue merge. Full results reside in `tool/tc_dicta_ocr_editions.json` and `tool/tc_dicta_collation.json`.
