# Creuzer, Elements of Theology, boundaries of all 13 Greek selections

Review of 29 December 2026. The [Wroot selection](https://neoplatonism.org/text/proclus-elements-creuzer-1822/) stops early in **12, 57 and 171**. The [independent supplement](../tool/creuzer_continuations.json) supplies 153 Greek words read directly from the 1822 Creuzer print. The original source and its immutable HF file remain unchanged.

| Proposition | Evidence in the print | Treatment |
| --- | --- | --- |
| 12 | [p. 20](https://archive.org/details/creuzer-initia-philosophiae-ac-theologiae-ex-platonicis-fontibus-ducta-gr-lat-t.-3-1822/page/n35/mode/1up) and [p. 22](https://archive.org/details/creuzer-initia-philosophiae-ac-theologiae-ex-platonicis-fontibus-ducta-gr-lat-t.-3-1822/page/n37/mode/1up) | The export ends within line 10 of p. 22. The proof continues on that same page to line 22, before 13. Added 104 words. |
| 56 | [p. 88](https://archive.org/details/creuzer-initia-philosophiae-ac-theologiae-ex-platonicis-fontibus-ducta-gr-lat-t.-3-1822/page/n103/mode/1up) | The proof ends on this page. The next Greek page starts 57. No addition. |
| 57 | [p. 90](https://archive.org/details/creuzer-initia-philosophiae-ac-theologiae-ex-platonicis-fontibus-ducta-gr-lat-t.-3-1822/page/n105/mode/1up) and [p. 92](https://archive.org/details/creuzer-initia-philosophiae-ac-theologiae-ex-platonicis-fontibus-ducta-gr-lat-t.-3-1822/page/n107/mode/1up) | The export ends at the foot of the Greek body on p. 90. The opening four lines of p. 92 finish the argument before 58. Added 31 words. |
| 171 | [p. 256](https://archive.org/details/creuzer-initia-philosophiae-ac-theologiae-ex-platonicis-fontibus-ducta-gr-lat-t.-3-1822/page/n271/mode/1up) | The first two lines complete the proof before 172. Added 18 words. |

The [boundary register](../tool/creuzer_boundaries.json) covers all 13 propositions and 20 archival pages. This checks the beginning and end of the Greek body. It does not certify every internal reading, accent or apparatus note. No Dodds text was used to complete or evaluate 171.

## Comparison with Dodds

This check uses the [existing pinned Greek sample](../tool/neoplatonic_greek_sample.json) within the stated 1–65 scope. All three normalized lemmas agree. Each row compares the Wroot proof with the closest Dodds prefix, then measures full proof differences before and after the readings from print.

| Proposition | Wroot words | Dodds prefix / full words | Prefix edits | Full edits before | Full edits with supplement |
| --- | ---: | ---: | ---: | ---: | ---: |
| 12 | 102 | 101 / 206 | 5 | 110 | 12 |
| 56 | 156 | 157 / 157 | 9 | 9 | 9 |
| 57 | 187 | 189 / 220 | 7 | 38 | 7 |

The final 31 words of 57 agree exactly after normalization. Four of the seven other differences concern the spelling of the comparative with double sigma or double tau. For 56 the printed apparatus on p. 88, notes 5 and 6, records alternative word order and a verbal variant. The normalized edit distances describe differences between editions. They cannot establish a transcription error rate.

## Provenance and reproduction

The continuations are AI-assisted visual transcriptions of public-domain Greek print, with line-end hyphenation removed and note markers omitted. Small accents and the reading πω on p. 22 deserve a second check. The Wroot component retains the Wilson Pruitt / Wroot Press CC BY 4.0 attribution and notice of changes in any combined edition. The supplement is separate from the comparison with Dodds. Human review remains pending.

Use the [Internet Archive item](https://archive.org/details/creuzer-initia-philosophiae-ac-theologiae-ex-platonicis-fontibus-ducta-gr-lat-t.-3-1822) JP2 ZIP. Extract the 20 members identified in the boundary register as `leafN.jp2` in a scratch directory. The supplementary endings occur on leaves 37, 107 and 271. The digests cover the uncompressed JP2 files. Viewer JPEG derivatives have different hashes.

```sh
python tool/verify_creuzer_variants.py /path/to/neoplatonism.json /path/to/elements-grc.xml --scans /path/to/scratch
python -m unittest discover -s tool -p test_creuzer_variants.py -v
```

Omit `--scans` to rerun just the textual checks. The output reports whether scan digests were verified. Each append requires the original proposition identifier, locator and proof digest. It rejects altered or already supplemented text.
