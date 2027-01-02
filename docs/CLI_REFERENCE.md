# CrispFolio CLI & MCP Command Reference

The CLI, reader and MCP server share a command registry. A dash in the MCP column means no direct tool is listed. Use `folio help` for the installed CLI and `tools/list` for the running server. Some operations need a native helper or local file access.

## Find a command

Use the [generated shared command index](COMMAND_INDEX.md) for registry names, required arguments and defaults. This guide groups the operations by task and also covers CLI-only entry points. The compiled version is authoritative for a particular installation.

After [importing the small Latin study](RESEARCH.md#try-a-complete-study), compare a lemma search with an exact query and request an edition-specific citation.

```sh
folio search lab-target 'lemma:puer'
folio search lab-target 'text=puer'
folio citation lab-target A.1
```

The first query returned two passages and the second one. For the corresponding tool calls see [MCP examples](MCP_EXAMPLES.md).

Maintainers can regenerate the index from the repository root with `dart run tool/document_commands.dart` after `dart pub get`. Add `--check` to compare it with the tracked file without writing. Review the CLI-specific entries separately with `folio help`.

### Conventions

- **Global flags:** Use `--json` for structured output where supported. Run `folio help <command>` for quick terminal help.
- **Underscores & hyphens:** Multi-word options accept either style on the command line (e.g., `--min_tokens=5` or `--min-tokens=5`).
- **Positional shortcuts:** Required arguments (and free `query`, `ref`, or `words` arguments) may be passed positionally without `--name=`, e.g. `folio read sblgnt "JHN 1,1-5"`.
- **File inputs (`@file`):** Parameters marked `(@file)` accept either inline text or `--param=@path/to/file`.
- **Text selectors:** Commands that accept multiple texts take a single ID (`sblgnt`), comma-separated IDs (`sblgnt,vulgata`), `all`, or a saved scope (`scope:<name>` or `scope:lang:ar,he`).
- **Boolean flags:** Yes/no parameters accept `yes` or `no`.

---

## 1. Library, Discovery & Metadata

| Command | MCP Tool | Purpose | Key Parameters (`*` = required) |
|---|---|---|---|
| `folio texts` | `list_texts` | List installed texts and dictionaries with language, edition, and licence | *(none)* |
| `folio get` | — | List or download texts, collections, dictionaries, and local models | `[<id>…]`, `--books` (download all missing books of an edition) |
| `folio works` | `find_works` | Search downloadable works across remote collections | `[query]`, `--collection`, `--language`, `--limit=30` |
| `folio corpus` | `browse_corpus` | Browse authors → works → editions across all collections | `[query]`, `--language`, `--limit=60` |
| `folio quality` | `text_quality` | Measured text-only OCR quality (bits/char, junk tokens, odd characters) for corpus volumes | `[query]`, `--collection`, `--language`, `--limit=20`, `--order=worst\|best` |
| `folio editions` | `find_editions` | Find editions and translations by work title, canonical work ID or edition ID, with stored and published alignments for an exact edition | `text*`, `--language`, `--installed=no`, `--published=yes` |
| `folio aids` | `list_reading_aids` | List dictionaries, models, and translations suited to an installed text | `text*`, `--for=de` (preferred languages) |
| `folio dossier` | `author_edition_dossier` | Inspect verified metadata, external IDs, life dates, and measured stats for an edition or author | `--text`, `--author` |
| `folio usage` | `edition_usage` | Screen local or provider usage rights from edition metadata | `text*`, `--provider` |
| `folio citation` | `format_citation` | Format Chicago/MLA/JSON citations with verified page-evidence classification | `text*`, `ref*`, `--end_ref`, `--style=all\|chicago_note\|chicago_bibliography\|mla_in_text\|mla_works_cited`, `--native_title`, `--transliterated_title` |
| `folio plan` | `reading_plan` | Generate a source-order multi-day reading plan for an installed text | `text*`, `--days=30` (`1–366`) |
| `folio themes` | `thematic_dossiers` | List comparative Bible/Quran reading topics | `[topic]` |
| `folio topics` | `list_topics` | Resolve shared comparative topics for a text or passage | `--text`, `--ref`, `--query` |
| `folio reconcile-corpus` | `reconcile_arabic_corpus` | Reconcile an external JSON manifest against installed packs with independent licence/tier checks | `manifest_json*`, `--for_store=no`, `--format=json\|tsv` |
| `folio version` | — | Print CrispFolio version and build commit | *(none)* |

`folio editions maimonides-guide-weiss` lists the Guide editions together with
published and installed alignment coverage for Weiss. Filter by language with
`folio editions maimonides-dux-1520-bamberg --language fr`. The MCP tool takes
the same edition ID in `text`. Both commands include dataset editions from
the published reader catalogue, and `folio get` accepts their IDs.

---

## 2. Reading, Parallel Views & Dictionaries

| Command | MCP Tool | Purpose | Key Parameters (`*` = required) |
|---|---|---|---|
| `folio read` | `read_passage` | Read a passage or chapter, optionally side-by-side with a translation (automatically uses any stored stand-off alignment) | `text*`, `ref*`, `--with`, `--view=columns\|lines`, `--marks=no`, `--case_endings=yes`, `--limit=50` |
| `folio compare` | `compare_editions` | Display the same biblical passage across all installed editions (aligning differing versifications) | `ref*`, `--numbering=original\|eng\|lxx\|vul` |
| `folio interlinear` | `read_interlinear` | Show a passage word-by-word with transliteration, gloss, and aligned translation (including stored stand-off word links) | `text*`, `ref*`, `--with`, `--marks=no`, `--case_endings=yes`, `--limit=10` |
| `folio standoff-align` | `manage_standoff_alignments` | Import, list, inspect, export, or remove persistent stand-off alignment files (`.align.json` or `.align.json.gz`) linking two editions across paragraph, sentence, and word levels without altering original `.folio` files | `--action=list\|import\|inspect\|export\|remove`, `--alignment` (`@file`), `--source`, `--target`, `--sure_threshold=0.65` |
| `folio notes` | `read_commentary` | Read study notes on a Bible verse or commentaries on a Talmudic line | `ref*`, `--text`, `--numbering=original`, `--sources` |
| `folio crossrefs` | `find_cross_references` | List cross-referenced Bible passages ranked by votes (requires `cross-references` pack) | `text*`, `ref*`, `--votes=1`, `--limit=20` |
| `folio define` | `look_up_lexicon` | Look up a headword, wildcard pattern, word form, Latin inflection, or Strong’s number (`G3056`, `H430`) in installed dictionaries | `word*`, `--fallbacks`, `--dictionary`, `--language`, `--field=auto\|headword\|form\|strong`, `--places=no` |
| `folio lexicon-search` | `search_lexicon_lemmas` | Search headwords and lemmas across installed dictionaries (exact, script-folded, prefix, substring, or `*` wildcard) with POS filter and distinct senses | `query*`, `--dictionary`, `--language`, `--pos`, `--offset=0`, `--limit=50` |
| `folio lexicon-senses` | `search_lexicon_senses` | Reverse-lookup meanings, glosses, and definitions inside individual numbered senses of installed dictionaries | `query*`, `--dictionary`, `--language`, `--pos`, `--offset=0`, `--limit=50` |
| `folio compact-define` | `look_up_compact_lexicon` | Query an installed offline compact lexical source by form, lemma, or root | `word*`, `dictionary*`, `--field=lemma\|form\|root`, `--exact=no`, `--offset=0`, `--limit=50` |
| `folio attested` | `find_articles_citing` | Find dictionary articles (e.g., LSJ, Lewis & Short) that cite a specific passage | `text*`, `ref*`, `--dictionary`, `--limit=50` |
| `folio woerterbuch` | `german_dictionary` | Look up a headword in the 48 online dictionaries of Wörterbuchnetz (Trier; requires internet) | `word*`, `--dictionary=DWB` |
| `folio lxx` | `septuagint_correspondences` | Inspect MT ↔ LXX structural divergences or extract Hebrew ↔ Greek Septuagint lexical correspondences | `--book`, `--lxx_ref=no`, `--hebrew`, `--greek`, `--query`, `--direction=he_to_grc\|grc_to_he`, `--cooccurrence=yes`, `--limit=10` |

---

## 3. Search, Saved Scopes & Exportable Results

| Command | MCP Tool | Purpose | Key Parameters (`*` = required) |
|---|---|---|---|
| `folio search` | `search_text` | Full-text, lemma, morphology, fuzzy, TEI structural (`in:<tag>`), and CQP search | `text*`, `query*`, `--within`, `--limit`, `--offset=0`, `--order=text\|relevance` |
| `folio scopes` | `search_scopes` | Manage named search scopes (`scope:<name>`) and local query history | `--action=list\|save\|delete\|preview\|history\|clear_history\|pause_history\|resume_history\|star`, `--name`, `--editions`, `--excluded`, `--languages`, `--authors`, `--licences`, `--sources`, `--title_contains`, `--require_lemmas=no`, `--query`, `--label` |
| `folio search-export` | `export_search_results` | Export formula-safe TSV, JSON, or base64 XLSX search matches with context and page provenance | `text`, `query*`, `--format=tsv\|json\|xlsx`, `--limit=200` (`1–2000`), `--context=8`, `--clitic_aware=no` |
| `folio variant-passages` | `research_variant_passages` | Retrieve ranked passage candidates matching required/optional synonym slots across texts | `text`, `--required` (`;` slots, `\|` synonyms), `--optional`, `--layer`, `--min_coverage=60`, `--window=25`, `--order=unordered\|ordered`, `--clitic_aware=yes`, `--cross_passage=no`, `--limit=20` |
| `folio prepare` | `prepare_meaning_search` | Build local semantic vectors for cross-lingual meaning search | `text*`, `--minutes=10` |
| `folio meaning` | `search_by_meaning` | Search by meaning across languages using a sentence or an example passage | `text*`, `--query`, `--from`, `--ref`, `--limit=10` |

---

## 4. Word Study, Concordances & Lexicons

| Command | MCP Tool | Purpose | Key Parameters (`*` = required) |
|---|---|---|---|
| `folio word` | `analyse_word` | Inspect lemma, morphology, Strong’s number, gloss, semantic domain, and CAMeL candidates for a passage | `text*`, `ref*`, `--word`, `--readings=classical\|modern` |
| `folio study` | `word_study` | Perseus/BibleWorks grammatical breakdown for a lemma or Strong’s number | `text*`, `word*`, `--samples=10`, `--offset=0`, `--section`, `--form`, `--morph`, `--anchor` |
| `folio paradigm` | `word_paradigm` | Arrange all attested forms of a lemma into a grammatical paradigm table | `text*`, `word*` |
| `folio kwic` | `corpus_concordance` | Compare word, lemma, or Strong’s counts and 5-word KWIC samples across editions | `text*`, `word*`, `--mode`, `--language`, `--morph`, `--section`, `--limit=5`, `--offset=0` |
| `folio lexicon` | `corpus_lexicon` | Aggregate lemma frequencies, work spread, POS, and glosses across analysed texts | `--text`, `--language`, `--query`, `--pos`, `--min_count=1`, `--limit=50` |
| `folio renderings` | `word_renderings` | Count how a translation renders each occurrence of a source word | `text*`, `word*`, `--with`, `--limit=12`, `--places=2000` |
| `folio phrases` | `find_phrases` | Find recurrent 2–5 word phrases in one text or a corpus, or distinctive phrases against another text | `--text`, `--against`, `--length`, `--min_count=2`, `--find`, `--sort=score\|frequency\|length\|alphabet`, `--limit=50` |
| `folio words` | `word_statistics` | Word frequency, part dispersion, and collocates (or keyness against comparison texts) | `text*`, `--query`, `--within`, `--against`, `--limit=25` |
| `folio names` | `list_names` | List recognized persons, places, and peoples with passage locations | `text*`, `--kind=person\|place\|people\|other`, `--within`, `--limit=50` |

---

## 5. Scholarly Research & Philosophical Terminology

See [Scholarly Tools & Terminology](SCHOLARLY_TOOLS.md) for detailed workflows and examples.

| Command | MCP Tool | Purpose | Key Parameters (`*` = required) |
|---|---|---|---|
| `folio terms` | `terminology_concordance` | 11-language Philosophical Terminology Registry: lookup, whole-work & subcorpus profiling, conceptual progression, edition × concept matrices, cross-language cosine similarity, co-occurrence networks, aligned audits, and Anki decks | `[query]`, `--domain`, `--language`, `--text`, `--ref`, `--with`, `--profile_with`, `--glossary` (`@file`), `--progression=yes`, `--bins=8`, `--matrix=yes`, `--per_thousand=no`, `--similar=no`, `--format=text\|tsv\|csv\|markdown\|json\|anki\|graphml\|dot` |
| `folio identity` | `scholarly_identity` | Resolve four-level canonical scholarly IDs (`author → work → translation → edition`) with multilingual aliases, ambiguity guards, and TSV/Markdown/JSON export | `--text`, `[query]`, `--kind=works\|authors`, `--format=text\|tsv\|markdown\|json` |
| `folio arabic-names` | `search_arabic_names` | Structured Arabic personal-name search across kunya, ism, nasab, laqab, nisba, alias, and reviewed death dates | `[query]`, `--kunya`, `--ism`, `--nasab`, `--laqab`, `--nisba`, `--alias`, `--mode=loose\|strict`, `--death_from`, `--death_through`, `--era=ce\|ah`, `--text` |
| `folio quotations` | `find_quotation_candidates` | Detect verbatim quotation candidates from a source edition inside a citing edition with summary counts | `text*`, `source*`, `--min_tokens=4`, `--limit=50`, `--proclitics=no`, `--format=text\|tsv\|markdown\|json` |
| `folio quote` | `check_quotation` | Locate a quotation in your library and highlight every word that differs from the edition | `quote*`, `--text` |
| `folio citations` | `find_citations` | Extract outgoing explicit citations and incoming backlinks across installed texts | `text*`, `--ref`, `--direction`, `--with`, `--limit=50` |
| `folio dependence` | `search_dependence` | Combined lemma concordance, verbatim quotation, and IDF-weighted paraphrase search | `query*`, `--text`, `--source`, `--match_all=no`, `--min_tokens=4`, `--min_lemmas=3`, `--limit=25` |
| `folio parallels` | `find_parallel_passages` | Find unmarked quotations, borrowed phrases, and parallel accounts by rare shared vocabulary | `text*`, `--ref`, `--with`, `--mode=auto\|exact\|spelling\|lemma`, `--limit=20` |
| `folio shelfmarks` | `reconcile_shelfmarks` | Normalize manuscript shelfmarks & print references (GW, ISTC, VD16–18, USTC, PL/PG) and reconcile catalogue exports with summary counts | `references*` (`@file`), `--conflicts_only=no`, `--format=text\|tsv\|markdown\|json` |
| `folio diplomatic` | `diplomatic_sync` | Return page-synchronized diplomatic & normalized text with verified character offsets | `text*`, `--ref`, `--folio`, `--scan`, `--limit=5`, `--rules=early-print\|medieval`, `--summary=no`, `--format=text\|tsv\|markdown\|json` |
| `folio historical-dict` | `historical_dictionary` | Search the 46-dictionary register, query installed lexicons, or resolve inline citations to canonical work IDs | `[query]`, `--text`, `--language`, `--target_language`, `--citations`, `--limit=20`, `--format=text\|tsv\|markdown\|json` |
| `folio reception` | `trace_reception` | Query reviewed translation, commentary, and reception links, trace downstream chains, map concepts, export Markdown/TSV/Gephi/Graphviz networks, and save scopes | `[query]`, `--trace=no`, `--reviewed=no`, `--direction`, `--relation`, `--save_scope`, `--terms`, `--format=text\|tsv\|markdown\|graphml\|dot\|json` |
| `folio commentary-map` | `commentary_map` | Manage and query declarative bidirectional commentary maps (`.commentary-map.json/.gz` or compact chapter-index JSON) for any base text and its commentaries/supercommentaries (Maimonides, Avicenna, Averroes, Aristotle, Plato, Proclus, etc.) with explicit export gaps, honest unreviewed labels, review overlays, and script-agnostic live incipit attestation (see [COMMENTARY_MAPS.md](COMMENTARY_MAPS.md)) | `--action=auto\|list\|import\|resolve\|coverage\|export\|remove`, `--map` (`<id>` or `@file`), `--id`, `--ref`, `--from`, `--group`, `--gaps_only=no`, `--reviews` (`@file`), `--attest=yes`, `--pack`, `--work`, `--format=text\|markdown\|tsv\|json` |
| `folio edition-concordance` | `edition_concordance` | Manage and query universal declarative multi-edition numbering concordances (`.edition-concordance.json/.gz` or TSV) for any author/work (Eckhart DW/Pfeiffer/*Paradisus*, Plato Stephanus, Aristotle Bekker, Avicenna Cairo/Latin, Averroes, Proclus, etc.) with data-driven prefix normalization, bidirectional scheme crosswalks, diacritic-folded search, coverage stats, and JSON/TSV/Markdown export | `--action=auto\|list\|import\|resolve\|crosswalk\|search\|coverage\|export\|remove`, `--concordance` (`<id>`, `eckhart`, or `@file`), `--id`, `--title`, `--author`, `--ref`, `--from`, `--to`, `--query`, `--pack`, `--author_id`, `--work`, `--format=text\|markdown\|tsv\|json` |
| `folio quran` | `quran` | Read and inspect Quran passages by sura/ayah, Juz, Manzil, Sajdah, Page, Hizb, Ruku, or Flügel (1834) reference with paleographic bare *rasm*, labeled weak-root estimates, sura metadata, and local-import presets (see [QURAN_WORKBENCH.md](QURAN_WORKBENCH.md)) | `--ref=""`, `--text`, `--rasm=no`, `--roots=no`, `--presets=no`, `--format=text\|markdown\|json` |
| `folio tafsir` | `tafsir` | Compare installed Arabic *tafsīr* commentaries by verse/range with century, tradition, and tier filters plus automated extraction of Qurʾānic lemmata, *isnād* report verbs, cited classical authorities, and poetic *šawāhid* | `--ref` *(req)*, `--tradition`, `--century`, `--tier=all\|A\|B`, `--analyze=yes`, `--format=text\|markdown\|json` |
| `folio qiraat` | `qiraat` | Inspect canonical 7/10/14 *qirāʾāt* readers and Companion codices, parse structured TSV or installed readings packs, classify *rasm*/dotting/vocalization diffs, compute pairwise agreement matrices, and export TEI `<listApp>` or Markdown | `--ref=""`, `--apparatus` (`@file`), `--readers=no`, `--agreement=no`, `--format=text\|markdown\|tei\|json` |
| `folio quran-witnesses` | `quran_witnesses` | List landmark early Quranic IIIF codices (BnF Gallica, QDL/BL, Corpus Coranicum, CUDL) with tier gating, resolve manuscript URLs, and convert CE ↔ AH dates | `--url=""`, `--year_ce`, `--year_ah`, `--format=text\|markdown\|json` |
| `folio quran-parallels` | `quran_parallels` | Query the curated, non-prescriptive Comparative Loci Registry linking Quranic passages to Hebrew Bible, New Testament, Rabbinic, and Syriac/Late-Antique motifs | `--ref=""`, `--tradition=hebrew-bible\|new-testament\|rabbinic\|syriac-late-antique`, `--format=text\|markdown\|json` |
| `folio mutashabihat` | `quran_mutashabihat` | Find internal Quranic phrase parallels (*mutašābihāt al-Qurʾān*) via offline word n-grams, Jaccard similarity, and optional bare-*rasm* comparison (QUL parity) | `--ref` *(req)*, `--text`, `--ngram=3`, `--by_rasm=no`, `--limit=20`, `--format=text\|markdown\|json` |
| `folio tajwid` | `quran_tajwid` | Run deterministic classical Ḥafṣ *taǧwīd* rule analysis (*ġunna*, *qalqala*, *iẓhār*, *idġām*, *iqlāb*, *iḫfāʾ*, *madd muttaṣil*, *lām šamsiyya*) on a verse or vocalized Arabic string | `--ref=""`, `--text`, `--arabic=""`, `--format=text\|markdown\|json` |
| `folio isnad` | `quran_isnad` | Extract ordered *isnād* narrator chains from installed tafsīrs or inline Arabic, rank common links (*madār*), trace shortest paths, and export GraphML, Graphviz DOT, Markdown, or JSON | `--ref=""`, `--arabic=""`, `--from=""`, `--to=""`, `--format=text\|markdown\|dot\|graphml\|json` |
| `folio quran-research` | `quran_research` | Run CrispFolio’s 10-stage read-only audited Quranic research dossier pipeline (divisions, *rasm*, *taǧwīd*, morphology/roots, *mutašābihāt*, *qirāʾāt*, *tafsīr*+*isnād*, IIIF codices, comparative loci, adversarial audit) | `--ref` *(req)*, `--text`, `--format=markdown\|text\|json` |
| `folio semitic-cognates` | `semitic_cognates` | Layer 2 comparative Semitic root & cognate aligner across Arabic (`ar`), Hebrew (`hbo`), Aramaic (`arc`), Syriac (`syr`), and Geʿez (`gez`) with phonological sound-shift skeletons, 36-entry liturgical/theological lexicon, and anti-parallelomania scoring (see [INTERTEXT_RECEPTION.md](INTERTEXT_RECEPTION.md)) | `text_a*`, `--lang_a=ar`, `text_b*`, `--lang_b=hbo`, `--lexicon=no`, `--format=text\|markdown\|json` |
| `folio intertext-discover` | `intertext_discover` | Layer 1+2 non-verbatim cross-tradition candidate discovery via distinctive translation-pivot IDF (suppressing monotheistic tropes), narrative motif tagging, Semitic cognate clustering, and optional `--semantic=yes` `MeaningIndex` / `CrispEmbed` dense cosine fusion (`meaning`, `meaning-large`, `meaning-semitic`) | `--query=""`, `--text=""`, `--ref=""`, `--language=en`, `--targets=""`, `--semantic=no`, `--model=""`, `--limit=10`, `--format=text\|markdown\|json` |
| `folio intertext-graph` | `intertext_graph` | Layer 4 typed cross-tradition intertextual knowledge graph (merging canonical links with local Corpus Coranicum TUK TEI, Sefaria CSV/JSON, and BIBLINDEX CSV), multi-hop reception chain tracing, 3 automated guardrails (parallelomania, orality, anachronism), and RDF/Turtle, TEI `<linkGrp>`, GraphML, DOT, Markdown, and JSON export | `--ref=""`, `--tuk` (`@file`), `--sefaria` (`@file`), `--biblindex` (`@file`), `--chains=yes`, `--corpora=no`, `--format=text\|markdown\|turtle\|tei\|graphml\|dot\|json` |
| `folio related-passages` | `related_passages` | Cross-language and cross-work semantic, contextual, and related-passage retrieval (`MeaningIndex.crossLanguageRankings` v3) across installed multilingual texts (`meaning`, `meaning-large`, `meaning-semitic`) with IDF asymmetric containment, bidirectional stemming, ordered bigrams, alignment-gated counterpart suppression, pericope exclusion, RRF, non-parallel Semitic cognate fusion, optional same-language cross-work matching (`--same_language`), and same-section context blending (`--window`) without reference IDs | `text*`, `ref*`, `--targets=""`, `--mode=related\|context\|similarity\|all`, `--model=""`, `--limit=5`, `--minimum=0`, `--same_language=auto\|yes\|no`, `--window=0`, `--format=text\|markdown\|json` |

---

## 6. Digital Humanities, Textometry & Text Reuse

See [Digital Humanities Workbench](DH_WORKBENCH.md) for detailed workflows and GUI usage.

| Command | MCP Tool | Purpose | Key Parameters (`*` = required) |
|---|---|---|---|
| `folio aggregate` | `aggregate_tei_structure` | Count and group preserved TEI tags (`<cit>`, `<quote>`, `<persName>`, etc.) in 1D or 2D cross-tabs ($\chi^2$, Cramér’s $V$) | `text*`, `--tag=*`, `--group_by=tag`, `--col_by`, `--limit=50`, `--samples=3`, `--format=text\|csv\|markdown` |
| `folio tei-extract` | `extract_tei_elements` | BaseX/eXist-db-style structured TEI element extraction with nested child tags (`quote`, `bibl`, `ref`), attributes, `<said @who>` speakers, and regex filters | `text*`, `--selector=cit`, `--children=quote,bibl,ref`, `--where_attr`, `--where_pattern`, `--limit=100`, `--format=table\|csv\|tsv\|markdown\|json` |
| `folio tei-network` | `tei_cooccurrence_network` | Build undirected weighted co-occurrence networks of TEI entities (`<persName>`, `<placeName>`, `<bibl>`) by passage or container tag | `text*`, `--tag=persName`, `--group_by=auto\|text\|@ref\|@key\|@corresp\|@who`, `--unit=passage`, `--min_weight=1`, `--format=table\|graphml\|dot\|csv` |
| `folio concordance` | `corpus_kwic_concordance` | Sortable KWIC concordance (CQP + TEI + Graph filtering), dispersion barcodes, random thinning, and L3..R3 breakdowns | `text*`, `query*`, `--sort=right1\|left1..left3\|right1..right3\|node\|document\|gdex`, `--window=5`, `--structure`, `--graph_node`, `--sample=0`, `--seed=42`, `--breakdown`, `--limit=50`, `--format=text\|json\|csv\|tsv` |
| `folio textometry` | `corpus_textometry` | Lexical richness (TTR, MATTR, hapax), 5-metric collocations, dispersion (Juilland’s D, Gries’s DP), and 2D Correspondence Analysis (scoped to selected original tokens) | `text*`, `--query`, `--part`, `--structure`, `--graph_node`, `--metric=logdice\|mi\|mi3\|tscore\|ll`, `--window=5`, `--min_freq=2`, `--opportunity=token-context\|legacy-window`, `--ca=no`, `--ca_max_rows=0`, `--ca_max_columns=100`, `--limit=25` |
| `folio vocab-growth` | `corpus_vocab_growth` | Cumulative Vocabulary Growth Curve $V(N)$, hapax $V_1(N)$, Heaps’s Law ($K, \beta$), and Zipf $\alpha$ | `text*`, `--structure`, `--graph_node`, `--steps=20`, `--format=text\|json\|csv` |
| `folio keyness` | `corpus_keyness` | Dispersion-aware keywords (Dunning $G^2$, Log Ratio, %DIFF, BIC, Range %, Gries’s DP, Welch’s $t$) | `--text`, `--reference`, `--unit=auto\|lemma\|word\|pos\|morph\|deprel\|bigram\|trigram`, `--structure`, `--graph_node`, `--sort=ll\|logratio\|pctdiff\|welcht`, `--limit=30` |
| `folio matrix` | `corpus_dfm` | Build Document-Feature Matrices (`docs × features`) + `docvars` and starter R/Python scripts | `text*`, `--unit=auto`, `--weighting=raw\|per10k\|tfidf`, `--by_part=no`, `--min_freq=1`, `--max_features=250`, `--structure`, `--graph_node`, `--queries`, `--format=summary\|csv\|tsv\|mtx\|docvars\|r\|python` |
| `folio sketch` | `word_sketch` | Declarative UD Word Sketch (LogDice, GDEX examples, diachronic sketches, and 2-hop collocation networks) | `text*`, `word*`, `--limit=15`, `--pos`, `--structure`, `--graph_node`, `--grammar`, `--gdex=yes`, `--over_time=no`, `--bins=3`, `--network=no\|yes\|dot\|graphml` |
| `folio sketch-diff` | `word_sketch_diff` | Compare two words (or one word across two subcorpora) by grammatical relation and $\Delta$LogDice | `text*`, `word*`, `other*`, `--against`, `--limit=15` |
| `folio thesaurus` | `word_thesaurus` | Distributional thesaurus ranking vocabulary items by cosine similarity over shared dependency/collocate profiles | `text*`, `word*`, `--window=3`, `--limit=20` |
| `folio trends` | `word_trends` | Relative-frequency trajectories across segments or parts with Mann–Kendall $\tau$, Spearman $\rho$, OLS slope/$R^2$, and Pettitt change-point shift | `text*`, `words*`, `--segments=10`, `--by_part=no` |
| `folio diachronic` | `corpus_diachronic` | Track words, lemmas, or CQP constructions across chronological time bins with explicit gap bins, undated-text disclosure, document-level 95% CIs, OLS/Pettitt shifts, early-vs-late period contrasts, and CSV/SVG export | `text*`, `queries*`, `--bin_years=100`, `--from_year`, `--to_year`, `--language`, `--author`, `--contrast_split`, `--format=text\|json\|csv\|svg` |
| `folio ngrams` | `corpus_ngrams` | Contiguous $n$-grams and $k$-skip lexical bundles with range, rate per 10k, and joint PMI | `text*`, `--n=3` (`2..6`), `--skip=0` (`0..3`), `--contains`, `--starts_with`, `--structure`, `--graph_node`, `--min_freq=2`, `--min_range=1`, `--limit=40`, `--format=text\|json\|csv` |
| `folio stylometry` | `corpus_stylometry` | Burrows’s Delta (Cosine, Classic, Quadratic) over z-scored MFW with Neighbor-Joining Newick tree | `text*`, `--target`, `--mfw=100`, `--metric=cosine\|classic\|quadratic`, `--by_part=no`, `--format=text\|json\|csv\|newick` |
| `folio cluster` | `corpus_cluster` | Principal Component Analysis (coordinates, explained variance, feature loadings) and K-Means++ / hierarchical clustering (`ward`, `average`, `complete`) with Silhouette score and Newick dendrogram | `text*`, `--method=ward\|average\|complete\|kmeans\|pca`, `--k=3`, `--unit=auto`, `--weighting=tfidf`, `--by_part=no`, `--max_features=250`, `--seed=42`, `--format=text\|json\|csv\|newick` |
| `folio rolling-style` | `corpus_rolling_stylometry` | Sliding-window authorship attribution across a target text against reference editions with detected style-shift breakpoints | `target*`, `references*`, `--window=500`, `--step=250`, `--mfw=100`, `--metric=cosine\|classic\|quadratic`, `--format=text\|json\|csv` |
| `folio topic-model` | `corpus_topic_model` | Deterministic Collapsed Gibbs LDA or TF-IDF NMF topic modeling with FREX exclusivity, UMass/NPMI coherence, diachronic topic proportions, top representative passages, and CSV/R/Python exports | `text*`, `--algorithm=lda\|nmf`, `--topics=5`, `--unit=auto\|pack\|passage\|chunk`, `--feature=auto`, `--chunk_tokens=120`, `--min_df=2`, `--max_df_ratio=0.85`, `--stopwords=yes`, `--pos`, `--iterations=80`, `--seed=42`, `--format=text\|markdown\|topics_csv\|docs_csv\|r\|python\|json` |
| `folio authorship` | `corpus_authorship` | Equal-slice Craig’s Zeta distinctive vocabulary, Koppel & Winter General Impostors authorship verification (with calibrated abstention zone), and multi-MFW Bootstrap Consensus stylometry | `mode*` (`zeta\|impostors\|consensus`), `target*`, `candidates*`, `--impostors`, `--metric=cosine\|burrows\|minmax`, `--feature=auto`, `--mfw=200`, `--mfw_bands=50,100,150,200,300`, `--slice_tokens=200`, `--iterations=80`, `--low_threshold=0.35`, `--high_threshold=0.65`, `--seed=42`, `--format=text\|markdown\|csv\|json` |
| `folio grammar-profile` | `corpus_grammar_profile` | Corpus-wide UPOS & morphological feature distributions, entropy, MDD/NDD dependency distance, tree depth, branching, subordination, non-projectivity, verb valency frames, and comparative syntactic keyness ($G^2$ / Log Ratio) with explicit coverage disclosure | `text*`, `--reference`, `--verb`, `--include_punct=no`, `--max_frames=20`, `--max_contrasts=25`, `--format=text\|markdown\|csv\|r\|python\|json` |
| `folio reuse` | `corpus_text_reuse` | Corpus-wide verbatim, OCR-resilient character $k$-gram, Tesserae literary/conceptual allusion, and cross-lingual paraphrase reuse detection with overlap-density communities, Passim consensus alignment, borrowing heatmaps, directed rankings, and licence-screened AI triage | `text*`, `--against`, `--mode=hybrid\|verbatim\|allusion\|tesserae\|paraphrase\|all`, `--feature=auto\|char\|surface\|spelling\|lemma\|domain`, `--min_tokens=4`, `--unattributed=no`, `--common_source`, `--min_cosine=0.72`, `--directed=no\|yes`, `--ranking=no\|yes`, `--cluster=yes`, `--min_overlap=0.35`, `--cluster_align=no`, `--verify_ai=no`, `--align=no`, `--promote=no`, `--heatmap=no\|csv\|svg`, `--use_index=no`, `--limit=30` |
| `folio eval-reuse` | `evaluate_text_reuse` | Evaluate saved directed text-reuse rankings against versioned held-out adjudication bundles (per-query Recall@1/5/10, MRR, span overlap, global review budget) or live lexical configurations against CSV/TSV/JSON gold pairs | `[text]`, `--rankings` (`@file`), `--split=test\|held_out\|dev\|train`, `gold*` (`@file`), `--mode=hybrid\|verbatim\|allusion\|tesserae\|all`, `--feature=auto`, `--min_tokens=4`, `--directed=no`, `--limit=100`, `--format=text\|json\|markdown` |
| `folio adjudicate` | `adjudicate_annotations` | Export shuffled blinded review packets (SHA-256 stamped), merge offline multi-reviewer decisions with edition-drift checks, compute IAA (Raw, Cohen’s $\kappa$, Fleiss’s $\kappa$, Krippendorff’s $\alpha$, span IoU), and export versioned held-out gold sets | `--action=blind\|merge\|agreement\|export-gold`, `--text`, `--reviews` (`@file`), `--other_reviews` (`@file`), `--mode=hybrid`, `--seed=42`, `--include_notes=no`, `--format=text\|json\|markdown\|csv\|jsonl` |
| `folio intertext-network` | `corpus_intertext_network` | Build a multi-evidence intertextuality network keeping explicit citations, lexical reuse, allusions, semantic paraphrases, and reviewed links distinct, with chronology/direction uncertainty, competing common sources, unmatched bridges, shared Layer-4 guardrails & multi-hop reception chains, and filter-preserving CSV/GraphML/DOT/RDF-Turtle/TEI exports | `text*`, `--evidence=all\|explicitCitation\|lexical\|allusive\|semantic\|reviewed`, `--mode=hybrid\|verbatim\|allusion\|tesserae\|all`, `--common_source`, `--reviews` (`@file`), `--min_weight=0.0`, `--uncertain_only=no`, `--include_unmatched=yes`, `--guardrails=no`, `--chains=no`, `--format=text\|json\|csv\|graphml\|dot\|turtle\|tei` |
| `folio citation-graph` | `corpus_citation_graph` | Directed intertextual citation & reuse network for Gephi (`graphml`), Graphviz (`dot`), or CSV | `text*`, `--include_reuse=no`, `--format=text\|json\|graphml\|dot\|csv` |
| `folio research` | `corpus_research` | Run a read-only version 1 JSON research recipe (coverage, grammatical features, keyness, KWIC, sketch, reuse, semantic parallels, and expected-result checks) with pinned SHA-256 digests, CSV table selection, and methods reports (see [RESEARCH.md](RESEARCH.md)) | `recipe*` (`@file`), `--table`, `--format=run\|recipe\|methods\|verify` |
| `folio study-job` | `manage_study_jobs` | Run, pause, cancel, retry, resume, and retrieve large background study jobs with shared deterministic job IDs, atomic step/batch checkpoints, memory budgets, and automatic stale-result invalidation (see [RESEARCH.md](RESEARCH.md)) | `--action=list\|run\|start\|status\|resume\|retry\|cancel\|result\|delete`, `--job_id`, `--recipe` (`@file`), `--table`, `--format=run\|recipe\|methods\|verify`, `--memory_budget_mb=128`, `--batch_size=0`, `--max_steps=0`, `--force_restart=no` |
| `folio study-benchmark` | `run_study_benchmark` | Run the reproducible expected-vs-observed benchmark suite (CQP/AntConc/Sketch Engine/quanteda parity, UD eval, stratified reuse Recall@K & hard-negative FP rates, HNSW vs. exact cosine, split-hygiene leakage audit, cold/warm timings) or a custom JSON manifest | `--suite=builtin`, `--manifest` (`@file`), `--manifest_path`, `--seed=42`, `--timings=yes\|no`, `--format=text\|markdown\|csv\|json\|failures\|verify` |
| `folio study-scale` | `study_scale` | Measure multi-scale indexing, index bytes, peak RSS (VM), separate first-visible-hit vs. full-query p50/p95 latency, hardware/sample counts, and mid-flight cancellation + restart table/review-key parity across distinct works (`100k`, `1M`) or installed texts | `--scales=10000,100000`, `--text`, `--query`, `--samples=9`, `--seed=42`, `--check_cancel=yes\|no`, `--format=text\|markdown\|csv\|json` |
| `folio study-diff` | `study_diff` | Compare two pinned `study-benchmark`, `study-scale`, or `corpus_research` JSON runs for regressions, improvements, timing deltas, and review-key changes while omitting private notes and restricted passage text | `--baseline*` (`@file`), `--candidate*` (`@file`), `--baseline_label`, `--candidate_label`, `--tolerance=0.0001`, `--changed_only=no\|yes`, `--format=text\|markdown\|csv\|json\|verify` |
| `folio reuse-budget` | `reuse_budget_eval` | Evaluate lexical, exact-cosine semantic, indexed-HNSW semantic (on identical vectors), hybrid (RRF), and optional pinned external (e.g. Passim) reuse runs at a fixed review budget across strata (Latin quotations, OCR noise, paraphrase, translated pairs, boilerplate, topical overlap, shared sources) with Wilson 95% CIs and side-by-side misses & competing sources | `--dataset=builtin\|@file`, `--external=builtin\|none\|@file`, `--budget=10`, `--seed=42`, `--format=text\|markdown\|misses\|csv\|json` |
| `folio notebook` | `research_notebook` | Create, headlessly replay, round-trip (`.folio` ↔ JSON), save named subcorpora with inclusion/exclusion counts, and export sanitized public Markdown/Methods/R/Python notebook bundles | `--action=init\|replay\|to-script\|from-script\|subcorpus\|export`, `--notebook` (`@file`), `--text`, `--title`, `--name`, `--query`, `--include_private=no`, `--format=text\|json\|markdown\|folio\|bundle` |
| `folio hypotheses` | `suggest_research_hypotheses` | Rank unusual constructions, diachronic shifts, and possible literary allusions against an explicit reference corpus with BH-FDR + Bonferroni multiple-testing controls, alternative explanations, fail-closed AI permission checks, strict human-review gating, and Precision@K budget evaluation | `text*`, `reference*`, `--kinds=all\|construction\|shift\|allusion`, `--fdr_alpha=0.05`, `--budget=20`, `--bin_years=100`, `--common_source`, `--assistant_model`, `--gold_keys` (`@file`), `--format=text\|json\|markdown\|csv` |
| `folio index` | `manage_corpus_indexes` | Build, inspect, query, or clear persistent multi-pack sidecar indexes (`.folio-cidx` with decomposed UD `feat.*` columns, `.folio-ridx` winnowing shingles, `.folio-ann` HNSW vectors) with SHA-256 incremental updates | `--action=status\|build\|rebuild\|query\|clear`, `--kind=all\|cidx\|ridx\|ann`, `--text=all`, `--query`, `--feature=auto\|char\|spelling\|lemma\|surface`, `--limit=50` |
| `folio appendix` | `methods_appendix` | Generate a Zenodo-ready Methods Appendix (SHA-256 pack receipts, licences, `.folio` script) or ready-to-run R/Python bridge clients | `text*`, `--title`, `--script`, `--format=markdown\|zenodo\|json\|r-client\|python-client`, `--base_url=http://127.0.0.1:7420` |

---

## 7. Annotated Corpus Graphs & Stand-Off Overlays

See [Corpus Graphs & Overlays](CORPUS_GRAPH.md) for the query syntax and overlay workflows.

| Command | MCP Tool | Purpose | Key Parameters (`*` = required) |
|---|---|---|---|
| `folio profile` | `describe_corpus` | Offline schema summary, node types, overlap matrix, `otext` display formats, feature distributions, and verified example queries | `text*`, `--top=10`, `--samples=3`, `--format=json\|markdown` |
| `folio features` | `list_features` | Inventory of all token layers, node features, and edge features | `text*`, `--kind=all\|node\|token\|edge` |
| `folio values` | `feature_values` | Frequency distribution, tagset glosses, and sample nodes for one token, node, or edge feature | `text*`, `feature*`, `--type`, `--limit=30` |
| `folio graph-search` | `search_graph` | Run a Text-Fabric-style structural/topological `GraphQuery` | `text*`, `query*`, `--count_only=no`, `--dry_run=no`, `--offset=0`, `--limit=25`, `--format=text\|tsv\|json`, `--fmt`, `--features` |
| `folio node` | `inspect_node` | Inspect one node by ID—or list all covering nodes for a passage `--ref`—with features, edges, siblings, and context | `text*`, `node`, `--ref`, `--type`, `--limit=50`, `--context=yes`, `--fmt` |
| `folio traverse` | `traverse_graph` | Walk `levUp`, `levDown`, `overlapping`, `crossing`, `next`, `prev`, or any edge from a node | `text*`, `node*`, `relation*`, `--direction=out\|in`, `--type`, `--limit=50`, `--fmt` |
| `folio graph-aggregate` | `aggregate_graph` | Exact 1D frequency counts or 2D cross-tabulations over `GraphQuery` matches | `text*`, `query*`, `group_by*`, `--cross_by`, `--node_index=0`, `--cross_node_index`, `--format=text\|tsv\|csv\|json` |
| `folio doc` | `document_corpus` | Generate verified Markdown or JSON corpus documentation (offline, or opt-in LLM enrichment) | `text*`, `--service`, `--format=markdown\|json` |
| `folio overlays` | `list_graph_overlays` | List attached `.folio-layer` overlays with licences, or detach one | `text*`, `--remove` |
| `folio import-overlay` | — | Compile external Text-Fabric (`.tf`) modules into a stand-off `.folio-layer` overlay | `<base-text>*`, `<files…>*`, `--id`, `--title`, `--language`, `--licence`, `--attribution`, `--source`, `--out`, `--again` |

---

## 8. Textual Criticism, Collation, Stemmatology & Publishing

| Command | MCP Tool | Purpose | Key Parameters (`*` = required) |
|---|---|---|---|
| `folio apparatus` | `critical_apparatus` | Extract, filter, summarize, and export structured critical apparatus entries, or compute witness agreement matrices | `text*`, `--ref`, `--kind`, `--witness`, `--overlapping=no`, `--uncertain`, `--agreement=no`, `--format=text\|tsv\|markdown\|json` |
| `folio annotate-apparatus` | `edit_critical_apparatus` | Add a persistent `criticus`, `fontium`, `testimoniorum`, or `commentary` apparatus entry to an edition | `text*`, `stream*`, `body*`, `--passage`, `--token`, `--end_token`, `--witnesses`, `--source_ref`, `--category`, `--note` |
| `folio variants` | `find_variant_readings` | Filter critical apparatus readings by witness siglum, kind, Strong’s number, or morphology | `text*`, `--within`, `--witness`, `--kind`, `--strong`, `--morph`, `--offset=0`, `--limit=50` |
| `folio states` | `read_text_state` | List text witnesses/correctors/draft states or reconstruct a passage as one witness reads it | `text*`, `--state`, `--ref`, `--limit=50` |
| `folio witness` | `add_witness` | Collate an installed transcript into an edition as a named witness | `text*`, `sign*`, `--transcript`, `--name`, `--spelling=yes`, `--remove=no` |
| `folio reading` | `set_reading` | Record or remove a witness reading, omission, or lacuna at a passage | `text*`, `ref*`, `witnesses*`, `--words`, `--after`, `--before`, `--nth`, `--reading`, `--lost=no`, `--kind`, `--note`, `--by`, `--remove=no` |
| `folio arose` | `set_reading_descent` | Record editorial priority (`reading` arose `from` older reading) for CBGM genealogy | `text*`, `ref*`, `reading*`, `--from`, `--words`, `--open=no`, `--remove=no` |
| `folio family` | `witness_family` | Run Coherence-Based Genealogical Method (CBGM) textual flow analysis | `text*`, `--witness`, `--ref`, `--within`, `--original=no`, `--hands=no`, `--least=33`, `--limit=20` |
| `folio collate` | `collate_witnesses` | Anchor-based two-witness word collation (flagging omissions, insertions, spelling, punctuation) | `text*`, `witness*`, `--ref`, `--witness_ref`, `--layer=text`, `--witness_layer`, `--spelling=yes`, `--punctuation=yes`, `--limit=50` |
| `folio collate-multi` | `collate_multiple_witnesses` | Collate 2+ witnesses simultaneously into a variant graph (table, TEI, Stemmaweb GraphML, DOT, CSV) | `text*`, `--ref`, `--refs`, `--spelling=yes`, `--format=table\|tei\|graphml\|dot\|csv` |
| `folio stemma` | `witness_stemma` | Phylogenetic stemmatology (Neighbor-Joining, UPGMA, Fitch parsimony, bootstrap, Split Decomposition) | `--text`, `--graphml`, `--method=splits\|nj\|upgma`, `--ignore_orthographic=yes`, `--bootstrap=0` (`0..500`), `--export=summary\|newick\|nexus\|splits-nexus\|agreement-csv` |
| `folio stemma-diagnostics` | `stemma_diagnostics` | Outgroup/midpoint rooting, NJ-vs-UPGMA Robinson–Foulds distance, PAUP* per-site CI/RI homoplasy diagnostics, and vector SVG stemma rendering | `text*`, `--root=midpoint\|none\|<witness>`, `--bootstrap=0` (`0..200`), `--format=text\|svg\|csv\|newick\|json` |
| `folio publish` | `publish_critical_edition` | Publish a 4-stream critical edition as a standalone HTML5 web edition (with witness switcher & SVG stemma), Typst source, or LaTeX `reledmac` source | `text*`, `--translation`, `--format=web-edition\|typst\|reledmac` |
| `folio manuscripts` | `manuscript_readings` | Query New Testament Virtual Manuscript Room (INTF Münster) apparatus or single-MS transcriptions (requires internet) | `--ref`, `--witness`, `--witnesses=20`, `--whole=no` |
| `folio screen` | `screen_text` | Run mechanical transcription QA checks (abbreviations, long-s, ligatures, stray scripts, hyphen seams, variants) | `text*`, `--layer=text\|edition`, `--kind`, `--allow`, `--variants=2`, `--limit=50` |
| `folio expand` | `expand_diplomatic` | Derive a provenance-tagged normalized `edition` layer (or model-backed expanded pack) without modifying diplomatic text | `text*`, `--from`, `--abbreviations` (`@file`), `--spelling` (`@file`), `--allow`, `--long_s=yes`, `--ligatures=yes`, `--capital_v=no`, `--model`, `--recognizer`, `--mode=expand\|normalize`, `--id`, `--folios`, `--redo` |
| `folio correct` | `correct_misreadings` | Correct OCR misreadings using proofread reference texts of the same language and period | `text*`, `--from`, `--id` |

---

## 9. Language Analysis, Diacritics, Metre & OCR

| Command | MCP Tool | Purpose | Key Parameters (`*` = required) |
|---|---|---|---|
| `folio analyse` | `analyse_words` | Run local POS, lemma, morphology, dependency, and NER tagging (or copy annotations from another edition) | `text*`, `--model`, `--from` |
| `folio lemmas` | `assign_lemmas` | Assign dictionary forms (lemmas) to every word of a text | `text*` |
| `folio meanings` | `add_meanings` | Attach contextual word senses and semantic domains from an installed UBS dictionary | `text*`, `--for=en\|fr\|es\|pt` |
| `folio syntax` | `read_syntax` | Display sentence dependency trees for a passage | `text*`, `ref*`, `--limit=5` |
| `folio correct-token` | `correct_ud_token` | Inspect or edit Universal Dependencies fields on a single token and save with provenance | `text*`, `token*`, `--lemma`, `--pos`, `--xpos`, `--morph`, `--head`, `--relation`, `--ner` |
| `folio eval-ud` | `evaluate_ud_annotations` | Score UD predictions (UPOS, XPOS, UFeats, Morph F1, Lemma, UAS, LAS, per-deprel F1, per-metric denominators) against a gold treebank, CoNLL-U file, or multi-treebank benchmark manifest (`ud_checks`) in `pretokenized` or `raw_text` mode | `--predicted`, `--gold`, `--predicted_conllu` (`@file`), `--gold_conllu` (`@file`), `--manifest` (`@file`), `--alignment=pretokenized\|raw_text`, `--max_mismatches=30`, `--format=text\|json\|markdown\|verify` |
| `folio tag-external` | — | Pipe a pack as CoNLL-U through UDPipe, Stanza, spaCy, CLTK, TreeTagger, COMBO, or `--cmd` (in-place or `--as-overlay`) | `<text>*`, `--backend`, `--model`, `--cmd`, `--as-overlay`, `--overlay-id`, `--licence`, `--json` |
| `folio nlp` | — | Run local CrispNLP helper on UTF-8 text from stdin and emit JSON predictions | `<ar\|grc\|he\|fa\|la\|he-biblical\|…>*`, `--without-vowels` (Arabic) |
| `folio inspect` | `inspect_words` | Offline word inspection (folding, transliteration, possible Arabic roots, Greek/Latin hexameter) without any installed pack | `language*` (`ar\|grc\|he\|fa\|la`), `words*` |
| `folio metre` | `scan_metre` | Display verified or suggested Greek/Latin hexameter scansion for a passage | `text*`, `ref*`, `--limit=20` |
| `folio arud` | — | Scan vowelled Arabic verses from stdin into JSON metre reports (requires `crisp-arud`) | *(reads stdin)* |
| `folio prosody-overlay` | `prosody_overlay` | Compile Greek/Latin hexameter or Arabic *arūḍ* metre reports into a stand-off `.folio-layer` overlay (and optional CQP token layers) | `text*`, `--overlay_id`, `--mixed=no`, `--arud_json`, `--attach=yes`, `--materialize=no` |
| `folio marks` | `add_marks` | Add Hebrew niqqud, Arabic vowel signs, or Greek accents to supplied words or a passage | `--words`, `--text`, `--ref`, `--language`, `--from`, `--accents=no`, `--case_endings=yes`, `--model=yes`, `--limit=20` |
| `folio add-marks` | `store_marks` | Store vocalization/accent marks beside a whole text without modifying base characters | `text*`, `--from`, `--model=yes` |
| `folio choose-reading` | `choose_reading` | Inspect or override doubtful vocalization readings stored by `add-marks` | `text*`, `ref*`, `--reading`, `--which`, `--everywhere=no` |
| `folio marks-evidence` | `diacritic_evidence` | Audit diacritic/case-ending provenance on an edition, or filter installed texts by century/genre/provenance | `--text`, `--language`, `--author`, `--genre`, `--century_min`, `--century_max`, `--transcription=ocr\|diplomatic\|critical\|manual` |
| `folio transcribe` | — | Diplomatically transcribe scans or IIIF manifests with CrispEmbed HTR or two-pass LLM OCR | `<inputs…>*`, `--id*`, `--recognizer`, `--segmenter`, `--layout-model`, `--engine=auto`, `--crop=band\|polygon-mask\|baseline`, `--doubt=0.75`, `--redo=nothing\|doubtful\|all`, `--folios`, `--threads=4`, `--json` |
| `folio historical-ocr` | — | Batch-convert historical scans or saved OCR to ALTO, TEI, and diplomatic packs | Run `folio help historical-ocr` for full options |
| `folio witness-ocr` | — | Run a pinned OCR job plan with a configured worker | `<plan.witness-ocr.json>*`, `--out*` |

---

## 10. Translation & Alignment

| Command | MCP Tool | Purpose | Key Parameters (`*` = required) |
|---|---|---|---|
| `folio align` | `align_translation` | Word-align a translation to its source (with optional sentence matching and anchors) | `text*`, `translation*`, `--model`, `--semantic`, `--anchors` |
| `folio alignment-export` | `export_alignment_exchange` | Export portable many-to-many word alignments with provenance and reader edits | `text*`, `target*`, `--limit=50` |
| `folio translate` | `machine_translate` | Translate passages using an installed on-device model or a configured service | `text*`, `ref*`, `--to=en`, `--model`, `--limit=5`, `--save` |
| `folio translate-text` | `translate_whole_texts` | Translate whole texts resumingly with quality checks and optional cost dry-run (`only_count=yes`) | `text*`, `--to=en`, `--model`, `--ref`, `--redo=nothing\|doubtful\|all`, `--notes`, `--wishes`, `--minutes=10`, `--parallel`, `--only_count` |
| `folio check` | `check_translation` | Audit a translation for missing numbers, repetitions, script errors, glossary misses, and semantic drift | `text*`, `translation*`, `--minutes=10`, `--limit=20` |
| `folio services` | — | Configure BYOK translation/LLM providers whose API keys remain in environment variables | `list` (default), `models <provider>`, `add <name> --provider=… [--model] [--address] [--variable]`, `remove <name>` |

---

## 11. Vocabulary & Grammar Learning

See [Corpus-Based Learning](LEARNING.md) and [Anki Integration](LEARNING-ANKI.md).

| Command | MCP Tool | Purpose | Key Parameters (`*` = required) |
|---|---|---|---|
| `folio learn-deck` | `learning_deck` | Rank exact edition lemmas by running-token frequency | `text*`, `--editions`, `--ref`, `--limit=100` |
| `folio learn-coverage` | `learning_coverage` | Compute token-weighted vocabulary coverage against an explicit learner profile | `text*`, `--profile` (`@file`), `--editions`, `--ref`, `--limit=10` |
| `folio learn-sections` | `learning_sections` | Rank books/chapters by vocabulary readiness and suggest highest-impact next lemmas | `text*`, `--profile` (`@file`), `--ref`, `--depth=2`, `--limit=20`, `--suggestions=5` |
| `folio learn-preferences` | `learning_preferences` | Return an updated learner profile JSON with new pace or multiple-choice preferences | `--profile` (`@file`), `--new`, `--multiple=yes\|no` |
| `folio learn-review` | `learning_review` | Build a due/new review queue (vocabulary, parsing, inflection, principal parts, syntax) | `text*`, `--profile` (`@file`), `--skill`, `--saved_only`, `--new`, `--multiple`, `--limit=20` |
| `folio learn-answer` | `learning_answer` | Grade an answer (or declare/enroll/save a word) and return the updated learner profile JSON | `text*`, `id*`, `--profile` (`@file`), `--context`, `--answer`, `--mode=typed\|assisted\|incorrect\|declare\|undeclare\|enroll\|save\|unsave` |
| `folio learn-tsv` | `learning_tsv` | Export source-attributed Anki TSV flashcards | `text*`, `--identity=basic\|stable` |

---

## 12. Import, Export, Scripting, Data Bridge & MCP Server

| Command | Purpose | Key Parameters (`*` = required) |
|---|---|---|
| `folio import` | Import local files, folders, ZIP archives, or `.folio-layer` overlays | `[format]`, `<paths…>*`, `--id`, `--title`, `--author`, `--edition`, `--language`, `--licence`, `--attribution`, `--source`, `--manifest`, `--base`, `--prefix`, `--graph`, `--again`, `--entities`, `--codes`, `--footnotes` |
| `folio export` | Export a text (alone, side-by-side, interlinear, or into an original `.docx`) | `<text>*`, `--format`, `--with`, `--view=columns\|lines\|words`, `--by`, `--below`, `--marks=yes`, `--case-endings=no`, `--ref`, `--into`, `--out` |
| `folio run` | Execute a `.folio` workbench script file, stdin (`-`), or inline `--expr` pipeline | `<script.folio \| ->` or `--expr "<script>"`, `--json` |
| `folio shell` | Start an interactive offline workbench REPL (same language as the GUI Console) | *(none — supports `help`, `texts`, `vars`, `clear`, `exit`)* |
| `folio serve-data` | Start a strictly local-only (`127.0.0.1`) read-only HTTP data bridge for R and Python notebooks (`/health`, `/texts`, `/dfm`, `/keyness`, `/concordance`, `/reuse`, `/sketch`, `/appendix`, `/graph/profile`, `/graph/features`, `/graph/values`, `/graph/search`, `/graph/node`, `/graph/traverse`, `/graph/aggregate`, `/client.R`, `/client.py`) | `--port=7420`, `--token=<secret>` (or `FOLIO_DATA_TOKEN`) |
| `folio mcp` | Serve registered tools, corpus resources, and prompts over JSON-RPC stdio for AI assistants | *(none)* |
