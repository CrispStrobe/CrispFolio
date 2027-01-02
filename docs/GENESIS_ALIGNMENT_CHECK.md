# Blind Genesis 1 alignment check

Run `python3 tool/check_genesis_alignment.py /path/to/archives` with the [Clementine Vulgate](https://ebible.org/Scriptures/latVUC_usfm.zip), [Luther 1912](https://ebible.org/Scriptures/deu1912_usfm.zip) and [Elberfelder](https://ebible.org/Scriptures/deuelo_usfm.zip) USFM archives. The script checks exact SHA-256 digests before reading. Keep the archives outside the repository.

Each verse becomes a paragraph. The aligner gets sequential paragraph numbers only, with no shared structural IDs, terminology or embeddings. A second run deletes verses 3 and 17 on the German side and joins 9 and 24 to their predecessors. Each emitted link expands into the set of verse pairs touched by its spans. A many-to-many link can therefore contribute extra pairs. The check measures verse consistency and cannot establish sentence boundary accuracy within a verse.

Both translations gave the same counts on 1 January 2027.

| German input | Level | Expected pairs recovered | Extra pairs | Missing pairs |
|---|---|---:|---:|---:|
| Original | Paragraph | 31 | 0 | 0 |
| Original | Sentence | 31 | 0 | 0 |
| Altered | Paragraph | 29 | 6 | 0 |
| Altered | Sentence | 29 | 2 | 0 |

The original has equal-length sequences, so positional matching would also succeed. On altered passages, inspect many-to-many links and apparent omissions before publishing. The stage-specific totals do not evaluate word alignment.
