# Plan

Open tasks only. Completed items live in [HISTORY.md](HISTORY.md).

### Session handoff — 26 December 2026 (LLM OCR + Drey)

State when this session ended (verify before editing; other agents are pushing):

- `main` was `28497c26` (`Read the Greek of the Patrologia Graeca on Kaggle, Colab or a Mac` merged into main), with open PR **#78** (`codex/qualified-reader`, Arabic dictionary/context suggestions, OCR provenance and ALTO links) and active CI/publish runs. Earlier in the session the two-pass OCR work was pushed at `6215a1b1`.
- Landed on `main`:
  - Two-pass LLM OCR: Qwen3-VL-235B-A22B-Instruct page OCR, then DeepSeek V4.1 Flash 1214 page-grounded review with `reasoning_effort=none`, structured JSON, validation, and an automatic repair pass when validation fails. Core: `packages/folio_tools/lib/src/historical_ocr.dart`; transport: `TranslationService.completeVisionPrompt` in `packages/folio_tools/lib/src/services.dart`.
  - CLI: `folio transcribe … --id=<id> --engine=llm --service=<name> [--ocr-model=…] [--review-model=…]`; writes resumable diplomatic `.folio` packs/passages, including footnote note annotations. Help and cache stamping are in `packages/folio_tools/lib/src/cli.dart` and `transcribe.dart`.
  - GUI: **Settings → Two-pass LLM OCR** (`shelf.dart`, `service_settings.dart`, `settings_page.dart`) and **Proofread → What reads the scan → OCR: Qwen + DeepSeek** (`proofread_page.dart`); auto-selects the two-pass path when the configured service host is OpenRouter. New UI strings are translated in EN/DE/FR.
  - Batch tool: `tool/historical_ocr.py` (structured page JSON, raw responses, TEI, ALTO, optional `.folio` pack, concurrent workers; an automatic long-s density guard is not yet wired—see tasks below). Tests: `tool/test_historical_ocr.py`, `packages/folio_tools/test/ocr_service_test.dart`, `packages/folio_tools/test/transcribe_test.dart`, `app/test/proofread_contribute_test.dart`.
  - 50-page Drey run completed on the SSD: printed pp. **100–149** (IA leaves `n109–n158`; sampled relation leaf `n = printed + 9`). 47 pages downloaded full-resolution; the existing full-resolution p111/p121/p131 images were reused. Final run: **50/50 valid**, 50 high-confidence, 2 passes each, 231 blocks / 1,541 lines / 81,416 chars / 3,053 `ſ`, all pages ≥41 `ſ` (median 62), `.folio` pack **1,278 passages / 9,716 words**. Inputs: `/Volumes/PortableSSD/CrispFolio/sources/drey-50/` (`pages.json` + 50 JPEGs); outputs: `/Volumes/PortableSSD/CrispFolio/models/ocr/drey-50-2026-12-26/` (`pages/`, `raw/`, `tei/drey-50.tei.xml`, `alto/drey-50.alto.xml`, `packs/drey-50.folio`, `drey-50.manifest.json`). The original 3-page output remains untouched at `/Volumes/PortableSSD/CrispFolio/models/ocr/drey-transcription-2026-12-26/`.
  - The first 50-page pass exposed two real issues: 15 pages had long-s normalized to `s`/`f`, and 2 pages had truncated/missing DeepSeek review JSON. The Python parser was fixed to require a complete outer JSON object, prompts were tightened (explicit Fraktur long-s rule + compact review change cap), review validation added, and 17 affected pages rerun; p104 needed one additional retry from model variance. Final 50 pages have no low-long-s pages. Old 3-page vs new 50-page text differs only slightly: p111 identical (0.00% s-folded CER), p121 0.25%, p131 0.66%.
  - CI/queue hygiene done during the session: open PRs #74–#77 folded into main (`6215a1b1`) and stale runs `52000098984`, `51999632525`, `51999122378`, `51998937002` canceled. Later runs belong to newer work: PR #78 CI in progress, main `28497c26` CI queued, `med-priority-20261226` publish queued.
- **Deployment is behind main:** live `https://crispstrobe.github.io/CrispFolio/version.json` showed `0.2.0+2`, `gitHash: 9ff70506`, while `main` is already `28497c26`. Redeploy `gh-pages` (via `.github/workflows/release.yml` `workflow_dispatch`, `deploy_web=true`, or local `tool/build_web.sh` + deploy) after the next main update, and verify `version.json` and the About page show the new short/full hash.
- **Local worktree warning:** `/Users/christianstrobele/code/CrispFolio` is on local `main` behind `origin/main` by 2 commits with another agent’s uncommitted edits in `app/lib/data/shelf.dart`, `app/lib/pages/{collections,library,medieval_sources}_page.dart`, `app/lib/pages/reader/body.dart`, `app/lib/parts/details.dart`, `app/lib/parts/details/passage_details.dart`, `app/lib/parts/offers.dart`, `app/lib/words/{french,german}.dart`, `app/test/{corpus,quran}_test.dart`, `packages/folio_tools/lib/src/aids.dart`. Do not discard or commit those blindly; reconcile in a clean worktree or with the other agent first. All current session work is already pushed to remote `main`/`gh-pages`; no local branch is needed for it.

#### Scoped next tasks

**DREY-01 — Compare UB Tübingen’s Drey scan with the Internet Archive scan (blocked from this host)**

- UB Tübingen OpenDigi has Drey 1819, shelfmark **Gd 37**: `https://opendigi.ub.uni-tuebingen.de/opendigi/drey1819` (DigiTheo/OpenDigi; METS, IIIF manifest, JPEG/PDF links on the page; images/PD, no delivered OCR found in the earlier audit; verify per-item terms).
- The OpenDigi host **timed out** from this environment on direct HTML, PDF, JPEG and IIIF requests; retry from a normal network/another runner before concluding.
- Download the same sample pages from UB (at least printed pp. 111, 121, 131, ideally also 100, 125, 149). Compare pixel dimensions/DPI, crop/skew/contrast, gutter/blemish noise, and page mapping against IA `kurzeeinleitung00dreygoog` files on the SSD. Run the existing two-pass pipeline on the UB JPEGs (same Qwen/DeepSeek settings) and compare diplomatic text/s-folded CER/`ſ` counts/footnote structure against the IA 50-page run and the three old references.
- Acceptance: a short `docs/` or SSD report records both image properties and OCR comparison; recommend one source; if UB is clearly better, migrate the Drey map/images and document rights/provenance. Preserve the IA 50-page outputs as reference.

**DREY-02 — Complete and publish the Drey transcription (1819, PD)**

- Extend the 50-page map to all available canvases (IA item has 265 canvases; Drey 1819 has front matter and printed pp. 1–255). Verify the leaf↔printed-page mapping for front matter and every quire instead of assuming `+9` outside pp. 100–149.
- Use full-resolution page images (not `norm/`), one reusable manifest with `id`, `image`, `printed_page`, `leaf`; keep the 50 existing pages and the old 3-page directory intact. Bulk images/output stay on `/Volumes/PortableSSD/CrispFolio/`; do not commit them to Git.
- Add an automatic Fraktur long-s guard to the Dart pipeline (e.g. require/expect long-s for German Fraktur pages or flag `long_s == 0` and retry/repair) and a CLI concurrency/worker option so 265 pages finish in bounded time. Save raw pass metadata per page for audit; keep validation for complete/valid review JSON and page numbers.
- Run all remaining pages, inspect statistical outliers (chars/lines/`ſ` density/review confidence/diff size), manually sample pages across quires, and regenerate TEI/ALTO/`.folio` + manifest. The existing 50-page run costs about minutes with 6 Python workers; budget/runtime for 265 pages should be measured before starting.
- After quality review, package Drey as a PD CrispFolio corpus pack/collection entry (with source, licence and provenance metadata) and add it to the catalogue/publication workflow only if the rights audit permits. Keep the LLM output documented as machine transcription with no human review; do not claim perfection.

**OCR-LLM-02 — Harden CLI and GUI integration**

- Run a live GUI smoke test on desktop (and web if configured) with an OpenRouter key: attach a scan in Proofread → run **OCR: Qwen + DeepSeek** → verify inserted diplomatic body text, error notices, progress, persistence of model fields, and store/full build behaviour. Core/unit tests cover the HTTP shape and proofread menu (`6` proofread tests), but no live GUI OCR run was performed.
- Improve the Dart prompt/validation parity with the improved Python tool: `tool/historical_ocr.py` now has the stronger long-s instruction, compact change list, brace-safe JSON extraction, and review-missing validation; mirror any remaining differences in `historical_ocr.dart` and add a test for truncated/nested JSON and missing review (Dart already has review validation and a repair pass; verify with a real 50-page sample).
- Measure throughput and failure recovery for a 265-page batch: current CLI `transcribe` processes folios serially; Python batch uses `--workers`; decide whether to add worker concurrency to the Dart CLI or keep Python as the batch tool. Ensure retries/re-runs are cheap because model variance can change long-s handling (p104 needed one retry).

**CI-QUEUE-02 — Keep the shared runner queue clear and deployment current**

- Check open PR **#78** (`codex/qualified-reader`) when green; fold it into `main` if appropriate and close it rather than running redundant PR + main pipelines. Cancel any superseded/stale queued runs for merged/closed branches; leave genuinely active publication jobs alone unless clearly obsolete. Keep one runner per CI run (`ci.yml` already uses one `Packages` job plus skipped `App`).
- Check `med-priority-20261226` publication run (`52001800637`) and `med-priority-20261226` branch state; complete/cancel if stale.
- After `main` settles, rebuild/deploy `gh-pages` from the latest `main` and verify `version.json` (`version`, `gitHash`, `commit`) and About page. Current live deployment is behind (`9ff70506` vs main `28497c26`).

**Older open work still relevant to OCR (not blocking Drey 50-page result)**

- Lector-4B-v2 full-page inference had no completed quality verdict on the 16 GB M1 (Q8 timed out; try Q4_K or another host/less load); SHA-256 readback of local 4B Q8 was not completed (size matched `cstr`).
- Medusa-0.4B was not evaluated (no weights downloaded; designed for handwritten lines, not printed pages).
- Earlier broader pending plan items remain in the sections below: Cusanus/Baumgarten/Drey open transcriptions (item 15), Lector aliases packaged verification (item 27), further German Aristotle translations, paragraph-level Bekker projections, Schleiermacher Republic OCR, Morpheus/greCy/Persian/Syriac/Coptic analyzers, ghazali/rights-blocked sources, and BKV permission-limited sources.

### AR-VOC — Classical Arabic vocalized sources

See [ARABIC_VOCALIZED.md](ARABIC_VOCALIZED.md) for all eight acquisition lanes, rights gates, and historical prose targets. First: pinned ClArTTS text and the seven Arabic Hadith API witnesses, published in one leased HF commit. Then register the verified immutable HF paths in the app and consumers. Continue with independently cleared historical editions and transcription, not automatically generated vowel labels. Keep publication to one runner.

### GRC-OCR — Greek of the Patrologia Graeca from the pictures

See [GREEK_OCR.md](GREEK_OCR.md): how to run, how to put together, what to check. No paid computing.

- **GRC-OCR-1**. Run `--check` on Kaggle, Colab and the Mac (M1, 16 GB) and write down speed and wrong letters. Nobody has run the ways for
  graphics cards yet.
- **GRC-OCR-2**. Read the 40 volumes in `tool/greek/volumes.json`: 1.28 million lines, longest first. The cloud session of
  `claude/sweet-newton-v8q165` reads the shortest ones meanwhile, as long as its machine lives.
- **GRC-OCR-3**. Make the packs `migne-graeca.<volume>.grc` and check each.
- **GRC-OCR-4**. After the owner's yes: upload, catalogue, notes and SOURCES.md, deploy.

### Next verification

- **DID-05A–C**. Review the [nine lost Latin ties](HEXAMETER.md#competing-readings-and-quotation-checks)
  for independent quantity evidence. Test real quotations with source
  boundaries before considering any passage filter in the reader.
  Keep both experimental rankings off by default.

- **Hebrew readings**. Compare Kaufmann and default rules on a separate
  pointed edition, reporting disagreement on quotations and abbreviations
  separately. Keep the profile opt-in for other rabbinic works.

- **Corpus browser**. Review authors with shared short names against their catalogue
  identifiers before adding further aliases. Verify offline retry and switching editions
  on a physical tablet.
- **CI**. Compare the times on the shared runners with those before `tool/side_by_side.sh`,
  `tool/browser_tests.py` and `tool/ci_checked.py`. Keep the required checks on one runner.
- **DID-05**. Check [saved pause positions](HEXAMETER.md#reading-a-saved-pause)
  and alternate scans on a tablet with enlarged text. Review the
  [12 remaining prose matches with *eum*](HEXAMETER.md#reading-the-latin-benchmarks)
  and compare any changes on a separate Latin verse author. Keep both
  readings of *Troia* available for review at Aeneid 1.249. Seek more
  independently marked Greek pauses beyond the seven printed examples.

### Taken on next

26 December 2026. Others please choose something else.

Branch `claude/youthful-cerf-0louc6`, the one corpus of author, work, language, source and edition:

- **Whose words these are**, elsewhere: the layer `speaker` is there for the catenae, the Anthology, plays, dialogues
  and Athenaeus. Of his quotations, 15 of 100 have no author yet, nor have those in prose within his sentences. Gellius and
  Macrobius quote as he does. The Plato Reader's and GLAUx's dialogues have the speakers as text or not at all.
- **What came in lately** is compared with what was there: MGH, the Arabic and Latin Corpus, OpenITI, the prints of the
  Badische Landesbibliothek. Each new collection needs the same look: authors under two names, and works that are here already.
  In four volumes of charters of the MGH, a bracket after a word is what openMGH left of the signs of notes, `a)`.
- **Abbreviations in early prints** are written out by hand so far, text by text, in the app or with `folio expand`. The prints from Reichenau
  should be offered as finished packs with it, as the Cusanus is.

Branch `claude/amazing-darwin-j4gmep`, points for Hebrew and Arabic (item 22):

- **FD-30**: the model for rabbinic Hebrew is now as good as `marks-older-hebrew` for the Bible, too (77.0 against
  76.7 % of five books, after the rest of `wlc` and `mishnah`). Decide whether one of them is enough.
- **FD-32**: a better model for rabbinic Hebrew. Of the wrong words, 55 % need a better choice between known forms, and to weigh
  what is there already differently [does not help](DESIGN.md). The model reads 76 % of the seven samples right, the
  rules 81 %. Train it on all pointed works of Project Ben-Yehuda (DIA-06 in CrispEmbed), without those samples.
- **More Hebrew from Sefaria**: unpointed, but free are Rashi and the Tosafists on the Talmud, Mishneh Torah and Midrash Rabbah.
  Check the licence of each file. `sefaria-vocalized` has eight single books of commentaries that are now in
  `bible-commentaries` as a whole; its owner may want to drop them.
- **Medieval Hebrew poets**: the dump of Project Ben-Yehuda has 10,687 more works by authors who died by 1925, among them
  Shmuel ha-Nagid, Ibn Gabirol, Judah Halevi and the Ibn Ezras. Most are single poems after modern scholarly editions. Join
  them to one text for each author, after checking the rights of the editions.

Branch `claude/inspiring-keller-2jkkp9`:

- Item 11: further Latin from Wikisource after Migne. Next: compare the *Glossa ordinaria* there (volumes 113 and 114, under the name of Anselm of Laon,
  5.7 MB) with the notes of our Vulgate, which are the same work, and take it as a text of its own if it has more. Then the letters of the popes from Zacharias to Clement III (volumes 89 to 204; Nicholas I,
  John VIII, Gregory VII, Urban II, Paschal II, Eugene III, Adrian IV), Innocent III (*De contemptu mundi*, *De missarum mysteriis*, *De quadripartita
  specie nuptiarum*, on the penitential psalms, the register on the empire), Eckbert of Schönau against the Cathars, Bernard of Cluny and Simon Aurea Capra. Most
  are later than the collection of Carolingian writers says, so they need one of their own. Then the councils of Spain and the *Missale mixtum*.
  Up to volume 80 or so, Open Greek and Latin (`opp-lat1`) has Migne already. Most writers of the 11th and 12th centuries
  (Peter Damian, Rupert of Deutz, Honorius, Hildegard, John of Salisbury, William of Saint-Thierry) are not on Wikisource and need another source, whose terms must be looked at first.

### Backlog

1. **TUSTEP**: check Greek, Hebrew, Arabic, Coptic and Syriac against real files;
   so far only Latin, German, French and Greek were seen in use. The same for footnotes, which
   are read as the manual describes them.
2. **App releases**: `.github/workflows/release.yml` builds the web app, the CLI and the apps on
   `v*` tags. The rule for licences: normal builds and deployments offer texts and models under
   CC BY-SA and CC BY-NC-SA too. Only the builds for Apple's App Store (iOS and macOS,
   `--dart-define=FOLIO_STORE_BUILD=true`) leave them out (`Shelf.canHold` and the filters of
   catalogue and collections). An option, not decided: let readers of the App Store edition
   download these, too, from `cstr/crispfolio-sources`, if they ask for it in the settings.
   Still open: code-signing certificates, real-device testing on iOS/Android/macOS/Windows, and
   store metadata/submissions.
3. **Big downloads on phones**: try `wlc` on real phones. It comes as a finished pack of 17 MB now;
   a browser on a computer needs 3 seconds and 220 MB of memory for it.
6. **Translations**: run `packages/folio_tools/tool/compare_translations.dart` to compare live
   services and models on texts with a printed translation, with the checks for doubts and chrF as
   measure.
7. **Search by meaning**: finished directions for more Bibles than the 18 there are. They have
   room now: `tool/publish_assets.py` puts them into `cstr/crispfolio-sources`.
8. **Native engines in the app**: build for iOS on a Mac (`native/build.sh ios`) and try it; Windows and
   macOS too. Faster arithmetic on newer ARM processors.
   In browsers: try relaxed SIMD on ARM, WebGPU, and larger models than 200 MB.
11. **Collections**: upload the 30 packs of `patrologia-graeca` with the columns of Migne, which `tool/corrected.dart` makes, and
   offer them (`claude/sweet-newton-v8q165`; waits for the owner's yes).
   Taken next, in this order:
   - **LAT-3 · Further Latin authors**, as below.
   Further authors from Latin Wikisource by `importMigne`, as the fathers and the Carolingian writers are
   now (docs/SOURCES.md): those most worth having are here since 26 December 2026. Each work needs a look at its division and at whether its Latin is sound
   (`tool/migne_carolingian.json`). Its pack goes to `cstr/crispfolio-sources`.
15. **More authors**: Cusanus, Baumgarten and Drey. Cusanus’s Paris 1514 *Opera* is now
   in `public-domain` and `cstr/crispfolio-sources` (OCR of the
   McGill copy, volumes 1 and 3, misread words corrected and clear abbreviations written out by a program). Volume 2 is missing: of its second part (letters, mathematics)
   there is a scan in Seville (Archive.org `ARes38417`) whose text recognition is too poor, so its pictures have to be read anew;
   for the *Excitationes* we need a scan. Further Cusanus editions and Baumgarten and Drey need open transcriptions,
   and for Baumgarten and Drey we have found only scans. The `scta` collection now
   offers the 210 works with text that the LombardPress Reader marks download:true (Summa
   Halensis held back pending its CC BY-NC-ND 3.0 notice). The `bonaventure`
   and `public-domain` collections use the audited files in
   `cstr/crispfolio-sources`; clearance is in `tool/hf_clearance.json`.
   Full Migne coverage is now in the catalogue: `patrologia-latina-migne`
   (all 221 volumes, public-domain Internet Archive OCR with misread words corrected) and
   `patrologia-graeca-migne` (all 161 volumes, clement315 CC BY 4.0 Greek
   where available and public-domain OCR for the rest). Vetera Novis adds
   `vetera-novis` (238 complete PD/CC0/CC-BY works, mirrored to HF) and
   `vetera-novis-sa` (80 CC BY-SA works, non-store); permission-only and
   incomplete works remain on the site only. Next: add held-back items once
   their rights are settled, extract BKV’s large Summa versions, and clean OCR
   texts before prebuilt packs. To be decided: whether Vetera Novis texts that follow recent
   critical editions (Dodds’ Proclus, Gauthier’s Aquinas, the Grottaferrata Lombard, Staats’ Great
   Letter, d’Alverny’s sermon) may stay. The site calls them CC0 or CC BY, but by our own rule in
   `tool/hf_clearance.json` (life + 70 years) they would not be cleared.
   `tool/aggregate_hf.py` and `tool/mirror_vetera_novis.py` now follow the catalog paths and
   leave root catalog files to `tool/build_hf_catalog.py`; the app still uses fixed commits in
   its addresses, and could later read `catalog/variants.jsonl` instead. Added unvocalized
   collections `byzantine-nt` (27), `greek-nt-editions` (135), `ben-yehuda` (715), `tosefta`
   (33), `sefaria-classics` (10), `midrash` (21), `minor-tractates` (13) and the download-only
   `hadith` collection (9 unvocalized Arabic books, ODbL 1.0; non-store). Font problems on the
   Greek/Hebrew corpora are recorded in `CrispStrobe/crisp-diacritics/PLAN.md`. No ghazali.org
   text is mirrored: the site asserts copyright and forbids redistribution; its works would need
   a separate openly licensed source. Next: add vocalized hadith or OpenITI alternatives if an
   open licence is found, and more Sefaria texts as needed.
17. **Word analysis & morphology (permissive licences)**:
    - **Latin (`la`)**: `LatinCy` `sm` (19 MB), `md` (70 MB), and `lg` (283 MB) are all MIT and
      store-safe; next: convert `la_core_web_trf` (MIT transformer) via `tool/grecy_transformer.py`
      for full transformer accuracy in the store-safe edition.
    - **Ancient Greek (`grc`)**: `odyCy grc_odycy_joint_sm` (20 MB, MIT, store-safe) is live;
      `chcaa/grc_odycy_joint_trf` (474 MB, MIT) is verified on HF and next to convert for
      store-safe Greek transformer morphology/syntax; `greCy` (`CC-BY-NC-SA-4.0`) stays in the full
      edition.
    - **Hebrew (`hbo` / `he`)**: `MACULA Hebrew` (CC BY 4.0, complete Bible morph+syntax),
      `DictaBERT-tiny-joint` (185 MB, CC BY 4.0), and `DictaBERT-joint` (710 MB, 12-layer BERT,
      CC BY 4.0) are all store-safe.
    - **Arabic (`ar`)**: the Dart fallback provides provisional segmentation and roots.
      `packages/folio_tools/tool/arabic_camel.dart` also prepares sentence-ranked
      CAMeL Morph candidates offline with CrispOffice’s database and context model.
      For classical prose, evaluate
      [CAMeLBERT-CA](https://huggingface.co/CAMeL-Lab/bert-base-arabic-camelbert-ca)
      (Apache-2.0) as the encoder of a candidate ranker that can score clitics,
      lemma and inflection separately. Compare against the current context model
      on manually checked prose before changing the reader’s ranking. Use
      [CA-POS-MSA](https://huggingface.co/CAMeL-Lab/bert-base-arabic-camelbert-ca-pos-msa)
      as a part-of-speech baseline. On the opening of *al-Munqidh*, it tagged
      `النبوة` as a noun, which all six stored analyses already agreed on.
      Its `prep` tag for `من` was absent from the stored candidate tags, so any
      POS score should be soft evidence. In a tokenizer probe, the three marked
      case forms of `النبوة` all became unknown tokens, while the unmarked form
      had one vocabulary entry. Feed the encoder unvocalized context and retain
      the vowel signs and clitic boundaries in the candidate features.
      The [classical ranking pilot](../tool/arabic_camelbert/README.md) includes
      a blind-annotated Ibn Ṭufayl transfer set. On the tested passages, retaining
      the full candidate lists helped coverage more than adding the encoder
      helped first-choice accuracy. The pilot runs offline.
      Qurʾanic morphology remains a separate import under compatible source terms.
    - **Still open**: Persian, Syriac, and Coptic neural analysers under permissive licences.
18. **LOGION / greCy model licence**: resolved in December 2026 for our use: greCy code is MIT but the
    treebank-trained models are CC BY-NC-SA 4.0 (NER CC BY-SA 4.0), so we label and filter them as
    non-store downloads. The LOGION pre-training weights still have no separate licence statement;
    only relevant if we later want a permissively licensed Greek transformer (retrain or ask).
19. **Greek corpora** (sizes checked December 2026):
    - Open Greek Corpus (81.9M tokens): the licences of the layers are not cleared, so it waits.
20. **Models for Greek and Latin** (each needs converting to our engine and
    checking against test texts): Logion BERT (MIT), SPhilBERTa, GreTa, SHLM-GRC-EN
    and Stanford Stanza GRC (Apache-2.0), the Dilemma lemmatizer (MIT, 4.2M
    parameters, ONNX) and Morpheus/ikelos (MPL-2.0).
    - **Names in Arabic, Hebrew and Latin without capitals**: `NameTagger` reads any RoBERTa
      or XLM-RoBERTa model that names classes. Look for one with an open licence.
    - **Greek with Portuguese**: `UGARIT/grc-por-alignment-v3` is trained for this pair,
      but states no licence. Ask its authors.
    - **Links for modern languages**: awesome-align (mBERT) was about as good as our own
      method for German and English. It could help short texts, which teach little.
    - **Links for Hebrew**: Ugarit's model, given the text without points, could fill gaps
      (Ruth: 8.8 to 7.3 %). A model trained on the links of github.com/Clear-Bible/Alignments
      would have to beat 8 to 9 %, for whole books that it has not seen.
21. **Greek morphology engines** (licences checked December 2026). MPL-2.0 is allowed, so
    we can port Morpheus later without writing Ancient Greek analysis from scratch:
    - perseids-tools/morpheus (C) and jmyerston/ikelos (pure Python, with the Greek stem
      library) are MPL-2.0: the preferred routes for a Dart port of `cruncher` and ikelos.
    - PerseusDL/morpheus is CC BY-SA 3.0 US (non-store); defense-humanites/libmorpheus
      mixes MPL-2.0 with AGPL-3.0-or-later parts and is avoided; Diogenes is GPLv3;
      Eulexis is CC BY-NC 4.0.
    - greek-accentuation, greek-inflection and greek-inflexion-eee (MIT): accent,
      syllable and paradigm work, useful beside a parser.
    The greCy way is worth copying: predict the grammatical features, then choose
    the Morpheus analysis that fits them. CrispFolio already runs greCy's converted
    taggers, morphologizers, parsers and lookup lemmatizers (CC BY-NC-SA 4.0, non-store);
    greCy 3.8.2's Morpheus lemmatizer, large `_lg` models and `grc_perseus_sm` are not ported.
22. **Diacritics** for Hebrew, Arabic and Greek texts written without them. The marks are added to
    letters that stay as they are, and each says where it comes from. Models and measurements are in
    [CrispEmbed](https://github.com/CrispStrobe/CrispEmbed/blob/main/docs/diacritics.md) (lanes
    `DIA-01` to `DIA-10` there). One lane at a time, each a branch of its own:
    - **FD-3 and FD-6, with models**: done, but not tried on a real phone yet.
23. **Scholarly parity (Tufts Perseus, The Plato Reader, SWORD, Quran & Bible Workshops)**:
    - **Done**: canonical `Author → Work → Language → Source → Variant` hierarchy (`work_identity.dart`,
      one model for library, catalogue, collections and facsimiles, `Corpus.of`), same-work
      parallel candidate filtering in `ReaderController`), multi-column comparison & `/read/a,b,c/REF`
      deep links for all parallel works (Bibles, Plato Burnet + Loeb + Jowett + 31 Schleiermacher
      works, Aristotle, Quran, etc.), complete Perseus LSJ (`lsj-full`) and Lewis & Short
      (`lewis-short`) with clickable citations, Perseus/BibleWorks-style `WordStudy` & `WordUsage`
      (`studyWord`, `folio study` / MCP `word_study`, `DetailView`), multi-dictionary lookup +
      independent morphology aid offers (fixing the Wiktionary-hides-morphology bug), live offline
      Arabic morphology & root search, selectable word aligners (`Choose word aligner…`) with
      `tool/benchmark_aligners.dart` (Precision/Recall/F1/AER per language pair), on-device WMT21 &
      M2M-100 translation with backend picker, in-app deterministic diplomatic → edition expander,
      `PhraseStatistics.of`, `LexiconPage`, and CLI/MCP `phrases`/`lexicon`.
    - **Still open**:
      - **Word alignment for `ar ↔ de` / `he ↔ de` / modern pairs**: convert & benchmark multilingual
        neural aligners (`awesome-align` Apache-2.0 / `multilingual-e5` SimAlign MIT) per language
        pair (`grc-en`, `grc-de`, `la-de`, `ar-de`, `ar-en`, `hbo-de`) against gold alignments.
      - **Permissive transformer morphology & paradigms**: convert `grc_odycy_joint_trf` (MIT,
        store-safe) and `la_core_web_trf` (MIT, store-safe), plus Morpheus/greCy 3.8.2 lemmatisation.
        Paradigms show the forms that a text has; tables with all forms that a word could have
        would need such an engine.
      - **Quran Workshop**: word-by-word Quranic root/lemma
        concordance, and permissive tafsir editions.
24. **Aristotle in Greek, English and German**: the `aristotle` collection mirrors 47 Greek works from The Aristotle Reader (CC0), English facing translations for all 47 works (public domain, Perseus CC BY-SA 4.0, or the Reader's column-aligned public-domain secondaries Owen and Wallace), and three German Project Gutenberg translations (Rolfes, Gudemann), aligned per Bekker column with line-milestone annotations. Still open: more German translations (IA OCR and further PD editions), paragraph-level English/German projections inside columns, and citations for the remaining minor works.
25. **Classical reading tools** from the [Didaskalia directory](https://didaskalia.app/tools/).
    Use these as design references. Keep processing local and check code, data and model
    licences independently before importing anything.
    - **DID-01 · Parallel search**. Implemented and [benchmarked](READING_BENCHMARKS.md).
      Repeated Latin introductions now leave room for other matches.
      Synonyms without a lexical anchor remain outside this search.
    - **DID-02 · Word details**. Usage runs on demand. [Reader checks](READING_BENCHMARKS.md#reader-checks)
      cover large text and tablet layouts. Physical tablet timing and layout
      verification remain open.
    - **DID-03 · Cited passages** and **DID-04 · EpiDoc**. Implemented with
      reader and round-trip tests. See [history](HISTORY.md).
    - **DID-05 · Metre**. The reader marks suggested pauses and offers
      alternatives. [Plato and printed pause checks](HEXAMETER.md#plato-and-printed-pauses)
      supplement the Homeric and Latin benchmarks. Greek remains experimental.

26. **Medieval primary-source digitisation, incunabula and unedited theology** — see
    [MEDIEVAL_SOURCES.md](MEDIEVAL_SOURCES.md) for the dated licence/data audit,
    GW/ISTC/VD16 discovery versus actual scan rights, witness inventory, and scoped MED-01–12
    tasks. Prioritise manuscripts and early prints of Sentences commentaries, quaestiones,
    summae, tractatus, mystical theology and sermons; build an independently verified
    Eckhart/Cusanus source-network including Aldobrandinus de Tuscanella and Cusa's annotated
    library. Begin with per-layer rights validation and MDZ rights-cleared IIIF pilots,
    then the Sentences and Aldobrandinus witness pilots. Distinguish modern-edition gaps
    from inaccessible editions, and bibliographic record counts from digitised/transcribed
    witness counts. No bulk import of restricted or unverified catalogues or scans; preserve
    existing separately controlled optional-collection and store-build policies.
    - **Implemented so far:** [MEDIEVAL_ACQUISITION.md](MEDIEVAL_ACQUISITION.md).
      - **MED-17–23:** [HQ medieval e-text acquisition](MEDIEVAL_ETEXTS.md): openMGH, Salamanca, SIEPM and AHDLMA; edition-level evidence, pinned TEI and one HF publishing job.
      - **MED-01–04** core data models & adapters are implemented: fail-closed per-layer rights
        registry (`folio_core/src/rights.dart`, hardened `Licence.storeSafe`), BSB/SBB/UB Frankfurt
        IIIF v2/v3 adapters & conditional HTTP retrieval (`iiif.dart`, `medieval_providers.dart`,
        `iiif_fetch.dart`), incunabula/early-print GW/ISTC/VD16/VD17/VD18/BSB-Ink/USTC link-outs
        and multi-copy crosswalks (`incunabula.dart`), work/authority registry with fail-closed
        snapshot import and ambiguous auto-merge rejection (`authorities.dart`), plus PR #18's
        rights-gated remote facsimile browser (`medieval_sources_page.dart`, 29 curated records,
        12 cleared / 1,620 canvases) and bounded local downloader (`tool/medieval_acquire.py`).
      - **MED-07/08, MED-09, MED-10, MED-11, MED-12** core modules & UI wiring are implemented:
        Eckhart & Cusanus source-network citation graph (`folio_core/src/source_graph.dart`),
        diplomatic manuscript TEI P5 `<facsimile>`/`<pb>`/`<cb>`/`<note>`/`<choice>` import &
        `tei-ms` export (`folio_import/src/tei.dart`, `folio_tools/src/export/tei.dart`),
        edition-gap & digitisation coverage dashboard (`folio_core/src/edition_gap.dart`, wired into
        `MedievalSourcesPage`), early-print/manuscript held-out CER/WER benchmark harness with
        model/rights provenance (`folio_core/src/ocr_quality.dart`), and reproducible permissive
        source-pack release manifest builder (`folio_core/src/source_pack.dart`); pinned `CrispEmbed`
        commit bumped to `c82798a5`.
      - **MED-05/06 acquisition** — [witness and publication log](MEDIEVAL_TEXTS.md).
        [Munich manuscript audit](MED_MUNICH.md) records the inspected openings, scan
        landmarks and gaps in identification. All four codices (1,344 scans) and 34 fragment
        JPEGs have a [pinned inventory](../tool/medieval_hf_inventory.json). Clm 26897
        has verified anchors for the question and Berthold citation on scans 92–93.
        The Leuven leaf covers Francis of Marchia I, qq. 53–54. Next, collate the
        transition against the published question list and identify the Ghent leaves
        against Bonaventure before attaching them to a particular book.
        Compare Berthold 8D with the Regensburg discussion and the evidence
        for Cusa’s knowledge of the work. Keep the two transmission paths distinct.
        The reader opens Clm 13501 at scan 28 and Ansbach
        Ms. lat. 62 at scan 7. Collate the anonymous incipit and explicit, identify the
        questions and check modern edition coverage before claiming an unedited work.
        Compare Cod. Cus. 96 f. 105rb against Albert's Dionysian tradition.
      - **MED-13/14**: Author browsing and library search keep languages above sources.
        The source shortcut remains available. The historical prints collection uses 60 OCR
        files at HF revision `66d7ade7dfa9a2a1c9a4dc119eae75a3b9d42579`. Three reviewed Latin
        Dionysius TEI variants share the Greek works. Run `python tool/mirror_medieval_latin.py
        --output <dataset>` before rebuilding the HF catalogue. All three Latin files passed HF read-back.
      - **MED-15/16** in progress. [Albert XIII and XIV](MED_ALBERT.md) have separate readings with
        63 outline entries and 17 reversible heading corrections. Book I of the Sentences
        has 46 checked openings and two entries after gaps. Verify the other
        volumes against scans and resolve attribution before promoting sections to works.
      - **Still open:**
        - **MED-05/06**: expand bulk rights-cleared witness acquisition outside Git from the
          [acquisition inventory](MEDIEVAL_ACQUISITION.md), recording licence and stable address for
          each scan, and confirm outstanding terms with GW, ISTC and CHeST.
        - **MED-11**: run the existing CER/WER harness against held-out real manuscript/early-print
          transcriptions and publish script-specific scores with model and rights provenance.

27. **OCR Correction Mode, Contributions & Optional `crispstro.be` Companion Server**:
    - **Done (Phase 1 — client-side, on-device CrispEmbed/CrispASR & BYOK)**:
      - **On-device OCR via CrispEmbed (`NativeHtrEngine`)**: wired `supportsLocalOcr` & `ocrImage`
        through `ModelStore` (`build_io.dart` / `build_web.dart`), `Shelf`, `SettingsPage`
        (`htrSegmenterPath`, `htrRecognizerPath`, `htrKind`: `auto` / `ppocrv6` / `trocr` /
        `qwen35`), and `ProofreadPage` (automatic per-line `recognizeLines` when folio line boxes
        exist, full-page Kraken BLLA `transcribeImage` otherwise).
      - **On-device translation via CrispASR**: already wired via `native/crispasr/translate.cpp`
        (`m2m100` for WMT21 / M2M-100 / OPUS-MT; `madlad` for MADLAD-400-3B-MT) + pure-Dart browser
        fallback.
      - **Multi-provider BYOK Vision OCR (`ocr_service.dart`)**: `ocrWithByokService` supports
        OpenAI / Gemini / Ollama / Mistral / OpenRouter (`/chat/completions` `image_url`) AND
        Anthropic Claude (`/messages` `image` base64 block) with automatic PNG/JPEG/WebP MIME
        detection, plus `ocrWithServer` for custom endpoints.
      - **CrispSorter-inspired proofreading (`proofread.dart` + `ProofreadPage`)**: Wikisource
        4-state status (`unproofread` / `problematic` / `proofread` / `validated`), raw OCR
        snapshot preservation (`ocr` annotations), line/page bbox remapping, word-level
        `proofreadDiff`, 1-click mechanical fixes (`applyQuickOcrFixes`), **bulk Find & Replace
        with preview & protected-term / proofread-passage guards** (`previewBulkCorrection` /
        `applyBulkCorrection`), and **confusion-pair fuzzy suggestions** (`suggestOcrCorrections`).
      - **Licence-checked contributions (`contribution.dart` + `ContributePage`)**: canonical
        `authors/<author>/works/<work>/...` TEI + `.folio` + SHA-256 `manifest.json`
        `.crisp-contrib.zip` archives and direct `POST` upload to configurable `hubEndpoint`.
    - **Done (Phase 2a — hardened `crispstro.be` companion server, PR #18 integration & client wiring)**:
      - Merged PR #18 (`medieval-facsimiles-med-01-06`: rights-gated medieval acquisition & facsimile
        browser) with complete DE/FR i18n and formatting cleanups.
      - Scaffolded hardened CPU-only `server/` companion service for `crispstro.be` (`server/app.py`,
        `Dockerfile`, `docker-compose.yml`, `Caddyfile`, `README.md`, `server/test_server.py`, wired
        into `.github/workflows/ci.yml`): HMAC-SHA256 sessions (GitHub/ORCID OAuth + admin token),
        SSRF-hardened allow-listed `/api/iiif-proxy` (DNS/private-IP blocklist, redirects blocked,
        MIME/size caps, disk cache, IP rate limit), authenticated `POST /api/contributions` (zip-bomb,
        path traversal, DTD/XXE, SHA-256, SPDX open-licence, daily & pending quotas), collaborative
        `GET/PUT /api/books/<id>/pages/<n>` (`ETag`/`If-Match`, 30-min lock TTL, two-scholar
        validation enforcement), and authenticated CPU Tesseract `POST /api/ocr`.
      - Wired `iiifProxyEndpoint` in `Shelf`, `SettingsPage`, and `ProofreadPage` plus live
        confusion-pair OCR spellcheck chips (`suggestOcrCorrections`) directly in `ProofreadPage`.
      - **Curated permissive OCR/HTR model integration (`lector-4b-v2`, `lector-2b-v1`, `Qari-OCR`,
        Tesseract `frk`/`GT4HistOCR` Fraktur)** — see [LECTOR_CRISPEMBED.md](LECTOR_CRISPEMBED.md):
        added `importLector` + `unloopLectorOutput` (`folio_import/lib/src/lector.dart`, wired into
        `importText`/`guessFormat`), extended `HtrRecognizerKind` (`qwen2vl`, `tesseract`,
        `lighton4b`, `lector2b`) + `knownOcrModels` catalog with pinned HF revisions & SHA-256
        metadata (`htr.dart`), exported `qwen2vl_ocr_*` and `tesseract_lstm_*` in
        `native/crispembed.cmake`, added full-page VLM support (zero segmenter required) + verbatim
        Lector prompts in `NativeHtrEngine` / `build_io.dart` / `ProofreadPage` / `SettingsPage`,
        and added `frk` Fraktur to `server/app.py` & `server/Dockerfile`.
    - **Still open (Phase 2b)**. Qualify the [six Lector aliases](LECTOR.md) on packaged targets
      with fresh caches and offline reuse using the [CrispEmbed downloader fix](https://github.com/CrispStrobe/CrispEmbed/commit/3ab2ee0e7564c458fb1b38dcf171792e8b579608).
      Keep the gates and check native builds for each target. Deploy `server/` to `crispstro.be` with
      OAuth callback routes, add downloadable GGUF OCR model catalog entries (like CrispSorter's
      `modelGate`), optional lazy `tesseract.js` WebWorker fallback on Web, 1:1 cropped active-line
      loupe strip in `FolioScanView`, and a frozen historical-scan CER qualification panel (`latin`,
      `grc`, `fraktur`, `hbo`, `ar`).
