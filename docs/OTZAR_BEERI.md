# Independent Otzar follow-up: Be'eri Talmud e-texts

The four witnesses in `tool/otzar_beeri_editions.json` contain 16 independently
file-licensed (CC BY-SA 3.0) chapters written as editable Hebrew Wikisource
HTML (CC BY-SA 4.0). The Commons file descriptions identify Rabbi Dan Be'eri
as editor/vocalizer; exact file SHA-1, description digest, individual grant
URL, page link and revision are recorded, and rechecked during acquisition.
The distribution license is CC BY-SA 4.0 (Tier B). No PDF content, OCR or
facsimile images are incorporated; the linked PDFs establish the grant.
Source chapter numbers are retained; blank-line layout groups are not
canonical halakhot or Vilna daf numbers; text preserves explicit printed
labels and inline glosses.

| Work | Chapters available in this cleared witness | Layout groups |
|---|---|---:|
| Bavli Berakhot | 1, 2, 4, 5 of 9 | 400 |
| Yerushalmi Berakhot | 1–8 of 9 | 559 |
| Yerushalmi Taanit | 1–3 of 4 | 281 |
| Yerushalmi Moed Katan | chapter 3 only (1/3) | 127 |

All four are partial tractate witnesses. The 16 chapters contain 85,722
Hebrew-script words (82,822 with vowel marks), including source inline glosses.
The missing ninth Berakhot chapter's HTML explicitly says it is incomplete;
do not infer coverage or an exact independent grant from the edition index.
Other listed links and six file-licensed Bavli PDF-only chapters remain separate
candidates for reliable logical-order digital text extraction or exact editable
document acquisition. Do not copy scans or infer a license from an adjacent
chapter.

Meiri: reviewed initial creation histories of the 68 previously inventoried
chapter pages; see `tool/otzar_meiri_history_audit.json`. Historical authorship
and the index illustration alone do not establish the transcription's exact
source/edition. No new Meiri witness cleared on this basis. Existing Eruvin
and Psalms remain separately registered. Seek pre-1931 editions and explicit
transcription provenance; keep excerpts distinct from complete chapters.

Publication is gated by fresh exact HTML and file-grant verification, duplicate
catalogue path/content checks, Dart reader-pack checks of all 1,367 layout
groups, successful HF write/readback and an immutable receipt. No new reader
links are advertised until the receipt is valid.

## Original editable OpenDocument follow-up

The [Internet Archive original collection](https://archive.org/details/TalmudYerushalmiBeeri)
explicitly identifies Rabbi Dan Be'eri as creator, and specifies CC BY-SA 3.0
for the hybrid documents. Its native ODF ZIP streams are present even when the
older PDF catalog does not expose a named attachment. Extract only the pinned
original ODF's `content.xml`, in logical Unicode order, joining text spans,
retaining explicit spaces, normalizing line/paragraph layout, preserving
chapter headings and all editorial labels/glosses. The visible PDF text layer
is corrupt and never used; no character-level repair, OCR, image or invented
canonical halakhah address is included. Each original PDF SHA-1/SHA-256, native
ODF SHA-256, content.xml SHA-256 and exact metadata grant are recorded.

| Original document | Verified chapters | Layout groups |
|---|---|---:|
| Yerushalmi Berakhot | 1–9 | 664 |
| Yerushalmi Rosh Hashanah | 1–4 | 269 |
| Yerushalmi Taanit | 1–4 | 408 |
| Yerushalmi Pesachim | 8 | 46 |
| Yerushalmi Moed Katan | 1 | 71 |
| Yerushalmi Moed Katan | 2 | 31 |

Six separate exact original document witnesses: 20 chapter witnesses, 9 chapter
positions not covered by the first Be'eri HTML batch, 84,251 Hebrew-script words
(80,313 with vowel marks), and 1,489 checked reader groups. Complete chapter
inventory does not imply independent collation or proofreading. The three
complete-tractate original documents and remaining partial chapter files retain
CC BY-SA 3.0 separately from the independently pinned CC BY-SA 4.0 HTML
versions. No previously published immutable witness is overwritten.

The six additional Bavli Commons PDF-only files were downloaded with exact
SHA-1 checks. PyMuPDF extraction gives 10.05–24.62% invalid control or replacement
characters, and no embedded editable archive was exposed by PDF attachment
enumeration. The PDF-only Bavli sources are withheld pending native editable
documents or separately proven reliable text recovery. The Internet Archive
Yerushalmi original stream method bypasses the broken text layer entirely.
