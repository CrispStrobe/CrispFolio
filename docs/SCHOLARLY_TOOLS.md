# Scholarly Tools & Philosophical Terminology Guide

This guide explains how to use CrispFolio’s scholarly research tools across the **Reader App**, the **CLI (`folio`)**, and the **MCP server (`folio mcp`)**.

## Begin with a question

**Do two terms refer to the same concept in context?** Run `folio terms "active intellect"`. The registry identifies the concept as `active-intellect` and lists, among other forms, νοῦς ποιητικός and *intellectus agens*. Start with the suggested locus in Aristotle, *De anima* III.5, 430a10. Read a translation and check whether the expression is explicit, supplied by a commentator or absent. Cite the passage separately from the registry entry.

**Does a dictionary citation identify the passage I need?** Compare the work, numbering system and edition returned by the resolver with the abbreviation in the article. Preserve the printed citation even after identifying a candidate passage. Record unresolved alternatives.

**What supports a proposed reading?** Start with a locus and list the sigla. Check for missing witnesses or a change of hand before counting agreement. Return to the scan and distinguish editorial expansions from original characters.

The examples below use local edition IDs. Substitute your own installed texts and distinguish curated links from automatically proposed candidates. See [case studies](CASE_STUDIES.md) and [citation practice](CITING.md).

---

## 1. Philosophical Terminology Registry (`folio terms`)

CrispFolio includes a built-in **520-concept philosophical terminology registry** covering **11 languages and scripts**: Classical Arabic (`ar`), Judaeo-Arabic in Hebrew script (`jrb`/`ar-Hebr`), Hebrew (`he`), Ancient Greek (`grc`), Latin (`la`), Classical Persian (`fa`), Classical Syriac (`syc`), Sanskrit (`sa`), English (`en`), German (`de`), and French (`fr`).

You can search in any native script or scholarly transliteration (DIN 31635, IJMES, IAST, or plain ASCII), merge your own custom TSV/JSON glossaries, profile single works or multilingual subcorpora, track conceptual progression across a treatise, rank cross-language editions by conceptual similarity, export co-occurrence networks, audit translation consistency, and drill vocabulary with flashcards.

### How detection works
- **Script & transliteration tolerance:** Matches native scripts, diacritics, transliterations (`wāǧib`/`wajib`, `śūnyatā`/`shunyata`), and Judaeo-Arabic ↔ Arabic script equivalents automatically.
- **Semitic proclitic awareness:** Recognizes attached Arabic (`و`, `ف`, `ب`, `ك`, `ل`, `للـ`), Hebrew/Judaeo-Arabic (`ו`, `ב`, `כ`, `ל`, `מ`, `ה`, `ש`), and Syriac (`ܘ`, `ܒ`, `ܕ`, `ܠ`) prefixes while preserving exact source spans.
- **Lemma fallback:** If an edition includes lemma annotations, inflected forms (such as Greek `κινήσεσι` → `κίνησις`) are matched automatically.

### Using Philosophical Terminology in the Reader App
1. **Inline Reader Highlights (opt-in):** Open the reader view menu and toggle **Philosophical terms**. Detected terms appear with subtle dotted underlines in both primary and parallel columns. Tap any underlined word to view its cross-language equivalents and jump to the full registry entry.
2. **Study Pane:** Open the passage study pane to see every concept detected in the current passage (**Passage details**) or matching the tapped word (**Word details**).
3. **Concepts in this text / Terminology page:** From the reader menu choose **Concepts in this text** (or open **Terminology** from the main navigation):
   - **Browse tab:** Search in any of the 11 languages; filter by philosophical domain, language chip, saved search scope, or review status (`Reviewed equivalent`, `Editorial glossary`, `Automatic suggestion`); tap **Canonical loci** chips to jump directly into installed primary works; inspect **Translation and reception** chips; copy any selected concept’s 11-language entry as **TSV** or **Markdown** in one tap; mark attestations as reviewed; or add custom concepts.
   - **Concepts in this text / Subcorpus profiler:** Choose a single edition, **All**, or a saved search scope (`Scope: …`). View concepts ranked by frequency, filter by domain, inspect clickable **Co-occurring concept pairs**, view clickable inline **Concept progression** mini-bars, tap **Conceptually similar editions** chips to jump straight into a cross-language comparison, or copy **TSV**, **Markdown**, **Matrix CSV**, or **GraphML** network exports in one click.
   - **Compare editions tab:** Audit terminology consistency across aligned editions, or compare shared philosophical vocabulary across any two unaligned works in different languages (Jaccard overlap, shared/distinct concept chips, and one-tap **Copy TSV** / **Markdown**).
   - **Study terms tab:** Drill 11-language flashcards with flip reveal, RTL rendering, source-passage jumps, and **Copy Anki TSV**.
   - **Import / Export Glossary:** Import or export custom UTF-8 TSV or JSON glossaries losslessly.

### CLI & MCP Parameters (`folio terms` / MCP `terminology_concordance`)

| Parameter | Default | Description |
|---|---|---|
| `query` | *(all)* | Term, transliteration, concept label, or concept ID in any script |
| `--domain` | *(all)* | Filter by philosophical domain (e.g. `Metaphysics`, `Logic`, `Ethics`, `Psychology`, `Theology`) |
| `--language` | *(all)* | Filter by language code(s) (`ar`, `jrb`, `he`, `grc`, `la`, `fa`, `syc`, `sa`, `en`, `de`, `fr`) |
| `--text` | *(none)* | Installed edition ID, comma-separated IDs, `all`, or `scope:<name>` to profile or scan |
| `--ref` | *(whole text)* | Scan a single passage reference inside `--text` |
| `--with` | *(none)* | Aligned target edition ID for a cross-edition translation consistency audit |
| `--profile_with` | *(none)* | Second edition ID (same or different language) for unaligned whole-work concept comparison |
| `--glossary` | *(none)* | Merge a custom inline or `@file` TSV/JSON glossary with the built-in registry |
| `--progression` | `no` | `yes`: compute binned conceptual progression across `--text` |
| `--bins` | `8` | Number of progression bins (`2`–`20`) when `--progression=yes` |
| `--matrix` | `no` | `yes`: build an edition × concept frequency matrix across multiple editions |
| `--per_thousand` | `no` | `yes`: normalize `--matrix=yes` counts per 1,000 passages |
| `--similar` | `no` | `yes`: rank edition pairs by language-independent conceptual cosine similarity |
| `--format` | `text` | Output format: `text`, `tsv`, `csv`, `markdown`, `json`, `anki`, `graphml`, or `dot` |

### Common Recipes

```sh
# 1. Look up a concept across all 11 languages (text or Markdown table) and find attestations in installed books
folio terms "active intellect"
folio terms "active intellect" --format=markdown
folio terms "العقل الفعال" --domain=Noetics

# 2. Profile one treatise (TSV or Markdown report), its conceptual progression, and its co-occurrence network
folio terms --text=arist-met --format=tsv > arist_met_concepts.tsv
folio terms --text=arist-met --format=markdown > arist_met_profile.md
folio terms --text=arist-met --progression=yes --bins=8 --format=tsv > progression.tsv
folio terms --text=arist-met --format=dot > arist_met_network.dot

# 3. Profile a multilingual subcorpus (TSV, Markdown, R/Python matrix, GraphML), and rank conceptual neighbors
folio terms --text=scope:lang:ar,he,la --format=markdown > subcorpus_profile.md
folio terms --text=scope:lang:ar,he,la --matrix=yes --per_thousand=yes --format=csv > concept_matrix.csv
folio terms --text=all --similar=yes --format=tsv > similar_editions.tsv
folio terms --text=scope:lang:ar,he --format=graphml > subcorpus_concepts.graphml

# 4. Compare two works across different languages (TSV or Markdown), or audit an aligned translation
folio terms --text=arist-met --profile_with=kant-krv --format=tsv
folio terms --text=arist-met --profile_with=kant-krv --format=markdown > arist_vs_kant.md
folio terms --text=phys-grc --with=phys-de --format=tsv

# 5. Generate an Anki flashcard deck for Greek and Arabic ethics terms
folio terms --domain=Ethics --language=grc,ar --format=anki > ethics_grc_ar.tsv

# 6. Merge your own project glossary (TSV or JSON)
folio terms --glossary=@my_glossary.tsv --text=my-edition --format=tsv
```

---

## 2. Canonical Author & Work Identity (`folio identity`, `folio arabic-names`, `folio dossier`)

CrispFolio assigns stable four-level identifiers (`author:<slug>` → `work:<author>/<work>` → `translation:…` → `edition`) across **115 canonical authors and 175 canonical works** in 12 languages/scripts while refusing to auto-merge ambiguous bare short names (such as `Gregory`, `John`, `Dionysius`, `Ibn Ezra`, or `Ibn Tibbon`).

### Resolving authors and works (`folio identity` / MCP `scholarly_identity`)

| Parameter | Default | Description |
|---|---|---|
| `query` | *(list register)* | Author or work name in any script, or a canonical `author:` / `work:` ID |
| `--text` | *(none)* | Resolve the four-level scholarly identity of an installed edition |
| `--kind` | `works` | When exporting TSV or Markdown without a query: `works` or `authors` |
| `--format` | `text` | Output format: `text`, `tsv`, `markdown`, or `json` |

```sh
folio identity "Moreh Nevukhim"
folio identity "ܐܝܣܐܓܘܓܐ"
folio identity "Periphyseon" --format=tsv
folio identity --kind=authors --format=markdown > canonical_authors.md
folio identity --text=maimonides-guide
```

### Structured Arabic personal-name search (`folio arabic-names` / MCP `search_arabic_names`)
Search Arabic biographical names by explicit component rather than fragile substring matching:

| Parameter | Default | Description |
|---|---|---|
| `query` | *(none)* | Free-text Arabic or transliterated personal name to parse |
| `--kunya` / `--ism` / `--nasab` / `--laqab` / `--nisba` / `--alias` | *(none)* | Filter by teknonymic, given name, patronymic, honorific, geographic/relational nisba, or known-name *shuhra* |
| `--mode` | `loose` | `loose` (tolerant of hamza/diacritics/OCR) or `strict` |
| `--death_from` / `--death_through` | *(none)* | Earliest / latest reviewed death year |
| `--era` | `ce` | Calendar era for death bounds: `ce` or `ah` |
| `--text` | *(none)* | Also include parsed person names from an installed edition |

```sh
folio arabic-names --nasab="ibn Rushd" --nisba="al-Qurtubi" --death_through=1200 --era=ce
```

### Author & edition dossiers (`folio dossier` / MCP `author_edition_dossier`)
Inspect verified external authority IDs, life dates, script aliases, measured token/page counts, and work totals (without double-counting editions):

```sh
folio dossier --author="Ibn Sina"
folio dossier --text=sblgnt --json
```

---

## 3. Quotation Detection & Intertextual Dependence (`folio quotations`, `folio quote`, `folio dependence`)

### Detect candidate quotations (`folio quotations` / MCP `find_quotation_candidates`)
Finds verbatim shared spans from a source edition inside a citing edition. Automatic matches remain marked as unreviewed `candidate` parallels until reviewed.

| Parameter | Default | Description |
|---|---|---|
| `text` *(required)* | — | Citing edition ID |
| `--source` *(required)* | — | Source edition ID to search for |
| `--min_tokens` | `4` | Minimum contiguous shared tokens |
| `--proclitics` | `no` | `yes`: ignore attached Arabic, Hebrew/Judaeo-Arabic, and Syriac proclitics during matching |
| `--limit` | `50` | Maximum candidates to return |
| `--format` | `text` | `text`, `tsv`, `markdown`, or `json` |

```sh
folio quotations commentary-ar --source=aristotle-ar --proclitics=yes --min_tokens=4 --format=tsv
folio quotations commentary-ar --source=aristotle-ar --proclitics=yes --format=markdown > quotes.md
```

### Verify a specific quotation (`folio quote` / MCP `check_quotation`)
Locates a quote in your installed library and prints every word where the quote differs from the edition:

```sh
folio quote "In principio erat Verbum" --text=vulgata
```

### Combined concordance, quotation & paraphrase check (`folio dependence` / MCP `search_dependence`)
Combines cross-edition lemma hits, verbatim quotation spans, and IDF-weighted non-contiguous paraphrase candidates in one call:

```sh
folio dependence --query="substantia,forma" --text=aquinas-st --source=aristotle-la --min_lemmas=3
```

---

## 4. Translation & Reception Graph (`folio reception`)

Explore **150 reviewed, citable translation, commentary, gloss, abridgement, refutation, and reception links** anchored to canonical work IDs, trace multi-hop transmission chains, map how philosophical concepts shift across every language hop, export Markdown, TSV, or Gephi/Graphviz networks, and save related installed editions as a reusable search scope.

### In the Reader App
Open **Authors** or a work’s **Dossier** to view incoming and outgoing reception links, copy **TSV**, **Markdown**, or **GraphML** reception networks in one tap, and click **Philosophical terms** concept chips across the chain.

### Parameters (`folio reception` / MCP `trace_reception`)

| Parameter | Default | Description |
|---|---|---|
| `query` | *(all links)* | Work title or canonical `work:` ID |
| `--trace` | `no` | `yes`: follow downstream multi-hop transmission chains from the matched work |
| `--reviewed` | `no` | `yes`: show only human-reviewed links |
| `--direction` | *(both)* | Filter incoming vs. outgoing links |
| `--relation` | *(all)* | `translation`, `commentary`, `gloss`, `abridgement`, `verseAdaptation`, `continuation`, `quotation`, `refutation`, or `reception` |
| `--terms` | *(none)* | Philosophical concept query (or `yes`) to display equivalents across every language in the chain |
| `--save_scope` | *(none)* | Save matching installed editions as a reusable named search scope |
| `--format` | `text` | Output format: `text`, `tsv`, `markdown`, `graphml` (Gephi/Cytoscape), `dot` (Graphviz), or `json` |

```sh
folio reception "Moreh Nevukhim"
folio reception "work:aristotle/de-anima" --trace=yes --reviewed=yes --terms="active intellect"
folio reception "work:aristotle/de-anima" --trace=yes --format=markdown > de_anima_reception.md
folio reception "work:aristotle/de-anima" --trace=yes --format=graphml > de_anima_reception.graphml
folio reception "work:porphyry/isagoge" --trace=yes --save_scope=isagoge-tradition
```

---

## 5. Historical Dictionaries & Primary Citations (`folio historical-dict`, `folio define`, `folio attested`)

CrispFolio maintains a structured register of **51 historical dictionaries** across Classical & Medieval Latin (including Lewis & Short, Georges, Smith & Hall, Forcellini, Quicherat 1892 `la→fr`, Ingerslev, Döderlein), Ancient & NT Greek (including LSJ, Pape 1864 `grc→de`, Bretschneider 1840 `grc→la`, Alexandre 1861 `grc→fr`), Hebrew & Rabbinic Aramaic (including BDB, Gesenius–Buhl, Jastrow, Radak *Sefer ha-Shorashim*, *Sefer he-Arukh*), Arabic (including Lane, Freytag 1837, Kazimirski 1860, Wahrmund 1870, Steingass `ar→en` & 1882 `en→ar`), Ottoman Turkish (Redhouse 1890, Zenker 1866–76), Persian (including Vullers 1855–67 Vols. I–II, Ramdhun Sen 1841, and Barb 1886), Syriac, Sanskrit, German, and biblical reference works — and resolves inline dictionary citations (such as `Arist. Metaph. 1028a`, `Arist. SE 166a6`, `Cic. Rep. I.25`, `Porph. Isag. 2.15`, `Max. Amb. 7`, `Pal. Triads III.2`, `Eriug. Periph. I.441`, `Cusa Coni. I.11`, `Burid. Phys. VIII`, `Ghaz. Mustasfa I`, `Sadra Asfar I.1`, `Spinoza Eth. 1p15`, `Locke TT II.8`, `Mill Lib. I`, `Wittg. PU 66`, `Haberm. TKH I`, `Kripke NN I`, or `BSB II.2.31`) directly to canonical work IDs.

### Parameters (`folio historical-dict` / MCP `historical_dictionary`)

| Parameter | Default | Description |
|---|---|---|
| `query` | *(list register)* | Headword, dictionary name, or dictionary ID |
| `--text` | *(none)* | Search structured senses inside a specific installed lexicon pack |
| `--language` | *(all)* | Source language filter (`la`, `grc`, `ar`, `ota`, `he`, `fa`, `syc`, `sa`, `de`) |
| `--target_language` | *(all)* | Definition/gloss language filter (`en`, `de`, `fr`, `la`, `ar`) |
| `--citations` | *(none)* | Extract inline primary-source citations from article prose and resolve canonical work IDs |
| `--limit` | `20` | Maximum entries to return |
| `--format` | `text` | `text`, `tsv`, `markdown`, or `json` |

```sh
# Filter the dictionary register and export to TSV or Markdown
folio historical-dict --language=la --target_language=de --format=tsv
folio historical-dict --language=la --target_language=de --format=markdown > latin_dicts.md

# Query structured senses inside an installed dictionary
folio historical-dict ratio --text=lewis-short

# Resolve inline citations from dictionary prose to canonical work IDs
folio historical-dict --citations="Arist. Metaph. 1028a; Eriug. Periph. I.441; Ghaz. Mustasfa I" --format=markdown

# Find which dictionary articles cite a specific passage in an installed work
folio attested arist-met 1028a --dictionary=lsj
```

---

## 6. Manuscript Shelfmarks & Diplomatic Sync (`folio shelfmarks`, `folio diplomatic`, `folio expand`, `folio screen`)

### Reconcile manuscript shelfmarks & early-print bibliographies (`folio shelfmarks` / MCP `reconcile_shelfmarks`)
Normalizes repository, fonds, and shelfmark strings across European, Austrian monastic (`manuscripta.at`: Klosterneuburg `CCl`, Melk, Admont, Kremsmünster, Heiligenkreuz, Zwettl, Vorau, Göttweig, St. Florian, UB Graz, ULB Tirol, Salzburg St. Peter), German medieval/humanist archives (Bernkastel-Kues St.-Nikolaus-Hospital / Cusanusstift `Cod. Cus.`, Wolfenbüttel `HAB` / `Cod. Guelf.`, Erfurt UB Amploniana `Dep. Erf. CA` / `Amplon.`, Stuttgart `WLB`, Karlsruhe `BLB`, Mainz/Trier/Nürnberg Stadtbibliotheken, Köln `HAStK`), Italian, Central European, Iberian & Dutch collections (Florence `BML` `Plut.`/`Conv. Soppr.` & `BNCF`, Milan `Ambrosiana` `Ambr.`, Prague `NK CR`, Kraków `BJ`, Madrid `BNE`, Utrecht `UB Utrecht`, Leiden `BPL`), Swiss (`e-codices`: St. Gallen, Einsiedeln, Engelberg, Bern, Zürich), Islamic, Oriental, and Judaica collections (BSB, BnF, ÖNB, BAV `Vat. lat.`/`Vat. gr.`/`Pal. lat.`/`Reg. lat.`/`Urb. lat.`, BL, Bodleian `Laud`/`Digby`/`Canon.`, KBR, UB Leipzig, SUB Göttingen, SLUB Dresden, Cambridge/Geniza `CUL T-S`, Leiden, Süleymaniye, Escorial, NLI, JTS, NLR/Firkovich, RSL/Günzburg, etc.) and print bibliographies (`GW`, `ISTC`, `VD16`–`18`, `USTC`, `ESTC`, `EDIT16`, `STC`, `Wing`, `CSEL`, `CCSL`, `CCCM`, `CSCO`, `GCS`, `MGH`, `SC`, `PO`, `PL`, `PG`, `BT`, `OCT`, `Hain`), reporting aggregate match counts alongside explicit metadata conflicts.

```sh
# Normalize one reference per line, or pipe-separated catalogue rows:
# authority|reference|workId|author|folioRange|date
folio shelfmarks --references=@witnesses.tsv --format=tsv > reconciled.tsv
folio shelfmarks --references=@witnesses.tsv --conflicts_only=yes --format=markdown > conflicts.md
```

### Diplomatic transcription QA, expansion & page sync (`folio screen`, `folio expand`, `folio diplomatic`)
CrispFolio **never overwrites your diplomatic transcription**. Instead, `folio expand` creates a separate, provenance-tagged `edition` layer (or linked expanded pack) while `folio diplomatic` keeps reversible character offsets synced to ALTO/PAGE or IIIF scan regions (with built-in early-print long-s, typographic ligatures, and German superscript-e umlaut rules under `--rules=early-print`, plus extended Cappelli medieval Latin contractions under `--rules=medieval`) and exports verified side-by-side reports in `text`, `tsv`, `markdown`, or `json`.

```sh
# 1. Screen a diplomatic text for long-s, ligatures, abbreviations, stray scripts, and spelling variants
folio screen ms-pack --variants=2

# 2. Derive a normalized "edition" layer without touching the diplomatic base
folio expand ms-pack --long_s=yes --ligatures=yes --abbreviations=@abbrev.tsv --spelling=@house_map.tsv

# 3. Inspect or export synchronized diplomatic vs. normalized pages with offset verification
folio diplomatic ms-pack --ref=f1r --rules=medieval --summary=yes
folio diplomatic ms-pack --rules=medieval --format=tsv > diplomatic_sync.tsv
folio diplomatic ms-pack --rules=medieval --format=markdown > diplomatic_sync.md
```

---

## 7. Multi-Witness Critical Apparatus (`folio apparatus`, `folio states`, `folio variants`, `folio witness`)

Inspect, filter, and export structured critical apparatus entries (substantive, omission, addition, transposition, orthographic, expansion, correction, unclear, lacuna), detect overlapping variant spans, reconstruct individual witness texts, or compute pairwise witness agreement matrices.

### Parameters (`folio apparatus` / MCP `critical_apparatus`)

| Parameter | Default | Description |
|---|---|---|
| `text` *(required)* | — | Edition ID (or comma-separated witness IDs when `--agreement=yes`) |
| `--ref` | *(whole text)* | Restrict to one passage |
| `--kind` | *(all)* | Comma-separated filter: `substantive`, `omission`, `addition`, `transposition`, `orthographic`, `expansion`, `correction`, `unclear`, `lacuna` |
| `--witness` | *(all)* | Comma-separated witness sigla (e.g. `A,B`) |
| `--overlapping` | `no` | `yes`: show only entries whose token spans overlap another apparatus entry |
| `--uncertain` | *(all)* | Filter by certainty flag |
| `--agreement` | `no` | `yes`: compute a pairwise witness agreement matrix across comma-separated `--text` IDs |
| `--format` | `text` | `text`, `tsv`, `markdown`, or `json` |

```sh
folio apparatus ms-pack --witness=A,B --kind=substantive --format=tsv > app.tsv
folio apparatus ms-pack --overlapping=yes --format=markdown
folio apparatus wit-a,wit-b,wit-c --agreement=yes --format=tsv
folio apparatus wit-a,wit-b,wit-c --agreement=yes --format=markdown > witness_agreement.md
folio states ms-pack --state=A --ref=1.1
```

For multi-witness collation graphs, phylogenetic stemmatology, and critical edition publishing (Web/Typst/LaTeX `reledmac`), continue to the [collation](dh/COLLATION.md), [stemmatology](dh/STEMMATOLOGY.md) and [critical edition](dh/CRITICAL_EDITIONS.md) chapters.
