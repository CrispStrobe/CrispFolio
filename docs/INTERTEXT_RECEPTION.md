# Cross-Tradition Textual Reception & Intertextuality Workbench

Tracing textual reception across the **Hebrew Bible**, **Late-Antique Apocrypha**, **Rabbinic literature** (Mishnah, Talmud, Midrash), **Syriac and Greek Patristics**, **Christian-Arabic**, the **Quran**, and **Classical Tafsīr / *Isrāʾīliyyāt*** is a **cross-lingual, non-verbatim** problem. Standard string matching fails across Hebrew, Aramaic, Syriac, Greek, Geʿez, and Arabic.

CrispFolio implements a unified **4-layer computational pipeline** with **3 built-in scholarly methodological guardrails**, accessible identically across Dart packages (`folio_core`, `folio_import`), CLI (`folio`), MCP (`folio mcp`), and the Flutter Reader GUI (`app/`).

---

## 1. Open Cross-Tradition Corpus Stack (Two-Tier Rights Policy)

Every upstream corpus follows CrispFolio’s strict two-tier licensing policy ([`CORPUS_LICENCE_TIERS.md`](CORPUS_LICENCE_TIERS.md)):

| Tradition | Upstream Corpus | Format / Importer | CrispFolio Tier & Rights Status |
|---|---|---|---|
| **Quran & Late-Antique Intertexts** | **Corpus Coranicum — *Texte aus der Umwelt des Korans* (TUK)** (`telota/corpus-coranicum-tei`, `data/quran_intertexts/intertext-*.xml`) | `tuk-tei` (`parseCorpusCoranicumTukTei`, `importCorpusCoranicumTukTei`) | **Excluded (local private import)** — upstream GitHub TEI files currently omit an explicit `<licence>` element; held from `cstr/crispfolio-sources` mirror, directly importable locally on-device |
| **Hebrew Bible & Rabbinic** | **Sefaria Open Data** (`Sefaria/Sefaria-Export`) & **ETCBC (BHSA)** | `sefaria-links` (`parseSefariaLinks` CSV/JSON) + Text-Fabric (`tf`) | **Tier B** (`CC-BY-SA-4.0` / per-version PD) |
| **Syriac Literature** | **Syriaca.org & Oxford–BYU Digital Syriac Corpus** (`srophe/syriac-corpus`) | `syriaca-tei` (`importSyriacaTei`, preserving `http://syriaca.org/work/...` URIs) | **Tier A** (`CC-BY-4.0`, store-safe — **15 landmark witnesses published & SHA-256 read-back verified** in `cstr/crispfolio-sources` @ `72188f7c0ea240887ba5bc413cbd70577e3e393d`, pinned in `catalogue/corpora.dart`: Aphrahat Demonstrations 1/3/17/22, Narsai on Jonah/Creation/Flood/Moses/David & Saul/Solomon/Three Children, Peshitta Matthew & Luke, Ephrem Nisibis 46 & Nativity 2) |
| **Greek Patristics & Apocrypha** | **First1KGreek (Open Greek & Latin)** & **BIBLINDEX** | `tei` + `biblindex-csv` (`parseBiblindexCsv`) | **Tier A/B** (check per-edition & BIBLINDEX terms) |
| **Arabic Bible & Christian-Arabic** | **Biblia Arabica** | `tei` | **Tier A** (`CC-BY-4.0` where cleared per edition) |
| **Classical Islamic Reception** | **OpenITI** & **KITAB Project (`passim`)** | `openiti` + `parsePassimReuse` | **Tier B** (`CC-BY-NC-SA-4.0`, opt-in open builds) |

---

## 2. The 4-Layer Computational Pipeline

### Layer 1: Cross-Lingual Semantic & Motif Retrieval (`folio intertext-discover`)

- **Structured Narrative Motif Index (`narrativeMotifIndex`):** 16 high-distinctiveness late-antique motifs (e.g., *Seven Sleepers / Youths of Ephesus*, *Alexander / Ḏū l-Qarnayn iron barrier*, *Abraham smashing idols*, *Infancy Gospel clay birds*, *Saving a single life = all humankind*, *Mount Sinai raised like a canopy*, *Raven teaching burial of Abel*, *Camel through eye of needle*, *Shema / Anti-Nicene unity formula*) matched across English, German, French, and Arabic cues.
- **Translation-Pivot Distinctive IDF Scoring:** Compares corpora across scholarly English, German, or French translations while explicitly suppressing ubiquitous monotheistic stop-terms (*God*, *Lord*, *mercy*, *praise*, *heaven*, *earth*, *day*, *judgment*) to prevent parallelomania.
- **Dense Multilingual Embeddings Hook:** Pair with `folio meaning` / `CrispEmbed` (e.g., `BGE-M3` or `multilingual-e5-large`) for vector retrieval on full corpora, then inspect original-language passages with Layer 2.

### Layer 2: Comparative Semitic Root & Cognate Alignment (`folio semitic-cognates`)

- **Multi-Script Sound-Shift Skeletonizer (`semiticSkeleton`):** Normalizes Arabic (`ar`), Biblical/Rabbinic Hebrew (`hbo`), Aramaic (`arc`), Syriac (`syr`), and Geʿez (`gez`, `U+1200–U+135A`) into Proto-Semitic consonantal equivalence classes capturing regular phonological correspondences (`*š↔s`, `*p↔f`, `*ḥ/ḫ↔ח/ܚ`, `*ʿ/ġ↔ע/ܥ`, `*ṯ↔t/š`).
- **Curated 36-Entry Theological, Liturgical & Legal Lexicon (`semiticCognateLexicon`):** Covers high-signal cognates and late-antique loanwords (*qeryānā* ↔ *qurʾān*, *malkūtā* ↔ *malakūt*, *ṣlōtā* ↔ *ṣalāt*, *purqānā* ↔ *furqān*, *šəḵīnā* ↔ *sakīna*, *zākūtā* ↔ *zakāt*, Geʿez *ḥawāryā* ↔ *ḥawāriyyūn*, *māʾədd* ↔ *māʾida*, *qaššīšā* ↔ *qissīs*, etc.), each weighted by rarity (`0.15–0.98`) with explicit common-trope tagging.

### Layer 3: Intra-Lingual Text-Reuse Detection (`folio reuse`, `passim_reuse.dart`)

- Trace how motifs propagate within a single language (e.g., Greek patristics, Syriac homilies, or classical Arabic *tafsīr* & *qiṣaṣ al-anbiyāʾ* across al-Ṭabarī, al-Ṯaʿlabī, Ibn Kaṯīr) using `folio reuse` (Passim/Tesserae modes) and `parsePassimReuse()` for KITAB Project JSONL/TSV datasets.

### Layer 4: Typed Intertextual Knowledge Graph (`folio intertext-graph`)

- **Canonical Cross-Tradition Identifiers:** Preserves upstream scholarly identifiers natively: `quran:112:1-4`, CTS URNs (`urn:cts:greekLit:...`), Sefaria refs (`sefaria:Mishnah_Sanhedrin.4.5`), Syriaca URIs (`http://syriaca.org/work/1148`), OpenITI URIs (`openiti:0310Tabari.JamiBayan@18:9`), TUK IDs (`tuk:5`), and BIBLINDEX IDs.
- **Typed Relations (`IntertextEdgeKind`):** `direct_quotation`, `allusion`, `polemical_reworking`, `shared_oral_motif`, `exegetical_reception`, and `lexical_cognate`.
- **Multi-Hop Reception Chains (`traceReceptionChains`):** Traces chains such as *Genesis 4:10 → Mishnah Sanhedrin 4:5 → Q 5:32 → al-Ṭabarī*, *Jacob of Serugh → Q 18:9–26 → al-Ṭabarī*, or *Genesis 22 → Q 37:100–111 → al-Ṭabarī*.
- **Interoperable Exports:** `--format=turtle` (RDF/Turtle), `--format=tei` (TEI `<linkGrp>`), `--format=graphml` (Gephi/Cytoscape/Neo4j), `--format=dot` (Graphviz), `--format=markdown`, and `--format=json`.

---

## 3. Three Critical Methodological Guardrails (`auditGuardrails()`)

Computational similarity measures **textual proximity**, never historical causality. CrispFolio automatically audits every alignment and graph edge against three scholarly traps:

1. **Anti-Parallelomania (`GuardrailKind.parallelomania`):** Edges with `rarityScore < 0.45` and cognate comparisons that match only ubiquitous monotheistic baseline terms (*ʾlh*, *rbb*, *ywm*, *ʾrṣ/šmy*) are explicitly flagged (`parallelomaniaRisk: "high"`).
2. **Orality vs. Written Dependence (`GuardrailKind.oralityVsWritten`):** Any cross-lingual edge typed as `direct_quotation` triggers a caution reminding scholars that late-antique Arabia was heavily oral and multilingual — shared motifs usually reflect oral-liturgical circulation (`shared_oral_motif`, `allusion`, `polemical_reworking`) rather than desk copying from a Syriac or Hebrew codex.
3. **Anachronism / Dating Strata (`GuardrailKind.anachronism`):** Every `IntertextNode` carries `terminusPostQuem` and `terminusAnteQuem` bounds (`DatingStratum`: `pre-quranic`, `contemporaneous`, `post-quranic`, `uncertain`). Any directed edge whose source postdates its target (e.g., citing 8th–9th-century *Pirqei de-Rabbi Eliezer* as a "source" for Q 5:31 rather than a post-7th-century parallel potentially influenced by Islamic tradition) raises a **CRITICAL** anachronism finding.

---

## 4. CLI, MCP & Flutter GUI Workflows

### CLI Examples

```sh
# Layer 2: Compare Arabic Quranic terms against Syriac liturgical cognates
./folio semitic-cognates \
  --text_a="الْقُرْآنُ وَالْفُرْقَانُ وَالصَّلَاةُ وَالْمَلَكُوتُ" --lang_a=ar \
  --text_b="ܩܪܝܢܐ ܘܦܘܪܩܢܐ ܘܨܠܘܬܐ ܘܡܠܟܘܬܐ" --lang_b=syr --format=markdown

# Layer 1+2: Discover non-verbatim candidates across installed packs (add --semantic=yes to fuse MeaningIndex / CrispEmbed vectors)
./folio intertext-discover --query="until the camel passes through the eye of a needle" --language=en --semantic=yes

# Layer 4: Query canonical graph for Q 112:1, run all 3 guardrails, and export RDF/Turtle or TEI
./folio intertext-graph --ref="112:1" --chains=yes --format=turtle
./folio intertext-graph --ref="5:32" --chains=yes --format=tei

# Merge live local Corpus Coranicum TUK XML, Sefaria CSV, or BIBLINDEX CSV into the graph
./folio intertext-graph --tuk=@intertext-00005.xml --sefaria=@links.csv --format=graphml
```

### MCP Server (`folio mcp`)

- **Tools:** `semitic_cognates`, `intertext_discover`, `intertext_graph`
- **Resource:** `folio://intertext/semitic-lexicon` (full 36-entry cognate lexicon, 16 narrative motifs, 6-corpus open stack registry, and canonical graph summary)
- **Prompt:** `cross_tradition_reception` (guided 4-layer scholarly workflow enforcing all 3 guardrails)

### Flutter GUI (`app/lib/pages/reader/tafsir.dart` & `app/lib/pages/reception_workbench_page.dart`)

- **Interactive Reception Workbench (`app/lib/pages/reception_workbench_page.dart`):** Reachable from the Reader menu on **both Quran/Tafsīr and Bible editions**. Provides live filtering by relation type (`IntertextEdgeKind`) and dating stratum (`DatingStratum`), visual guardrail cards, multi-hop chain explorer, an interactive Layer 2 Semitic Cognate Aligner (`ar`/`hbo`/`arc`/`syr`/`gez`), on-the-fly merging via both paste and **native multi-file picker (`Open TUK / Sefaria / BIBLINDEX files…`)**, and one-tap export to Markdown, RDF/Turtle, TEI `<linkGrp>`, GraphML, and DOT.
- **Cross-tradition reception graph (`tafsir.dart`):** Displays typed edges (`Polemical reworking`, `Shared oral / liturgical motif`, `Allusion`, `Exegetical reception`), rarity weights, dating-strata chips (`pre-quranic`, `contemporaneous`, `post-quranic`), multi-hop reception chains, and guardrail alerts directly inside the Quranic *tafsīr* & study view — and includes them in the one-tap **Copy audited research dossier** Markdown export.
- **Semitic cognates & loanwords:** Inline per-verse comparative strip showing Hebrew, Syriac, and Geʿez cognates, phonological shift notes, rarity weights, and common-trope badges.
- **Open files (`app/lib/pages/import_page.dart`):** One-tap presets for **Corpus Coranicum TUK TEI-XML** (`tuk-tei`) and **Oxford–BYU Digital Syriac Corpus** (`syriaca-tei`, Tier A `CC-BY-4.0`).

---

## 5. `CrispEmbed` Fusion, Anti-Parallelomania Benchmark & Colab Fine-Tuning Kit

- **Dense Semantic Fusion (`--semantic=yes`):** `folio intertext-discover --semantic=yes [--model=meaning|meaning-large|meaning-hebrew]` fuses `MeaningIndex` / `CrispEmbed` dense cosine similarity (`multilingual-e5-small/base` GGUF Q8_0 or `MiqraBERT`) directly alongside Layer 1 distinctive IDF/motifs and Layer 2 Semitic cognates.
- **Reproducible Anti-Parallelomania Benchmark (`tool/eval_intertext_reception.py` + `tool/intertext_benchmark_gold.json`):** Evaluates 12 held-out attested cross-tradition positives + 10 hard generic monotheistic-trope decoys. On the frozen benchmark, raw bag-of-words cosine suffers **90% decoy FPR** (0.50 Recall@1, 0.6736 MRR), whereas CrispFolio’s Layer 1+2 anti-parallelomania scorer achieves **100% Recall@1 / 1.00 MRR with 0.0% decoy FPR**. Pass `--model <hf-or-local-checkpoint>` to benchmark any dense encoder before ONNX/GGUF promotion.
- **Published Anti-Parallelomania Semitic Reception Aligner (`meaning-semitic`, MIT, GGUF Q8_0):** Trained on 2,264 strictly Tier A cleared pairs via `tool/colab_semitic_aligner_v3.py` (withholding all 8 held-out benchmark suras `{3, 5, 7, 18, 20, 21, 37, 112}`, held-out motif terms, and the Syriac Jonah witness; pairing concrete-motif cross-tradition/Syriac positives against 9-bucket same-trope generic monotheistic hard negatives). Published atomically to [`cstr/crispfolio-sources@f9e7e423`](https://huggingface.co/datasets/cstr/crispfolio-sources/tree/f9e7e423e1ca0d334b0a0d8a18fc4cab081417c5/models/semitic-aligner) (`crispembed-semitic-e5-base-q8_0.gguf`, 303,138,144 bytes, SHA-256 `bfa197a0020aad4284ce3492df0e9783672e2aa1be9f764d0e2961390a840f94`, receipt in `tool/semitic_aligner_eval_receipt.json`) and registered in `packages/folio_tools/lib/src/models.dart` (`folio get meaning-semitic`). Held-out zero-leakage benchmark gains vs. baseline `intfloat/multilingual-e5-base`: `Recall@1` `0.8333 → 0.9167`, `Recall@5` `0.9167 → 1.0000`, `MRR` `0.8651 → 0.9583`, `separationMargin` `-0.0047 → +0.3497`, **`ROC-AUC` `0.3750 → 0.9333`**, `Decoy FPR@0.78/0.82` `100%/70% → 0.0%/0.0%`.
- **Turnkey Colab Contrastive Fine-Tuning & Tier A HF Triplet Miner (`tool/mine_tier_a_triplets.py`, `tool/colab_train_semitic_aligner.py`, `tool/colab_semitic_aligner_v3.py`, `tool/colab_semitic_aligner.ipynb`):** Pass `--mine-hf` to automatically mine hundreds of SHA-256-verified **100% Tier A** contrastive triplets directly from `cstr/crispfolio-sources` (PD Pickthall/Yusuf Ali/Palmer paraphrases + `CC-BY-4.0` Oxford–BYU Syriac passages paired with monotheistic-trope hard negatives, strictly excluding every held-out benchmark sura `{3, 5, 7, 18, 20, 21, 37, 112}`), fine-tune MIT-licensed `intfloat/multilingual-e5-base` or `BAAI/bge-m3` with `MultipleNegativesRankingLoss` / `CosineSimilarityLoss` + `CoSENTLoss`, export `model.safetensors` + `tokenizer.json` (directly loadable by CrispFolio’s `MeaningSearchModel(..., convert: true)`), and convert to `GGUF Q8_0` for native `CrispEmbed`.
- **QAC 0.4 Quran Root Benchmark (`tool/evaluate_quran_roots.dart`):** Evaluates `quranWeakRootGuess` + `analyzeArabicWord` against full QAC 0.4 morphology on held-out suras (`--min-sura=90 --max-sura=114`) with exact precision, top-1 accuracy, and top miss patterns.
