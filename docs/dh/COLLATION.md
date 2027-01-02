# Collating witnesses

[Handbook](README.md) · [Methods](../METHODOLOGY.md) · [Command index](../COMMAND_INDEX.md)

**Do spelling variants obscure an omission?** Select witnesses of the same passage. Record the transcription policy for abbreviations and lacunae. Compare the table with the scan before normalising spellings. Inspect one gap and one transposition by hand and preserve the original sigla in the TEI export.

For this task the main CLI command is `folio collate-multi` and the corresponding MCP tool is `collate_multiple_witnesses`. Check [prerequisites and example IDs](README.md) before running the examples.

## Multi-witness collation (`folio collate-multi`)
Align 2 or more installed witnesses simultaneously into a variant graph with historical spelling normalization and transposition detection:

```sh
folio collate-multi wit-a,wit-b,wit-c,wit-d --format=table
folio collate-multi wit-a,wit-b,wit-c,wit-d --format=tei > apparatus.xml
folio collate-multi wit-a,wit-b,wit-c --format=graphml > collation.graphml   # Stemmaweb-compatible
folio collate-multi wit-a,wit-b,wit-c --format=csv > collation.csv
```

In the Reader App, open **Collate** and switch to **Multi-witness** mode to select witnesses, import external CollateX/Stemmaweb GraphML, interactively reclassify variant categories, toggle live stemmatology, and copy TEI, GraphML, CSV, Newick, or NEXUS.
