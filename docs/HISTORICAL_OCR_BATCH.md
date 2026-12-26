# Historical OCR batches

Use one scan per printed page. Keep the originals immutable. Inspect the first and last
page numbers, unusual image sizes and any illustrations, stamps or missing text. For
multilayer PDFs render the complete page. Extracting only the largest bitmap can leave a
blank rectangle even when its dimensions match the page.

## Page mapping

A page map can be a list or an object containing a `pages` list. Paths in the Python
example are relative to the map. The Dart CLI expects basenames in its input directory.
Use distinct ids and printed page numbers. Archive leaf numbers and printed numbers
are independent.

```json
{"pages":[{"id":"drey_p150","image":"drey_p150.jpg","printed_page":"150","leaf":"n159"}]}
```

## Choosing a workflow

Live runs send scans to a configured service and can incur charges. Use one live
workflow per batch. For cross-checks, replay saved responses without paying for a second run.
All commands below start at the repository root with dependencies resolved.

### Python

Set OPENROUTER_API_KEY4 or OPENROUTER_API_KEY in the environment. If the framework Python
on macOS lacks CA certificates, use `SSL_CERT_FILE=/etc/ssl/cert.pem` with that command.

```sh
python3 tool/historical_ocr.py --manifest scans/pages.json --out run \
  --id drey-150-199 --title 'Kurze Einleitung in das Studium der Theologie' \
  --author 'Johann Sebastian Drey' --language de --licence LicenseRef-Public-Domain \
  --source 'Internet Archive kurzeeinleitung00dreygoog, printed pp. 150-199' --fraktur
```

Repeat with `--offline` to revalidate and export cached pages without a service key.
Add `--folio-pack` to invoke the Dart importer. New records include the image digest.
Legacy records without a digest cannot establish scan identity. Keep separate output
folders for separate experiments. Review failed page records before retrying.

### Pure Dart

Configure a named OpenAI-compatible service through `folio services` with its key in
the environment. The following live example assumes the service is named openrouter.

```sh
dart run packages/folio_tools/bin/folio.dart historical-ocr scans \
  --service=openrouter --manifest=scans/pages.json --out=dart-run --id=drey-150-199 \
  --title='Kurze Einleitung in das Studium der Theologie' --author='Johann Sebastian Drey' \
  --source='Internet Archive kurzeeinleitung00dreygoog, printed pp. 150-199' \
  --language=de --licence=LicenseRef-Public-Domain --fraktur
```

To independently parse the Python model responses offline, use a fresh destination.

```sh
dart run packages/folio_tools/bin/folio.dart historical-ocr run/raw \
  --from-raw --manifest=run/drey-150-199.manifest.json --out=replay --fraktur
```

Use `run/pages` with `--from-json` for saved page records. Compare line contents, page
annotations and notes across the exports. The XML serialization and pack revision may differ.

### GUI

In Open files or the proofreading menu choose **Batch OCR**. Configure the service in
Settings. Select images, check their order and enter the title, author, language,
first printed page, optional first scan leaf, source and licence. Select the Fraktur
check for this edition. Review destination, models and count before sending. Stop
and resume while the screen stays open. Export completed pages before leaving.
Use a page map with the CLI for discontinuous sequences.

## Interpreting results

The two passes are OCR and image-grounded review. A failed structural check can trigger
a third repair. Transport and malformed JSON retries count separately. Confidence is
self-reported. Preserve catchwords and repeated numbers in the diplomatic transcription.
Inspect suspected section signs, long s, hyphenation and footnote placement against the scan.
ALTO encodes text without inferred boxes. The pack preserves lines and page-level notes.
A human reference sample is needed for a character error rate.
