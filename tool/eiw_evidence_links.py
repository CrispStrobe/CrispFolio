"""Generate typed, reviewable source-cited links, never infer attestation."""
import argparse
import gzip
import json
from pathlib import Path
import re
from mirror_eiw import BASE, dump

REF = re.compile(r'\bQ\s*(\d{1,3}):(\d{1,3})(?:[–-](\d{1,3}))?',re.I)
def derive(folder):
    with gzip.open(folder/'evidence.jsonl.gz','rt',encoding='utf-8') as f: rows=[json.loads(l) for l in f]
    with gzip.open(folder/'quran-coverage.json.gz','rt',encoding='utf-8') as f: lengths=json.load(f)['v']
    edges={}
    def add(r,s,a,b,kind):
        if not (1<=s<=114 and 1<=a<=b<=lengths[s-1]): return
        edges[(r['id'],s,a,b)]=dict(source_id=r['id'],title=r['title'],date=r['date'],region=r['region'],source_url=r['source_url'],target=f'{s}:{a}'+(f'-{b}' if b!=a else ''),relation=kind,credit='Early Islamic Works',licence='CC-BY-4.0')
    for r in rows:
        for text in [r['description'],*[l['label'] for l in r['links'] if '/suras/' in l['url']]]:
            for s,a,b in REF.findall(text): add(r,int(s),int(a),int(b or a),'catalogue-cited-parallel')
        if r['id']=='dome-of-the-rock-72ah':
            # Verified from the specific source page (not inferred from a title).
            for s,a,b in [(112,1,4),(4,171,172),(19,33,36),(33,56,56),(3,18,19)]:
                add(r,s,a,b,'source-page-cited-inscription-parallel')
    return list(edges.values())
if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('folder',type=Path);p.add_argument('output',type=Path);a=p.parse_args()
    edges=derive(a.folder); a.output.write_bytes(dump(edges)); print(len(edges),'edges',len({e['source_id'] for e in edges}),'objects')
