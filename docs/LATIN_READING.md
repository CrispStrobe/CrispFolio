# Continuous Latin OCR pilot

See [the v2 release notes](DUX_READING_V2.md) for the current algorithm and dataset workflow. The following describes the v1 benchmark.

In the reader menu choose **Open continuous OCR (local copy)** on a Latin pack with MainZone line annotations. This installs a second, searchable edition locally. **Open original lines** returns to the first source reference of the current block. The source remains authoritative for scans, notes, apparatus, bookmarks and corrections. They are not copied onto the generated text. Existing local copies are keyed to the source bytes. Opening from an updated source creates a new copy.

Inferred blocks aid reading. They are not authored paragraphs. Consecutive numbered main lines must share a page and column. The builder checks line length, heading cues and the known MDZ precept boundaries. Some headings and lists may still be misclassified. Page breaks, column breaks and ambiguous unmarked divisions may still split words. Paris has irregular page order and particularly noisy OCR.

The builder checks paired ALTO substitutions against the actual fragments. For older packs it uses visible division signs, internal occurrences of words and offline WORDS forms. Lookup folds long s and common ligatures. The reading retains the printed letters. Each source-line annotation gives the source ID, reference, UTF-16 block offset, boundary operation and any sign removed immediately before that line. A split word can belong to both source ranges. A change to the reconstruction rules requires a new reading version.

## Reproduce

Run from the repository root after `dart pub get`. With no argument the benchmark fetches the four checksum-pinned prints. For offline use give it the dataset directory containing `packs/`. To keep the four importable files set `DUX_READING_OUTPUT` to a new directory.

```sh
dart test packages/folio_import/test/latin_reading_test.dart
DUX_READING_OUTPUT=dux-readings dart run tool/benchmark_dux_reading.dart
dart run tool/build_latin_readings.dart new-output-directory local-dataset/packs
```

The batch command accepts pack files or directories of .folio and .folio.gz files. It writes separate gzip packs and skips unchanged passage counts. Review new sources for verse, tables and region conventions before publication.

## Dux results

The published packs have one passage for each retained line in the comparison sample. They join zero of the 28 manually identified splits in the [scan 214 transcription](benchmarks/dux-1520-bamberg-214.diplomatic.txt). The check is developmental. It covers one setting of type across copies, with 19 other boundaries in Bamberg and Munich. Regensburg lacks the first line. Paris uses the last 48 of 74 detections on candidate scan 222. The Paris match remains provisional.

| Print | Passages | Blocks | Signs removed | Unmarked joins | Sample joins recovered |
| --- | ---: | ---: | ---: | ---: | ---: |
| Bamberg 214 | 14,086 | 2,855 | 1,669 | 1,855 | 23/28 |
| Munich 216 | 14,045 | 2,860 | 1,663 | 1,862 | 22/28 |
| Regensburg 218 | 13,938 | 2,810 | 1,703 | 1,828 | 21/28 |
| Paris 222 | 19,092 | 7,452 | 14 | 200 | 3/28 |

No false joins were observed on those aligned boundaries. Agreement there cannot establish corpus precision. The benchmark also withholds every fifth line from frequency estimation for synthetic midpoint splits and interior space controls. OCR errors make these proxy labels noisy. Full runs replay the boundary operations and verify references and block text. MAP records encode the operation before each original passage in order using b (block), s (space), d (division), h (hyphen) and i (inferred). Apply only to the exact original pack.

Before replacing any default edition, review independent pages and non-prose layouts, measure missed and false joins separately, and improve or replace the Paris recognition layer.
