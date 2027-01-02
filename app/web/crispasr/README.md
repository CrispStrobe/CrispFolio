# Reader speech runtime

The single-threaded build runs in a dedicated worker on GitHub Pages.
[CrispASR 9c105682](https://github.com/CrispStrobe/CrispASR/tree/9c1056822f6e8e808cffddb37be3038d0dbe9f5c)
produced [artifact 18397676727](https://api.github.com/repos/CrispStrobe/CrispASR/actions/artifacts/18397676727/zip).

    12a304ed75098de3d7f8456f3e58bc98cabb1563ad44f2fe784bf160716ff3ff  libwhisper.js
    ad7544fcc5fbf159587e240f3cdb1d29d4f2093b56c2712f1ee74b06c4c7587a  libwhisper.wasm

The playback worker adapts [CrisperWeaver synthesis](https://github.com/CrispStrobe/CrisperWeaver/blob/b0de1d074844237d85ac0b7c260161e43d60bddf/web/speech/engine-worker.js).
The user selects a voice before loading [Kokoro](https://huggingface.co/cstr/kokoro-82m-GGUF),
[voices](https://huggingface.co/cstr/kokoro-voices-GGUF) and
[pronunciation dictionaries](https://huggingface.co/datasets/cstr/g2p-dicts).
The worker checks each file against its SHA-256 digest and keeps the text on device.

[Tiny-Voca](https://huggingface.co/cstr/tiny-voca-GGUF/tree/07a864d19b3adbe2b486c9d8602e40e2803f6510)
contains two synthetic speakers in each Arabic–English model file. Both choices
reuse the same cached weights. On a build host with Node 22 or later, run
`node tool/check_pokka_worker.mjs tiny-voca-f16.gguf arcs_female` or use
`arcs_male` to exercise the other preset.

The worker also accepts `chatterbox-t3-q4_k.gguf` in the Node smoke test.
This test pairs it with S3Gen Q4_K to measure synthesis latency. The reader
does not offer this pair for playback.
