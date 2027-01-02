# Digital humanities workbench

For an analysis you can repeat without external models, start with the [four Latin sentences](../RESEARCH.md#try-a-complete-study). For a comparison in the web reader, try [Greek spelling and lemma searches](../TRY_IT.md#3-greek-lemma-search).

The examples below use local edition IDs. Replace names such as `aug`, `my-tb` and `wit-a` with editions you have installed. A selector such as `scope:patristics` requires a saved scope. Check `folio texts` and inspect layer coverage before comparing results. Commands that edit, attach, publish or clear data are independent examples. Run them on working copies.

| Research question | Chapter | CLI |
|---|---|---|
| Does a writer use deus outside quotations? | [Corpus search](CORPUS_SEARCH.md) | `folio search` |
| What does the concordance leave out? | [Concordances](CONCORDANCES.md) | `folio concordance` |
| Is puer always the agent of its verb? | [Collocations and word sketches](COLLOCATIONS.md) | `folio sketch` |
| Does one passive make the target distinctive? | [Keyness and lexical distributions](KEYNESS.md) | `folio keyness` |
| Does grouping follow authorship or vocabulary shared by a genre? | [Stylometry and clustering](STYLOMETRY.md) | `folio stylometry` |
| Which texts contribute to each feature? | [Document-feature matrices](MATRICES.md) | `folio matrix` |
| Does an apparent change survive a different date boundary? | [Diachronic analysis](DIACHRONIC_ANALYSIS.md) | `folio diachronic` |
| Which known parallels does the retrieval method miss? | [Text reuse and review](TEXT_REUSE.md) | `folio reuse` |
| Can a translation help locate a passage without shared words? | [Semantic retrieval](SEMANTIC_SEARCH.md) | `folio meaning` |
| Could two passages share an earlier source? | [Intertextuality and networks](INTERTEXTUALITY.md) | `folio intertext-network` |
| Where do two analyses of the same words diverge? | [Treebanks and annotation review](TREEBANKING.md) | `folio eval-ud` |
| Do spelling variants obscure an omission? | [Collating witnesses](COLLATION.md) | `folio collate-multi` |
| Which groupings depend on a single reading? | [Witness relationships](STEMMATOLOGY.md) | `folio stemma` |
| Can a reader reconstruct the decision at each locus? | [Preparing a critical edition](CRITICAL_EDITIONS.md) | `folio publish` |
| Can a colleague reproduce the sequence of decisions? | [Research notebooks and scripts](RESEARCH_NOTEBOOKS.md) | `folio notebook` |
| Can the external analysis recover the original counts? | [R and Python exchange](R_AND_PYTHON.md) | `folio appendix` |
| Does the index describe this version of the corpus? | [Indexes and background jobs](INDEXES.md) | `folio index` |
| Does a topic recur across works or just one chapter? | [Topic modelling](TOPIC_MODELLING.md) | `folio topic-model` |
| How often does the procedure reject a known author? | [Authorship verification](AUTHORSHIP.md) | `folio authorship` |
| Are differences in dependency length due to tokenisation? | [Grammatical profiles](GRAMMAR.md) | `folio grammar-profile` |

See also [MCP examples](../MCP_EXAMPLES.md), [evaluation evidence](../VALIDATION.md) and [citation practice](../CITING.md).
