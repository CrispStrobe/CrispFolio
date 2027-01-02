# Corpus search

[Handbook](README.md) · [Methods](../METHODOLOGY.md) · [Command index](../COMMAND_INDEX.md)

**Does a writer use deus outside quotations?** Use an edition with both TEI quotation spans and lemmas. In Search compare `in:quote lemma:deus` with `-in:quote lemma:deus`. Read one boundary on either side of a quotation. An untagged quotation falls into the second set. Export the passage references and state who supplied the markup.

For this task the main CLI command is `folio search` and the corresponding MCP tool is `search_text`. Check [prerequisites and example IDs](README.md) before running the examples.

When you import a TEI XML file (`folio import book.xml`), CrispFolio automatically preserves structural elements (`<cit>`, `<quote>`, `<q>`, `<bibl>`, `<ref>`, `<persName>`, `<placeName>`, `<foreign>`, `<term>`, `<title>`, `<rs>`, `<date>`, `<said>`) and their key attributes (`type`, `subtype`, `corresp`, `target`, `ref`, `key`, `source`, `who`, `xml:lang`, `xml:id`, `ana`, `when`, `n`, `role`) so you can filter and count them without writing XQuery.

## Structural Scoping & CQP Query Syntax
Use these patterns in the Reader **Search** page, `folio search`, `folio concordance`, and `folio matrix`:

```sh
# Restrict to (or exclude) a TEI element or attribute value
folio search aug 'in:quote lemma:deus'
folio search aug '-in:quote lemma:deus'
folio search aug 'in:cit[type=biblical] "in principio"'
folio search aug 'in:cit/bibl JHN'

# CQP token sequences, wildcards, regex literals (/pat/), alternation, and quantifiers
folio search aug '[pos="ADP"] [pos="NOUN"]{1,2}'
folio search aug '([pos="ADJ"]|[pos="DET"])+ [lemma=/^de.*/i]'

# Labeled grammatical agreement constraints, sentence boundaries, and dependency edges
folio search my-tb 'a:[pos="ADJ"] b:[pos="NOUN"] :: a.Case == b.Case within s'
folio search my-tb 'v:[pos="VERB"] n:[pos="NOUN"] :: dep(v, n, "obj") within s'
```

## Counting TEI Tags & Explicit Citations (`folio aggregate`)

| Parameter | Default | Description |
|---|---|---|
| `text` *(required)* | — | Text ID(s), `all`, or `scope:<name>` |
| `--tag` | `*` | TEI element selector (e.g. `cit`, `quote`, `persName`, `cit[type=biblical]`, `cit/bibl`) |
| `--group_by` | `tag` | Grouping key: `tag`, `text`, `part`, `ref`, `@attr`, or `child/@attr` (e.g. `bibl/@corresp`) |
| `--col_by` | *(none)* | Optional second grouping key for a 2D cross-tabulation with $\chi^2$ & Cramér’s $V$ (e.g. `part`, `pack`, `@type`) |
| `--limit` / `--samples` | `50` / `3` | Maximum groups (up to `200`) and sample spans per group (up to `10`) |
| `--format` | `text` | `text`, `csv`, or `markdown` (use global `--json` for JSON) |

```sh
folio aggregate aug                                                   # list all TEI tags
folio aggregate all --tag=cit --group_by=bibl/@corresp --format=markdown # top cited works
folio aggregate plato --tag=persName --group_by=@ref --format=csv     # prosopography table
folio aggregate aug --tag=cit --group_by=@type --col_by=part --format=csv
```

## Structured TEI Element Extraction & Entity Networks (`folio tei-extract`, `folio tei-network`)
Extract complete BaseX/eXist-db-style tabular rows for any TEI element — capturing nested child tags (`quote`, `bibl`, `ref`), child attributes (`@corresp`, `@target`, `@ref`), enclosing `<said @who>` speaker attribution, and optional regex filtering — or build undirected weighted co-occurrence networks of `<persName>`, `<placeName>`, or `<bibl>` entities for Gephi (`graphml`), Graphviz (`dot`), or CSV:

```sh
# Extract all biblical citations with nested <quote> & <bibl> and enclosing <said @who> speakers
folio tei-extract scope:patristics --selector='cit[type=biblical]' --children=quote,bibl --where_attr='bibl/@corresp' --where_pattern='JHN' --format=csv > john_cits.csv

# Build a passage-level <persName> co-occurrence network for Gephi
folio tei-network plato --tag=persName --group_by=auto --unit=passage --min_weight=2 --format=graphml > speakers.graphml
```
