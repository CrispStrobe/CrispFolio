"""Frozen check on two nonconsecutive omitted parents. Reuses known excerpts."""
from pathlib import Path
import json
import sys
import numpy as np
from encode_global_base import read_base
from benchmark_global_base import (FRESH, affinity, combine, decode, features, lattice,
                                   normalized, read_inputs, summarize)
from benchmark_interval_transfer import REFS, units, predict, predict_wide, RECEIPTS


def cases(directory, large):
    m, v, audit = read_inputs(directory, directory/"vectors.jsonl")
    if audit["manifestSha256"] != FRESH:
        raise ValueError("Unexpected manifest")
    if large:
        v = normalized(np.frombuffer(read_base(directory), np.float32).reshape(len(v),768).astype(float))
    policy = json.loads((RECEIPTS/"window-splits-qualification.json").read_bytes())["policy"]
    for name, (left,right) in m["panels"].items():
        a = [(frozenset(ref), v[ids]) for ref, ids in zip(REFS[name], left, strict=True)]
        for i in range(len(right)):
            for j in range(i+2, len(right)):
                b = [item for k,item in enumerate(units(right,v)) if k not in (i,j)]
                case = f"separated-{i}-{j}"
                views = features(a,b)
                x, y = [len(t) for _, t in a], [len(t) for _, t in b]
                if large:
                    yield name, case, *lattice(affinity(views,x,y), x,y)
                else:
                    base = predict_wide(a,b,predict(a,b,policy)["votes2"])["relative"]
                    gold = {(k,l) for k,(r,_) in enumerate(a) for l,(s,_) in enumerate(b) if r&s}
                    yield name, case, gold, base, views, x, y


if __name__ == "__main__":
    d = Path(sys.argv[1])
    print(json.dumps(summarize(combine(decode(cases(d, False)), cases(d, True))), indent=2))
