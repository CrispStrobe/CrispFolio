"""Compare exact tiled CSLS to dense retrieval on real cached embeddings and a scale fixture."""
import argparse
import json
import time
from pathlib import Path
import numpy as np
from benchmark_tatoeba_retrieval import load, csls, mutual, scenarios
from streaming_csls import streaming_reciprocal_csls


def compare(a,b,tile):
    start=time.perf_counter();dense=mutual(csls(a@b.T));dense_s=time.perf_counter()-start
    start=time.perf_counter();stream=streaming_reciprocal_csls(a,b,tile=tile);stream_s=time.perf_counter()-start
    if stream!=dense:
        raise ValueError("Streaming and dense reciprocal paths disagree")
    return {"sourceUnits":len(a),"targetUnits":len(b),"dimension":a.shape[1],"tile":tile,
            "equalEdges":len(dense),"edgeSetsIdentical":True,"denseMatrixBytes":len(a)*len(b)*8,
            "maximumSingleScoreTileBytes":min(tile,len(a))*min(tile,len(b))*8,
            "denseSeconds":round(dense_s,6),"streamingSeconds":round(stream_s,6)}


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("qualification_input")
    p.add_argument("qualification_vectors")
    p.add_argument("--dart-matrices", type=Path, help="Local numerical matrices for Dart verification; do not publish")
    args=p.parse_args()
    pairs,audit=load("qualification",args.qualification_input,args.qualification_vectors,embeddings=True)
    results={}
    matrices={}
    for lang,(a,b) in pairs.items():
        for name,ii,jj in scenarios(len(a)):
            results[f"{lang}/{name}"]=[compare(a[ii],b[jj],tile) for tile in (7,32,128)]
            if args.dart_matrices:
                matrices[f"{lang}/{name}"]=(a@b.T)[np.ix_(ii,jj)].tolist()
    if args.dart_matrices:
        args.dart_matrices.write_text(json.dumps(matrices))
    rng=np.random.default_rng(20261229)
    a,b=rng.normal(size=(2048,384)),rng.normal(size=(3072,384))
    a/=np.linalg.norm(a,axis=1)[:,None];b/=np.linalg.norm(b,axis=1)[:,None]
    scale=compare(a,b,128)
    print(json.dumps({"modelVectorSha256":audit["vectorSha256"],"realScenarios":results,
                      "syntheticScale":scale,"syntheticSeed":20261229,
                      "note":"Exact edge equivalence for tested matrices; exhaustive tiled algorithm remains quadratic; tile bytes not peak memory or mobile latency."},indent=2))


if __name__=="__main__":
    main()
