"""CPU tile parity on encoded windows. Times include graph construction."""
import ctypes as ct
import json
from pathlib import Path
import sys
import time
import numpy as np
from benchmark_parallel_robustness import read_inputs

d = Path(sys.argv[1])
_, v, _ = read_inputs(d, d/"vectors.jsonl")
fn = ct.CDLL(str(Path(sys.argv[2]).resolve())).balanced_maxsim
fn.restype = ct.c_double
fn.argtypes = [np.ctypeslib.ndpointer(np.float32, flags="C_CONTIGUOUS")]*2 + [ct.c_int]*4
results = []
for n, m in ((7, 11), (113, 118), (512, 571)):
    x, y = [np.ascontiguousarray(v[np.arange(count) % len(v)], dtype=np.float32)
            for count, v in ((n, v), (m, v[::-1]))]
    def reference():
        s = x @ y.T
        return float((s.max(0).mean()+s.max(1).mean())/2)
    ref = reference()
    for tile in (0, 32, 128, 256):
        samples = []
        for _ in range(7):
            start = time.perf_counter()
            score = fn(x, y, n, m, x.shape[1], tile) if tile else reference()
            samples.append(1000*(time.perf_counter()-start))
        if abs(score-ref) > 1e-5:
            raise ValueError((n, m, tile, ref, score))
        results.append(dict(n=n, m=m, tile=tile, error=abs(score-ref), ms=np.median(samples)))
print(json.dumps(results, indent=2))
