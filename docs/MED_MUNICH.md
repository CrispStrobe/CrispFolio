# Munich Sentences manuscripts · 26 December 2026

Use **Medieval manuscripts and early prints** and search by shelfmark, work or folio.
The reader checks the institutional manifest before loading images. The buttons use
one-based scan numbers recorded individually. A slider drag previews the number
and loads the image on release. **Darken faint ink** changes the display only.
Check readings against the original because increasing contrast can also emphasize
bleed-through and clip darker strokes.

## Anonymous commentary · BSB Clm 13501

The [BSB catalogue](https://www.digitale-sammlungen.de/de/details/bsb00140532)
places a commentary on all four books at f. 13. The facsimile is a composite volume.
Use these boundaries as working limits for transcription.

| Scan | Observed boundary |
|---|---|
| [28](https://www.digitale-sammlungen.de/en/view/bsb00140532?page=28) | 13r, opening area. Very faint text in two columns. |
| [158](https://www.digitale-sammlungen.de/en/view/bsb00140532?page=158) | 77r, text ends in the second column. A diagram and a separate dated line follow. Keep them separate from the main text. |
| [159](https://www.digitale-sammlungen.de/en/view/bsb00140532?page=159) | Blank verso. |
| [160](https://www.digitale-sammlungen.de/en/view/bsb00140532?page=160) | 78r, next item, Psalms. Exclude from the Sentences range. |

The faint opening and abbreviations still require independent collation.
Neither the identity of the commentator nor the lack of a modern edition is established.
Do not infer the date of composition from the separate line on 77r.
The 131 scan checksums are recorded in [medieval_clm13501.json](../tool/medieval_clm13501.json).

## John Duns Scotus · BSB Clm 8717

The [BSB IIIF manifest](https://api.digitale-sammlungen.de/iiif/presentation/v2/bsb00083909/manifest)
names Scotus, identifies the second work at f. 61 and marks the images
[Public Domain Mark 1.0](https://creativecommons.org/publicdomain/mark/1.0/).
Credit Bayerische Staatsbibliothek. The mark identifies public-domain status.
The metadata has separate terms. The two works share a single physical witness.

| Work | Scan evidence |
|---|---|
| In II Sententiarum | [5](https://www.digitale-sammlungen.de/en/view/bsb00083909?page=5) has a decorated opening and the book numeral II after blank scan 4. |
| Quodlibet | [127](https://www.digitale-sammlungen.de/en/view/bsb00083909?page=127) has the folio number 61, a new initial and an opening rubric naming Scotus and Paris. Scan 126 has a list. |

The 122-scan interval between openings demonstrates why a fixed folio offset is unreliable.
Do not infer which redaction is represented from the catalogue title alone.

## Reproduction and publication

The repository holds metadata and checksums. The [HF dataset](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/main/digitizations/mdz)
holds image payloads. On 26 December I confirmed all 400 Clm 13501 and 433 Ansbach
Ms. lat. 62 JPEG paths have nonzero sizes. This was an inventory check.

Clm 8717 was absent at that check. I downloaded and verified 12 full JPEGs
(scans 3–8 and 122–127, 10,384,832 bytes) and pinned their SHA-256 values.
The post-merge workflow publishes the Latin TEI first, then processes 217 Clm 8717
images in batches of at most 50, with a separate audit per batch and HF read-back.
Check for all five batches before counting the witness as fully mirrored.

To run the acquisition without uploading, use
`python tool/mirror_medieval_codices.py bsb00083909 --output /path/outside/git`.
The importer checks manifest identity, rights, allowed hosts, page count and image
format. It rejects changes to the pinned scans and records the other hashes on first acquisition.
