# ARI-06 · Passage alignment and unattributed parallels

## Long parent spans

The [window ablation](benchmarks/span-fill.json) reuses the nine Arabic–Latin excerpts and all nonempty single omissions. Including every directed mismatch across groups gives 215 cases. For the 163 comparable cases the [previous benchmark](ARI06_RESCUE.md) recorded 819 correct links out of 1,317. We do not have every previous link ID.

Use two frozen encoders on identical 24-word windows. Center window similarities within each excerpt. An anchor is a passage pair with reciprocal best windows in both models. Propose interior links only when the longer side has at least three times as many passages, the shorter has at least two, at least two parents have anchors and their spans are strictly ordered and disjoint. Mean normalized displacements must be at most 0.10 for E5 and 0.25 for MiniLM. No extrapolation beyond the outer anchors. This can still swallow commentary inside an otherwise coherent span.

Raw reciprocal anchors are noisy (318 wrong links, 260 on mismatches). **Only the interior additions are candidates for union with the prior aligner.** All 116 additions were correct against the provisional references. Of these, 102 came from omission variants. None came from the 72 cross-work negatives. Every gain came from the Book of Causes, including seven forward links on the original excerpt. These are repeated decisions on two parent paragraphs. The thresholds were selected on familiar material.

To bound incremental gains, remove previous known additions from each candidate set, then assume as many of the remaining candidates as possible were already found by consensus. The other extreme assumes no additional overlap up to the number of missing gold links. Summing per case gives **75–116 more correct links**, or 894–935 of 1,317 (67.88–70.99%) with 73 prior errors retained. This is a bound for an additive union, not an exact rerun. Keep production defaults unchanged.

## From passage alignment to possible textual reuse

A commentary may quote a Psalm, switch to another book, then return to the same Psalm. Search each short passage against the whole source library. Use ordering only to check a local cluster after retrieval.

1. Keep edition, work, book, chapter, verse or paragraph and original offsets. Index multiple witnesses separately. Include Old Latin forms and Greek witnesses alongside the Vulgate. Display the verse numbering of the indexed edition.
2. Run lexical and semantic retrieval in parallel. The [local prototype](../tool/passage_reuse.py) uses 32-word windows at stride 16, Unicode normalization, Latin spelling variants, IDF-weighted shared words, ordered bigrams and multilingual E5. Its exact scan ranks by cosine plus 0.25 times a lexical score (70% query coverage and 30% bigram coverage). Multiple windows of a source ID collapse to its best match. The score is not a probability.
3. For a full library, retrieve shortlists with an inverted lemma index and vector search, then rerank their union. Compare multiple query lengths, fuse neighboring verses and reward distinctive clauses preserved in order. Keep a second channel for reordered paraphrases. Never require exact words in cross-language retrieval.
4. Test mediation explicitly. For a later sermon, compare the passage with Augustine and scripture, then compare the Augustinian candidate with scripture. Mask the shared scriptural wording and search again. If Augustine's surrounding argument, unusual analogy or sequence survives, show that evidence. Otherwise present competing biblical witnesses and leave authorship open. Check chronology and translation availability.
5. Present side-by-side excerpts, competing loci, exact shared words, model evidence and edition links. Separate verbal parallel, possible paraphrase, shared source, topical similarity and rejection. Require review before recording a citation or a direction of influence.

[BiBLindex](https://www.biblindex.org/en) is a starting point for curated biblical parallels and [Tesserae](https://tesserae.caset.buffalo.edu/) for comparison with classical intertext search. Respect access terms. A missing annotation is not a verified negative.

## Evaluation

Use the [retrieval receipt](benchmarks/passage-reuse.json) to inspect top-five IDs. The source index has 35,809 nonempty verse rows from the [Clementine Vulgate mirror](https://raw.githubusercontent.com/scrollmapper/bible_databases/master/sources/la/VulgClementine/VulgClementine.json). Verse numbers follow this file. For Augustine retrieval the same index also contains 306 overlapping windows from 31 sections of [Confessions I](https://www.thelatinlibrary.com/augustine/conf1.shtml). Input digests are pinned. A section ID such as 1.7.11 denotes book, chapter and section.

Seven hand-selected Latin excerpt boundaries in three sections were searched against scripture alone. The IDs of likely parallels were assigned before ranking. Some allow multiple loci. This measures retrieval once a query has been selected. It does not measure automatic segmentation or source attribution. The five English paraphrases and two unrelated English controls are constructed probes. The controls have no designated match. The ranker always returns neighbors, so they expose the need for rejection calibration.

| Seven Latin excerpts | First | Top five |
|---|---:|---:|
| Lexical | 5 | 6 |
| Semantic | 6 | 6 |
| Hybrid | 6 | 7 |

Psalm 21:27 fell outside the semantic top five and ranked first after lexical fusion. The opening praise formula moved from first to third, so keep alternatives visible.

On English paraphrases the mixed index found one of five first and two of five within five. In an exploratory second pass, a separate Augustine shortlist found three of five first among 31 sections. It recovered the jealous infant but still missed the restless heart and the exact Dido section. This comparison assumes a source collection and offers more review slots. It does not show that the system can infer an author reliably. Both unrelated controls returned plausible-looking neighbors. No automatic attribution threshold is justified.

Next, split by author and work before selecting thresholds. Evaluate on whole unmarked pages, including shared-source cases, common liturgical language, explicit citations with references removed, independent paraphrases and passages with no source in the collection. Report recall at 1/5/20, span overlap, false suggestions per 1,000 words and reviewer agreement separately for each category. Treat the query and its direct source as a single group across train/test splits.

## Local reproduction

Use NumPy, onnxruntime 1.23.2 and tokenizers 0.22.1. Place tokenizer.json and the pinned ONNX file together under each local model directory. Use [E5-small](https://huggingface.co/Xenova/multilingual-e5-small/tree/761b726dd34fb83930e26aab4e9ac3899aa1fa78) model_quantized.onnx and [MiniLM](https://huggingface.co/sentence-transformers/paraphrase-multilingual-MiniLM-L12-v2/tree/e8f8c211226b894fcb81acc59f3b34ba3efd5f42) model_quint8_avx2.onnx. The encoders use CPU mean pooling and a 128-token cap. Supply the same local TEI files as the natural rescue benchmark.

```sh
python tool/benchmark_span_fill.py "$SOURCE" "$E5" "$MINI"
python tool/benchmark_reuse.py bible.json conf1.html "$E5"
python -m unittest discover -s tool -p test_passage_reuse.py
python tool/passage_reuse.py local.npz "$E5" --build passages.jsonl
python tool/passage_reuse.py local.npz "$E5" --query "inquietum est cor nostrum"
```

For a custom corpus each input line needs a unique edition-qualified id and text. The local index contains source text. Keep it private where required. The optional competing_sources helper compares two indexes and reranks after masking shared lexical evidence when four tokens remain. It is an exploratory diagnostic, especially limited across languages.
