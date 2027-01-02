"""Evaluate locally encoded astronomy windows in identical passage order."""

import argparse
import hashlib
import json
from pathlib import Path
import numpy as np
from benchmark_interval_transfer import FRESH, REFS
from benchmark_parallel_robustness import read_inputs, BASE, normalized
from benchmark_tatoeba_retrieval import mutual
from semantic_global import affinity, lattice
from semantic_multiview import semantic_scores, evidence
from semantic_wide_blocks import features


def evaluate(manifest, texts, vectors):
    result = {}
    for panel, (left,right) in manifest["panels"].items():
        gold = {(i,j) for i, labels in enumerate(REFS[panel]) for j in labels}
        scores = semantic_scores(vectors, left, right)
        x, y = [list(map(len, side)) for side in (left,right)]
        a, b = [[(None, vectors[ids]) for ids in side] for side in (left,right)]
        sim = affinity(features(a,b), x, y)
        hints = evidence(texts, left, right, mutual(scores["centered"]))
        path, _, _ = lattice(sim, x, y)
        row = dict(gold=len(gold), rows=len(left), correct=len(path & gold),
                   wrong=len(path-gold))
        for key, mat in scores.items():
            row[key] = sum((i,int(j)) in gold for i,j in enumerate(mat.argmax(1)))
        for key, mat in hints.items():
            trial = lattice(sim+mat, x, y)[0]
            row[key] = dict(signals=int(np.count_nonzero(mat)), added=len((trial-path)&gold),
                            lost=len((path-trial)&gold), newWrong=len(trial-path-gold))
        result[panel] = row
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("data", type=Path)
    parser.add_argument("base", type=Path)
    parser.add_argument("extra", nargs="*", help="label=path to .npy, float32 .bin or JSON")
    args = parser.parse_args()
    manifest, small, audit = read_inputs(args.data, args.data/"vectors.jsonl")
    _, base, audit2 = read_inputs(args.base, args.base/"vectors.jsonl", model=BASE)
    if audit["manifestSha256"] != FRESH or audit2["manifestSha256"] != FRESH:
        raise ValueError("Unexpected input")
    strings = [r["source"] for r in json.loads((args.data/"encoding.json").read_bytes())
               ["pairs"]["windows"]["rows"]]
    models = dict(dartSmall=small, dartBase=base)
    hashes = dict(dartSmall=audit["vectorSha256"], dartBase=audit2["vectorSha256"])
    for spec in args.extra:
        name, file = spec.split("=", 1)
        p = Path(file)
        if p.suffix == ".bin":
            raw = np.fromfile(p, np.float32).reshape(len(strings), -1)
        elif p.suffix == ".npy":
            raw = np.load(p, allow_pickle=False)
            meta = json.loads((p.parent/"audit.json").read_bytes())
            if meta["inputSha"] != audit["encodingSha256"]:
                raise ValueError("Wrong encoding")
        else:
            raw = np.array(json.loads(p.read_bytes()))
        if (raw.ndim != 2 or len(raw) != len(strings) or not np.isfinite(raw).all()
                or np.min(np.linalg.norm(raw, axis=1)) < 1e-8):
            raise ValueError(spec)
        models[name] = normalized(raw.astype(float))
        hashes[name] = hashlib.sha256(p.read_bytes()).hexdigest()
    result = {k:evaluate(manifest, strings, v) for k,v in models.items()}
    parity = {}
    for u,v in (("dartSmall","ceSmall"), ("dartBase","ceBase"), ("rust","onnxSmall"),
                ("dartSmall","onnxSmall")):
        if u in models and v in models:
            cos = (models[u]*models[v]).sum(axis=1)
            parity[u+"-"+v] = dict(mean=float(cos.mean()), worst=float(cos.min()))
    print(json.dumps(dict(metrics=result, hashes=hashes, cosine=parity), sort_keys=True, indent=2))


if __name__ == "__main__":
    main()
