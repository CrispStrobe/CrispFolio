# Edited and source-vocalized texts in the reader

The app and CLI read three collections from [the December snapshot](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/e5fb8b807f6e71cbb75c7d49a0fa269c519cb131).
They load each index on demand. The importer checks the SHA-256 of the downloaded bytes before decoding UTF-8. A failed check stops the import.

| Collection | Entries | Reading text |
| --- | ---: | --- |
| hq-arabic | 123 | 122 Hindawi books and one reading edition of Galen, with paragraph breaks preserved |
| hq-hebrew | 14 | 12 Hebrew and two predominantly Aramaic editions with Sefaria section references |
| arabic-vocalized | 9 | Seven hadith collections and the separate ClArTTS training and test files with original segment references |

The two ClArTTS files represent one work. Galen’s source TEI remains in the dataset alongside the reading edition.
A reader should check the attribution for each edition. Marks vary in completeness, and the precise edition behind the hadith vocalizations is undocumented.
Keep audiobook test segments separate from training and check for overlap across editions.

## Rebuild the three indexes

From the repository root, run the following commands.

```sh
python3 -I tool/generate_works.py . hq-arabic hq-hebrew arabic-vocalized
python3 -m unittest discover -s tool -p 'test_hq*.py'
python3 -m unittest discover -s tool -p 'test_arabic_vocalized.py'
(cd packages/folio_import && dart test test/hq_etext_test.dart test/collections_test.dart)
```

Before advancing the revision, compare every path, licence and digest in the three indexes against the candidate manifest. Keep the snapshot pinned in the loader and its regression test. Recheck the real downloads and references for each format.
