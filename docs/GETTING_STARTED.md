# Getting started with CrispFolio

[Open the reader](https://crispstrobe.github.io/CrispFolio/) for a first reading. No command-line installation is required. The [four browser exercises](TRY_IT.md) give exact steps and observations for Arabic and Greek. The labels here follow the English interface.

## 1. Quick Start in the Reader App

### Read a passage before installing a dictionary

In **Texts**, look under **Downloaded and recent** for *Al-Siyāsa (attributed)*. Open it and select **الرحمن** in passage 1. Check the word shown at the top of the study pane. A suggested dictionary or model with a download button is an optional resource.

- To investigate the spelling, try [switching the Arabic prose font](TRY_IT.md#1-arabic-vowel-signs).
- To examine the proposed governor, follow [the syntax exercise](TRY_IT.md#2-arabic-syntax).
- If the example is absent from your library, [import the two-line practice text](TRY_IT.md#prepare-the-arabic-example).

### Install texts and dictionaries

1. In **Texts → Filter library or search sources**, enter `sblgnt`. Check the title, annotation source, licence and download size. Select the download arrow beside **Novum Testamentum Graece**.
2. Wait until the entry displays the opening words of Matthew. **Search** queries installed material. The library filter finds resources by title or identifier.
3. Compare [a lemma with a written form](TRY_IT.md#3-greek-lemma-search). Use the same edition for both. The MACULA annotations are included in this download.
4. For a dictionary article, install a suitable lexicon separately. Examples include LSJ for Greek, Lewis & Short or Georges for Latin, BDB or Jastrow for Hebrew and Lane for Arabic. Availability varies by [licence tier](CORPUS_LICENCE_TIERS.md).

The web library belongs to this browser profile. A desktop CLI or MCP client does not inherit these downloads. Keep copies of private texts and export your work before changing devices or clearing site data.

### Read and inspect words

Select a word and check which information comes from the edition. Lemmas, glosses, grammatical analyses and alignments depend on its coverage and your installed resources. **Customize study pane** lets you hide predictions during a first reading. In **Word by word**, choose a translation and check whether links are supplied or estimated. The reader also offers **Philosophical terms** and **Vocabulary** highlights.

### Parallel reading and saved sessions

Install editions covering the same passage before comparing them. Use **Compare** or the add-column control. For independent passages, choose **Independent parallel panes** from a column heading. Use **Scroll options** to adjust synchronisation. **Save or share both panes** preserves the references. A shared link does not include your private packs.

### Translation and context

Select a verse and open **Translate** in the study pane to check the edition, passage and target language. Expand a commentary such as the *Glossa ordinaria* and choose **Translate this note** to translate just that note. Opening either control sends no request.

Choose a compatible on-device model, Lingva or MyMemory, or use **Set up a service** for LibreTranslate, Ollama or a provider with your own key. Online services receive the requested text. Language models may also receive preceding passages for context. Results appear in the same pane. A new translation of a verse replaces its saved machine translation for that language. Individual study note results stay in the pane.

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

### Repeat the Greek comparison

Use `./folio` in place of `folio` if you compiled the executable in the current directory and it is not on your path.

```sh
folio get sblgnt
folio search sblgnt 'lemma:λόγος'
folio search sblgnt 'text=λόγος'
```

Check whether the output limits the examples shown before comparing totals. Record the edition and query. [The browser observations](TRY_IT.md#4-greek-exact-spelling) distinguish matching passages from occurrences.

### Everyday CLI workflow

The following commands are independent examples. Install both editions for a comparison, and use an edition with preserved quotation markup for `in:quote`.

```sh
# 1. Browse downloadable texts, dictionaries, and models
folio get
folio works "aristotle metaphysics"
folio corpus "plato republic"

# 2. Download editions and dictionaries
folio get sblgnt lsj wlc bdb vulgata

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

<details>
<summary>Further CLI examples for an installed research library</summary>

These are independent recipes. Use your own edition IDs in place of `apparatus` (a text with witnesses) and `n1904` (a corpus graph). For `all`, check the coverage of the selected layers before interpreting results.

```sh
folio kwic all θεος --language=grc --limit=3
folio aggregate all --tag=cit --group-by=bibl/@corresp
folio sketch sblgnt λόγος
folio matrix all --unit=pos --weighting=tfidf --format=csv
folio reuse all --mode=all --feature=char --unattributed=yes --cluster=yes
folio run --expr '$r = reuse all mode=verbatim feature=char; $r | count by=tier'
folio shell                           # interactive offline workbench REPL
folio stemma apparatus --method=splits
folio terms "active intellect"        # 11-language philosophical terminology lookup & attestations
folio reception "work:aristotle/de-anima" --trace=yes --terms="active intellect"
folio profile n1904 --format=markdown # offline corpus graph schema & verified query recipes
folio graph-search n1904 'clause <> verse' --count_only=yes
```

See the [workbench](DH_WORKBENCH.md) for methods and the [command reference](CLI_REFERENCE.md) for parameters.

</details>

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

Install both `sblgnt` and `kjv` for the first two examples. Substitute your own installed IDs and filenames in the others.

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

Use `tools/list` to discover the installed server’s operations. A remote assistant may receive retrieved text. See the [MCP guide](MCP_SERVER.md) for permissions, corpus-graph resources (`folio://corpus/{id}/schema`, `folio://corpus/{id}/docs`, `folio://corpus/{id}/features/{feature}`) and guided prompts (`explore_corpus`, `graph_query_guide`). Assistants can only call translation services you explicitly registered via `folio services` and cannot read your API keys.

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
