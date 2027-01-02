"""Local mean pooling for pinned multilingual retrieval encoders."""
from pathlib import Path
import hashlib
import numpy as np

PINS = {
    "e5": ("model_quantized.onnx", "f80102d3f2a1229f387d3c81909990d8945513e347b0eab049f7de3c6f98c193",
           "0b44a9d7b51c3c62626640cda0e2c2f70fdacdc25bbbd68038369d14ebdf4c39"),
    "mini": ("model_quint8_avx2.onnx", "98a01d88b7de996cdea58c32ca71208c09968d143798814b2ea09d3439dc334f",
             "2c3387be76557bd40970cec13153b3bbf80407865484b209e655e5e4729076b8"),
}


def checked(path, expected):
    data = Path(path).read_bytes()
    if hashlib.sha256(data).hexdigest() != expected:
        raise ValueError(f"Unexpected file: {path}")
    return data


def encode(texts, directory, kind="e5"):
    from tokenizers import Tokenizer
    import onnxruntime as ort
    ort.disable_telemetry_events()
    filename, model_hash, tokenizer_hash = PINS[kind]
    tok = Tokenizer.from_str(checked(Path(directory)/"tokenizer.json", tokenizer_hash).decode())
    tok.enable_truncation(max_length=128)
    tok.enable_padding(pad_id=1, pad_token="<pad>")
    options = ort.SessionOptions()
    options.intra_op_num_threads = 2
    session = ort.InferenceSession(checked(Path(directory)/filename, model_hash), options,
                                   providers=["CPUExecutionProvider"])
    out = []
    for i in range(0, len(texts), 16):
        batch = tok.encode_batch([("query: " if kind == "e5" else "") + s for s in texts[i:i+16]])
        ids = np.array([b.ids for b in batch], dtype=np.int64)
        mask = np.array([b.attention_mask for b in batch], dtype=np.int64)
        values = dict(input_ids=ids, attention_mask=mask, token_type_ids=np.zeros_like(ids))
        states = session.run(None, {v.name: values[v.name] for v in session.get_inputs()})[0]
        pooled = (states * mask[:,:,None]).sum(1)
        out.append(pooled / np.linalg.norm(pooled, axis=1, keepdims=True))
    vectors = np.vstack(out).astype(np.float32)
    if not np.isfinite(vectors).all():
        raise ValueError("Invalid vectors")
    return vectors
