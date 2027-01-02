#!/usr/bin/env python3
"""Precompute digest-verified `.meaning-semitic` direction indexes on Colab GPU
from CrispFolio's published MIT GGUF Q8_0 model (`meaning-semitic`) and publish
atomically to Hugging Face `cstr/crispfolio-sources/meaning-semitic/`.

Usage (on Colab T4 via `colab run`):
    HF_TOKEN=... python3 colab_build_semitic_meanings.py --pieces pieces.jsonl.gz [--publish]

Every `.meaning-semitic` binary file matches `MeaningIndex` in
`packages/folio_tools/lib/src/meaning.dart`:
  - 4-byte little-endian uint32 header length
  - UTF-8 JSON header: {digest, model, words, pieces, size, done}
  - `done` rows of int8[size], each row scaled to [-127, 127] by round(v * 127 / max(|v|))
"""
import argparse
import gzip
import hashlib
import json
import os
import struct
import subprocess
import sys
import time
import urllib.request
from pathlib import Path

MODEL_ID = "meaning-semitic"
MODEL_URL = (
    "https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/"
    "f9e7e423e1ca0d334b0a0d8a18fc4cab081417c5/models/semitic-aligner/"
    "crispembed-semitic-e5-base-q8_0.gguf"
)
MODEL_SHA256 = "bfa197a0020aad4284ce3492df0e9783672e2aa1be9f764d0e2961390a840f94"
BASE_TOKENIZER_REPO = "intfloat/multilingual-e5-base"
HF_DATASET_REPO = "cstr/crispfolio-sources"


def validate_sources(records):
    seen = set()
    for rec in records:
        tid = rec["id"]
        if not tid or tid in seen or tid == "lxx-swete":
            raise ValueError(f"Unapproved or duplicate direction index {tid}")
        if rec.get("licence") not in {"LicenseRef-Public-Domain", "CC-BY-4.0"}:
            raise ValueError(f"Expected an eligible catalogue licence ID for {tid}")
        seen.add(tid)
    if not seen:
        raise ValueError("Empty direction index batch")


def ensure_deps():
    for pkg in ("gguf", "huggingface_hub", "transformers"):
        try:
            __import__(pkg)
        except ImportError:
            subprocess.check_call(
                [sys.executable, "-m", "pip", "install", "-q", pkg]
            )


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def download_verified_gguf(dest: Path) -> Path:
    if dest.exists():
        got = sha256_file(dest)
        if got == MODEL_SHA256:
            print(f"[gguf] cached & verified: {dest} ({dest.stat().st_size} bytes)")
            return dest
        dest.unlink()
    print(f"[gguf] downloading {MODEL_URL} ...")
    urllib.request.urlretrieve(MODEL_URL, dest)
    got = sha256_file(dest)
    if got != MODEL_SHA256:
        raise RuntimeError(f"GGUF SHA-256 mismatch: {got} != {MODEL_SHA256}")
    print(f"[gguf] downloaded & verified SHA-256 ({dest.stat().st_size} bytes)")
    return dest


def gguf_to_hf_key(name: str) -> str:
    direct = {
        "token_embd.weight": "embeddings.word_embeddings.weight",
        "position_embd.weight": "embeddings.position_embeddings.weight",
        "token_types.weight": "embeddings.token_type_embeddings.weight",
        "token_embd_norm.weight": "embeddings.LayerNorm.weight",
        "token_embd_norm.bias": "embeddings.LayerNorm.bias",
    }
    if name in direct:
        return direct[name]
    parts = name.split(".")
    if len(parts) == 4 and parts[0] == "blk":
        idx, sub, wb = parts[1], parts[2], parts[3]
        sub_map = {
            "attn_q": "attention.self.query",
            "attn_k": "attention.self.key",
            "attn_v": "attention.self.value",
            "attn_output": "attention.output.dense",
            "attn_output_norm": "attention.output.LayerNorm",
            "ffn_up": "intermediate.dense",
            "ffn_down": "output.dense",
            "layer_output_norm": "output.LayerNorm",
        }
        if sub in sub_map:
            return f"encoder.layer.{idx}.{sub_map[sub]}.{wb}"
    raise KeyError(f"Unmapped GGUF tensor: {name}")


def load_exact_q8_model(gguf_path: Path, device: str):
    import gguf
    import numpy as np
    import torch
    from transformers import AutoConfig, AutoModel, AutoTokenizer

    reader = gguf.GGUFReader(str(gguf_path))
    arch = None
    pos_offset = None
    for k, field in reader.fields.items():
        if k == "general.architecture":
            arch = bytes(field.parts[field.data[0]]).decode("utf-8")
        elif k.endswith(".position_offset"):
            pos_offset = int(field.parts[field.data[0]][0])
    print(f"[gguf] arch={arch}, position_offset={pos_offset}, tensors={len(reader.tensors)}")

    config = AutoConfig.from_pretrained(BASE_TOKENIZER_REPO)
    tokenizer = AutoTokenizer.from_pretrained(BASE_TOKENIZER_REPO)
    model = AutoModel.from_config(config)
    state = model.state_dict()

    mapped = 0
    for tensor in reader.tensors:
        hf_key = gguf_to_hf_key(tensor.name)
        if hf_key not in state:
            raise KeyError(f"HF model missing expected key: {hf_key} (from {tensor.name})")
        arr = gguf.dequantize(tensor.data, tensor.tensor_type)
        arr = np.array(arr, dtype=np.float32, copy=True)
        expected = tuple(state[hf_key].shape)
        if hf_key == "embeddings.position_embeddings.weight" and (
            arr.shape[0] + 2 == expected[0] and arr.shape[1] == expected[1]
        ):
            # llama.cpp strips XLM-R's 2 unused padding rows (indices 0, 1) when
            # writing BERT-arch position_embd.weight; restore them at offset +2
            # to match XLMRobertaEmbeddings' padding_idx=1 position IDs [2, 3, ...].
            full = np.zeros(expected, dtype=np.float32)
            full[2:] = arr
            arr = full
        elif tuple(arr.shape) != expected:
            if tuple(arr.T.shape) == expected:
                arr = arr.T.copy()
            else:
                raise ValueError(
                    f"Shape mismatch for {tensor.name} -> {hf_key}: got {arr.shape}, expected {expected}"
                )
        state[hf_key] = torch.from_numpy(arr)
        mapped += 1

    # Verify all non-buffer model parameters were populated from the GGUF
    expected_params = {
        k for k in state.keys() if not k.startswith("pooler.") and k != "embeddings.position_ids"
    }
    gguf_keys = {gguf_to_hf_key(t.name) for t in reader.tensors}
    missing = expected_params - gguf_keys
    if missing:
        raise RuntimeError(f"Unpopulated encoder weights: {sorted(missing)}")
    print(f"[gguf] exact Q8_0 dequantized load complete: {mapped} tensors mapped, 0 missing")

    model.load_state_dict(state, strict=False)
    model.eval()
    model.to(device)
    return model, tokenizer, config.hidden_size


def encode_texts(model, tokenizer, texts: list[str], device: str, batch_size: int = 256):
    import numpy as np
    import torch
    import torch.nn.functional as F

    # Sort by length for minimal padding waste, then restore exact original order
    order = sorted(range(len(texts)), key=lambda i: len(texts[i]))
    dim = model.config.hidden_size
    out = np.empty((len(texts), dim), dtype=np.float32)

    with torch.inference_mode():
        for start in range(0, len(order), batch_size):
            idxs = order[start : start + batch_size]
            batch = [texts[i] for i in idxs]
            enc = tokenizer(
                batch,
                padding=True,
                truncation=True,
                max_length=256,
                return_tensors="pt",
            ).to(device)
            outputs = model(**enc)
            hidden = outputs.last_hidden_state
            mask = enc["attention_mask"].unsqueeze(-1).type_as(hidden)
            summed = (hidden * mask).sum(dim=1)
            counts = mask.sum(dim=1).clamp(min=1e-9)
            pooled = F.normalize(summed / counts, p=2, dim=1)
            vecs = pooled.cpu().numpy()
            for pos, orig_idx in enumerate(idxs):
                out[orig_idx] = vecs[pos]
    return out


def quantize_rows_int8(vectors) -> bytes:
    """Match Dart MeaningIndex.add: row[i] = (direction[i] * (127 / maxAbs)).round()."""
    import numpy as np

    max_abs = np.max(np.abs(vectors), axis=1, keepdims=True)
    scales = np.where(max_abs == 0.0, 0.0, 127.0 / max_abs)
    scaled = vectors * scales
    # Dart double.round() rounds half away from zero: floor(x + 0.5) for x >= 0, ceil(x - 0.5) for x < 0
    rounded = np.where(scaled >= 0.0, np.floor(scaled + 0.5), np.ceil(scaled - 0.5))
    return np.clip(rounded, -127, 127).astype(np.int8).tobytes()


def write_meaning_file(
    out_path: Path,
    digest: str,
    words: int,
    pieces: int,
    size: int,
    row_bytes: bytes,
):
    header = json.dumps(
        {
            "digest": digest,
            "model": MODEL_ID,
            "words": words,
            "pieces": pieces,
            "size": size,
            "done": pieces,
        },
        separators=(",", ":"),
    ).encode("utf-8")
    with out_path.open("wb") as f:
        f.write(struct.pack("<I", len(header)))
        f.write(header)
        f.write(row_bytes)


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--pieces", required=True, help="Path to pieces.jsonl.gz")
    parser.add_argument("--out", default="out_meaning_semitic", help="Output folder")
    parser.add_argument("--batch-size", type=int, default=256)
    parser.add_argument("--publish", action="store_true", help="Publish atomically to HF")
    parser.add_argument("--token-file", default=None, help="Optional file containing HF token (deleted after read)")
    args = parser.parse_args()

    records = []
    with gzip.open(args.pieces, "rt", encoding="utf-8") as f:
        for line in f:
            line = line.strip()
            if line:
                records.append(json.loads(line))
    print(f"[input] loaded {len(records)} texts from {args.pieces}")

    validate_sources(records)
    ensure_deps()
    import torch

    device = "cuda" if torch.cuda.is_available() else "cpu"
    print(f"[env] device={device} torch={torch.__version__}")
    if device == "cuda":
        print(f"[env] gpu={torch.cuda.get_device_name(0)}")

    out_dir = Path(args.out)
    out_dir.mkdir(parents=True, exist_ok=True)
    gguf_path = download_verified_gguf(out_dir / "crispembed-semitic-e5-base-q8_0.gguf")
    model, tokenizer, dim = load_exact_q8_model(gguf_path, device)

    t0 = time.time()
    receipt_items = []
    parity_samples = []
    total_pieces = 0
    for rec in records:
        tid = rec["id"]
        texts = rec["texts"]
        words = int(rec["words"])
        pieces = int(rec["pieces"])
        digest = rec["digest"]
        assert len(texts) == pieces, f"{tid}: len(texts)={len(texts)} != pieces={pieces}"

        st = time.time()
        vecs = encode_texts(model, tokenizer, texts, device, batch_size=args.batch_size)
        row_bytes = quantize_rows_int8(vecs)
        out_file = out_dir / f"{tid}.{MODEL_ID}"
        write_meaning_file(out_file, digest, words, pieces, dim, row_bytes)
        file_sha = sha256_file(out_file)
        file_bytes = out_file.stat().st_size
        dt = time.time() - st
        total_pieces += pieces
        print(
            f"[done] {tid}: {pieces} pieces in {dt:.1f}s ({pieces/max(dt,0.01):.0f}/s) "
            f"-> {file_bytes/1e6:.2f} MB sha256={file_sha[:12]}..."
        )
        receipt_items.append(
            {
                "id": tid,
                "licence": rec.get("licence", ""),
                "language": rec.get("language", ""),
                "words": words,
                "pieces": pieces,
                "size": dim,
                "text_digest": digest,
                "file": f"meaning-semitic/{tid}.{MODEL_ID}",
                "bytes": file_bytes,
                "megabytes": max(1, round(file_bytes / 1_000_000)),
                "sha256": file_sha,
            }
        )
        if tid in ("pickthall", "kjv", "vandyck", "wlc", "sblgnt", "syriac-narsai-jonah"):
            parity_samples.append(
                {
                    "id": tid,
                    "piece_index": 0,
                    "text": texts[0],
                    "vector_head16": [round(float(x), 6) for x in vecs[0][:16]],
                    "vector_norm": round(float((vecs[0] ** 2).sum() ** 0.5), 6),
                }
            )

    elapsed = time.time() - t0
    receipt = {
        "model_id": MODEL_ID,
        "model_url": MODEL_URL,
        "model_sha256": MODEL_SHA256,
        "dimension": dim,
        "tier": "Tier A (Public Domain + CC-BY-4.0 only)",
        "count": len(receipt_items),
        "total_pieces": total_pieces,
        "elapsed_seconds": round(elapsed, 2),
        "items": receipt_items,
        "parity_samples": parity_samples,
    }
    receipt_path = out_dir / "semitic_meanings_receipt.json"
    receipt_path.write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
    print(f"[summary] {len(receipt_items)} indexes ({total_pieces} pieces) built in {elapsed:.1f}s")

    if args.publish:
        token = os.environ.get("HF_TOKEN")
        if not token and args.token_file and Path(args.token_file).exists():
            token = Path(args.token_file).read_text(encoding="utf-8").strip()
            Path(args.token_file).unlink(missing_ok=True)
        if not token:
            raise RuntimeError("HF_TOKEN or --token-file is required for --publish")
        from huggingface_hub import CommitOperationAdd, HfApi

        api = HfApi(token=token)
        ops = [
            CommitOperationAdd(
                path_in_repo=item["file"],
                path_or_fileobj=str(out_dir / f"{item['id']}.{MODEL_ID}"),
            )
            for item in receipt_items
        ]
        ops.append(
            CommitOperationAdd(
                path_in_repo="meaning-semitic/manifest.json",
                path_or_fileobj=str(receipt_path),
            )
        )
        info = api.create_commit(
            repo_id=HF_DATASET_REPO,
            repo_type="dataset",
            operations=ops,
            commit_message=(
                f"Add {len(receipt_items)} Tier A digest-verified meaning-semitic "
                f"direction indexes (crispembed-semitic-e5-base-q8_0)"
            ),
        )
        commit_oid = getattr(info, "oid", None) or str(info)
        receipt["hf_repo"] = HF_DATASET_REPO
        receipt["hf_revision"] = commit_oid
        receipt_path.write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
        print(f"[publish] committed {len(ops)} files to {HF_DATASET_REPO} @ {commit_oid}")


if __name__ == "__main__":
    main()
