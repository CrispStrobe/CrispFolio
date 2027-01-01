# Continuous Latin OCR v2

The reading companion leaves each diplomatic pack intact. In CrispFolio install the four 1520 print copies before choosing **Open continuous OCR (local copy)** for the richest evidence. The reader uses other locally installed Dux prints. Other line-annotated Latin sources use the single-copy method. Adding or removing a print, or changing the bytes of a source, changes the derived ID. Use **Open original lines** for scans, notes and exact citations.

The algorithm matches normalized line ends and beginnings across copies. A unique marked division in a different print can support a join only with matching fragments and ten letters of surrounding text on each side including the fragments. It never substitutes another copy’s letters or page order. Removing a full stop misread as a division requires two different marked copies matching both fragments and context. Each edit records the sign and supporting reference. Copies share typesetting and may share OCR errors.

Layout uses per-column median line width, left margin and height. Look for an inset after punctuation, a short line or unusual vertical gap, with safeguards for wraps around initials. Preserve page, column and heading breaks. This is heuristic prose reflow, not a reconstruction of authored paragraphs. Check verse, lists, annotations and tables against the original. Some unmarked splits, abbreviations, false punctuation and page continuations remain unresolved.

## Reproduction

Run `dart pub get`, then `dart run tool/benchmark_dux_reading.dart`. The benchmark validates the original four compressed packs, checks replay of all recorded line decisions and compares the published line version, v1, single-copy v2 and multi-copy v2. See docs/benchmarks/dux-reading-v2 for provisional labels derived from Latin at line edges and line boxes before viewing the relevant predictions. They evaluate word breaks and conspicuous block breaks only. They are not independent image transcriptions.

| Print | Baseline lines | Blocks | Words joined | With an explicit peer mark |
| --- | ---: | ---: | ---: | ---: |
| Bamberg | 14,086 | 2,929 | 3,681 | 1,726 |
| Munich | 14,045 | 2,948 | 3,650 | 1,681 |
| Regensburg | 13,938 | 2,895 | 3,647 | 1,660 |
| Paris | 19,092 | 7,525 | 214 | 1 |

A peer may corroborate a join already supported locally. On development scans 42, 106 and 173 the first multi-copy pass recovered 44/59 word breaks, tied with v1, with one additional false block. After refining the initial-wrap and damaged-sign rules the count reached 46/59 with zero false joins and all four labelled heading boundaries correct. These pages are now regression checks. Pages 69, 134 and 191 form the separate frozen check.

## Dataset delivery

The publication workflow inventories .folio and .folio.gz files under packs/ at the dataset commit in inventory.json. It builds versioned, opt-in reading companions for Latin MainZone line sources whose block count decreases. The audit contains the inventory, text-free boundary maps for processed editions and the four print companions. Other print and manuscript packs can be generated locally from the pinned snapshot via `dart run tool/build_latin_readings.dart new-directory local-dataset/packs`. Machine readings do not supersede any catalogue entry. The app builds companions directly from installed packs.

For each boundaries.json record, check source_sha256 against the decompressed bytes. Read one code per source passage, trimming the passage before use. Start a block for b, insert a space for s, concatenate directly for i, or remove the last division character and concatenate for d or h. The evidence object maps zero-based passage positions to supporting copy IDs and line references. Consult the corresponding source licence and credits. Dux copies carry LicenseRef-NoC-NC-1.0.

**Paris remains the BnF provider OCR** from gallica.bnf.fr / Bibliothèque nationale de France, A-588. Its poor recognition limits cross-print matching. The separate Paris notebook and handover in docs/DUX_COLAB_HANDOVER.md prepare a candidate replacement when the facsimiles are available. The publisher never promotes a fresh OCR candidate automatically.
