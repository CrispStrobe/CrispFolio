# Historical Hebrew and Judaeo-Arabic readings

Seven on-demand downloads use the [verified HF mirror](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/ebd9a01eb458f4c85a2d7e336a5fe8a0f51c0026). The [publication job](https://github.com/CrispStrobe/CrispFolio/actions/runs/52011033237) checked the files, [audit](https://huggingface.co/datasets/cstr/crispfolio-sources/blob/ebd9a01eb458f4c85a2d7e336a5fe8a0f51c0026/audit/sefaria-transmission-d1798c8099f050beb4daa886989ee33f00a1511bb4c5af3bc9e66233622e16fa.json), four catalog tables and manifest after publication. Each record credits the [archived Sefaria export](https://github.com/Sefaria/Sefaria-Export-Archive/tree/0494cd32f48bfe1fa6aa33083a83f7e426299fd6). The [reader](../packages/folio_import/lib/src/catalogue/transmission.dart) checks exact byte length, SHA-256, title, version, export language and rights before import. It uses Sefaria’s [licence map](https://github.com/Sefaria/Sefaria-Project/blob/124cfe7f4e6993153ef2a16f745253d7abbff5c4/static/js/sefaria/sefaria.js#L1331-L1338) for the unversioned CC labels.

| ID | Author | Edition | Reader language | Terms | Bytes |
| --- | --- | --- | --- | --- | ---: |
| `transmission-tafsir-rasag` | Saadia Gaon | [Tafsir al-Torah bi-al-Arabiya, Paris, 1893](https://github.com/Sefaria/Sefaria-Export-Archive/blob/0494cd32f48bfe1fa6aa33083a83f7e426299fd6/json/Tanakh/Targum/Tafsir%20Rasag/Tafsir%20Rasag/Hebrew/Tafsir%20al-Torah%20bi-al-Arabiya%2C%20Paris%2C%201893.json) | jrb | LicenseRef-Public-Domain | 921651 |
| `transmission-tov-halevanon` | Israel ben Moshe HaLevi of Zamosc | [Chovat Halevavot, Warsaw 1875](https://github.com/Sefaria/Sefaria-Export-Archive/blob/0494cd32f48bfe1fa6aa33083a83f7e426299fd6/json/Jewish%20Thought/Rishonim/Duties%20of%20the%20Heart/Commentary/Tov%20haLevanon/Hebrew/Chovat%20Halevavot%2C%20Warsaw%201875.json) | he | LicenseRef-Public-Domain | 803780 |
| `transmission-kuzari-jrb` | Judah Halevi | [Kitab al Khazari \[jrb\]](https://github.com/Sefaria/Sefaria-Export-Archive/blob/0494cd32f48bfe1fa6aa33083a83f7e426299fd6/json/Jewish%20Thought/Rishonim/Kuzari/Hebrew/Kitab%20al%20Khazari%20%5Bjrb%5D.json) | jrb | LicenseRef-Public-Domain | 487169 |
| `transmission-kuzari-ar` | Judah Halevi | [Kuzari in Arabic, trans. Nabih Bashir, Al-Kamel Verlag, 2012 \[ar\]](https://github.com/Sefaria/Sefaria-Export-Archive/blob/0494cd32f48bfe1fa6aa33083a83f7e426299fd6/json/Jewish%20Thought/Rishonim/Kuzari/Hebrew/Kuzari%20in%20Arabic%2C%20trans.%20Nabih%20Bashir%2C%20Al-Kamel%20Verlag%2C%202012%20%5Bar%5D.json) | ar | CC-BY-3.0 | 1228380 |
| `transmission-minchat-kenaot` | Abba Mari ben Moses of Lunel | [Minhat Kenaot, Pressburg, 1838.](https://github.com/Sefaria/Sefaria-Export-Archive/blob/0494cd32f48bfe1fa6aa33083a83f7e426299fd6/json/Jewish%20Thought/Rishonim/Minchat%20Kenaot/Hebrew/Minhat%20Kenaot%2C%20Pressburg%2C%201838..json) | he | LicenseRef-Public-Domain | 834965 |
| `transmission-treatise-on-logic` | Moses Maimonides (attributed) | [Milot Higayon, Warsaw, 1928](https://github.com/Sefaria/Sefaria-Export-Archive/blob/0494cd32f48bfe1fa6aa33083a83f7e426299fd6/json/Jewish%20Thought/Rishonim/Treatise%20on%20Logic/Hebrew/Milot%20Higayon%2C%20Warsaw%2C%201928.json) | he | CC-BY-SA-3.0 | 81965 |
| `transmission-yesod-mora` | Abraham ibn Ezra | [Yesod Mora; Hokhmat Yisra'el, Jerusalem 1931](https://github.com/Sefaria/Sefaria-Export-Archive/blob/0494cd32f48bfe1fa6aa33083a83f7e426299fd6/json/Jewish%20Thought/Rishonim/Yesod%20Mora%20VeSod%20HaTorah/Hebrew/Yesod%20Mora%3B%20Hokhmat%20Yisra'el%2C%20Jerusalem%201931.json) | he | LicenseRef-Public-Domain | 104596 |

All seven have the export field `language: he`. The Paris Tafsir is Judaeo-Arabic in Hebrew script, including an introduction and five books. Its source language tag is retained in the downloaded JSON. The Kitab al Khazari edition is also Judaeo-Arabic. The Arabic translation credits Nabih Bashir. Their five books contain 123, 81, 74, 44 and 28 nonempty sections each. Equal section counts are a starting point for collation. The Hebrew Project Ben-Yehuda version remains separately available as `sefaria-pointed.kuzari`.

The [reference registry](https://github.com/HeOCR/htext/blob/dfd22d675b41a2f69730606c99980ed32d5d830b/data/sefaria/v3/sources.v3.json) matches four files byte for byte. The Paris Tafsir, Arabic Kuzari and Minchat Kenaot differ in bytes. Their archive copies were checked separately against title, version and rights. Cite the archive revision above. The *Treatise on Logic* is attributed to Maimonides and available in Tier B only. No CC licence is inferred from the author's dates.

In the author browser, open a work to find related commentaries. The [chapter inventory](GUIDE_CHAPTERS.md) records 726 candidate links. The *Guide* connects to Efodi, Asher Crescas, Abarbanel, Shem Tov and Narboni. *Duties of the Heart*, *Sefer Yetzirah* and *Sefer HaMitzvot* have their own links. Commentary coverage varies. Empty chapters and introductions must keep their own positions.

For Steinschneider, [eight preliminary entries](../tool/steinschneider_entries.json) identify the Halevi and Maimonides sections in the original UTF-8 OCR. Byte offsets are zero-based. Printed pages are candidates from running headers. Scan leaves remain unassigned pending image comparison. In particular the heading after §242 reads 248 in OCR while the running header suggests 243.

## Reproducible research checks

Run from the repository root with Node 18 or later. These commands do not make network requests.

```sh
node tool/historical_reading.mjs test
node tool/historical_reading.mjs stein /path/to/de-ocr.txt
printf 'גׄיר' | node tool/historical_reading.mjs project kuzari > view.json
node tool/historical_reading.mjs restore < view.json
node tool/historical_reading.mjs holdouts
```

Project only selected Judaeo-Arabic spans. In the *Kuzari* sample גׄיר gives غير, while the Tafsir uses a different combining dot in וג̇ודא. Choose `tafsir` for the latter. The generated view is approximate. Each span retains the source characters and both UTF-16 offsets. Ambiguity flags are hints. Restore from the saved spans because the Arabic view alone loses information. Keep Hebrew quotations and introductions out of automatic conversion.

The holdout command reserves seven authors in the two vocalized indexes. It emits 13 records, including the ClArTTS training split in quarantine, and checks for exact duplicate digests. Respect each licence. Before scoring, compare excerpts against training corpora for near duplicates and previous exposure, separate commentary from quoted scripture and editorial matter, and review the marks manually. Neither publisher independence nor a gold standard is established by this list.
