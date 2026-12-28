# Vetera Novis full library — VN-05–11

## Policy and provenance (2026-12-28)

- [About](https://veteranovis.org/about): site-owned contributions are released under CC0 or CC BY 4.0, with individual terms per text.
- [General terms](https://veteranovis.org/terms): ordinary contributors dedicate contributions under CC0, with fallback unrestricted reuse rights; their source policy does not allow copying protected modern editorial material without compatible terms or permission.
- [Scholar terms](https://veteranovis.org/scholars/terms): invited scholars retain copyright unless an individual work is expressly licensed. Personal download and reading do not constitute permission to redistribute.
- [AI policy](https://veteranovis.org/ai): working translations are provisional. Treat them as reading aids, not independently reviewed scholarly translations or model/evaluation gold.

Use the official public catalogue and downloadable language-specific TEI; respect denied requests, never use a different endpoint to obtain a denied edition. The catalogue's work-wide status is not a grant. For every language require source bibliography and licence, a named source/attribution, referenced sections, safe TEI and positive clearance. Preserve the exact bytes (only export-generated date normalized on a later download). Keep CC BY-SA and CC BY-NC under Tier B, never store-vendored. Exclude ND, research-only, unverified permission and mixed components until individually resolved. Do not copy modern critical apparatus into a public-domain edition merely because the ancient author's words are public domain.

## Live inventory and first release candidate

The 360-work live catalogue contained 694 work/language entries. Reconciled with the 321-edition original register and 40-witness Greek commentary register, it yielded 309 earlier original entries, 40 paired entries, 24 incomplete entries, and 321 complete additional work/language candidates before rights triage. Six flagged recent-author or scholar cases require review. The inventory includes per-language status and records blocked/error/hold candidates separately. A listed translation is a candidate, not an assurance of a downloadable or cleared edition.

`tool/vetera_library_inventory.json` records that snapshot; `tool/vetera_library_release.json` records the first **18 individually reviewed licence candidates**, with 11,602,921 bytes, 1,027 source sections. 17 are Tier A (2 PD, 9 CC0, 6 CC BY); 1 is Tier B (CC BY-SA). 4 Latin originals, 13 English texts, 1 Spanish translation. 11 provisional translations, 3 historical translation candidates and 4 original digital editions; none are training/benchmark gold. The source credit in the receipt is retained, including digital source provenance. The local validation passed on the actual 18 TEI files. No claim is made that the text was independently proofread against print.

The first release includes Cajetan's Latin logic commentaries (three works, 1579 Giunta edition), Molina's Latin *Concordia* (1876), Bonaventure's *Breviloquium* (English and Spanish), *De reductione*, *Compendiosum principium*, *Lignum vitae*, historical Anselm translations, translations of Báñez, Soto, Billuart III and *Cursus theologicus* I. For older translations, the licence is the VN source-level declaration, not a new claim of rights over the historical translation.

### Holds and rejected candidates

- Suárez, *Disputationes metaphysicae* Latin: the TEI bibliography declares the base historical edition public domain but expressly states the modern Renemann transcription was published with the transcriber's written permission. The apparatus is modern. Exclude pending explicit downstream permission or independently sourced public-domain text. English export denied (403).
- Lennerz and Molina English: export denied (403); do not retry these witnesses. Recent author/edition rights need separate review.
- Salmanticenses II and Bonaventure's *Itinerarium*: missing component credits even where CC0 is declared; ask VN for full source/credit or find an independent edition.
- Billuart I/II: mixed component declarations with missing scope/credit; hold.
- Reiser/John of St Thomas: preserve existing rights, hold new English editions based on recent editorial sources until the base text/editorial rights are established separately from VN's corrections.
- Five inspected export candidates have missing/unresolved `source` references on sections; not safe to import as aligned witnesses.
- Existing Proclus/Taylor *Cratylus* English TEI includes modern supplements and reports mixed contributions. The 1804 translation alone is public domain; do not treat modern additions as PD. The current main reader index already holds the composite English witness out of reader offers; preserve the original audit, seek an explicit grant covering additions or separately sourced historical Taylor. PR #178 prepared independent Taylor excerpts, not a complete replacement.

## Running and reviewing

```sh
python tool/vetera_catalogue.py --output build/vn --acquire --limit 20
python -m unittest discover -s tool -p test_vetera_catalogue.py -v
python tool/publish_vetera_library.py --output build/vn-release --cache build/vn/exports
```

Discovery has no write access; local staging is not publication. A reviewer must inspect bibliography and record a reason for inclusion. The publication script verifies exact SHA-256, structural/source evidence and normalized date before any write, preserves the dataset's existing manifest using parent-checked atomic commit, and reads all new bytes back from the returned immutable revision. The dedicated workflow uses the existing HF token and a single free job. Register reader links only after that succeeds; never link candidate files from the default revision. The structural comparator reports exact shared section IDs, missing IDs and order; it does not assert sentence or lexical alignment. Independent transcription/translation and reference validation remain VN-09–11 follow-up, along with remaining catalogue candidates.

### Structural alignment evidence (VN-10)

`tool/vetera_library_alignment.json` records 14 pairs: all 838 section IDs in the new translation exports match their ordered counterpart IDs in the older source witnesses. The latter were downloaded from HF revision `e438e02337a12158049d72d64e626a657f250efc` and checked against the original registry's full SHA-256 and length before comparison. No mismatches or missing section IDs in this batch. Reproduce with `python tool/verify_vetera_library_alignment.py --cache OLD_CACHE --old-revision e438e02337a12158049d72d64e626a657f250efc --output alignment.json`; use `<slug>.xml` in the cache from each recorded path. This is coverage evidence, not independent linguistic accuracy or verified word alignment.

### Independent Greek sources (VN-09)

The Greek Library's Sources and legal status (https://thegreeklibrary.pages.lisn.upsaclay.fr/fr/sources-and-rights/) explicitly retains upstream CC BY-SA for First1K Greek; its site-wide rights policy is not a new permissive grant for those texts. CLLG Freed is derived from the TLG E CD-ROM via Diogenes (https://cllg-project.github.io/), so it is not an independently established transcription merely by CC BY labelling. CLLG Nova contains editions extracted from printed text layers, including modern series; individual historical-edition clearance and independent source verification are still required. None of these sources was silently promoted from Tier B to A. Continue seeking independent historical-page witnesses; do not strip an upstream SA licence.

## Expanded first release (before any HF publication)

The initial publication run `52383042753` was cancelled before starting; no raw or catalogue files were published. The connected HF credential also denied direct writes. Consolidated the next eleven reviewed translations into the same, still-unpublished receipt rather than starting a parallel release. Total: **29 witnesses, 31,231,461 bytes, 3,187 section bodies**; 28 Tier A, one Tier B. 22 English, three Spanish, four Latin. 15 CC0, 11 CC BY, two PD and one CC BY-SA. 22 provisional translations, three historical translations and four independently attributed original-language digital editions. 50 extra language entries inspected: 29 reviewed, 12 holds, five malformed/unresolved exports, four denied. 266 candidates remain, in addition to five rights-review entries beyond the denied recent author case and 24 incomplete catalogue entries.

The additions include Cusanus *De docta ignorantia* and *De visione Dei* (two translations of the latter), Salmanticenses I–II, and Kajetan translations. The original source attribution is also captured for every reviewed translation, separately from its own grant; preserve parallel original CC BY credits. Two translations are explicitly **partial**, despite the catalogue's work-wide complete flag: Cajetan *Commentaria in Primam Partem* Spanish has 281/586 original sections, and *Quaestiones de Sacramentis* English only 1/31. Preserve the partial scope and never silently fill the omitted material. The updated alignment receipt has 25 pairs, 2,998 exact shared IDs in order, 335 original-only sections, no translation-only IDs. 23 pairs have all original section IDs. See the immutable earlier-HF pin recorded for each alignment.

The publication workflow now has a VN-specific concurrency group so queued unrelated medieval data jobs cannot replace this single pending job. Its parent-commit checked HF publication still serializes writes safely against concurrent dataset changes. No app reader pin is generated until publication is verified. The older `#178` three independent witnesses also require successful publication/readback.

### Independent edition-agreement pilot (VN-11)

For Deane's 1903 *Proslogium*, Catecharium describes an independently scan-adjudicated transcription using the Toronto scan and OCR consensus across four 1903 copies: https://lectiostudies.com/archive/works/proslogion-proemium-pl-st-anselm-of-canterbury . Compared preface and chapters 2, 15, 26 with VN's pinned English TEI. After NFKC, case folding and punctuation removal: 1 token edit / 1,356 reference tokens (0.074% disagreement), with three samples exact. This is cross-witness edition agreement, not human-verified WER, Greek/Latin transcription accuracy or translation quality. `tool/vetera_deane_sample.json` records per-chapter measurements and exact hashes; `tool/verify_vetera_deane_sample.py` reproduces them from the cached public reader HTML. No comparator text was copied into the dataset. More independent Greek/Latin witnesses and reviewed translation samples remain required.
