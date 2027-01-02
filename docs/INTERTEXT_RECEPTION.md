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
| **Syriac Literature** | **Syriaca.org & Oxford–BYU Digital Syriac Corpus** (`srophe/syriac-corpus`) | `syriaca-tei` (`importSyriacaTei`, preserving `http://syriaca.org/work/...` URIs) | **Tier A** (`CC-BY-4.0`, store-safe) |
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

# Layer 1+2: Discover non-verbatim candidates across installed packs
./folio intertext-discover --query="until the camel passes through the eye of a needle" --language=en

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

### Flutter GUI (`app/lib/pages/reader/tafsir.dart`)

- **Cross-tradition reception graph:** Displays typed edges (`Polemical reworking`, `Shared oral / liturgical motif`, `Allusion`, `Exegetical reception`), rarity weights, dating-strata chips (`pre-quranic`, `contemporaneous`, `post-quranic`), multi-hop reception chains, and guardrail alerts directly inside the Quranic *tafsīr* & study view — and includes them in the one-tap **Copy audited research dossier** Markdown export.
- **Semitic cognates & loanwords:** Inline per-verse comparative strip showing Hebrew, Syriac, and Geʿez cognates, phonological shift notes, rarity weights, and common-trope badges.
- **Open files (`app/lib/pages/import_page.dart`):** One-tap presets for **Corpus Coranicum TUK TEI-XML** (`tuk-tei`) and **Oxford–BYU Digital Syriac Corpus** (`syriaca-tei`, Tier A `CC-BY-4.0`).

---

## 5. Extending `CrispEmbed` & Colab Fine-Tuning Roadmap

Once the symbolic 4-layer pipeline and curated corpora are running locally, neural retrieval and cross-lingual alignment can be strengthened cleanly via `CrispEmbed` + Google Colab without breaking offline usability:

1. **Multilingual Dense Retrieval (Layer 1):** Export passage chunks with canonical IDs (`quran:sura:ayah`, `sefaria:...`, `http://syriaca.org/work/...`) and embed via `BGE-M3` or `multilingual-e5-large` into `CrispEmbed`’s quantized ONNX/HNSW `MeaningIndex` (`folio meaning`), optionally pairing original-language segments with English/German scholarly translation pivots.
2. **Contrastive Fine-Tuning on Colab (Tier A / Cleared Data Only):**
   - **Positive pairs:** High-rarity attested pairs from cleared Tier A / open scholarly alignments (e.g., Oxford–BYU Syriac Corpus `CC-BY-4.0` + PD English/German biblical/Quranic parallels + curated Semitic cognate pairs). Keep `LicenseRef-Unknown` / ND corpora strictly out of redistributed model weights.
   - **Hard negatives (Anti-Parallelomania):** Explicitly mine *high-cosine common-trope negatives* (passages sharing only *God/Lord/praise/heaven/earth/judgment* with no distinctive motif) so the fine-tuned encoder learns to penalize generic monotheistic boilerplate.
   - **Evaluation:** Hold out entire suras / works and report precision@5, recall@20, and false-positive rate on generic monotheistic decoys before promoting any ONNX checkpoint into `CrispEmbed`.
