"""Checked native E5-base diagnostic cache using the pinned CrispEmbed checkout."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import time
import numpy as np
from benchmark_parallel_robustness import BASE

CE='49f6ad9b020ece0f0707a998a0eb12a7a0c3dd2e'
GGML='1954f130d2ba20a40cd026b321edb61603b67906'


def digest(raw):return hashlib.sha256(raw).hexdigest()


def encode(encoder, model, directory, checkout):
    for path,sha in ((checkout,CE),(checkout/'ggml',GGML)):
        if subprocess.check_output(['git','-C',str(path),'rev-parse','HEAD'],text=True).strip()!=sha:
            raise ValueError('Unverified native source revision')
        if subprocess.check_output(['git','-C',str(path),'diff','--name-only','HEAD'],text=True).strip():
            raise ValueError('Modified native source')
    if digest(model.read_bytes())!=BASE:raise ValueError('Wrong base model')
    raw=(directory/'encoding.json').read_bytes()
    rows=json.loads(raw)['pairs']['windows']['rows']
    if any(r['source']!=r['target'] for r in rows):
        raise ValueError('Native cache requires self-paired window inventory')
    texts=[r['source'] for r in rows]
    if len(set(texts))!=len(texts) or any('\n' in t or '\r' in t for t in texts):
        raise ValueError('Expected unique single-line source windows')
    env=dict(os.environ,CRISPEMBED_DEBUG_TOKENS='1')
    start=time.perf_counter()
    r=subprocess.run([str(encoder.resolve()),str(model.resolve()),'query: '],input=('\n'.join(texts)+'\n').encode(),
                     stdout=subprocess.PIPE,stderr=subprocess.PIPE,env=env,check=True)
    # Pinned runtime emits one pre/post token dump per input. Disallow the
    # truncation ceiling and ensure all inputs were counted. Retain lengths
    # only, never token IDs or source text.
    counts=[int(n) for n in re.findall(rb'token_ids \(n=(\d+)\)',r.stderr)]
    if len(counts)!=2*len(texts) or any(a!=b for a,b in zip(counts[::2],counts[1::2])) or not counts or max(counts)>=256:
        raise ValueError('Missing or truncated native token audit')
    v=np.frombuffer(r.stdout,np.float32)
    if v.size!=len(texts)*768 or not np.isfinite(v).all() or np.max(abs(np.linalg.norm(v.reshape(-1,768),axis=1)-1))>.001:
        raise ValueError('Incomplete or unnormalized native output')
    audit=dict(model=BASE,input=digest(raw),vectors=digest(r.stdout),seconds=time.perf_counter()-start,
               encoderRevision=CE,ggmlRevision=GGML,encoderSha256=digest(encoder.read_bytes()),
               modelRevision='da4250447f282af221d862c22984cfdcab15c637',modelRepository='cstr/multilingual-e5-base-GGUF',
               modelLicence='MIT',prompt='query: ',count=len(texts),maxTokens=max(counts),truncated=0,
               dimensions=768,tokenCountsSha256=digest(json.dumps(counts[::2],separators=(',',':')).encode()))
    (directory/'base.bin').write_bytes(r.stdout)
    (directory/'base-audit.json').write_text(json.dumps(audit,sort_keys=True))
    print(directory.name,len(texts),round(audit['seconds'],2),'seconds; max tokens',max(counts),flush=True)


def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('encoder',type=Path);p.add_argument('model',type=Path)
    p.add_argument('checkout',type=Path);p.add_argument('directories',type=Path,nargs='+');a=p.parse_args()
    for d in a.directories:encode(a.encoder,a.model,d,a.checkout)


if __name__=='__main__':main()
