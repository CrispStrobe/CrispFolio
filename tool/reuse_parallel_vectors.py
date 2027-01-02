#!/usr/bin/env python3
"""Local-only reuse of an exact-model, exact-text, verified Dart cache prefix.

Prepare a missing-window encoding; after the ordinary encoder completes,
join records into the target input's identity. Never synthesize a vector.
"""
import argparse
import json
from pathlib import Path
import numpy as np
from benchmark_tatoeba_retrieval import MODEL,digest,json_bytes

BASE="30d86626b15209ccabd0ff286153b32cfa3e7509e787a8e7d85d031275722abf"


def strings(raw):
    return list(dict.fromkeys(r[k] for p in json.loads(raw)["pairs"].values()
                               for r in p["rows"] for k in ("source","target")))


def identity(raw,model):
    values=strings(raw)
    return dict(format="crispfolio-semantic-diagnostic-v1",inputSha256=digest(raw),
                modelSha256=model,prompt="query: ",count=len(values),
                sequenceSha256=digest(json_bytes(values)))


def prefix(encoding,cache,model,complete=False):
    raw=Path(encoding).read_bytes(); data=Path(cache).read_bytes()
    end=data.rfind(b"\n")+1
    if not end:raise ValueError("Missing complete cache header")
    if complete and end!=len(data):raise ValueError("Incomplete final record")
    rows=[json.loads(line) for line in data[:end].splitlines()]
    names=strings(raw)
    if rows[0]!=identity(raw,model) or len(rows)>len(names)+1 or (complete and len(rows)!=len(names)+1):
        raise ValueError("Cache identity or count")
    result={}
    dimension=384 if model==MODEL else 768
    for i,r in enumerate(rows[1:]):
        v=np.asarray(r["vector"],dtype=np.float64)
        if r["index"]!=i or r["truncated"] is not False or v.shape!=(dimension,) or \
                not np.isfinite(v).all() or abs(np.linalg.norm(v)-1)>1e-4:
            raise ValueError("Invalid cached vector")
        result[names[i]]=r["vector"]
    return result,digest(data[:end])


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("mode",choices=("prepare","join"))
    p.add_argument("old_encoding",type=Path);p.add_argument("old_cache",type=Path)
    p.add_argument("new_encoding",type=Path);p.add_argument("missing_encoding",type=Path)
    p.add_argument("result",type=Path);p.add_argument("--missing-cache",type=Path)
    p.add_argument("--base",action="store_true")
    args=p.parse_args()
    model=BASE if args.base else MODEL
    old,oldsha=prefix(args.old_encoding,args.old_cache,model)
    raw=args.new_encoding.read_bytes();names=strings(raw)
    missing=[s for s in names if s not in old]
    expected=json_bytes(dict(pairs={"windows":{"rows":[dict(source=s,target=s) for s in missing]}}))
    if args.mode=="prepare":
        args.missing_encoding.write_bytes(expected)
        print(f"Reuse {len(names)-len(missing)}/{len(names)} actual vectors; encode {len(missing)}")
        return
    if args.missing_encoding.read_bytes()!=expected:
        raise ValueError("Missing-set binding changed")
    additional={}
    extra_sha=None
    if missing:
        if not args.missing_cache:raise ValueError("Missing cache")
        additional,extra_sha=prefix(args.missing_encoding,args.missing_cache,model,True)
    with args.result.open("w") as f:
        f.write(json_bytes(identity(raw,model)).decode()+"\n")
        for i,s in enumerate(names):
            v=old[s] if s in old else additional[s]
            f.write(json_bytes(dict(index=i,truncated=False,vector=v)).decode()+"\n")
    print(json.dumps(dict(oldCompletePrefixSha256=oldsha,missingVectorSha256=extra_sha,
                          reused=len(names)-len(missing),encoded=len(missing),
                          resultSha256=digest(args.result.read_bytes()))))


if __name__=="__main__":
    main()
