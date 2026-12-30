# Reader speech runtime

The single-threaded build runs in a dedicated worker on GitHub Pages.
[CrispASR cd2f7810](https://github.com/CrispStrobe/CrispASR/tree/cd2f78105ee9827ca272aa4cca5dd2d010f4d02f)
produced [artifact 18283155361](https://api.github.com/repos/CrispStrobe/CrispASR/actions/artifacts/18283155361/zip).

    12a304ed75098de3d7f8456f3e58bc98cabb1563ad44f2fe784bf160716ff3ff  libwhisper.js
    ee3a8cdd538b183f70dddac0a16846d1943f5c2366fdd7eaf3b1a3b9e9235161  libwhisper.wasm

The playback worker adapts [CrisperWeaver synthesis](https://github.com/CrispStrobe/CrisperWeaver/blob/b0de1d074844237d85ac0b7c260161e43d60bddf/web/speech/engine-worker.js).
The user selects a voice before loading [Kokoro](https://huggingface.co/cstr/kokoro-82m-GGUF),
[voices](https://huggingface.co/cstr/kokoro-voices-GGUF) and
[pronunciation dictionaries](https://huggingface.co/datasets/cstr/g2p-dicts).
The worker checks each file against its SHA-256 digest and keeps the text on device.
