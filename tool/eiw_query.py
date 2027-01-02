"""Query a local EIW snapshot: catalogue, chronology, passage witnesses and review links."""
import argparse
import gzip
import json
from pathlib import Path
from mirror_eiw import coverage

KINDS=('author','work','quran-manuscript','work-manuscript','evidence')

def read(folder,name):
    return json.loads(gzip.decompress((folder/name).read_bytes()))

def query(folder, text='', kind=None, region=None, author=None, attestation=None):
    for k in KINDS if kind is None else (kind,):
        with gzip.open(folder/(k+'.jsonl.gz'),'rt',encoding='utf-8') as f:
            for line in f:
                r=json.loads(line)
                if text.casefold() not in line.casefold(): continue
                if region and region.casefold() not in r.get('region','').casefold(): continue
                if author and r.get('author_id')!=author: continue
                if attestation and r.get('attestation')!=attestation: continue
                yield r

def verse(cov,ref):
    s,a=map(int,ref.replace('.',':').split(':'))
    if not 1<=s<=114 or not 1<=a<=cov['v'][s-1]: raise ValueError('invalid verse')
    return sum(cov['v'][:s-1])+a-1

def witnesses(cov,ref,**filters):
    i=verse(cov,ref);_,selected=coverage(cov,**filters)
    return sorted((m for m in selected if any(a<=i<=b for a,b in m['r'])),
                  key=lambda m:(m['early' if filters.get('earliest') else 'late'],m['late'],m['id']))

def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('folder',type=Path);p.add_argument('--search',default='');p.add_argument('--kind',choices=KINDS);p.add_argument('--region');p.add_argument('--author');p.add_argument('--attestation');p.add_argument('--verse');p.add_argument('--coverage',action='store_true');p.add_argument('--year',type=int);p.add_argument('--earliest',action='store_true');p.add_argument('--script');p.add_argument('--material');p.add_argument('--relationships',action='store_true')
    a=p.parse_args()
    if a.relationships:
        result=json.loads((a.folder/'relationships.json').read_bytes())
    elif a.verse or a.coverage:
        cov=read(a.folder,'quran-coverage.json.gz'); filters=dict(year=a.year,earliest=a.earliest,script=a.script,material=a.material,region=a.region)
        if a.verse:
            result=witnesses(cov,a.verse,**filters)
        else:
            c,m=coverage(cov,**filters);off=0;rows=[]
            for n,l in enumerate(cov['v'],1):
                group=c[off:off+l];off+=l
                rows.append(dict(sura=n,verses=l,attested=sum(x>0 for x in group),min=min(group),max=max(group)))
            result=dict(witnesses=len(m),surahs=rows)
    else:
        result=list(query(a.folder,a.search,a.kind,a.region,a.author,a.attestation))
    print(json.dumps(result,ensure_ascii=False,indent=2))
if __name__=='__main__': main()
