# Munich Sentences manuscripts · 26 December 2026

Use **Medieval manuscripts and early prints** and search by shelfmark, work or folio.
The reader checks the institutional manifest before loading images. The buttons use
one-based scan numbers recorded individually. A slider drag previews the number
and loads the image on release. **Darken faint ink** changes the display only.
Check readings against the original because increasing contrast can also emphasize
bleed-through and clip darker strokes.

## Commentary attributed to Bernardus Lombardi · BSB Clm 13501

The [BSB catalogue](https://www.digitale-sammlungen.de/de/details/bsb00140532)
places a commentary on all four books at f. 13. The facsimile is a composite volume.
Use these boundaries as working limits for transcription.

| Scan | Observed boundary |
|---|---|
| [28](https://www.digitale-sammlungen.de/en/view/bsb00140532?page=28) | 13r, opening area. Very faint text in two columns. |
| [44](https://www.digitale-sammlungen.de/en/view/bsb00140532?page=44) | 21r, end of the Book I extract. Scans 45–47 are blank. |
| [48](https://www.digitale-sammlungen.de/en/view/bsb00140532?page=48) | 23r, Book II. The question concerns the possible eternity of the world and an infinite past. |
| [78](https://www.digitale-sammlungen.de/en/view/bsb00140532?page=78) | 37r, transition to Book III. The question on human nature and subsistence is visible in the second column. Review the exact column boundary. |
| [97](https://www.digitale-sammlungen.de/en/view/bsb00140532?page=97) | 46v, Book IV begins partway through column b, with a prominent marginal incipit. |
| [158](https://www.digitale-sammlungen.de/en/view/bsb00140532?page=158) | 77r, text ends in the second column. A diagram and a separate dated line follow. Keep them separate from the main text. |
| [159](https://www.digitale-sammlungen.de/en/view/bsb00140532?page=159) | Blank verso. |
| [160](https://www.digitale-sammlungen.de/en/view/bsb00140532?page=160) | 78r, next item, Psalms. Exclude from the Sentences range. |

### Evidence for identification

[Grabmann (1941), p. 180](https://www.e-periodica.ch/cntmng?pid=fzp-002%3A1941%3A19%3A%3A493#page=16)
identifies the anonymous paper section with Bernardus Lombardi. His discussion
of a collection of principia concerns the preceding parchment section on ff. 1–12.
[Käppeli, Scriptores Ordinis Praedicatorum Medii Aevi I (1970), pp. 228–229](https://www.academia.edu/24987282/K%C3%A4ppeli_Scriptores_Ordinis_Praedicatorum_Medii_Aevi_I_A_F_1970_)
lists the Munich witness and questions Bernard’s authorship of Book III.
The reported coverage is Book I distinctions 1–3, Book II lectures 1–27,
Book III lectures 1–17 and Book IV lectures 1–39. The four book labels
do not establish a complete commentary. Scans 48 and 78 agree in subject
with the repertory's opening questions. The faint beginning on scan 28
needs independent collation before a diplomatic transcription is released.

The [New Catholic Encyclopedia entry](https://www.encyclopedia.com/religion/encyclopedias-almanacs-transcripts-and-maps/bernard-lombardi)
reports an unpublished commentary. The University of Colorado’s
[Provisionalia index](https://www.colorado.edu/project/provisionalia/index-scholastic-texts)
also lists the Paris lectures of 1327–28 as unedited in multiple redactions.
Treat this as a high-priority candidate. Keep edition status unknown until recent
editions and separately published questions have been checked. Prioritize
comparison with Leipzig UB 542 for Books I–III. Do not apply Bernard's name
to the surrounding miscellany or automatically merge the disputed text.
The scan numbers are independent anchors. Scan 76 shows 36r rather than 37r.
HF scans 76, 78 and 95–97 were retrieved and matched against the stored digests.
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
