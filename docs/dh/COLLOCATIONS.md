# Collocations and word sketches

[Handbook](README.md) · [Methods](../METHODOLOGY.md) · [Command index](../COMMAND_INDEX.md)

**Is puer always the agent of its verb?** In the Latin recipe, compare the collocations table with the sketch. In A.1 *puer* is the passive subject of *amatur*. In B.1 the boy is the subject of *tacet*. A nearby verb may belong to a relative clause. Report the window or the dependency relation used to select each example.

For this task the main CLI command is `folio sketch` and the corresponding MCP tool is `word_sketch`. Check [prerequisites and example IDs](README.md) before running the examples.

## Word Sketches, Sketch Diff & Distributional Thesaurus (`folio sketch`, `folio sketch-diff`, `folio thesaurus`)
Groups collocates by Universal Dependencies grammatical relation (active/passive split, 2-hop prepositional `obl/nmod + case` constructions, symmetric coordination) ranked by LogDice, with GDEX-scored illustrative examples, optional diachronic tracking (`--over_time=yes`), and 2-hop collocation networks.

| Parameter (`folio sketch`) | Default | Description |
|---|---|---|
| `text` *(required)* / `word` *(required)* | — | Text selector and target word/lemma |
| `--pos` | *(all)* | Filter target by UPOS (`VERB`, `NOUN`, `ADJ`, …) |
| `--structure` / `--graph_node` | *(none)* | Optional TEI or CorpusGraph filter |
| `--grammar` | *(built-in UD)* | Custom declarative Sketch Grammar rules (semicolon- or newline-separated) |
| `--gdex` | `yes` | Pick illustrative examples by GDEX quality score (`yes`/`no`) |
| `--over_time` / `--bins` | `no` / `3` | Track collocate shifts across texts or `2`–`12` sequential slices |
| `--network` | `no` | 2-hop collocation network: `no`, `yes`, `dot`, or `graphml` |
| `--limit` | `15` | Maximum collocates per relation (`1`–`50`) |

```sh
folio sketch scope:patristics deus --limit=15 --network=graphml > deus_net.graphml
folio sketch my-tb amo --pos=VERB --over_time=yes --bins=4
folio sketch-diff sblgnt λόγος σοφία
folio thesaurus scope:patristics mundus --limit=15
```
