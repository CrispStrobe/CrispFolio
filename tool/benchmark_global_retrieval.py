"""Small pinned Tatoeba diagnostic, separate from historical alignment."""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess
import numpy as np
from benchmark_tatoeba_retrieval import INPUTS, csls
from benchmark_parallel_robustness import normalized


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("encoder", type=Path)
    parser.add_argument("data", type=Path)
    parser.add_argument("models", nargs="+", type=Path)
    args = parser.parse_args()
    raw = args.data.read_bytes()
    if hashlib.sha256(raw).hexdigest() != INPUTS["encoder-qualification"]:
        raise ValueError("Unexpected split")
    data = json.loads(raw)["pairs"]
    texts = [row[key] for panel in data.values() for key in ("source","target")
             for row in panel["rows"]]
    if any("\n" in t or "\r" in t for t in texts):
        raise ValueError("Expected single-line inputs")
    results = {}
    for model in args.models:
        prefix = "query: " if model.stem in ("small","base") else ""
        p = subprocess.run([args.encoder.resolve(),model,prefix], check=True,
                           input=("\n".join(texts)+"\n").encode(),stdout=subprocess.PIPE)
        v = normalized(np.frombuffer(p.stdout, np.float32).reshape(len(texts),-1).astype(float))
        result = dict(sha256=hashlib.sha256(model.read_bytes()).hexdigest())
        start = 0
        for lang, panel in data.items():
            n = len(panel["rows"])
            s = v[start:start+n] @ v[start+n:start+2*n].T
            start += 2*n
            result[lang] = {key:[int((mat.argmax(axis=axis)==np.arange(n)).sum())
                                 for axis in (1,0)] for key,mat in (("cosine",s),("csls",csls(s)))}
        results[model.stem] = result
    print(json.dumps(results, indent=2))


if __name__ == "__main__":
    main()
