# From facsimiles to comparable witnesses in CrispFolio

## Read and edit the published witnesses

The Latin *Dux neutrorum* witness packs use CrispFolio’s standard download catalogue. The release includes the full 1520 print drafts and the completed medieval manuscript drafts. The reader keeps separate shelfmarks, folio references and source links. These are OCR drafts. The separately downloadable I.30 §2 sample contains an image-checked apparatus on one locus.

- [Bamberg 1520 reader](https://crispstrobe.github.io/CrispFolio/#/read/maimonides-dux-1520-bamberg)
- [Bamberg and Munich copies of the 1520 print](https://crispstrobe.github.io/CrispFolio/#/read/maimonides-dux-1520-bamberg,maimonides-dux-1520-munich)
- [Reviewed I.30 §2 apparatus](https://crispstrobe.github.io/CrispFolio/#/read/maimonides-dux-i30-reviewed-apparatus)
- [Hugging Face catalogue and downloads](https://huggingface.co/datasets/cstr/crispfolio-sources) · [Release and checksum record](../tool/dux_witnesses_published.json)

Search for **Dux neutrorum** or **Moses Maimonides** in **Texts** to install a copy in the open web or desktop build. In **Collate → Multi-witness**, choose the copies and their corresponding ranges. Use **Add apparatus entry** in the study pane to record commentary or a reading, and **Export** for diplomatic TEI or a critical edition. **Statistics** and **Concordance** work on the installed text. Features that require morphology or dependency annotations use those layers when available.

```sh
folio get maimonides-dux-1520-bamberg maimonides-dux-1520-munich maimonides-dux-i30-reviewed-apparatus
folio dossier --text=maimonides-dux-1520-bamberg
folio textometry maimonides-dux-1520-bamberg
folio collate-multi maimonides-dux-1520-bamberg,maimonides-dux-1520-munich --refs=15,17 --format=tei
folio export maimonides-dux-1520-bamberg --format=tei-ms --out=bamberg.tei.xml
folio publish maimonides-dux-i30-reviewed-apparatus --format=web-edition > i30.html
```

The dataset carries the compressed e-texts and a small canvas inventory, with the original institutions hosting the facsimiles. The inventory includes blank or non-text scans without a reader passage. The credit and terms are recorded separately for each witness. The four 1520 copies carry the source non-commercial terms in the catalogue. The Graz pack is CrispFolio’s transcription of the medieval text. The linked Graz images retain their undetermined image rights. [MDZ reuse and credit](https://digitale-sammlungen.de/de/download-moeglichkeiten) · [Gallica terms](https://gallica.bnf.fr/accueil/fr/html/conditions-dutilisation-de-gallica) · [NuBIS terms](https://nubis.bis-sorbonne.fr/conditions-d-utilisation/)

## What works today

| Step | CLI and MCP | GUI |
| --- | --- | --- |
| OCR or HTR | `folio transcribe` runs the CrispEmbed or LLM backends. `folio witness-ocr` executes a pinned plan with a configured worker or relay. The included worker supports MDZ print OCR, Kraken manuscript HTR and Gallica provider ALTO. | Batch OCR shares the existing Qwen/DeepSeek runner and accepts the same witness job. Opening a plan runs the configured desktop worker after confirmation. A completed result can also be opened on mobile or web. |
| Review and import | `folio import` accepts `.witness-ocr.json` results, ALTO, PAGE XML, TEI and `.folio`. Sealed results check XML digests and complete coverage of the planned selection. | File import reads the same formats. Proofreading and diplomatic TEI export preserve the image, coordinates, scan and any verified printed folio. |
| Compare and cite | `folio collate` accepts independent witness references. `folio collate-multi` accepts `--refs` for corresponding passages, with TEI parallel-segmentation, GraphML and CSV output. CAT-05 keeps verified print locators distinct from scans. | Collate offers **Multi-witness** with stable copy IDs, independent witness ranges and automatic pairing on verified printed folios. |

The [Dux pilot](DUX_1520_OCR.md) uses MDZ hOCR with a Tesseract fallback and Kraken PP-OCRv6. Adaptive mode looks for persistent gutters and flags gaps or missing line crops. The exporter writes PAGE XML with explicit region order and rectangular line geometry for editing. Kraken manuscript jobs retain real baselines and can read a reviewed PAGE layout from the job cache. The existing Qwen3-VL and DeepSeek workflow can generate additional review candidates from approved crops. `htr_review_assist.py` accepts Latin, Ancient Greek, Arabic and Hebrew development campaigns. Use `--max-lines` to cap requests and `--image-only` for a pass without OCR hints. Keep the two modes in separate output directories.

A six-line check on Munich Clm 7936b scan 5 gave six uncertain readings in each of three DeepSeek passes. The hinted pass echoed all six starting readings. The image-only passes also marked all six lines unclear at both 1,500 and 3,000 pixels. Perles's 1875 edition covers the passage on p. 107 and notes the omission of *hoc* in the manuscript. This provides a reference for aligning the passage and checking variants against the image. [Munich review receipt](benchmarks/dux-munich-latin-review.json) · [Perles, p. 107](https://sammlungen.ub.uni-frankfurt.de/cm/download/pdf/2868486#page=9)

## Run and edit a witness

The input spec names `witness`, `work`, `expression`, `shelfmark`, `coverage`, `manifest` and `recipe`. The worker expands the selected positions against the library's manifest, pins its bytes, and records each canvas and image URL. `printed_folios` comes from image review. `folio_labels` records written foliation when the manuscript mapping is verified. For Kraken, pin the model and layout checkpoint by SHA-256. An optional `recipe.comparison` pins a second recognizer on the same line geometry. Store downloaded models in `FOLIO_OCR_WEIGHTS_DIR` and keep `FOLIO_OCR_CACHE` on the worker so the same job can resume.

```sh
python3 tool/witness_ocr.py plan holding.spec.json holding-plan.witness-ocr.json --scans 15-22
FOLIO_WITNESS_OCR_WORKER=/path/to/worker-or-relay \
  folio witness-ocr holding-plan.witness-ocr.json --out=holding-result.witness-ocr.json
folio import witness-ocr holding-result.witness-ocr.json
folio export holding-id --format=tei-ms --out=witness.tei.xml
```

The relay takes two file paths, the input plan and the output result. It can dispatch to a VPS or Colab and return the completed JSON. On a worker with Python and Kraken installed, the executable [`tool/witness_ocr.py`](../tool/witness_ocr.py) already implements that contract. Use `seal-alto` or `seal-page` to package an archived run after checking the matching manifest and receipt. The Kraken worker retains complete PAGE XML in its cache and sends a compact reading bundle with region order, baselines, polygons and line text. `seal-page --compact` does the same for an archived run. For the GUI use **Batch OCR → Open witness OCR job**, then import and edit the resulting witness in the reader. Both interfaces open the same result offline.

Start the editorial workflow with the diplomatic witness TEI. Keep corrected readings and abbreviation expansions in `<choice>` with their attribution. Use the DH workbench's structure queries and Text Reuse to inspect markup and find candidate correspondences. Export a reviewed apparatus and critical edition only after adjudicating variants against their scans. Use the graph tools for structural queries, Text-Fabric exchange and navigable corpus documentation. [DH Workbench](DH_WORKBENCH.md) · [GRAPH lanes](../PLAN.md)

After checking a variant against the image, select its word in the edition and use **Add a reading of a witness…** to enter the witness siglum, reading and folio note. The editor supports insertions, omissions and lost or illegible text. The passage panel can revise the entry, and **Manuscripts, hands and stages…** shows that witness beside the edition. For a reviewed transcript, **Collate with witness → Take over as a witness…** can also build a witness state in the edition. Keep the separately imported physical copy for its facsimile and independent citations. [Reader editing and apparatus implementation](https://github.com/CrispStrobe/CrispFolio/commit/423bbca1a)

For TEI apparatus imports, direct external links on witness and bibliographic entries remain available in `folio states --json` and are exported as TEI `<ptr>` elements. This keeps the facsimile and scholarly evidence attached to the witness siglum when the edition is re-exported.

In local OCR proofreading, **Edit lines** adjusts outlines, baselines, region types and reading order. Export the reviewed layout as PAGE XML. A Kraken witness job can use reviewed PAGE XML in its worker cache for another recognition pass. Eynollah is also available through CrispEmbed for comparing layout on early print with the documented runtime and weights. [Line editing and local OCR](LOCAL_OCR.md#resuming-and-checking)

Use the scholarly tools to inspect synchronized diplomatic and normalized offsets, then review the abbreviations against the scan. SCH-07 supplies conservative early-print and medieval Latin rule registers. SCH-09 exports filtered apparatus and witness agreement matrices for the reviewed edition. [Diplomatic offsets and apparatus](SCHOLARLY_TOOLS.md#5-diplomatic--normalized-synchronization-sch-07)

```sh
folio diplomatic maimonides-dux-1520-bamberg --scan=15 --folio=VIIIr --rules=early-print --summary=yes
folio collate-multi maimonides-dux-1520-bamberg,maimonides-dux-1520-munich,maimonides-dux-1520-regensburg \
  --refs=15,17,19 --format=tei
```

Save the four printed copies as a CAT-07 named search scope. The DH tools can reuse that scope for corpus searches, textometry and reuse review. For exact collation, give each witness its own corresponding passage range.

```sh
folio scopes --action=save --name='Dux 1520 prints' \
  --editions=maimonides-dux-1520-bamberg,maimonides-dux-1520-munich,maimonides-dux-1520-regensburg,maimonides-dux-1520-paris
folio scopes --action=preview --name='Dux 1520 prints'
```

## Current Dux corpus and checks

| Physical copy | Scan results | Nonempty OCR lines |
| --- | ---: | ---: |
| Bamberg `.5 C 11#2` | 244 | 15,920 |
| Munich `2 A.hebr. 180` | 246 | 16,122 |
| Regensburg `999/2Theol.syst.277` | 252 | 15,924 |
| Paris `A-588` | 264 | Provider ALTO |

The three MDZ runs cover 742 scan positions, including blanks. The local packs retain separate copy IDs and a common *Guide* authority. The full crosswalk retained five reviewed correspondences for each comparison. It proposed a further 238 Munich and 237 Regensburg matches. Three pairings remain unresolved. The long-body-line review queue contains 4,493 disagreements and 222 unmatched lines. Copy agreement can mask shared OCR errors. The generated VIIIr TEI is a review document with physical-copy sigla and unreviewed OCR readings.

The full Sorbonne draft covers 166 canvases. The automatic polygon stage failed on scan 184. A reviewed two-column layout recovered 77 body lines and four marginal or folio-mark lines on that page. The full reading bundle takes about 10 MB. The source PAGE files, including word and glyph geometry, are kept in the worker archive.

Cambridge, Trinity College, O.8.37 covers 458 canvases from ff. 1r–229v, with 12,279 text passages in the OCR draft. [Trinity College manuscript](https://mss-cat.trin.cam.ac.uk/Manuscript/O.8.37)

Saint-Omer MS 608 has a complete 122-spread draft. Graz II 482 has a complete 164-scan draft. The Graz retry transferred finalized PAGE batches to durable storage, then sealed the full span. Five scans retain layout-review flags in the installed draft, including the four that failed in the first run. Oxford, Bodl. 437 has a complete 238-canvas draft from f. 1r to f. 118v, including the inserted leaves 108a and 108b. Its import contains 16,977 text passages and has layout repairs on scans 60, 67, 82, 175 and 232. The worker reported 1,923 empty line detections and 16 lines without legible tokens. Review those signals against the images to determine any actual omissions. In the CATMuS run, 15,979 of 16,977 nonempty line detections scored below the 0.80 review threshold. The median line confidence was 0.7016. These uncalibrated scores support selecting pages for image review. For Oxford, check a spread of ordinary pages as well as the repaired scans before deciding where to adapt the recognizer. The Oxford pilot fixes 18 training pages, four validation pages, and six image-only test pages. The test includes ff. 16r–v, 59v–60r, and 115r–v. Use the reviewed PAGE exports with `htr_training_bundle.py` and hold all six scans out of internal training and model selection. [Oxford split and scan hashes](benchmarks/dux-oxford-review-split.json) Munich, Clm 7936b has a complete 250-scan draft from the Colab T4 run. The installed pack has 25,162 passages. Its citations use scan ordinals 3–252 while folio-level image checks are pending. The archive retains all 12 finalized PAGE batches. The saved `Dux complete manuscript drafts` scope contains Sorbonne, Saint-Omer, Graz, Oxford and Munich.

An image-checked print regression covers 46 selected body lines across all seven requested passages. Strict NFC with collapsed whitespace measured 1.54% CER on the raw output and 1.02% with existing image corrections. On 31 identical crops, stock scored 1.54% and the earlier fine-tune 2.67%. Three illustrated initials dropped by the line crops were audited separately. Use these lines as fixed regression examples. The image-reviewed [Bamberg scan 214 transcription](benchmarks/dux-1520-bamberg-214.diplomatic.txt) adds the running title and all 48 body lines. On this one full printed page, strict NFC CER was 0.50% on Bamberg scan 214, 0.83% on Munich scan 216 and 0.78% on Regensburg scan 218 against the Bamberg reference. All three images show the same page. Paris candidate 222 scored 21.82% with provider ALTO and remains pending image verification. The text reference has one review with OCR prefill and has no line geometry. Stock training exposure is unverified. Reserve the page across all copies and require independently reviewed pages across layouts for production qualification. [Full-page score receipt](benchmarks/dux-1520-print-full-page.json)

The Paris A-588 provider run covers all 264 canvases. An order-independent crosswalk found 219 reciprocal page candidates and left 25 Bamberg pages unresolved. For example, Bamberg scans 15–16 match Paris candidates 37–38, while Bamberg 17 matches Paris 23. The four-copy VIIIr review TEI uses Paris scan 37 as a candidate. Gallica's image service was unavailable during the check, so the Paris pack retains the provider canvas order and the Paris page matches remain proposals. [Gallica manifest](https://openapi.bnf.fr/presentation/iiif/gallica/1.0.0/presentation/v3/ark:/12148/bpt6k8703449v/manifest.json)

The Sorbonne I.30 sample covers images 51–52, folios 25v–26r. On the Sorbonne scans the opening is on the right of 25v at `l0084` and the ending is on the left of 26r at `l0025`. The first draft had 55 edits on 114 base letters across three image-checked lines after folding abbreviation marks, punctuation, and spaces. PP-OCRv6 medium reduced that to 25 edits at both tested resolutions. This is a narrow diagnostic on exact lines. The layout also interleaved several margin detections with the right column, so chapter alignment needs body-zone boundaries. [Sorbonne facsimile](https://nubis.bis-sorbonne.fr/ark:/15733/150n) · [Critical apparatus](https://doi.org/10.4000/yod.4061)

For inspection, the local draft comparison joins Bamberg `21.27–22.23` to Sorbonne `25v.84–26r.25`. Set both ranges under **Collate → Multi-witness → Witness ranges** or use the following command. The chapter anchors identify corresponding text. Individual OCR substitutions remain candidates for image review.

The reviewed I.30 §2 sample records *virorum* in Saint-Omer, *vinorum* in the Bamberg print and *vivorum* in Sorbonne and Graz. The TEI links the four scans and records that abbreviations were expanded. Diana Di Segni’s edition helped locate and cross-check the passage. The journal and the DOI record identify the article’s licence as CC BY-NC 4.0. CC BY 4.0 in the catalogue covers CrispFolio’s own annotation and markup. The pack carries the three historical word forms and a short note from the image review. [Di Segni’s article](https://doi.org/10.4000/yod.4061) · [Article licence record](https://api.crossref.org/works/10.4000/yod.4061)

```sh
folio collate maimonides-dux-1520-bamberg --witness=maimonides-dux-sorbonne-601-i30-sample \
  --ref=21.27-22.23 --witness-ref=25v.84-26r.25
```

## Automatic layout and evaluation

1. Establish a layout baseline with Kraken BLLA or Heron and use supplied PAGE XML, ALTO or library hOCR as a candidate where available. Deskew and check canvas orientation first. Save the original image, transforms, zones, baselines, reading order and model versions. Keep PAGE XML available for editing and export ALTO for CrispFolio. [Kraken inference](https://kraken.re/7.3/user_guide/inference.html) · [SegmOnto vocabulary](https://segmonto.github.io/pj/vocabulary/)
2. Score layout using ink coverage, gutter continuity, line spacing and zone overlap. Flag skipped ink and split or joined lines. Detect body, headings, marginalia, catchwords, signatures, drop capitals and tabular lists. Give each zone its own ordering rules, including column direction and rows in tables. Attach a drop capital to the body line it opens. For recurring printed layouts, learn the positions from reviewed rectos and versos, and register matching folios from the other copies. For manuscripts, select region and reading-order models by layout and script, and test on other hands. [Kraken segmentation training](https://kraken.re/7.3/user_guide/training_segmentation.html) · [Kraken reading-order training](https://kraken.re/7.3/user_guide/training_reading_order.html)
3. Rerun flagged pages with alternative segmentation, or send only troublesome crops to a second recognizer. Kraken retries invalid line envelopes. If the polygonizer still fails on a detected line, a narrow baseline crop preserves that line for review. The draft flags pages that required a repair. Show disagreements on a facsimile overlay in the review queue. Store accepted edits against the canvas and preserve them when a new model reruns the page. Train a segmenter on reviewed regions and baselines once the queue has enough examples of recurring errors.
4. Evaluate region recall, line coverage, split and merge errors, and reading order separately. Measure diplomatic CER on supplied gold crops and separately on complete pages, counting missing and extra text. Set the `<10% CER` target for complete held-out pages in each cohort that will ship with that quality claim. Report main text, marginalia and unusual layouts separately with their sample sizes. Hold out the same printed folio across every copy to avoid leakage. For manuscripts, split by codex or hand. Score image-verified diplomatic readings and keep expansions and normalization in a separate reading layer.

### Oxford ruler exclusion and model comparison

The 22 development images from Bodl. 437 have a visible scale outside the photographed leaf. An image review confirmed that an outer 10% band covers the scale and stays outside the leaf on those scans. The band is on the right of the checked rectos and on the left of the checked versos. The PAGE filter excluded **467 detections out of 1,699** across those pages. It keeps lines whose polygons touch the retained area and leaves the scan and coordinates intact. On f. 11r, the normal Kraken worker reran the filtered layout. All **49 retained predictions** matched the corresponding unfiltered predictions exactly.

```sh
python3 tool/htr_layout_band.py input.page.xml scan.jpg \
  --side right --fraction 0.1 --out filtered.page.xml > layout-receipt.json
```

Set `layout_xml` to the filtered PAGE file for the recognition rerun. Check a camera profile on its own images before applying a band. The filter receipt identifies every removed line. The pilot used only training and validation images, and the proofread text status is still pending.

The subsequent corpus audit opened 232 of the 238 Oxford scans. For this capture setup, `--verify-separator` requires a dark separator between the scale and the leaf, both centrally and at every excluded line. The default 10% band passed on 231 scans. Scan 87 needed a 13% right band, which was checked against the scan. The staged candidate excludes **4,808 scale detections**, including 3,244 that had OCR text. All six reserved PAGE results remain byte-identical. The candidate imports as **238 canvases and 13,733 passages**.

The reference bridge matches 13,727 retained text-bearing lines by IIIF canvas and PAGE line ID and verifies their text. The reader reference changes for 6,446 of those lines. Keep the candidate in a separate library while reviewing the change and use the bridge when transferring edition-local anchors. [Oxford corpus layout receipt](benchmarks/dux-oxford-corpus-layout-review.json)

CATMuS Latin and PP-OCRv6 small and medium ran on 225 identical line geometries across three development pages. All three returned text for each of the 139 detections spanning at least 45% of the scan width. Their strict NFC readings differed on every one of those 139 detections. In a separate PP-OCRv6 small run on f. 11r, the 3,000-pixel derivative recovered two additional nonempty detections. The image review found both local improvements and regressions at that resolution. Score the reviewed lines and whole pages before selecting either a recognizer or a scan size. [Oxford development comparison](benchmarks/dux-oxford-development-comparison.json)

Use the [script-specific reference inventory](MANUSCRIPT_HTR_REFERENCES.md) to choose gold pages and specialist recognizers. The separate Munich Hebrew [agent-review pilot](HEBREW_AGENT_REVIEW.md) reached 12.61% CER on 57 held-out line crops against a provisional reference after two PP-OCRv6 small fine-tunes. On an earlier twelve-line sample, DeepSeek review reached 12.11% CER with Kraken hints, compared with 11.55% for the better Kraken pass. This supports testing DeepSeek as a reviewer on flagged lines and keeping its proposed changes traceable to the source crops.

## How to scale the Dux run

1. Use the pinned job receipts to resume work on Colab or a VPS. Record expected spans and missing leaves. Limit concurrency by worker capability and library download limits. On a disposable worker, transfer closed batches of PAGE and recognition receipts while later batches run. Archive finalized page files and seal the assembled reports against the original full-coverage plan.
2. Verify the proposed print correspondences by folio and side before adding them to the registry. Retain each copy's notes, damaged pages and possible press variants. Paris offers provider ALTO and a manifest. Granada has a verified digital holding, with its PDF unavailable during the access check. [Print witness register](DUX_1520_OCR.md#print-witnesses)
3. Use CATMuS-trained Latin recognition as the manuscript baseline. The source review verified 11 of the 13 registered witnesses online, including Kassel. Sorbonne, Oxford and Trinity have bounded Dux jobs. Vatican volumes retain their personal-study terms, and BnF Latin 15973 and Todi 32 have catalogue records without verified public images. The image-checked manuscript loci show real divergences throughout I.30. Saint-Omer has *virorum* where the print gives *vinorum* and the edited main text gives *vivorum*. Graz passes directly from the first *numerum* to *vivorum*. Keep these as distinct diplomatic witness readings. [Witness register](DUX_1520_OCR.md#manuscript-witnesses) · [Critical apparatus](https://doi.org/10.4000/yod.4061)
4. Use a shared work authority for the Judaeo-Arabic original, the Hebrew translations and the medieval Latin *Dux*. A translation or recension needs its own identity when variants are known, even if its translator is anonymous. A copy retains its library shelfmark, IIIF canvas and edition-specific references. Link chapters first, then candidate passage windows, then reviewed spans. Use same-language collation within comparable recensions. Use reviewed range links for translations and retain editorial apparatus as a cited witness-specific assertion. Only infer omissions within a passage that both witnesses cover. [Guide chapter inventory](GUIDE_CHAPTERS.md) · [Edition-pinned range evidence](https://github.com/CrispStrobe/CrispFolio/pull/321)

## Parallel plan work

- **Catalogue** — CAT-01 exports filtered TSV, JSONL and XLSX. CAT-02 provides structured facets for 54 canonical works. CAT-03 has reviewed chronology for 62 authorities across 180 claims, plus catalogue sorting. CAT-05 ships citation styles and page evidence, CAT-06 connects base works and derivatives, and CAT-07 saves reusable edition scopes. CAT-04 dossiers report indexed facsimiles and verified print folios as separate counts. An explicit local `folio dossier --text=<id>` can inspect a privately installed draft under its recorded licence. The Bamberg result indexes 243 text-bearing canvases and five verified folio labels. All 244 scans are present in the sealed OCR result. CAT-10 retrieves ordered or unordered phrase candidates across saved scopes, with each hit linked to its edition-local token span for review. CAT-12 adds scope controls and citation provenance to the reader and applies access settings to MCP scope and citation metadata. [CAT-01 export](https://github.com/CrispStrobe/CrispFolio/commit/97032c789) · [CAT-02 and CAT-03 expansion](https://github.com/CrispStrobe/CrispFolio/commit/2b6c0c951) · [CAT-05 implementation](https://github.com/CrispStrobe/CrispFolio/commit/cd63537b0)
- **E-text intake** — The ETEXT lanes recover existing editions before scheduling OCR. The recent work brings in reviewed OpenITI readers, the Baeumker and Arabic–Latin bridge editions, and a Munich Hebrew Averroes manuscript pilot with a resumable RTL HTR runner. Treat repository e-texts, keyboarded editions, OCR drafts, and critical apparatus according to their source metadata and rights. CAT-11 adds edition-level deduplication and separate rights checks for transcription, linguistic annotations, and catalogue metadata. Its Arabic inventory audit identifies 520 distinct OpenITI candidates for individual review. [OpenITI intake](https://github.com/CrispStrobe/CrispFolio/pull/382) · [Arabic–Latin intake](https://github.com/CrispStrobe/CrispFolio/pull/383) · [Munich witness](https://github.com/CrispStrobe/CrispFolio/pull/373) · [HTR runner](https://github.com/CrispStrobe/CrispFolio/pull/377) · [CAT-11 Arabic reconciliation](CAT11_ARABIC_RECONCILIATION.md)
- **Digital editions and relationships** — DH Workbench includes preserved TEI structure, text reuse, multi-witness collation, apparatus and publishing. Wave 3 adds reuse-to-apparatus recording, sketch comparison and NEXUS export. Wave 4 connects CAT-07 named search scopes to the DH commands and Reuse Explorer. Wave 5 adds GraphML import, direct stemma drafting, UD correction and corpus comparison tools. Wave 6 adds direct GraphML import in Collate, citation graphs, n-grams, and Burrows's Delta. Wave 7 adds editable apparatus streams, sortable concordance, vocabulary growth and distribution views. The local I.30 §2 publishing check persisted a commentary entry and preserved the three reviewed readings in TEI and the standalone web edition. The local merge retains per-witness ranges and matching on verified printed folios for collations built directly from packs. GRAPH adds structural GraphQuery, Text-Fabric exchange and stand-off overlays, a memory-mapped CLI runtime and links back to passages in the reader. Use SCH work identities and ARI range evidence for reviewed cross-edition links. Concept and text-dependence links carry their own evidence. [DH wave 3](https://github.com/CrispStrobe/CrispFolio/pull/392) · [DH wave 4](https://github.com/CrispStrobe/CrispFolio/pull/393) · [DH wave 5](https://github.com/CrispStrobe/CrispFolio/pull/395) · [DH wave 6](https://github.com/CrispStrobe/CrispFolio/pull/397) · [DH wave 7](https://github.com/CrispStrobe/CrispFolio/pull/398) · [GRAPH](https://github.com/CrispStrobe/CrispFolio/pull/387) · [Graph overlays](https://github.com/CrispStrobe/CrispFolio/pull/396)
