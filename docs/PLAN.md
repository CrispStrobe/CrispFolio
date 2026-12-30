# Field & Device Verification Checklists

Hands-on verification procedures for releases, desktop packages, browsers, and physical phones/tablets.

- **Active roadmap & priorities:** [`../PLAN.md`](../PLAN.md)
- **Completed milestones & archived notes:** [`HISTORY.md`](HISTORY.md)

> **CI note:** GitHub Actions runners are shared across repositories. Open PRs as drafts while still pushing; mark ready when checks should run (`main` is checked daily).

---

## Reader checks

- Measure peak browser memory for a whole-book UGARIT alignment on desktop and a complete *Lisān al-ʿArab* article translation on a phone.
- Verify any full English or German *Lisān* edition against a redistributable source and its licence before offering it as an alternative to machine translation.
- Measure download time and peak memory for the 17 MB `wlc` pack on real phones (desktop browser baseline: 3 s and 220 MB).
- Verify Arabic dictionary cold open, memory, selection switching, narrow layouts, interrupted downloads, **الكتب → كِتَاب** (exact vs. folded), and **علم** sense switching on deployed web, Android, and iOS hardware ([details](ARABIC-LEXICAL-SOURCES.md#reader-release)).

---

## Desktop study verification

- Check the signed desktop package with: (1) a missing helper, (2) a missing model, (3) a successful offline CrispNLP prediction, and (4) model removal. Repeat with the optional Greek and Hebrew models and verify the displayed model ID.
- Extend the [Arabic passage prediction check](READING_BENCHMARKS.md#arabic-passage-predictions) to non-opening verses and additional genres; review clitic splits separately before comparing whole-word predictions with segment-level tags.

---

## Scripture study on a physical tablet

Offline fixture automation for `QA-01`–`QA-08` lives in `app/test/qa_journeys_test.dart`. Before a release, download the test editions on a physical tablet, disconnect the network, enlarge the type, and run both the walkthrough and the eight journeys below (also check German labels, empty cache, and offline restart).

### Tablet walkthrough

- Scroll, jump, and go back with **Compare** selected. Pin a verse, scroll away, and resume following; confirm the passage updates and the selected task stays visible.
- Open a shared Hebrew range with a differently numbered translation and a requested commentary; check displayed bounds and copied deep link.
- Open Genesis 1 in the Latin edition; compare the chapter note with the verse note, add a personal note, and confirm its source label stays distinct.
- Import a local `*.tafsir.json` on a tablet; filter chapter notes by an ayah inside a multi-verse note, star the source, verify its order after restarting offline, and confirm personal marks stay out of the exported Markdown study.
- Import the original Quranic Arabic Corpus morphology file from a word on a phone/tablet; check responsiveness, inspect a multi-segment word, and confirm the paired edition returns to the same ayah after restart.
- Compare Quran 2:255 in Arabic and English, search the translation, return to the reading position, and inspect the words of John 3:16 in the Bible pack.

### Core scholarly journeys (`QA-01`–`QA-08`)

| ID | Passage / source | Verify |
| --- | --- | --- |
| QA-01 | Quran 1:3 · الرحمن | Open Lane on the first click, check headword and text, inspect Lisān, morphology, translation, and aligned words. |
| QA-02 | Quran 2:255 | Compare editions, search a translation, and return to the same ayah. |
| QA-03 | Genesis 1:1 | Inspect Hebrew morphology and parallel Greek and Latin readings. |
| QA-04 | John 1:1 · λόγος | Follow lexica, occurrences, and translation equivalents back to the word. |
| QA-05 | Vulgate | Find *Glossa ordinaria* alongside other commentaries and distinguish chapter and verse notes. |
| QA-06 | Maimonides | Check Judaeo-Arabic, Hebrew, and Latin passage correspondence and gaps. |
| QA-07 | Patrologia Graeca | Follow Greek–Latin word links to the scanned page. |
| QA-08 | Manuscript witnesses | Inspect variants and relationships, edit a reading, and round-trip the TEI apparatus. |

---

## Historical OCR and release checks

### DREY-01 — Compare the two Drey scans

- Retry [UB Tübingen Gd 37](https://opendigi.ub.uni-tuebingen.de/opendigi/drey1819) from a network that can reach OpenDigi.
- Compare printed pages 111, 121, and 131 (plus 100, 125, and 149 where available) against the Internet Archive scans at full resolution using the same OCR pipeline; record dimensions, crop, skew, contrast, and errors.
- Document the comparison and migrate the scan manifest if the alternative improves transcription quality.

### DREY-02 — Complete and publish Drey (1819, PD)

- Verify front matter, printed pages 1–255, and every quire against the 265 available canvases; run the [pagination preflight](HISTORICAL_OCR_BATCH.md) before extending the manifest and record any gaps explicitly.
- Preserve existing samples; keep full-resolution scans, pass captures, and generated packs outside Git; record image, leaf, and printed page for every scan.
- Estimate cost and runtime before completing the batch; run Fraktur checks, inspect outliers, sample draft vs. reviewed text against page images, and regenerate TEI, ALTO, pack, and manifest.
- If rights review permits, add the edition to the catalogue with attribution, model provenance, and extent of human review.

### OCR-LLM-02 — Verify the transcription pipeline

- Check both passes on desktop and web with an authorized service key (diplomatic text, errors, progress, saved model selection, and distribution restrictions in Proofread).
- Exercise truncated/nested JSON, missing review, and long-s handling in both Dart and Python tools; compare outputs across the same 50 pages.
- Measure resumability and throughput over 265 pages before enabling parallel requests; compare Lector Q4_K vs. Q8 on a machine with headroom; evaluate Medusa separately on handwritten lines.

### On-disk profile upgrades (REL-04)

Use two clean checkouts with their dependencies installed and the same
[`reader_profile_test.dart`](../app/tool/reader_profile_test.dart) in both.
An older checkout may need a temporary copy in `app/tool/`. Use an empty
temporary directory to keep the data separate from personal profiles.

```sh
export FOLIO_PROFILE_DIR="$(mktemp -d)"
(cd "$previous/app" && FOLIO_PROFILE_STEP=seed nice -n 19 flutter test -j 1 --no-pub tool/reader_profile_test.dart)
(cd "$current/app" && FOLIO_PROFILE_STEP=reopen nice -n 19 flutter test -j 1 --no-pub tool/reader_profile_test.dart)
```

Only the seed step downloads editions. The second process compares every
passage against the first process's snapshot. Keep the temporary directory
private. The browser check in `tool/reader_upgrade.mjs` uses smaller,
synthetic texts and a persistent Chromium profile.

### Post-release web check

- After each release, confirm the deployed version, Git hash, and commit in `version.json` match the **About** page and the intended release revision.
- Check local browser installation of a publisher ZIP (cancellation, replacement protection, and store distribution rules).
