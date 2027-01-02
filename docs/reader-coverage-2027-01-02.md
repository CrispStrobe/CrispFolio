# Reader coverage audit, 2 January 2027

At [dataset revision 8345f169](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/8345f1693f0204ac5a2c75027114a1d201dc13cc), the prior web reader indexed 24,433 of 25,267 works. Running the new admission checks on Colab with the same metadata and prior reader tickets added 491 editions and brought 370 more works into the reader. A reader ticket identifies a supported importer and a pinned file. It does not certify alignment or transcription quality.

| Additional editions | Verification |
| ---: | --- |
| 80 | 64 plain text MIME declarations, two Latin Library files and 14 OCR scans matched to the clearance registry |
| 50 | One proofread TEI MIME declaration and 49 TEI texts from five revision-pinned Perseus repositories under CC BY-SA 3.0 US |
| 66 | Van Dyck book files matched to the eBible archive and registry, preserving 31,104 verse positions |
| 295 | Bibliothek der Kirchenväter conversions with individual edition audits, credited sources and verified payloads |

## BKV reproduction

For each of the 299 BKV files in the prior gap ledger, Colab checked the UTF-8 payload, byte count, SHA-256 and source URL in its opening 1,800 characters. The files total 54,224,663 bytes. Each line in [the receipt](../tool/bkv_readers.sha256) is the output of `bkv_fingerprint(variant, source)` in [the index builder](../tool/build_dataset_index.py), sorted lexicographically. The receipt binds the entire pair including the upstream hash and edition evidence. Retain the [BKV credit](https://bkv.unifr.ch/about/copyrights) and the edition URL on every reader ticket.

A receipt alone cannot release a held edition. Four translations remain held. The [Dresden catalogue](https://katalog.slub-dresden.de/en/id/0-107330440X) identifies the translator of John of Damascus as Dionys Stiefenhofer. The cited [GND record](https://d-nb.info/gnd/13579658X) supplied a birth year but no death date in its RDF during review. Resolve this discrepancy for all four editions before changing their status.

## Before the second review

The 464 works still held at that point included 287 with unadmitted terms, 143 needing attribution or title review, 15 awaiting readable text, ten with missing or held evidence, seven awaiting OpenITI review and two with more than one hold. Check the [live work ledger](https://crispstrobe.github.io/CrispFolio/dataset-index/work-gaps.json) for changes since this audit. Its entries group all unresolved variants by work and exclude works with an accessible sibling edition.

## Second review

The [edition registry](../tool/scholarly_reader_pins.json) records 261 decisions on revision `80d8149533eed21cb5df6b82c841f7e6463dfb17`. The 134 Lasciva Roma texts include 73 biblical books. The GAMS correspondence adds 57 letters. The other 70 decisions link dataset paths to existing OpenITI catalogue editions without creating duplicate downloads. These sources belong to the non-store catalogue. The number of decisions can exceed the number of newly readable works because several editions can represent one work.

Each build runs [reader_quality.py](../tool/reader_quality.py) to reconcile the public summary, held works and compressed reader tickets. A mismatched revision, invalid ticket or orphaned dataset edition stops the build. When a previous catalogue exists, disappeared work and language combinations appear in the build log for review. A legitimate withdrawal does not restore an older source automatically.

Review unedited OGL metadata against the title page before linking translations. For example, the Italian 1913 Nicomachean Ethics lists “A CURA DI ARMANDO CARLINI” as the author. A title alone cannot settle author, editor and translator roles. Retain the original metadata for comparison. Scans without text still need transcription and verification.

The [verified deployment](https://github.com/CrispStrobe/CrispFolio/actions/runs/53291830154) built from dataset revision `2471cc7736d8b344288e6a6c1abf326a580ccca5`. It exposed 25,237 of 25,491 works (99.004%). The dataset grew by 93 works between checks, including 50 with no variant files. The [live ledger](https://crispstrobe.github.io/CrispFolio/dataset-index/work-gaps.json) changes with each build.

| Reason held at deployment | Works |
| --- | ---: |
| Unedited metadata | 143 |
| No variant files | 50 |
| Terms outside the accepted set | 27 |
| Facsimile needing text | 15 |
| Missing or held evidence | 10 |
| OpenITI review | 7 |
| Multiple holds | 2 |
| Total | 254 |
