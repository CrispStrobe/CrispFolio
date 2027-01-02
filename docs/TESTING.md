# Testing CrispFolio with research material

A useful report identifies one observation that another reader can reproduce. A disputed interpretation is welcome even if the application behaved consistently.

## A short browser check

Follow the [browser exercises](TRY_IT.md) with the English labels or their local equivalents. Record the build from **About** if available. The comparison below refers to the public reader on 2 January 2027.

| Check | Observation to compare | If it differs |
|---|---|---|
| Toggle Crisp Tashkeel Prose twice in the Arabic practice file, passage 2 | Additional signs appear, then the initial display returns | Record the font, case-ending setting and whether the font finished loading. |
| Select الرحمن in passage 1 and expand Syntax after prediction | In the practice file, the continued Arabic model links token 3 to 4 and 4 to 2 | Record the full sentence, checkpoint, token numbers and alternative analysis. |
| Search SBLGNT for `lemma:λόγος` | Matthew 5:32 includes λόγου. The whole edition returned 330 occurrences in 318 passages. | Check the edition, annotation source, search scope and any excluded texts. |
| Repeat with `text=λόγος` | Matthew 5:37 remains. The whole edition returned 67 occurrences in 64 passages. | Preserve the exact accents, case and query operator. |

The counts are observations for one edition. A different edition or revised annotation may legitimately give another answer. A dependency prediction can be reproducible and philologically questionable.

## Test a question from your own work

Choose a passage with a reading you can check independently. Keep the edition fixed while changing one variable, such as a search operator, font or model. Include a second passage where you would expect the behaviour to differ. For OCR, distinguish a missing line from a misread character. For text reuse, distinguish a missed known parallel from a plausible new candidate.

## Send a report

Search [existing issues](https://github.com/CrispStrobe/CrispFolio/issues) first. If appropriate, [open an issue](https://github.com/CrispStrobe/CrispFolio/issues/new) using the outline below. Issues are public. Omit keys, private notes, local paths and material you cannot share. A shelfmark, reference or short invented example may suffice.

```text
Question or short title
Interface, build, operating system, browser and language
Edition ID, revision, reference and relevant annotations
Font or model, including version and settings
Minimal steps and exact query or input
Observed result
Expected result or proposed alternative, with evidence
Does it recur after reopening the passage?
```

For scripted studies, include a shareable [recipe](RESEARCH.md) and indicate whether the difference concerns counts, ranking or presentation. Contributors can also run the [local software checks](../README.md#local-verification).

## Replaying the research guides

Run the offline checks from the repository root after `dart pub get`.

```sh
python3 -m unittest discover -s tool -p test_research_guides.py -v
```

The existing CI tool test step discovers this suite. It checks relative links and heading fragments in the introductory guides, command names, example MCP arguments, model references, Latin controls and browser reference values. With Dart dependencies resolved it also compares the generated command index with the live registry. If that check fails, run `dart run tool/document_commands.dart` and review the changed rows. A run without Dart dependencies skips this one check.

### Browser checks

Use a separate Python environment with Playwright and Chromium. Run the following from the repository root.

```sh
python3 -m pip install 'playwright>=1.50,<2'
python3 -m playwright install chromium
python3 tool/reader_exercises.py
```

The [browser script](../tool/reader_exercises.py) opens fresh profiles against the published reader. It downloads public assets, a model and a Greek edition. It uses no private library. Allow several minutes for indexing. Use `--url http://localhost:8080/` for a staged site with the same assets. Set `PLAYWRIGHT_CHROMIUM_EXECUTABLE_PATH` to use an existing Chromium. Run one section with `--only arabic`, `--only greek` or `--only ocr`.

- Arabic imports the [practice file](research/arabic-reading.txt), checks that blue signs appear and disappear, verifies the selected word and inspects both predicted heads. If text metrics change, check the selected word before revising the click position.
- Greek installs SBLGNT and checks the references and both counts in each search.
- OCR sends the [practice image](research/ocr-practice.png) to the browser worker and compares the page and second-line crop with the [reference](WEB_OCR.md#practice-with-a-known-transcription). This checks recognition independently of the file picker.

These network-dependent tests are opt-in. Run them after staging a change to the reader, models or teaching material. On a discrepancy, retain the previous observation with its edition and build until you have identified what changed. A rerun against the deployed site tests that deployment, which may lag the source branch.
