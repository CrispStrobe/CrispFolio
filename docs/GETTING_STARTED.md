# Getting Started with CrispFolio

CrispFolio lets you read, search, compare, annotate, translate, and analyze historical texts **offline on your own device**. The same engine powers three interfaces:

1. **The Reader App** — Web PWA ([crispstrobe.github.io/CrispFolio](https://crispstrobe.github.io/CrispFolio/)), desktop (Linux, macOS, Windows), and mobile (Android, iOS). Interface available in English, German, and French.
2. **The Command-Line Tool (`folio`)** — Scriptable terminal interface with plain-text, CSV/TSV, Markdown, GraphML, TEI, and `--json` output.
3. **The MCP Server (`folio mcp`)** — Connects local AI assistants directly to your installed library without exposing API keys or modifying texts silently.

---

## 1. Quick Start in the Reader App

### Install texts and dictionaries
1. Open **Texts** from the home screen or sidebar.
2. Filter by **Language**, **Author**, **Collection**, or **Licence tier** (see [Licence Tiers](CORPUS_LICENCE_TIERS.md)).
3. Select an edition (for example, `sblgnt` for the Greek New Testament, `wlc` for the Hebrew Bible, or a classical work from Perseus/First1KGreek) and tap **Install**.
4. For instant offline definitions, also install a matching dictionary (such as **LSJ** for Greek, **Lewis & Short** or **Georges** for Latin, **BDB**/**Jastrow** for Hebrew, or **Lane** for Arabic).

### Read and inspect words
- **Single-column reading:** Tap any word to open the **Study Pane** showing its lemma, morphological analysis, dictionary definitions, parallel renderings, grammatical notes, and matching philosophical concepts.
- **Customize the study pane:** Open **Customize study pane** to reorder sections, collapse or hide automatic suggestions, or restore hidden sections.
- **Word-by-word & interlinear view:** Switch the view mode to **Word by word** to inspect glosses, transliterations, and aligned translation words directly beneath each original token.
- **Opt-in highlights:** In the reader view menu, toggle **Philosophical terms** (dotted underline on concepts from the 11-language registry) or **Vocabulary** (learning readiness shading).

### Parallel reading and saved sessions
1. Open a text, tap **Compare** (or the `+` column button), and add one or more parallel editions (for example, `vulgata`, `luther`, and `sblgnt`).
2. Choose **Synchronized scrolling** (follow during drag or after scroll stops) or **Independent parallel panes** from either column heading.
3. Open **Save or share both panes** to bookmark a multi-column reading session or copy a deep link such as `#/read/vulgata,luther/GEN.1.3`.

---

## 2. Quick Start on the Command Line (`folio`)

### Install or compile `folio`
Download a prebuilt binary from [GitHub Releases](https://github.com/CrispStrobe/CrispFolio/releases), or build from source (requires Dart SDK 3.12+):

```sh
dart pub get
dart compile exe packages/folio_tools/bin/folio.dart -o folio
```

By default, your local library is stored in `~/.crispfolio`. Override the location with `FOLIO_HOME`:

```sh
export FOLIO_HOME=/path/to/my-library
```

### Everyday CLI workflow

```sh
# 1. Browse downloadable texts, dictionaries, and models
folio get
folio works "aristotle metaphysics"
folio corpus "plato republic"

# 2. Download editions and dictionaries
folio get sblgnt lsj wlc bdb

# 3. List everything installed locally
folio texts

# 4. Read a passage, or compare two editions side by side
folio read sblgnt "Joh 1,1-5"
folio read sblgnt "Joh 1,1-5" --with=vulgata --view=columns
folio compare "Gen 1,1"

# 5. Inspect morphology, glosses, and dictionary entries
folio word sblgnt "JHN.1.1"
folio define λόγος --language=grc
folio study sblgnt G3056 --section=JHN

# 6. Search across one text, a saved scope, or your whole library
folio search sblgnt 'lemma:λεγω NEAR/3 lemma:κυριος'
folio search all 'in:quote lemma:deus'

# 7. Get machine-readable JSON from any command
folio read sblgnt "JHN.1.1" --json
```

Tip: Run `folio help` to list every command, or `folio help <command>` for its exact flags and defaults. Multi-word flags accept both underscores and hyphens (e.g., `--min_tokens=5` and `--min-tokens=5`).

---

## 3. Search Query Syntax Cheat Sheet

The same query syntax works in the Reader Search page, `folio search`, `folio concordance`, `folio search-export`, and `folio run`:

| Syntax | Meaning | Example |
|---|---|---|
| `word` | Accent-, vowel-, and case-insensitive match | `λογος`, `حكمة`, `בראשית` |
| `text=word` | Exact surface spelling (with accents/diacritics) | `text=λόγος` |
| `"a b"` | Exact phrase | `"in principio"` |
| `"a ..3 b"` | Ordered words with up to 3 words between | `"ego ..2 sum"` |
| `a NEAR/5 b` | Unordered proximity within 5 words | `lemma:deus NEAR/5 lemma:gratia` |
| `a\|b` | Either term | `ratio\|intellectus` |
| `-a` | Exclude passages containing `a` | `deus -diabolus` |
| `*` / `?` | Multi-character / single-character wildcards | `philosoph*` |
| `word~` | Historical spelling tolerance (`u/v`, `i/j`, `ti/ci`) | `iustitia~` |
| `word~1` / `~2` | Fuzzy OCR edit-distance tolerance (1 or 2 edits) | `substantia~1` |
| `lemma:` `pos:` `morph:` | Token annotation fields (`&` combines on one token) | `lemma:λεγω&morph:V-A*` |
| `strong:` `gloss:` `name:` | Strong’s numbers, gloss text, or named entities | `strong:G3056`, `name:place` |
| `in:<tag>` / `-in:<tag>` | Inside or outside a preserved TEI element | `in:cit[type=biblical] "logos"` |
| `[pos="ADJ"] [pos="NOUN"]{1,2}` | CQP token sequence with regex, alternation, and constraints | `a:[pos="ADJ"] b:[pos="NOUN"] :: a.Case == b.Case` |

For advanced CQP features (`within s`, `dep()`, regex literals, and labeled constraints), see [Digital Humanities Workbench](DH_WORKBENCH.md#1-tei-structural-search-cqp-queries--tag-aggregation).

For reproducible multi-step JSON studies, persistent sidecar indexes, and live R/Python notebook queries, see [Reproducible Research Recipes](RESEARCH.md) (`folio research`) and [Digital Humanities Workbench](DH_WORKBENCH.md#7-local-r--python-data-bridge-zenodo-methods-appendix--visual-brushing-folio-serve-data-folio-appendix) (`folio index`, `folio serve-data`, `folio appendix`).

---

## 4. Importing Your Own Texts & Exporting Results

### Import local files or folders
`folio import` automatically detects the format from file extensions and headers, or you can specify the format explicitly:

```sh
# Import a single file with metadata
folio import my_book.xml --id=my-latin --title="De Anima" --author="Anonymous" \
  --language=la --licence=CC-BY-4.0 --attribution="Editor Name"

# Import a folder of files using a CSV/TSV manifest
folio import ./corpus/ --manifest=metadata.csv --prefix=proj-

# Import TEI, ALTO, or PAGE XML with native corpus graph indexing
folio import manuscript.xml --graph --id=ms-106 --language=he

# Attach a stand-off .folio-layer annotation overlay to an installed text
folio import syntax-layer.folio-layer
```

**Supported import formats:** `docx`, `epub`, `html`, `markdown`, `table` (CSV/TSV/JSONL), `collation` (witness tables / CollateX), `tmx`, `tei` (texts & TEI Lex-0 dictionaries), `alto`, `page`, `witness-ocr`, `lector`, `stardict`, `dictan`, `dictunifier`, `sword`, `tustep`, `qac` (Quranic Arabic Corpus), `tafsir` (JSON), `usfm`, `openiti`, `conllu`, `tf` (Text-Fabric folder or ZIP), and `text`.

### Export texts, parallel editions, and critical editions

```sh
# Parallel side-by-side Word document (source + translation)
folio export sblgnt --with=kjv --view=columns --format=docx --out=john_parallel.docx --ref="JHN.1"

# Word-by-word interlinear HTML
folio export sblgnt --with=kjv --view=words --format=html --out=john_interlinear.html --ref="JHN.1"

# In-place DOCX translation preserving original layout
folio export my-latin --with=my-latin-en-machine --into=original.docx --out=translated.docx

# Linguistic & critical edition exports
folio export my-tb --format=conllu --out=treebank.conllu
folio export my-ed --format=typst --out=edition.typ
folio export my-ed --format=reledmac --out=edition.tex
folio export my-ed --format=web-edition --out=edition.html
```

**Supported export formats:** `docx`, `html`, `markdown`, `text`, `csv`, `jsonl`, `tmx`, `tei` (and TEI Lex-0), `tei-ms`, `tei-ling`, `conllu`, `typst`, `reledmac`, `web-edition`, and `tf` (Text-Fabric `.tf` ZIP).

---

### Parallel reading with stand-off alignments
When two editions of the same work use different chapter, section, or paragraph numbers, you can align them without modifying either `.folio` file by importing a stand-off alignment file (`.align.json` or `.align.json.gz`):

```sh
# 1. Import a stand-off alignment (plain JSON or gzipped .align.json.gz)
folio standoff-align --action=import --alignment=@monadologie_de_en.align.json.gz

# 2. Inspect provenance (editorial vs. automatic), model ID, and unit counts
folio standoff-align --action=inspect --source=monad-de --target=monad-en

# 3. Read side-by-side or word-by-word — stored stand-off alignments load automatically
folio read monad-de "Abs.1" --with=monad-en --view=columns
folio interlinear monad-de "Abs.1" --with=monad-en

# 4. List, export, or remove stored stand-off alignments
folio standoff-align --action=list
folio standoff-align --action=export --source=monad-de --target=monad-en > backup.align.json
folio standoff-align --action=remove --source=monad-de --target=monad-en
```

In the Reader app, open **Choose word aligner** while comparing two texts to import a `.align.json` or `.align.json.gz` file, check whether the active alignment is editorial or automatic (unverified), or remove it.

---

## 5. Connecting Translation Services & AI Assistants (MCP)

### Configure optional translation or LLM services
CrispFolio works offline by default using on-device models (Opus-MT, MADLAD via CrispASR, Ollama). To use an external API with your own key, register a named service whose key stays in an environment variable:

```sh
export OPENAI_API_KEY="sk-..."
folio services add gpt --provider=openai --model=gpt-4o --variable=OPENAI_API_KEY
folio services
folio translate sblgnt "JHN.1.1-5" --to=de --model=gpt
```

### Connect CrispFolio to an MCP client (Claude Desktop, Cursor, etc.)
Add `folio mcp` to your MCP client configuration:

```json
{
  "mcpServers": {
    "crispfolio": {
      "command": "/path/to/folio",
      "args": ["mcp"]
    }
  }
}
```

MCP exposes all 139 library, search, terminology, corpus-linguistics, topic-modeling, authorship-verification, grammar-profiling, graph, benchmark, background-study, notebook, hypothesis, and learning tools over stdin/stdout, along with corpus-graph resources (`folio://corpus/{id}/schema`, `folio://corpus/{id}/docs`, `folio://corpus/{id}/features/{feature}`) and guided prompts (`explore_corpus`, `graph_query_guide`). Assistants can only call translation services you explicitly registered via `folio services` and cannot read your API keys.

---

## 6. Environment Variables

| Variable | Purpose |
|---|---|
| `FOLIO_HOME` | Directory where CrispFolio stores packs, overlays, stand-off alignments, sidecar indexes, models, and settings (default: `~/.crispfolio`) |
| `FOLIO_DATA_TOKEN` | Optional bearer token for the local R/Python loopback bridge (`folio serve-data`) |
| `CRISPASR_LIBRARY` | Path to optional native CrispASR shared library (accelerates on-device MADLAD translation) |
| `CRISPEMBED_LIBRARY` | Path to optional native CrispEmbed shared library (accelerates semantic search, vocalization, and local HTR/OCR) |
| `CRISPNLP_EXECUTABLE` | Path to optional `crisp-ar` / CrispNLP helper binary for `folio nlp` |
| `CRISP_ARUD_EXECUTABLE` | Path to optional `crisp-arud` binary for `folio arud` |
| `FOLIO_HTR_SEGMENTER` / `FOLIO_HTR_RECOGNIZER` | Default GGUF model paths for `folio transcribe` |
| `FOLIO_WITNESS_OCR_WORKER` | Worker executable path for `folio witness-ocr` |
