"""Conservative title/author candidate matching. Never merges inferred matches."""
import argparse
import collections
import difflib
import gzip
import json
from pathlib import Path
import re
import unicodedata
from mirror_eiw import sha, dump

REVIEWED = {
    'muwatta': ('malik-ibn-anas/muwatta','same work; distinct editions/transmissions'),
    'sira-ibn-hisham': ('ibn-hisham/al-sira-al-nabawiyya','same work; Tashkeela print edition unconfirmed'),
    'kitab-umm': ('al-shafii/al-umm','same work; existing extract'),
}
def norm(s):
    s=unicodedata.normalize('NFKD',s.casefold().translate(str.maketrans({'š':'sh','ǧ':'j','ḫ':'kh','ġ':'gh','ṯ':'th','ḏ':'dh','ʿ':'','ʾ':'','’':'','‘':''})))
    s=''.join(c for c in s if not unicodedata.combining(c))
    return re.sub(r'[^a-z0-9\u0621-\u064a]+','',s.translate(str.maketrans({'š':'s','ǧ':'g','ḫ':'h'})))

def read(path):
    if path.suffix=='.gz':
        with gzip.open(path,'rt',encoding='utf-8') as f: return [json.loads(l) for l in f]
    return [json.loads(l) for l in path.read_text().splitlines() if l.strip()]
def reconcile(eiw,hf):
    authors=read(eiw/'author.jsonl.gz');works=read(eiw/'work.jsonl.gz')
    local_a=read(hf/'authors.jsonl');local_w=read(hf/'works.jsonl')
    by_id={x['id']:x for x in local_a};by_name=collections.defaultdict(set)
    for x in local_a: by_name[norm(x['name'])].add(x['id'])
    links={}
    for x in authors:
        ids=by_name[norm(x['title'])]
        if x['id'] in by_id: ids=ids|{x['id']}
        if not ids:
            # Candidate only: names vary strongly across systems. Require a
            # long, very close string; multiple candidates stay visible.
            k=norm(x['title'])
            if len(k)>=10:
                scored=[(difflib.SequenceMatcher(None,k,n,autojunk=False).ratio(),a)
                        for n,aa in by_name.items() if abs(len(k)-len(n))<=max(3,len(k)//5)
                        for a in aa]
                if scored:
                    best=max(score for score,_ in scored)
                    if best>=0.88: ids={a for score,a in scored if score>=best-0.02 and score>=0.88}
        if ids: links[x['id']]=sorted(ids)
    work_index=collections.defaultdict(list)
    for x in local_w: work_index[x['author']].append(x)
    wids={x['id'] for x in local_w};out=[]
    for w in works:
        ident=w['id']; candidate=set()
        for a in links.get(w['author_id'],[]):
            for x in work_index[a]:
                left,right=norm(x['title']),norm(w['title'])
                if x['work']==ident or left==right or (len(left)>=12 and len(right)>=12 and difflib.SequenceMatcher(None,left,right,autojunk=False).ratio()>=0.92): candidate.add(x['id'])
        if ident in REVIEWED and REVIEWED[ident][0] in wids:
            target,note=REVIEWED[ident];out.append(dict(eiw=ident,candidates=[target],status='reviewed-same-work',note=note))
        elif candidate:
            out.append(dict(eiw=ident,candidates=sorted(candidate),status='candidate' if len(candidate)==1 else 'ambiguous'))
        else:
            out.append(dict(eiw=ident,candidates=[],status='unresolved'))
    return dict(author_candidates=links,work_matches=out,counts=dict(collections.Counter(x['status'] for x in out)),catalogue_sha256={p:sha((hf/p).read_bytes()) for p in ['authors.jsonl','works.jsonl']})
if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('eiw',type=Path);p.add_argument('hf',type=Path);p.add_argument('output',type=Path); a=p.parse_args()
    result=reconcile(a.eiw,a.hf); a.output.write_bytes(dump(result)); print(result['counts'], 'author candidates',len(result['author_candidates']))
