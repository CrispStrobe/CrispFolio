"""Encode local, pinned ONNX models without model downloads or remote code."""
import argparse
import hashlib
import json
from pathlib import Path
import resource
import time

import numpy as np
import onnxruntime as ort
ort.disable_telemetry_events()
from tokenizers import Tokenizer


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("encoding", type=Path)
    parser.add_argument("model", type=Path)
    args = parser.parse_args()
    d = args.model
    source = args.encoding.read_bytes()
    strings = [r["source"] for r in json.loads(source)["pairs"]["windows"]["rows"]]
    tokenizer = Tokenizer.from_file(str(d/"tokenizer.json"))
    if tokenizer.padding or tokenizer.truncation:
        raise ValueError("Expected unpadded and untruncated tokenizer")
    opts = ort.SessionOptions()
    opts.intra_op_num_threads = 2
    session = ort.InferenceSession(str(d/"model_quantized.onnx"), opts,
                                   providers=["CPUExecutionProvider"])
    outputs = [o.name for o in session.get_outputs()]
    print(d, outputs, flush=True)
    prefix = "query: " if "e5" in d.name else ""
    start = time.perf_counter()
    vectors = []
    for text in strings:
        ids = np.asarray([tokenizer.encode(prefix + text).ids], dtype=np.int64)
        if ids.size > 512:
            raise ValueError("Oversize input")
        inputs = dict(input_ids=ids, attention_mask=np.ones_like(ids),
                      token_type_ids=np.zeros_like(ids))
        raw = dict(zip(outputs, session.run(None, {k.name: inputs[k.name] for k in session.get_inputs()})))
        if "sentence_embedding" in raw:
            vec = raw["sentence_embedding"][0]
        elif d.name == "LaBSE" and "pooler_output" in raw:
            vec = raw["pooler_output"][0]
        else:
            hidden = raw["last_hidden_state"][0]
            vec = hidden.mean(0) if prefix else hidden[0]
        vectors.append(vec/np.linalg.norm(vec))
    audit = dict(seconds=time.perf_counter()-start, peakKiB=resource.getrusage(resource.RUSAGE_SELF).ru_maxrss,
                 inputSha=hashlib.sha256(source).hexdigest(), outputs=outputs,
                 modelSha=hashlib.sha256((d/"model_quantized.onnx").read_bytes()).hexdigest())
    np.save(d/"vectors.npy", vectors)
    (d/"audit.json").write_text(json.dumps(audit))


if __name__ == "__main__":
    main()
