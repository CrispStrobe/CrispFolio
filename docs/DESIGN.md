# Design

## Rules

- The printed text is never normalised. Joining the `text` and `after` layers
  gives back the source; folded forms are extra layers.
- Nothing is dropped silently. Importers report what they could not read.
- Every answer names edition and licence.
- Code we use is MIT, BSD, Apache or MPL. LGPL needs a decision, because a
  store build links statically. `tool/licence_check.dart` enforces the list.
- Only public domain and CC0 texts may ship inside the app. Everything else is
  a pack that the user downloads (`Licence.distribution`).

## Pack format

One read-only file, little-endian:

1. `FOLIO1`, two line feeds, then the length of the header as 32-bit number.
2. Header in JSON: description, number of tokens, layer names, and for each
   section its offset and length.
3. Sections, aligned to four bytes.

A layer `x` has distinct values in sorted order (`x.o` offsets, `x.s` UTF-8),
the value of each token (`x.c`, 16 or 32 bits), and for searching the number
and positions of each value (`x.n`, `x.p`, `x.d`; variable-length differences).
Only 32-bit numbers are used, so the same code runs in browsers.

Layers: `text`, `after`, `form` (folded text), `word` (whole written words,
where tokens are parts of words, as in Hebrew), and from the source `lemma`,
`morph`, `pos`, `strong`, `gloss`. `lemma~` and `gloss~` are folded.

## Search

The rarest part of a query is read first, and the others are tested only where
it was found. Measured with `tool/benchmark.dart` on the Septuagint repeated
ten times (5.6 million words), 4-core cloud machine, median of 15 runs: phrases
and lemma distances take 1 to 31 ms, a frequent word with a rare one about
36 ms, `κυρι*` (65,560 verses) about 145 ms. The slowest tested query, all verses with καί but without κύριος
(205,490 of them), takes 0.8 s. The Septuagint itself is ten times smaller.

`word~` compares keys instead of forms: each language has a short list of spelling
habits (`similar.dart`) that turn `iusticia` and `iustitia` into the same key.
`~1` and `~2` also allow that many wrong letters. The keys are worked out from the
list of distinct forms at the first such search, so packs stay as they are.

## References

`bible` (USFM codes; English and German names are understood), `lexicon`
(entries), `commentary` (verse ranges), `plain` (whatever numbers the edition
has). Marks inside the text can be cited too: Plato `514a`.

## App

- A pack is built on the device from the original source, beside the interface
  (in browsers, which have no isolates, the page stands still meanwhile), and
  kept in the app's own folder or the browser's database.
- `Shelf` is a `Library`, so the pages run the same commands as the command line
  and assistants.
- A text is one list that grows both ways from an anchor passage. Jumping means
  choosing another anchor; no heights are measured or guessed.
- The library shows each text by its opening words, in its own script.
- Red marks references and nothing else.
- Fonts come with the app. The web build must not load any from elsewhere, since
  that would reveal what is being read (`web/flutter_bootstrap.js`).
- `tool/icon.py` draws the icon in all sizes.
