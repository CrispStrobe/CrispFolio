# Vetera Novis Greek commentary expansion

As of 2026-12-28, the old CrispFolio Vetera Novis manifest contains 321
original-language works (87 Greek). It does not mirror English translations.
We audited 20 complete Greek/English works from the current library:
Alexander, Ammonius, Asclepius, Dexippus, Philoponus, Porphyry, Proclus,
Pseudo-Alexander (Michael of Ephesus), Pseudo-Simplicius, Simplicius,
Syrianus and Themistius. This includes paraphrases and the Isagoge and
Alexander's treatise on the soul, not just commentaries in the strict sense.

- [Vetera Novis licensing](https://veteranovis.org/about): each source
  carries its own terms; free reader access alone is insufficient.
- [Their AI policy](https://veteranovis.org/ai): working AI translations
  are provisional, not equivalent to scholarly translations.
- Per-language provenance and terms in `tool/vetera_commentaries.json`.
  All 40 exports were downloaded, checked against their TEI source
  bibliography and language, and matched on ordered section IDs and
  paragraph counts. We preserve TEI, including notes, tables, original
  references, and supplied Greek diacritics. There is no OCR step.
- Eight already mirrored Greek TEI bodies are identical to the new
  exports and are reused at their exact existing HF pin. Alexander
  *De sensu* differs, so it is an updated edition rather than a new work.
  Eleven Greek witnesses are newly represented in Vetera Novis's mirror.
  Some underlying First1K texts already exist in CrispFolio.
- 32 new payloads (35,388,767 bytes): 12 Greek and 20 English.
  CC BY-SA Greek variants stay Tier B, never store-vendored. Two English
  texts are historical human translations (Proclus by Thomas Taylor,
  Porphyry by Octavius Freire Owen); the other 18 are conservatively
  classified provisional AI working translations, reader-only, not gold.
  CC BY grants are recorded per language, not inferred from work-wide status.
- Gross paragraph-count correspondence is not a guarantee of sentence or
  word alignment. Use stable source section IDs and mark the translation
  type clearly; never infer lexical alignment from the counts.

Run locally (no paid services): `python tool/mirror_vetera_commentaries.py
--output build/vetera-commentaries --cache CACHE`. Only the generated export
publication date is normalized to the registered acquisition date, not the
text, then the exact SHA256 is checked. An upstream change fails closed.
Publication requires the existing HF token and a single free GitHub Actions
job on the dedicated candidate branch. Pin reader URLs only after byte
readback of the new payloads, catalogue/manifest/audit and all old reuses.

## Local reader validation

All 40 actual TEI witnesses were built into reader packs (4,639,093 tokens,
8,046 source-referenced passages). Each Greek/English pair's exact ordered
4,023 combined section identifiers matches; 10,407 paragraph slots per
language were verified in the TEI. The reader uses source section identifiers
rather than the headings or a guessed word/paragraph alignment. Editorial
notes are retained in the original TEI but excluded from the reading
passages. The new importer rejects a mismatched language or missing/duplicate
section identifier. Two Dart regression tests and the full source-to-pack
smoke test passed. The reader uses
`tool/vetera_commentaries_revision.json`. Readback at
`d251dcac5ef948d13eeb98cd08a8b87f946ce2c0` matched all 32 new files, the
catalogue and manifest records and the audit registry. The eight existing
Greek files matched their original revision pins. The reader checks each
file before parsing. The reader lists 19 share-alike Greek editions separately from the other 20 eligible witnesses.

## Independent follow-up

See [the 21-entry review](VETERA_NOVIS_COMMENTARIES.md). All 40 pinned witnesses
were read back independently. The 20-pair publication receipt is preserved,
but the Taylor composite (historical translation with modern bracketed
supplements) is held from the reader catalogue pending separate rights
clarification. The remaining 19 English witnesses and 20 Greek remain.
The new Michael of Ephesus *Ethics* V pair is not yet mirrored.
