# Topic modelling

[Handbook](README.md) · [Methods](../METHODOLOGY.md) · [Command index](../COMMAND_INDEX.md)

**Does a topic recur across works or just one chapter?** Choose a unit such as a passage or a fixed-length chunk. Read high-weight examples from several works before naming a topic. Repeat with a different topic count. Inspect whether names, quotations or OCR errors dominate the word list and save the exclusions.

For this task the main CLI command is `folio topic-model` and the corresponding MCP tool is `corpus_topic_model`. Check [prerequisites and example IDs](README.md) before running the examples.

Discover latent thematic structure across chapters, passages, token chunks, or entire collections with two deterministic, offline estimators equivalent to **MALLET**, **R `topicmodels` / `stm`**, and **Python `gensim` / `scikit-learn`**:

- **Collapsed Gibbs Sampling LDA (`--algorithm=lda`):** Symmetric Dirichlet-multinomial topic modeling with post-burn-in posterior averaging and training perplexity.
- **Multiplicative-Update NMF (`--algorithm=nmf`):** Non-Negative Matrix Factorization over L2-normalized TF-IDF document vectors with Frobenius reconstruction error — fast and sharp even on smaller philological subcorpora.
- **Interpretability & Evaluation:** Every topic reports both top probability terms $P(w \mid z)$ and **FREX** (FRequency-EXclusivity) distinctive terms, **NPMI** and **UMass** topic coherence, **representative passages** (clickable directly into the Reader), and automatic **Diachronic Topic Proportions** whenever editions carry date metadata.

**Stopword policy:** Language-specific conservative defaults are folded with each pack's language, not a pooled multilingual list. Custom terms remain active with `--stopwords=no`. The Reader Topics card exposes both settings independently. Copy the JSON receipt to record effective stopwords per language, token counts, and requested versus effective document-frequency bounds; compare models only with the same preprocessing policy.

The versioned JSON input `--vocabulary_profile=@profile.json` overrides vocabulary preprocessing settings. Keep the profile with the topic tables so another reader can reproduce the feature selection.

## Parameters (`folio topic-model` / MCP `corpus_topic_model`)

| Parameter | Default | Description |
|---|---|---|
| `text` *(required)* | — | Comma-separated text IDs, `all`, or `scope:<name>` |
| `--algorithm` | `lda` | `lda` (Collapsed Gibbs LDA) or `nmf` (TF-IDF Multiplicative-Update NMF) |
| `--topics` | `5` | Number of topics $K$ (`2`–`50`) |
| `--unit` | `auto` | Document granularity: `auto`, `pack`, `passage`, or `chunk` |
| `--feature` | `auto` | Feature unit: `auto`, `lemma`, `word`, `pos`, `morph`, `deprel`, `bigram`, or `trigram` |
| `--chunk_tokens` | `120` | Tokens per slice when `--unit=chunk` (`15`–`5000`) |
| `--min_df` | `2` | Minimum document frequency for vocabulary inclusion |
| `--max_df_ratio` | `0.85` | Maximum fraction of documents in which a term may appear (`0.1`–`1.0`) |
| `--min_length` | `3` | Minimum character length for lexical terms |
| `--stopwords` | `yes` | Filter language-specific default function words (`la`, `grc`, `ar`, `he`, `en`, `de`, `fr`): `yes` or `no` |
| `--extra_stopwords` | *(none)* | Optional comma-separated corpus-specific stopwords to exclude |
| `--pos` | *(none)* | Optional comma-separated UPOS allowlist (e.g. `NOUN,VERB,ADJ`) |
| `--iterations` | `80` | Gibbs sweeps or NMF updates (`10`–`1000`) |
| `--seed` | `42` | Deterministic random seed for exact reproducibility |
| `--top_words` | `10` | Ranked terms per topic (`3`–`50`) |
| `--top_docs` | `5` | Representative passages retained per topic (`1`–`30`) |
| `--date_bin` | `100` | Chronological bin width in years for diachronic topic proportions (`10`–`500`) |
| `--format` | `text` | `text`, `markdown`, `topics_csv`, `docs_csv`, `r`, `python`, or `json` |

## Example workflow

```sh
# 1. Fit a 6-topic Collapsed Gibbs LDA model on nouns and verbs across a Latin collection
folio topic-model vul,aug,thom,anselm --algorithm=lda --topics=6 --unit=chunk --chunk_tokens=150 --pos=NOUN,VERB --seed=42 --format=markdown

# 2. Compare with fast TF-IDF NMF and export topic-word & document-topic CSVs plus a starter R script
folio topic-model vul,aug,thom,anselm --algorithm=nmf --topics=6 --format=topics_csv > topics.csv
folio topic-model vul,aug,thom,anselm --algorithm=nmf --topics=6 --format=docs_csv > topic_documents.csv
folio topic-model vul,aug,thom,anselm --algorithm=nmf --topics=6 --format=r > plot_topics.R
```

In the Reader App, open **Statistics → Topics** to toggle between **LDA** and **NMF**, adjust $K$ (`2`, `3`, `5`, `8`) and segmentation unit (`auto`, `pack`, `passage`, `chunk`), inspect corpus shares, FREX labels, NPMI coherence, and diachronic bins, tap any representative passage to open it in the Reader, or copy the CSV / R script.
