# Semantic retrieval

[Handbook](README.md) · [Methods](../METHODOLOGY.md) · [Command index](../COMMAND_INDEX.md)

**Can a translation help locate a passage without shared words?** Choose a bilingual pair with a known correspondence. Hold back the expected reference while searching. Compare the rank of the known passage with a lexical baseline, then read the highest-ranked false match.

For this task the main CLI command is `folio meaning` and the corresponding MCP tool is `search_by_meaning`. Check [prerequisites and example IDs](README.md) before running the examples.

## A known-passage comparison

Choose two editions with compatible semantic vectors. Substitute the actual IDs and a reference in the source. Preparing vectors can take time and writes an index. Check available models and indexing progress first.

```sh
folio prepare target-edition
folio meaning target-edition --from=source-edition --ref=1.1 --limit=10
folio meaning target-edition --query="In the beginning was the Word" --limit=10
```

Record the query wording, model, number of indexed passages and candidate limit. Check whether the expected passage is split across two segments. A low rank can reflect segmentation or model coverage. Inspect both contexts before drawing conclusions about translation or dependence.

In the reader choose **Search → Search by meaning** where available. For a study with a fixed set of queries, save the ranked IDs before reading the candidates. Compare with [lexical reuse](TEXT_REUSE.md) and review any proposed [network edges](INTERTEXTUALITY.md).
