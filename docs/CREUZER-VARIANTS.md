# Creuzer, Elements of Theology, boundaries of all 13 Greek selections

Review of 29 December 2026. The [Wroot selection](https://neoplatonism.org/text/proclus-elements-creuzer-1822/) stops early in **12, 57 and 171**. The [independent supplement](../tool/creuzer_continuations.json) supplies 153 Greek words read directly from the 1822 Creuzer print. The original source and its immutable HF file remain unchanged.

| Proposition | Evidence in the print | Treatment |
| --- | --- | --- |
| 12 | [p. 20](https://archive.org/details/creuzer-initia-philosophiae-ac-theologiae-ex-platonicis-fontibus-ducta-gr-lat-t.-3-1822/page/n35/mode/1up) and [p. 22](https://archive.org/details/creuzer-initia-philosophiae-ac-theologiae-ex-platonicis-fontibus-ducta-gr-lat-t.-3-1822/page/n37/mode/1up) | The export ends within line 10 of p. 22. The proof continues on that same page to line 22, before 13. Added 104 words. |
| 56 | [p. 88](https://archive.org/details/creuzer-initia-philosophiae-ac-theologiae-ex-platonicis-fontibus-ducta-gr-lat-t.-3-1822/page/n103/mode/1up) | The proof ends on this page. The next Greek page starts 57. No addition. |
| 57 | [p. 90](https://archive.org/details/creuzer-initia-philosophiae-ac-theologiae-ex-platonicis-fontibus-ducta-gr-lat-t.-3-1822/page/n105/mode/1up) and [p. 92](https://archive.org/details/creuzer-initia-philosophiae-ac-theologiae-ex-platonicis-fontibus-ducta-gr-lat-t.-3-1822/page/n107/mode/1up) | The export ends at the foot of the Greek body on p. 90. The opening four lines of p. 92 finish the argument before 58. Added 31 words. |
| 171 | [p. 256](https://archive.org/details/creuzer-initia-philosophiae-ac-theologiae-ex-platonicis-fontibus-ducta-gr-lat-t.-3-1822/page/n271/mode/1up) | The first two lines complete the proof before 172. Added 18 words. |

The [boundary register](../tool/creuzer_boundaries.json) covers all 13 propositions and 20 archival pages. This checks the beginning and end of the Greek body. It does not certify every internal reading, accent or apparatus note. No Dodds text was used to complete or evaluate 171.

## Second image check and proof alignment

The [line map](../tool/creuzer_lines.json) aligns 394 Wroot proof words and
153 supplementary words with 64 distinct lines across six pages. Counts
exclude the propositions’ opening statements. The two components share
line 10 on page 22. Offsets restart at zero for each component. A divided
word counts once, on the line where it begins.

| Proof | Wroot portion | Separate reader note | Second visual check |
| --- | --- | --- | --- |
| 12 | 20.22 and 22.1–10 | 22.10–22 | The print has πω after γάρ and no article between δὲ and ἀγαθόν in line 20. Line 6 has πρωτίσης, while line 10 has πρωτίστης. Keep the distinction. |
| 57 | 90.2–24 | 92.1–4 | The elevated points follow αἴτιον and the second ἐκεῖθεν. The division εἶ-δος crosses lines 3–4. |
| 171 | 254.8–19 | 256.1–2 | The subscript in διῃρημένου appears consistent with the scan but remains faint. Two raised numbers refer to the apparatus. |

The line readings reconstruct printed divisions using the digital wording.
They retain normalized punctuation and omit apparatus calls. This second
AI-assisted pass left the text unchanged. Independent human review is still
needed, especially for small diacritics. Newly built reader packs show the
supplementary page and line range in the note label.

## Comparison with Dodds

This check uses the [existing pinned Greek sample](../tool/neoplatonic_greek_sample.json) within the stated 1–65 scope. All three normalized lemmas agree. Each row compares the Wroot proof with the closest Dodds prefix, then measures full proof differences before and after the readings from print.

| Proposition | Wroot words | Dodds prefix / full words | Prefix edits | Full edits before | Full edits with supplement |
| --- | ---: | ---: | ---: | ---: | ---: |
| 12 | 102 | 101 / 206 | 5 | 110 | 12 |
| 56 | 156 | 157 / 157 | 9 | 9 | 9 |
| 57 | 187 | 189 / 220 | 7 | 38 | 7 |

The final 31 words of 57 agree exactly after normalization. Four of the seven other differences concern the spelling of the comparative with double sigma or double tau. For 56 the printed apparatus on p. 88, notes 5 and 6, records alternative word order and a verbal variant. The normalized edit distances describe differences between editions. They cannot establish a transcription error rate.

## Provenance and reproduction

The continuations are AI-assisted visual transcriptions of public-domain Greek print, with line-end hyphenation removed and note markers omitted. The Wroot component retains the Wilson Pruitt / Wroot Press CC BY 4.0 attribution and notice of changes in any combined edition. The supplement is separate from the comparison with Dodds. Human review remains pending.

Use the [pinned Wroot export](https://pub-f3e5babb712240c981d8afc263f23ecf.r2.dev/neoplatonism/neoplatonism-2026-09-29.json) and the [Internet Archive item](https://archive.org/details/creuzer-initia-philosophiae-ac-theologiae-ex-platonicis-fontibus-ducta-gr-lat-t.-3-1822) JP2 ZIP. Extract the 20 members identified in the boundary register as `leafN.jp2` in a scratch directory. The supplementary endings occur on leaves 37, 107 and 271. The digests cover the uncompressed JP2 files. Viewer JPEG derivatives have different hashes.

```sh
python tool/verify_creuzer_variants.py /path/to/neoplatonism.json --scans /path/to/scratch
python -m unittest discover -s tool -p test_creuzer_variants.py -v
```

The optional second positional argument selects the earlier comparison using a locally held Dodds file. Omit `--scans` to rerun just the textual checks. The output reports whether scan digests were verified. Each append requires the original proposition identifier, locator and proof digest. It rejects altered or already supplemented text.
