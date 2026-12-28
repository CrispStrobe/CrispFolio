# HumaReC and CERES scholarly e-texts

Publication: [immutable HF revision 28c0237b6077a7f6321ed44fddd5b1fbfd0e802a](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/28c0237b6077a7f6321ed44fddd5b1fbfd0e802a).
The single [publication job](https://github.com/CrispStrobe/CrispFolio/actions/runs/52360655890)
succeeded. All 14 payloads (300,483 bytes), catalogue rows, manifest source
records and original acquisition audit were independently reopened and
checked against exact local hashes.

- **HumaReC**: four Pauline letters in Arabic, Greek and Latin from
  Marciana Gr. Z. 11 (379), transcribed/encoded by Sara Schulthess with
  HumaReC, Claire Clivaz and SIB. The [pinned transcription grant](https://github.com/humarec/humarec-tei/tree/b847ab365a7289099cd1fac985c008cb0c33bb19)
  is CC BY 4.0 (Tier A); facsimiles are not included. Romans and 1 Corinthians
  are partial. Missing verses are not fabricated; duplicated verse labels
  receive occurrence suffixes in the reader.
- **CERES**: [critical edition and translation of ʿAyn al-Naẓar fī ʿIlm al-Jadal](https://git.noc.ruhr-uni-bochum.de/elwerfkp/ayn-al-nazar/-/tree/bf6d5c01b805fbc8ea3f802809fbdfa1dd37e6de),
  attributed to Shams al-Dīn al-Samarqandī (d. 1322). Walter Edward Young
  edited and translated; Frederik Elwert and Young encoded the 2019
  release. Both TEI publication statements grant CC BY-SA 4.0 (optional
  Tier B only). The original 56 numbered segments are preserved.

Neither source is OCR or automatically vocalized. Reader counts over the
five Arabic variants are 10,316 words, 1,560 marked words (15.12%). The
acquisition estimates use a slightly different Arabic alphabet (10,313).
These are partial pointing, not fully vocalized gold. Keep the two licence
tiers separate and preserve the original attribution and source revision.
The five Arabic texts are independent evaluation only in crisp-diacritics.

Rebuild and verify: `python tool/mirror_scholarly_tei.py --output DIR` uses
the original pinned upstream XML and rights audit (no network write).
`python tool/scholarly_tei_index.py VERIFIED_HF_SNAPSHOT_DIRECTORY`
checks all 14 text bytes, catalogue, manifest and audit before updating
Arabic pointing counts. Generate reader rows with
`python -I tool/generate_works.py SOURCES humarec ayn-nazar`; the
new collection rows include exact HF revisions, not moving main.
