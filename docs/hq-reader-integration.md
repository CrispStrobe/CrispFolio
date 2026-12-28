# Reading the historical e-text collections

CrispFolio uses [this dataset snapshot](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/76acb123673ed714576ae4ca84b9eb70591af9f9) for the original collections and [this separate verified revision](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/660d2884fd8702ae64c0862a62ff211a5e475a20) for the three classical supplement editions. The index lists 130 edited Arabic texts, 14 Hebrew or Aramaic editions and twelve [vocalized Arabic files](ARABIC_VOCALIZED.md). The scholarly TEI for Galen remains available alongside the plain reading version in the dataset.

Each entry records the edition, attribution, source URL, file path and SHA-256. The importer checks downloaded bytes before decoding. Arabic paragraphs pass directly to the plain-text reader. Sefaria editions retain named sections and numbered references. The Zohar entries use the Aramaic language code.

## Regenerating the index

Run `python3 -I tool/generate_works.py . hq-arabic hq-hebrew arabic-vocalized` from the repository root.
Run `python3 -m unittest discover -s tool -p 'test_hq*.py'` and
`dart test packages/folio_import/test/hq_etext_test.dart` to check the index and importer.

For a new dataset revision, verify the paths and hashes for all three collections before changing
`_hqRevision` and the corresponding test. To rebuild the local source catalogue, stage the
files with the [Arabic](hq-arabic-etexts.md) and [Hebrew](hq-hebrew-etexts.md) importers
in the same output directory as the other collections. The catalogue builder checks each byte
pin and records copies of the HQ registries, including both Arabic supplements in the audit directory.

The vocalized files keep the original segment references, separate ClArTTS splits, and original Thaqalayn passage URLs. The Thaqalayn texts remain unassigned to training/test splits. The seven hadith files use the upstream Unlicense declaration. The specific editions behind their marks are undocumented. Stage the CSV files with their AR-VOC audit record before rebuilding. A rebuild that would drop a published variant stops before replacing the local manifest.
