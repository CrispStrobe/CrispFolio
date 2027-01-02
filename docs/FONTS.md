# Fonts, vowel signs and editorial readings

A reader of an unpointed text may want to see a possible pronunciation while retaining the spelling of the source. CrispFolio uses [Crisp Diacritics](https://github.com/CrispStrobe/crisp-diacritics) fonts for this purpose. OpenType rules select glyphs in context. A visible accent or vowel may therefore have no corresponding character in the underlying string.

## Distinguish three kinds of evidence

| What you see | How to check it | What to cite |
|---|---|---|
| A mark supplied by an edition | Turn off the shaping option and inspect the source spelling. Consult the scan if the claim concerns a witness. | Edition, passage and, where appropriate, folio or image |
| A sign drawn by a font | Toggle the font with other display settings fixed. Ordinary copying of the source retains its original characters. | Font name, version and input spelling when discussing the suggestion |
| A proposed marked reading | Inspect the stored reading and its evidence. Corpus transfer, rules and a model can contribute different parts. | Edition, method, model or donor text, and any human intervention |

A mark in a modern edition can itself be editorial. Establishing what a manuscript contains requires a separate comparison.

## Choose a font

| Language and task | Font | What to examine |
|---|---|---|
| Arabic prose | Tashkeel Kitab | Vowel suggestions under **Vowel signs by the font** |
| Classical Arabic prose | Crisp Tashkeel Prose | Contextual suggestions under **Classical prose vowels by the font** |
| Arabic verse | Poetry Kitab | Metrical display under **Metre** |
| Arabic verse with separated hemistichs | Crisp Arud | **Metre (# separator)** with a literal `#` between halves |
| Hebrew | Niqqud Noto | Suggested niqqud on unpointed words |
| Ancient Greek | Polytonic Gentium | Accents, breathings and iota subscripts |

The reader's choices depend on the language. For a first comparison, follow the [Arabic exercise](TRY_IT.md#1-arabic-vowel-signs) in **Display**. If the signs seem unchanged, wait for the font to load, reopen the menu to check the selected item, and compare a word with incomplete pointing. Check **Case endings** separately.

The [Arabic playground](https://crispstrobe.github.io/crisp-diacritics/arabic.html) and the [font project](https://github.com/CrispStrobe/crisp-diacritics) describe use outside CrispFolio, including upstream work by iEasyBooks. Check the individual font licence before embedding a font in a publication.

## When a transcription needs Unicode marks

A screenshot records the appearance of a reading. To exchange marked characters, use an explicit marked export where available, such as **Export with marks** in the diacritics playground, and check the result in a plain font. Keep the unaltered transcription alongside it.

For a separate computational reading, `folio marks` proposes marks on a passage or phrase. `folio add-marks` stores a layer, `folio marks-evidence` reports its sources and `folio choose-reading` records a choice. Review ambiguous cases before using the marked text for linguistic counts.

See [vocalization and scansion](crispnlp.md) for command examples. The native `folio arud` scanner requires a separate executable. Selecting a verse font does not install it.
