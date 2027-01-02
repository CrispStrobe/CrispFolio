# Portable modelling vocabulary and retrieval anchors

Candidate filtering, topic-model preprocessing, and Tesserae anchor selection
are different operations. Version 1 of the two new **preprocessing** profiles
is deliberately restricted to one exact pack language tag. Legacy commands
and recipes without a profile keep their existing behavior.

## Topic vocabulary

Copy a successful monolingual lexical topic model's `preprocessing.vocabulary_profile`
from its JSON receipt. The Reader offers **Copy vocabulary profile** and
**Paste vocabulary profile**. An automatic feature/unit choice is exported as
an explicit uniform layer and resolved document unit; mixed-layer or
mixed-language results are not exported as a portable v1 profile. A requested
lemma or POS layer is checked before a profiled fit and cannot silently fall back.

Example (save as `topic-profile.json`):

```json
{
  "schema": "folio.topic-vocabulary-profile",
  "version": 1,
  "normalization": "pack-search-fold-v1",
  "selection": "topic-vocabulary-df-relaxation-v1",
  "chunk_policy": "filtered-feature-chunks-v1",
  "language": "la",
  "feature": "word",
  "document_unit": "passage",
  "preset_terms": ["et", "in", "ad"],
  "exclude_terms": ["autem"],
  "min_doc_freq": 2,
  "max_doc_freq_ratio": 0.85,
  "min_term_length": 3,
  "chunk_tokens": 120,
  "allowed_pos": []
}
```

```sh
folio topic-model --text=latin-work --topics=3 --algorithm=lda --seed=42 --iterations=60 --vocabulary_profile=@topic-profile.json --format=json
```

MCP `corpus_topic_model` accepts the same profile as a JSON string.
The profile takes precedence over preprocessing parameters; fit settings
(algorithm, K, seed, iterations and presentation settings) are separate.
Keep those unchanged and retain the full JSON receipt with exact input
SHA-256 digests, algorithm version, effective feature layer, model parameters,
effective DF bounds and the profile. A CSV by itself is not a reproducibility
receipt. The profile does **not** make inferred topic labels ground truth.

The preset is frozen as actual terms, not a reference to an evolving dictionary;
an empty preset disables it. The current algorithm can relax DF thresholds on
small corpora and records the effective bounds. Chunk unit in version 1 groups
**retained** features, so it can change document boundaries when filtering
changes. Use pack/passage units for fixed-document filtering ablations. Import
does not edit installed text. Clearing an imported profile or editing the
topic stopwords/unit returns to ordinary controls.

## Tesserae lexical anchors

Example (save as `anchor-profile.json`):

```json
{
  "schema": "folio.tesserae-anchor-profile",
  "version": 1,
  "normalization": "pack-search-fold-v1",
  "selection": "tesserae-rare-anchors-v1",
  "feature": "lemma-or-text-per-token-v1",
  "document_unit": "source-passage",
  "language": "la",
  "stopword_count": 0,
  "exclude_terms": ["et"],
  "max_source_df_ratio": 0.1
}
```

```sh
folio reuse --text=target --against=source --mode=tesserae --anchor_profile=@anchor-profile.json --ranking=yes --directed=yes --json
```

MCP `corpus_text_reuse` accepts `anchor_profile` as a JSON string. The shared
version-1 research recipe accepts an `anchor_profile` **object** in a reuse
step with `mode: "tesserae"`. The Reader's Tesserae selector offers paste,
clear, and copy controls for anchor profiles, plus a methods receipt for the
completed scan. Only use the copied ranking from that same scan.

The profile overrides the three anchor knobs, not the ranking budget,
direction or other retrieval options. A null source DF ratio disables that
filter. The actual Tesserae key is the lemma when present, otherwise original
text; the generic reuse feature selector does not alter this key. It is not
a global stopword filter. Source DF is the share of source passages with an
anchor, not the share of target tokens. Original positions and rarity
denominators are preserved. Cross-language legacy scans remain available
without this monolingual profile. A contradictory serialized recipe is rejected.

Store the full reuse recipe, source/target roles and pack digests alongside
rankings. The profile is a policy, not an edition pin or independently
validated ranking. No superiority or precision claim follows from replay
equality.
