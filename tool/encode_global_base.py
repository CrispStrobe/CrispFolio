"""Bind local CrispEmbed E5-base outputs to the model and exact window order."""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess
import time
from benchmark_parallel_robustness import BASE


def digest(raw):
    return hashlib.sha256(raw).hexdigest()


def read_base(directory):
    raw = (directory/"base.bin").read_bytes()
    meta = json.loads((directory/"base-audit.json").read_bytes())
    if (meta["model"] != BASE or meta["vectors"] != digest(raw)
            or meta["input"] != digest((directory/"encoding.json").read_bytes())):
        raise ValueError("Invalid E5-base cache binding")
    return raw


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("encoder", type=Path)
    parser.add_argument("model", type=Path)
    parser.add_argument("directories", type=Path, nargs="+")
    args = parser.parse_args()
    if digest(args.model.read_bytes()) != BASE:
        raise ValueError("Wrong model")
    for d in args.directories:
        data = (d/"encoding.json").read_bytes()
        texts = [r["source"] for r in json.loads(data)["pairs"]["windows"]["rows"]]
        if any("\n" in text or "\r" in text for text in texts):
            raise ValueError("Expected single-line windows")
        start = time.perf_counter()
        vectors = subprocess.run([args.encoder.resolve(), args.model, "query: "],
                                 input=("\n".join(texts)+"\n").encode(),
                                 stdout=subprocess.PIPE, check=True).stdout
        if len(vectors) != len(texts)*768*4:
            raise ValueError("Incomplete output")
        audit = dict(model=BASE, input=digest(data), vectors=digest(vectors),
                     seconds=time.perf_counter()-start)
        (d/"base.bin").write_bytes(vectors)
        (d/"base-audit.json").write_text(json.dumps(audit))


if __name__ == "__main__":
    main()
