# Global alignment experiments · encoders and runtime

See [global recovery](ARI06_GLOBAL.md) for the safety decision. These tests use identical source windows. They measure particular exports and runtimes. They do not establish an overall model ranking.

## Arabic–Latin passages

[Two original astronomy excerpts](benchmarks/global-encoders.json), 231 unique windows, 44 Arabic passages and 46 reference links. Retrieval columns count correct top-one Latin parents out of 44. Path counts use all 46 links and the unguarded adaptive decoder. Seconds are a single two-thread CrispEmbed CPU pass after loading, including the adapter loop and output. Runs shared the machine with other jobs.

| GGUF Q8_0 | Pooled | Window MaxSim | CSLS | Centered | Whitened | Procrustes | Neighbor context | Path correct / wrong | Seconds |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| E5-small | 17 | 26 | 33 | 33 | 34 | 33 | 31 | 34 / 2 | 2.36 |
| E5-base | 28 | 29 | 31 | 36 | 34 | 36 | 34 | 44 / 0 | 7.34 |
| LaBSE | 33 | 37 | 39 | 36 | 38 | 38 | 34 | 43 / 1 | 5.57 |
| BGE-M3 | 36 | 36 | 38 | 38 | 35 | 37 | 38 | 32 / 1 | 21.86 |

The [feature ablations](../tool/semantic_multiview.py) use pooled passage and neighbor centroids, two-way window MaxSim, cross-domain similarity local scaling, regularized whitening and two rounds of orthogonal Procrustes in the joint row space. Only reciprocal anchors with a score gap above 0.015 enter refinement. Below three anchors it abstains. Retrieval uses the same excerpt for unsupervised anchor discovery and scoring. Procrustes did not consistently outperform centering.

The historical ablations add shared digit or fraction cues, name stems, structure words, geometry and time expressions, topic terms or anchor-induced bilingual co-occurrences separately. The induction step excludes both endpoints of each tested pair. With Dart E5-small, topic terms gained three correct decisions on Thābit. The other channels produced no gains on those two originals. These are exploratory lexical cues and can fire on unrelated uses. They are excluded from the hybrid. Late interaction operates on windows. No token-level ColBERT head was evaluated.

## Separate retrieval diagnostic

Use the repository's [pinned LASER Tatoeba preparation](../tool/prepare_tatoeba_retrieval.py) and [retrieval receipt](benchmarks/global-retrieval.json). Each cell gives top-one CSLS hits in the source-to-English and English-to-source directions, each out of 48. This is a small translation retrieval task outside the historical suite. No aggregate MTEB score is inferred.

| Model | Latin ↔ English | Arabic ↔ English |
|---|---:|---:|
| E5-small | 38 / 37 | 47 / 47 |
| E5-base | 39 / 41 | 47 / 48 |
| LaBSE | 39 / 43 | 48 / 48 |
| BGE-M3 | 44 / 43 | 48 / 47 |

## Runtime parity

- [CrispEmbed](https://github.com/CrispStrobe/CrispEmbed/tree/49f6ad9b020ece0f0707a998a0eb12a7a0c3dd2e) with [ggml](https://github.com/CrispStrobe/ggml/tree/1954f130d2ba20a40cd026b321edb61603b67906) and Dart averaged 0.99992 cosine for identical E5-small weights and 0.99968 for base. Worst cases were 0.99510 and 0.99445. Scores can differ enough to change individual winners.
- [fastembed-rs](https://github.com/CrispStrobe/fastembed-rs/tree/d1500cdf248fc5447fb723f38e7cf3ee21b30487) with ONNX Runtime 1.32.0 and Python ONNX Runtime agreed to rounding on the same quantized E5-small export, batch one and mean pooling. The Rust debug adapter took 3.45 seconds. Both paths found 34 correct and two wrong. GGUF small versus ONNX small averaged 0.99666 cosine. This combines runtime and export drift. It does not isolate quantization loss.
- Python ONNX E5-small used about 562 MiB peak process RSS. The sequential CrispEmbed base re-encoding run reached roughly 488 MiB child peak. These include different runtime overheads. No comparable memory ranking was measured.
- A separate Xenova LaBSE hidden-state CLS diagnostic lacks the sentence projection. The table uses the GGUF export. The ONNX BGE-M3 attempt stopped at an environment telemetry block. Use local GGUF for that row. [SONAR's encoder card](https://github.com/facebookresearch/SONAR/blob/main/sonar/cards/text_sonar_basic_encoder.yaml) lists arb_Arab but no lat_Latn. No substitute language was used.
- [Tiled ggml MaxSim](../tool/global_maxsim.cpp) uses matrix multiplication and maximum pooling in both directions. The CPU reduces tile maxima. [Measured error](benchmarks/global-maxsim.json) stayed below 2.1e-8 against NumPy. At 512 × 571 repeated windows, the 128 tile took 6.15 ms versus 3.12 ms for full single-thread NumPy, median of seven runs including graph construction. Keep the prototype offline. Test graph reuse and hardware backends before adopting it.

## Reproduction

Use the seven verified [skip benchmark caches](ARI06_SKIP_PATH.md#reproduce). Build the pinned CrispEmbed checkout with its ggml submodule, CPU Release configuration and target crispembed. Set CE and BUILD to absolute paths. Use local model files named small.gguf, base.gguf, labse.gguf and bge.gguf. The E5 exports are cstr/multilingual-e5-small-GGUF and cstr/multilingual-e5-base-GGUF from the previous diagnostics. The other two are [LaBSE](https://huggingface.co/keisuke-miyako/LaBSE-gguf-q8_0/tree/63c29f7632bc99b5bbacaa7ac8823e2778ad99a2) and [BGE-M3](https://huggingface.co/gpustack/bge-m3-GGUF/tree/2d48f1737679ad900d5c26c5aad5410e9c70fdca). Verify hashes from the retrieval receipt.

```sh
export OPENBLAS_NUM_THREADS=1
g++ -std=c++17 -O3 -I"$CE/src" -I"$CE/ggml/include" tool/global_crispembed.cpp -L"$BUILD" -lcrispembed-static -lcrispembed-core -L"$BUILD/ggml/src" -Wl,-rpath,"$BUILD/ggml/src" -lggml -lggml-cpu -lggml-base -lpthread -ldl -o encoderce
g++ -std=c++17 -O3 -fPIC -shared tool/global_maxsim.cpp -I"$CE/ggml/include" -L"$BUILD/ggml/src" -Wl,-rpath,"$BUILD/ggml/src" -lggml -lggml-base -lggml-cpu -o maxsim.so
python tool/benchmark_global_maxsim.py "$FRESH" ./maxsim.so
python tool/encode_global_base.py ./encoderce base.gguf "$FRESH" "$RELATIVE" "$WIDE" "$WIDE/confirmation" "$PREVIOUS" "$PREVIOUS/confirmation" "$PREVIOUS/natural"
python tool/benchmark_global.py "$FRESH" "$RELATIVE" "$WIDE" "$PREVIOUS"
python tool/benchmark_global_base.py "$FRESH" "$RELATIVE" "$WIDE" "$PREVIOUS"
python tool/benchmark_global_holdback.py "$FRESH"
python tool/fit_global_gaps.py "$RELATIVE" "$FRESH"
python tool/benchmark_global_retrieval.py ./encoderce "$TATOEBA/encoder-qualification.json" small.gguf base.gguf labse.gguf bge.gguf
```

For the original encoder comparison, copy the fresh manifest and encoding to BASEDIR, then run the same Dart encoder with --base and the base model. Export one source per line in encoding order for the C++ adapter. Pass the literal query prefix including its trailing space to E5, and an empty argument to LaBSE and BGE-M3. Redirect each binary output to its own file.

```sh
python tool/benchmark_global_encoders.py "$FRESH" "$BASEDIR" ceSmall=small.bin ceBase=base.bin ceLaBSE=labse.bin ceBge=bge.bin
```

Optional parity rows use the local [Rust adapter](../tool/global_fastembed.rs) compiled as a binary in the pinned checkout with --no-default-features --features ort-load-dynamic. Supply a local Xenova/multilingual-e5-small directory (revision 761b726dd34fb83930e26aab4e9ac3899aa1fa78) containing model_quantized.onnx, tokenizer.json, tokenizer_config.json, config.json and special_tokens_map.json, followed by the encoding JSON. Save the JSON on stdout and pass rust=rust.json. The Python adapter expects tokenizers 0.22.2, local model directories named multilingual-e5-small or LaBSE (revision 147002d501fc76ecd313c631999ea796520fea74) and the same encoding. Supply onnxSmall and labseCLS with their vectors.npy paths. Use only where local ONNX execution is permitted. Raw vectors and source passages remain local.
