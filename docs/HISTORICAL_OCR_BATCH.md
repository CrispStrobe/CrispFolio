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

## Importing local scans

In **Open files → Choose files**, select a PDF, bundled DjVu, single or multipage
TIFF, JPEG, PNG or WebP. The same formats work in **Batch OCR**. For a selection
containing both text and scans, use **Import scans separately from text files**.
Preview a page with the eye icon and check the order. The first page may be a cover.
Leave **Use page order without requiring printed numbers** on for covers, unnumbered
leaves and irregular pagination. Turn it off to check consecutive printed numbers
against the OCR, or provide a JSON map. Only enable the Fraktur check for Fraktur.

- **Import and transcribe locally** saves one blank, editable passage per page.
  No service is required. Type the transcription or use the proofreader's OCR menu.
- **Run OCR** asks for confirmation before sending pages to the configured service.
  After the whole batch completes, **Save scans and proofread** creates a diplomatic
  edition with one passage per line and a reading edition with one per paragraph.
  The two editions have independent correction histories. A paragraph split across
  consecutive numbered pages can link to both scans.
- In the reader, **Menu → Proofread & OCR correction** reopens the scans.
  **Go to scan** in the navigation menu jumps to a page. **Next editorial question**
  visits pages with review notes, warnings or lower confidence. The model's
  assessment is a suggestion for inspection. No line coordinates are inferred.

The library stores individual page images locally, shared between both editions.
Removing the last edition removes its scans. Keep the original file and export
your text before clearing browser data. Text exports do not include page images.
Available device or browser storage limits the size of a project.

### Decoders and limits

The release build stages pinned PDF.js and djvu-rs assets and their notices on
the app's own origin. Only the required decoder loads when a document is selected.
For a development browser run, first run
`python3 tool/web_scan_codecs.py app/web/scan-codecs`. A web connection to the
app may be needed on first use. Document parsing runs in the browser.

On desktop, PDF needs Poppler (`pdfinfo`, `pdftoppm`) and DjVu needs DjVuLibre
(`djvused`, `ddjvu`). On macOS these are available via
`brew install poppler djvulibre`. A sandboxed app may lack permission to run
the tools. Use the web app for PDF and DjVu on native mobile platforms.
The Dart TIFF decoder needs no external programs. Python uses Pillow for TIFF
and DjVu. Password-protected PDFs and indirect DjVu indexes are unsupported.

The app accepts up to 10,000 pages and 512 MiB per input file. Multipage
documents render one page at a time with a maximum long edge of 2,560 pixels.
TIFF frames are limited to 48 megapixels. These are working images for review.
Keep the originals for detailed collation.

### Single-document batch examples

These commands submit pages to an OCR service. Replace the example language
and service as appropriate. For a folder, pass `--documents` to include PDF,
DjVu and TIFF in addition to standalone images. The document name
`book.pdf` produces `book-0001.png`, `book-0002.png` and so on in `scans/`.
Use these expanded names in page maps. Keep page names distinct across inputs.

```sh
dart packages/folio_tools/bin/folio.dart historical-ocr book.pdf --id=book \
  --language=la --service=openrouter --page-order --out=dart-book
python3 tool/historical_ocr.py book.djvu --id book --language la --out python-book
```

The Python tool now defaults to neutral metadata. Use `--drey` for the
Drey 1819 defaults. The Dart CLI retains strict printed-page validation
unless `--page-order` is set. A supplied manifest takes precedence and may
use `"page_order": true` for an assigned reference in the Dart workflow.

## Interpreting results

The two passes are OCR and image-grounded review. A failed structural check can trigger
a third repair. Transport and malformed JSON retries count separately. Confidence is
self-reported. Preserve catchwords and repeated numbers in the diplomatic transcription.
Inspect suspected section signs, long s, hyphenation and footnote placement against the scan.
ALTO encodes text without inferred boxes. The pack preserves lines and page-level notes.

## Reading and auditing a run

Python and Dart write `reading/<id>.txt`. The app exports the same reading layer
via **TXT**. It omits running headers and page numbers, folds long s and joins
explicitly divided words across consecutive numbered pages when both adjacent
blocks are paragraphs. Check the German heuristics for suspended compounds and
capitalised second elements when transcribing another language. The export keeps
notes and other blocks in scan order. Resolving catchwords, note continuations and
unmarked paragraph joins requires editorial decisions.

Run the offline audit against a Python or Dart pages directory or a GUI export.
Supply UTF-8 reference files named by printed page, such as `refs/114.txt`, with
printed number, running header if present, markers and diplomatic line breaks.

```sh
python3 tool/historical_audit.py run/pages --refs refs > audit.json
python3 tool/historical_audit.py book.json > flags.json
```

Check page order before interpreting flags. Directories sort by natural page ID.
Freeze independently transcribed references before inspecting the OCR. Identify
the reviewers and report ambiguous readings. Model-generated references can
share OCR errors. Report comparisons after corrections as in-sample agreement.
The audit pools Levenshtein edits over reference lengths, with whitespace tokens
for WER. It normalizes NFC, whitespace and line-end division glyphs. The separate
folded CER also treats long s as s. Flags are suggestions for inspection only.

### Check the map before running a batch

```sh
python3 tool/historical_audit.py run/pages.json --map
python3 tool/historical_audit.py run/pages --refs refs --drafts run/raw > comparison.json
```

The first command flags repeated leaf IDs, image hashes, page numbers and jumps
in numeric pagination. Compare visible page numbers with the inventory. Different
scans of one page can have different hashes. Keep an explicit gap where a leaf
is missing. Never infer that all following printed numbers share the same offset.

The second command pairs Python first-pass captures with reviewed pages by ID
even if a model misread a printed number. It lists sample pages where character
or token errors increased in review. Inspect draft page-number disagreements
even if a later pass changed the label to the expected number. Check raw scans
before changing the map. A reference score does not test unsampled pages.

Some providers return a valid review inside `page.review`. Both parsers accept
this only when the root review is absent. An explicit invalid root review still
fails validation. Offline Python replay rebuilds the reading layer from the
diplomatic blocks in memory, leaving saved page captures untouched.

## Replacing missing leaves from another copy

Keep one row per page in reading order. Give each image a distinct basename.
The optional `witness` identifies the library copy. Two libraries can use the
same physical leaf number. Supply `image_sha256` (or `sha256`) for the exact
image that will be sent to OCR. A preview and a full scan have different hashes.

```json
{"pages":[
  {"id":"p13","image":"harvard-26.png","printed_page":"13","leaf":"n26","witness":"Harvard"},
  {"id":"p14","image":"bern-14.png","printed_page":"14","leaf":"PA14","witness":"Bern"}
]}
```

In Batch OCR choose the images, then **Load page map (JSON)**. The filenames
must match the selection exactly. The preview follows map order. Remove the map
to resume manual ordering. Check the source copy, page numbers and transitions
before authorizing the batch. The Python and Dart live pipelines check each
supplied digest before sending that image. Previous pages may already have been
processed when a mismatch is encountered. Dart JSON replay compares the saved
image hash. Raw response replay has no image bytes to authenticate.

Run `python3 tool/historical_audit.py pages.json --map` for repeated leaves,
duplicate hashes and jumps in printed numbers. This also accepts the reviewed
edition's `source-map.json` for inventory checks. It does not read image bytes.
The live input format requires `printed_page` in Dart. Keep unnumbered leaves
separate when their logical labels are editorial additions.

For long pages with at least 40 round s characters, Fraktur mode flags a
nonzero count of long ſ below one tenth of the round s count. It also remains
an error to lose every long ſ on a full page with at least ten round s.
Lines longer than 95 characters are flagged in all scripts. These are review
prompts. Inspect the printed lines and typeface before editing. A Latin
bibliography can legitimately have few long ſ characters.

## Drey 1819 catalog build

The Harvard and Bern transcription has two German downloads. The Lesetext
joins divided words and carries notes on preceding passages. The diplomatic
pack follows the ALTO import. Both retain separate occurrences of § 264.
See the local edition's REPORT.md for witness boundaries, independent sample
scores and limitations. Rebuild from its verified reviewed files at the
repository root with the following commands.

```sh
(cd "$EDITION" && python3 verify.py)
dart packages/folio_tools/tool/drey_packs.dart "$EDITION"
DREY_PACKS="$PWD/build/drey" dart test packages/folio_import/test/drey_test.dart
```

Publish the two files from `build/drey/` to `readings/v1/` on the gh-pages branch.
The deploy script preserves this directory. Keep both files out of main. The edition
directory, scans and raw captures stay outside the web build. When revising
the edition, review the expected passage and token totals and publish in a
new version directory so older clients keep stable downloads.

## Proofreading Drey (1819)

Open either unified edition and choose Proofread. A reading paragraph may
cross a page break. Select the scan with the arrows before switching to
diplomatic lines. The editor opens the first matching printed line on that
leaf. Switching back opens the corresponding paragraph. Each edition keeps
its own corrections. The source link identifies the library copy for that
leaf. The previews have no line coordinates, so page OCR opens for copying
a selection. Check it against the scan before saving.

Next editorial question cycles through the pages selected from the editorial
apparatus. These prompts are independent of passage review status. Mark
specific readings problematic and record the reason in the note. Correction
history restores previous text into an unchecked draft. Saving creates a
new revision. A shared pack can contain earlier readings, reviewer names
and notes even after you clear the current fields.

Regenerate the index from the unified edition directory and both release
packs from the repository root with these commands.

```sh
dart packages/folio_tools/tool/drey_packs.dart "$EDITION"
python3 tool/drey_proof.py "$EDITION"
```

Check the changes in app/assets/drey_proof.json against the apparatus.
Publish only the verified PNG files from build/drey-scans under
readings/drey-1819/v1/ on gh-pages. Use a new version directory and update
DreyProof.image if any image changes. Keep the packs, working files and local
review data out of the application bundle.

When both packs are staged, run the release smoke test from app with
`DREY_PACKS="$PWD/../build/drey" flutter test test/proofread_contribute_test.dart`.
It checks that the paragraph spanning pages 13 and 14 stays on page 14
when you switch to diplomatic lines and back.
