# ARI-06 · Whitening and sparse chaining on the #291 historical panels

## Decision

Keep guarded one-to-one chaining as an offline candidate. It gained 12 correct decisions (+6.56 percentage points of scenario-weighted recall) without a single new wrong or lost correct edge across 32 cases. Eleven existing errors remain. Gains were 1 on De Anima and 3 English plus 8 German on Prior Analytics. Only two gains were on intact layouts. The regenerated vector cache matched #291 byte for byte.

| Method | Correct | Wrong | Added correct | Lost correct | New wrong |
|---|---:|---:|---:|---:|---:|
| centerOnlyGuard | 168/183 | 13 | 12 | 0 | 2 |
| selected | 156/183 | 11 | 0 | 0 | 0 |
| reciprocal | 136/183 | 20 | 0 | 20 | 11 |
| centered | 179/183 | 19 | 23 | 0 | 14 |
| whitened | 162/183 | 23 | 23 | 17 | 21 |
| chained | 162/183 | 16 | 20 | 14 | 12 |
| guarded | 168/183 | 11 | 12 | 0 | 0 |

The post-replay centerOnlyGuard ablation removes whitening from seed selection. It gains the same count but introduces two errors. Whitening is useful here as a second check. Standalone whitening regresses.

### Split and merge replay

| Method | Correct | Wrong | Added correct | Lost correct | New wrong |
|---|---:|---:|---:|---:|---:|
| attached | 175/315 | 27 | 2 | 0 | 1 |
| raw | 173/315 | 26 | 0 | 0 | 0 |
| reciprocal | 160/315 | 26 | 0 | 13 | 0 |
| chained | 177/315 | 23 | 25 | 21 | 3 |
| guarded | 177/315 | 27 | 4 | 0 | 1 |

Reject both extensions on the 44 split scenarios. The guarded version introduces a false link in De Anima with a target merge and source omission. A post-replay variant (attached) requiring a baseline member in the proposed block still fails. Retain raw length support. Both post-replay checks are exploratory.

## Design

Replay the [original experiment](https://github.com/CrispStrobe/CrispFolio/pull/291) on De Anima and Prior Analytics (Greek to English and German), with both directions of the cross-work control. These are repeated stress cases on known structural references. They cannot establish accuracy on unseen translations or natural omissions. The benchmark reads the original frozen policies and checks each baseline case. It compares sets within each case before summing. The acceptance criterion requires a gain, zero newly wrong edges and zero lost correct edges. Existing mistakes remain visible.

- For single links, compare to the selected #291 directional repair. Center each side independently. For whitening, use the pooled within-side covariance plus its mean eigenvalue times the identity, apply inverse square root scaling and L2 normalization. Omit the final common rotation because it preserves cosine. This is transductive. The candidate pool influences the transform. Reuse balanced window pooling and reciprocal CSLS.
- The [ChainAlign](https://aclanthology.org/2026.wmt-main.11/) adaptation uses a maximum-weight non-crossing chain of centered and whitened reciprocal matches above the original .84 raw floor, weighted by squared raw affinity. Extend each gap with a local chain of positive excess similarity from either view. Skips are free. The conservative variant adds only unused seed endpoints when the previous multi-scale check passes and at least two seeds survive chaining.
- For splits, use the previously qualified raw length-support extension as comparator. Route the existing full-window block proposals with centered and whitened CSLS. Chain complete shared 1:1, 1:2 and 2:1 blocks alongside strong baseline anchors. The conservative variant keeps the baseline, requires the raw and centered gates plus two common path edges and adds only shared blocks covered by the path.
- These are quadratic reference implementations for tiny panels, without the paper’s Fenwick acceleration, length prior, full multi-width embedding search or multiple chains. Permutations test the price of an order prior. No threshold search or reader change. Distinguish a missing translation from a weak match before considering production use.

## Reproduction

Use the [#291 preparation and pinned encoder](ALIGNMENT_BENCHMARKS.md#ari-06--full-window-directional-coverage-and-complete-split-block-corroboration-dec-30) to generate the historical qualification directory and vector cache. From the repository root run

```sh
OPENBLAS_NUM_THREADS=1 python tool/benchmark_window_chain.py /tmp/support-qual /tmp/support-qual/vectors.jsonl
python -m unittest discover -s tool -p test_window_chain.py
```

[Case results and input hashes](benchmarks/window-chain-replay.json). Only aggregate counts and hashes are stored.

## Encoder and runtime comparison

[Wang et al., Tables 3–5](https://arxiv.org/pdf/2402.05672) report these model results. The columns use different tasks and metrics. These are published reference scores, independent of the runtime and quantization used here.

| Model | English MTEB 56 | MIRACL nDCG@10 | BUCC 2018 | Tatoeba 112 |
|---|---:|---:|---:|---:|
| LaBSE | 45.2 | — | 98.8 | 81.1 |
| multilingual E5 small | 57.9 | 60.8 | 93.2 | 64.2 |
| multilingual E5 base | 59.5 | 62.3 | 98.1 | 68.1 |
| multilingual E5 large | 61.5 | 66.5 | 98.6 | 75.7 |

LaBSE outranks all three on bitext mining despite its lower English MTEB score. Compare LaBSE, [DistilSPhilBERTa](https://huggingface.co/sebastian-reichbauer/DistilSPhilBERTa) for Greek–Latin and [grc-bertalign](https://github.com/kevinkrahn/grc-bertalign) for Greek–English with a fixed decoder. Audit training overlap, tokenizer, maximum length and pooling. Use separate calibration data for model-dependent floors. The [classical mining study](https://aclanthology.org/2026.nlp4dh-1.11/) found whitening helped some encoders and hurt LaBSE.

[CrispEmbed](https://github.com/CrispStrobe/CrispEmbed/blob/main/docs/word-alignment.md) already supports awesome-align and SimAlign, including PhilBERTa and Ugarit checkpoints. Its Rust binding shares the C++ backend. The separate [fastembed-rs registry](https://github.com/CrispStrobe/fastembed-rs/blob/main/src/models/text_embedding.rs) has ONNX multilingual E5 small, base and large. Use that as a second inference reference. Match prompts, token IDs, pooling, normalization and model revisions before comparing cosine drift, rank changes, exact link changes, peak memory and warm throughput. No Rust versus ggml timing claims follow from MTEB.

| Priority for CrispEmbed | ggml work | Host work |
|---|---|---|
| 1 · Bertalign, Vecalign, ChainAlign | Batch adjacent spans, subtract means, apply precomputed whitening or one-sided orthogonal Procrustes matrix, normalize, tile dot products and directional maxima | Covariance fit, top-k tie handling, sparse chain and gap decoding |
| 2 · [CTFAlign](https://aclanthology.org/2026.emnlp-main.320/) | Reuse hidden states, pool coarse regions and score restricted token tiles | Region selection, subword offsets and sparse link extraction |
| 3 · Partial or unbalanced transport | Prototype log-domain Sinkhorn row and column reductions over local token costs | Mass penalties, convergence checks and omission calibration |

First compare full-span embeddings to pooled 24-word windows. Benchmark a learned local no-match option against same-topic decoys and reviewed omissions. Keep unknown, partial and absent labels distinct. Require independent work and translator splits before promoting any candidate.
