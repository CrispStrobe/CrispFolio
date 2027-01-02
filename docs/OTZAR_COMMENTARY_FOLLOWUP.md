# Otzar historical commentary follow-up (2026-12-30)

The preceding 45-edition recovery batch is publication-verified at HF
`04180b1488318c1649308e23feda7331100d39ae`. This follow-up compares exact
source URLs, full paths and SHA-256 digests with the HF catalog at
`862dc8102b68de453adf08e1230623bfd85acdec`; the publisher repeats the collision
check against the latest leased HF parent. The Otzar discovery HTML is not
copied. No facsimiles or OCR HTML are included.

## Historical paired texts (Tier B)

The [pinned Dicta text grant](https://github.com/Dicta-Israel-Center-for-Text-Analysis/Dicta-Library-Download/blob/992e6b563afa15a504fba9c05a1c622dbc592dbe/README.md)
and [release manifest](https://github.com/Dicta-Israel-Center-for-Text-Analysis/Dicta-Library-Download/blob/992e6b563afa15a504fba9c05a1c622dbc592dbe/books.json)
cover the exact text downloads (CC BY-SA 4.0). 24 historical print
witnesses are staged in paired plain and machine-pointed forms:

| Author / family | Print witnesses |
| --- | ---: |
| Nissim of Gerona: responsa, Avodah Zarah, Bava Metzia, Megillah, Rosh Hashanah | 5 |
| Yom Tov ben Abraham Ishbili: Gittin, Shabbat | 2 |
| Asher ben Jehiel: Tosafot HaRosh, Berakhot and Gittin | 2 |
| Issachar Baer Eilenburg: Beer Sheva | 6 |
| Moses Zacuto: Kol HaRamaz, five Mishnah orders | 5 |
| Joseph Teomim: Rosh Yosef, Chullin parts 1–2 | 2 |
| Aaron ha-Levi of Barcelona (Ra'ah): Ketubot (partial) | 1 |
| Ezekiel Landau (Tzlach): Beitzah (partial) | 1 |

The two recovered partial witnesses retain only the source page IDs with
matching Hebrew-letter sequences. For Ra'ah on Ketubot, page 80 is excluded
from both original 109-page inventories; 108 remain per layer. For Tzlach
Beitzah all 54 plain source pages (3–56) match the pointed layer; pointed-only
pages 57–90 are withheld. Both full original archive hashes and explicit
per-variant original/retained/excluded inventories are pinned. The publisher
rechecks the full archives and the exact matched selection, without page
renumbering or heuristic alignment.

The 24 pointed witnesses contain 1,470 supplied page IDs, 1,948,433
Hebrew-script words and 1,615,939 vowel-marked Hebrew-script words. These
are OCR and machine-generated marks, not independently proofread historical
transcription or editorial niqqud. Source page numbers are not canonical
Talmud folios. Four further print candidates remain held: Rosh Yosef on
Beitzah, Berakhot and Pesachim (archive member limits or duplicate source
page IDs), and Tosafot Rabbenu Yehudah he-Hasid on Berakhot (Hebrew-letter
drift). The precise decisions are in the acquisition audit. Uncertain author
attributions are not used to turn these into new reader editions.

## Independently granted native reference texts (Tier A)

Nine Sefaria versions with exact export and live Public Domain grants,
each explicitly describing the Dicta OCR public-domain release:

- Seven Chiddushei HaRim commentaries (Bava Batra, Bava Kamma, Bava Metzia,
  Gittin, Ketubot, Kiddushin, Shevuot);
- Divrei David on Rashi (Warsaw 1882);
- Nachalat Ya'akov (Lamberg 1887, upstream spelling).

Sefaria source author topics, exact edition-specific source URLs and
version notes, text payload hashes and index structures are pinned. The
native reference scheme is retained, distinct from Dicta page-addressed
witnesses; the separate grant must not be extended to the CC BY-SA archives.
No new reviewed commentary alignment is asserted. These remain OCR rather
than proofread texts. The exact nine decisions are in
`tool/otzar_commentary_pd_audit.json`.

## Publication

57 variants (9 Tier A, 48 Tier B), 54,915,717 text-payload bytes and
9,539 nonempty supplied segments, all 9,539 independently verified through the Dart reader pack importer, before publication metadata. Reader
activation requires an immutable HF revision receipt matching the completed
registry hash and the complete readback count. One dedicated publication
workflow uses the existing HF token, shared publication concurrency group
and free-tier runner. No unrelated application workflow or paid HF job
is required.
