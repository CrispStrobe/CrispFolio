# Greek of the Patrologia Graeca, read from the pictures

Lane **GRC-OCR** of [PLAN.md](PLAN.md). Of 41 volumes of the Patrologia Graeca we found no Greek text to download: the Internet
Archive read them with Latin letters only. `tool/read_greek.py` reads their Greek columns from the pictures of the pages
([how it works and how good it is](DESIGN.md#greek-that-the-archive-could-not-read)). It costs nothing but computing time,
which Kaggle, Colab and a Mac can give. Volume 142 is read. Volume 15 was read, too, and is
given up: Origen's Hexapla stands there in up to nine narrow columns, whose lines get mixed. The other 39, with 1,256,816 lines, are in `tool/greek/volumes.json`,
the longest first.

## Running it

A run can be stopped at any time and goes on where it was. First, every machine reads one known page: a way of reading that gives
other letters than before is not used, and the last lines tell how fast it is and how long all chosen volumes would take.
Seen so far is only a computer without a graphics card (four processors: 20 to 25 lines a second at best, 14 over all of volume 142 with the
loading of the pictures, so 18 to 26 hours for all). The ways for
graphics cards (`cuda`, `mps`) are written, but have not run on one yet: write here what `--check` says there.

**Kaggle** (two T4 cards, 12 hours a session): [`tool/greek/read_greek.ipynb`](../tool/greek/read_greek.ipynb). [Open it there](https://www.kaggle.com/kernels/welcome?src=https://github.com/CrispStrobe/crispfolio/blob/main/tool/greek/read_greek.ipynb)
(both of the next need an account with a confirmed telephone number), accelerator *GPU T4 x2*, Internet *On*, *Save Version → Save & Run All*. It works without the browser and stops
after 11 hours. For the next session, add its last output as an input and start it again. Each card takes its own volumes.

**Colab** (one T4 card, ends when it likes):
[open the same notebook](https://colab.research.google.com/github/CrispStrobe/crispfolio/blob/main/tool/greek/read_greek.ipynb), runtime *T4 GPU*, *Run all*. The
rows go to `greek` in Google Drive, so nothing is lost when a session ends.

**Mac** (16 GB are plenty; macOS 14 and Python 3.11 or newer): in a copy of this repository

```sh
sh tool/greek/mac.sh --out ~/greek --check     # installs once into ~/.cache/crispfolio-greek
sh tool/greek/mac.sh --out ~/greek             # all; with 23 66 at the end only these volumes
sh tool/greek/mac.sh --out ~/greek --hours 8   # one night
```

It takes the graphics card or the processors, whichever is faster, and keeps the Mac awake as long as it runs and the lid is open.

### Several machines

- Without anything in common: `SHARE = '1/2'` in the notebook and `--share 2/2` on the Mac.
- Better with a private dataset at Hugging Face: `DATASET = 'cstr/greek-rows'` in the notebook, `--dataset cstr/greek-rows` on the Mac. Needs a
  token that may write (secret `HF_TOKEN` in the notebook, `hf auth login` on the Mac). A machine then skips volumes that are finished
  and takes over begun ones. Still give each its share, since they do not see what another is reading just now.

## What becomes of it

The result is one `<volume>.rows.jsonl.gz` for each volume, about 3.5 MB: per page the rows with their edges and words.

1. Bring all of them into one folder, `greek`. In the dataset they are there already.
2. `python3 tool/read_greek.py --out greek --packs sources` puts them into the word files of the scans and lists the volumes as
   `migne-graeca.<volume>.grc` in `tool/corrected_works.json`.
3. `python3 -I tool/generate_works.py /nonexistent patrologia-graeca-migne`, then in `packages/folio_tools`
   `SOURCES=…/sources dart run tool/corrected.dart …/packs $(ls …/sources | sed 's/.txt.gz//')`, then the first command again for the sizes. For volume 142 it
   takes under a minute and makes 330,362 words, 3.2 MB. The Greek texts named under `reference` have to be in the library.
4. Check each volume: the columns are in order, and of the words of four letters or more about as many are in the other Greek texts as
   for volume 142 (88 %; Calfa's volumes have 77 to 90 %). Compare a page with its picture. Look at volume 39 closely: it has many notes.
   What the model adds is taken out in step 2 (`cleaned`): in 3 % of the lines an accent before the first letter; at 5 to 7 % of the
   words broken at the end of a line their accent again on a vowel of its own (`λέ-` `έγομεν`); and lines that two strips hold. So nothing
   has to be read again for this.
   Where a book begins below a page of contents, its first lines are found by the place of the columns on the pages around.
   Volumes 10, 19, 131 and 143 are checked: 145,658, 153,792, 162,033 and 149,122 words, 94, 87, 84 and 84 % of the long ones known. So are 40 and 142: 162,116 and 324,312 words, 92 and 91 %. 34: 190,326 words, 93 %; 127: 170,468 words, 84 %; 132: 177,989 words, 91 %; 161: 196,424 words, 92 %. 159: 195,247 words, 89 %. 65: 190,284 words, 93 %. 108: 176,083 words, 88 %. 24: 203,963 words, 96 %. 135: 203,577 words, 84 %; 144: 202,173 words, 87 %. 18: 204,498 words, 91 %; 133: 206,204 words, 85 %; 156: 228,811 words, 90 %. 105: 218,487 words, 88 %; 147: 226,259 words, 92 %; 149: 224,031 words, 90 %. 128: 219,339 words, 94 %; 145: 243,623 words, 92 %; 154: 254,305 words, 93 %. 106: 234,750 words, 92 %; 140: 258,194 words, 87 %; 150: 256,313 words, 92 %. 137: 235,387 words, 89 %; 152: 253,876 words, 90 %. 138: 243,524 words, 88 %. 39: 263,176 words, 95 %. 160: 274,709 words, 92 %. 129: 241,876 words, 95 %; 130: 284,983 words, 95 %. 23: 287,681 words, 96 %. 141: 296,173 words, 93 %. 136: 275,449 words, 86 %; 110: 250,216 words, 89 %. 66: 286,157 words, 92 %.
5. Ask the owner, then upload the packs to `cstr/crispfolio-sources`, where they stay for good, and only then land steps 2 and 3: the app
   offers what the catalogue lists. Name the model and its licence (CC BY 4.0) in the notes of the collection and in SOURCES.md.

Later: the model in the app through CrispEmbed.
