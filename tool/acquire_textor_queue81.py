"""Reacquire only reviewed exact exports, with bounded load and hash gating."""
import argparse
import concurrent.futures
import json
from pathlib import Path
import subprocess
import threading
import time
from mirror_textor import inspect, sha

HERE=Path(__file__).parent

def acquire(cache, batch="queue81"):
    cache.mkdir(parents=True,exist_ok=True)
    records=json.loads((HERE/f'medieval_textor_{batch}_audit.json').read_text())['editions']
    approved=[e for e in records if e['decision']=='publish-tier-b']
    stop=threading.Event()
    def one(e):
        path=cache/(e['id']+'.xml')
        if not path.exists():
            if stop.is_set(): return False
            temporary=path.with_suffix('.download')
            try:
                subprocess.run(['curl','-fsSL','--max-time','60','--retry','1','--retry-delay','3',e['source_url'],'-o',str(temporary)],check=True)
                raw=temporary.read_bytes()
                if sha(raw)!=e['source_sha256'] or len(raw)!=e['source_bytes']:
                    raise ValueError('Exact reviewed export changed: '+e['id'])
                temporary.replace(path)
            except Exception:
                stop.set()
                raise
            finally:
                temporary.unlink(missing_ok=True)
            time.sleep(2)
        raw=path.read_bytes()
        meta=inspect(e['id'],raw)
        if any(e[k]!=v for k,v in meta.items()):
            stop.set()
            raise ValueError('Reviewed metadata changed: '+e['id'])
        print('Verified exact export:',e['id'],flush=True)
        return True
    with concurrent.futures.ThreadPoolExecutor(max_workers=2) as pool:
        if not all(pool.map(one,approved)):
            raise ValueError('Acquisition stopped without complete exact batch')

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--cache',type=Path,required=True)
    p.add_argument('--batch',choices=('queue81','queue137'),default='queue81')
    args=p.parse_args()
    acquire(args.cache,args.batch)
