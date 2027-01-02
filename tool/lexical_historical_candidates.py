"""Opt-in candidate export from the qualified Arabic–Latin lexical policy.

Input is one local ordered pair of passage arrays with explicit author
families, opaque unique IDs and text. No reference alignment is accepted.
The output is NOT a reader link manifest: baseline and additions remain
separate review candidates. The experiment warrants no universal guarantee.
"""
import argparse
import json
from pathlib import Path
import re
import numpy as np

from benchmark_tatoeba_retrieval import MODEL,digest,json_bytes
from benchmark_short_boundary_consensus import load_vectors
from benchmark_lexical_historical import ROOT,load,lexical_training_rows,train_lexicon
from prepare_paired_historical_panels import windows
from prepare_boundary_bridge_panels import normalize_arabic
from semantic_lexical_corroboration import tokens,evidence,candidate_features,predict,expanded_grid

DEVELOPMENT_SHA='47afbaa096b1d8bdc90fa5a3e4b63077d9253cbbc21d57729c928529c80dc02d'
CONFIRMATION_SHA='58c69ec3aefc5d0dc869bffe27098386dad206cfa1b0e09bb34e5b1c29f742fc'
DEV='lexical-historical-expanded-development.json';CONFIRM='lexical-historical-confirmation.json'


def qualified_policy(root=ROOT):
    d=(root/DEV).read_bytes();c=(root/CONFIRM).read_bytes()
    if digest(d)!=DEVELOPMENT_SHA or digest(c)!=CONFIRMATION_SHA:raise ValueError('Frozen qualification receipt mismatch')
    dev=json.loads(d);conf=json.loads(c);policy=dev['selected']
    if (policy not in expanded_grid() or policy!=conf['selected'] or conf['developmentReceiptSha256']!=DEVELOPMENT_SHA
            or not dev['result']['exactSafe'] or not conf['qualified'] or not conf['result']['exactSafe']
            or conf['result']['exactDelta']['addedCorrect']<=0):raise ValueError('No qualified policy')
    return policy,dev


def prepare_input(data):
    if set(data)!={'sourceAuthor','targetAuthor','source','target'}:raise ValueError('Expected author families and two passage arrays; no reference labels')
    # Use known training-family keys (e.g. avic, aristotle) where applicable;
    # an explicit new author key is allowed, but do not use anonymous aliases
    # to circumvent exclusion. The caller supplies authoritative authorship.
    excluded=[]
    for k in ('sourceAuthor','targetAuthor'):
        name=data[k]
        if not isinstance(name,str) or not re.fullmatch(r'[a-z][a-z0-9-]{0,80}',name) or name in ('unknown','anonymous','unspecified'):
            raise ValueError('Specify an actual author family key')
        excluded.append(name)
    rows={};strings={}
    for label,lang in [('source','ar'),('target','la')]:
        side=data[label]
        if not isinstance(side,list) or not 2<=len(side)<=64:raise ValueError('Expected 2–64 passages per side')
        seen=set();rows[label]=[]
        for row in side:
            if set(row)!={'id','text'} or not isinstance(row['id'],str) or not row['id'] or row['id'] in seen or len(row['id'])>256:
                raise ValueError('Invalid or duplicate opaque passage ID')
            text=row['text'];seen.add(row['id'])
            if not isinstance(text,str) or not text.strip() or len(text)>200000:raise ValueError('Invalid local passage text')
            raw=windows(text,lang)
            norm=[' '.join(normalize_arabic(t) or t for t in s.split()) if lang=='ar' else s for s in raw]
            for s in raw+norm:strings.setdefault(s,None)
            rows[label].append(dict(id=row['id'],terms=tokens(text,lang),raw=raw,norm=norm))
    manifest=json_bytes({'pairs':{'windows':{'rows':[{'source':w,'target':w} for w in strings]}}})
    return rows,list(strings),manifest,tuple(sorted(set(excluded)))


def candidates(rows,values,lexicon,policy):
    a,b=rows['source'],rows['target']
    features=candidate_features(*([np.stack([values[w] for w in row[v]]) for row in side] for v in ('raw','norm') for side in (a,b)))
    lex=evidence([r['terms'] for r in a],[r['terms'] for r in b],lexicon)
    base=features[0];out=predict(*features,lex,policy)
    if not base<=out:raise AssertionError('Qualified policy changed baseline')
    def edge(i,j):return {'sourceId':a[i]['id'],'targetId':b[j]['id']}
    return dict(baseline=[edge(i,j) for i,j in sorted(base)],additions=[{**edge(i,j),
        'lexicalMatches':int(lex.count[i,j]),'exclusiveLexicalMatches':int(lex.exclusive[i,j]),
        'lexicalScore':float(lex.score[i,j])} for i,j in sorted(out-base)])


def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('stage',choices=['prepare','apply']);p.add_argument('pair',type=Path);p.add_argument('manifest',type=Path)
    p.add_argument('--vectors',type=Path);p.add_argument('--dev',type=Path);p.add_argument('--prior-training',type=Path)
    a=p.parse_args();raw=a.pair.read_bytes();data=json.loads(raw);rows,strings,manifest,excluded=prepare_input(data)
    if a.stage=='prepare':
        if a.vectors or a.dev or a.prior_training:p.error('Prepare only needs local pair and output manifest')
        a.manifest.write_bytes(manifest);return
    if not a.vectors or not a.dev or not a.prior_training:p.error('Apply needs validated vectors and both local training caches')
    if a.manifest.read_bytes()!=manifest:raise ValueError('Manifest differs from exact current passage input')
    values,vector_sha=load_vectors(a.vectors,manifest,strings)
    policy,dev=qualified_policy();training,_,_,audit=load('dev',a.dev)
    if any(dev['devAudit'].get(k)!=v for k,v in audit.items()):raise ValueError('Development source audit mismatch')
    prior=a.prior_training.read_bytes();prior_audit=(ROOT/'lexical-historical-prior-training-audit.json').read_bytes()
    if digest(prior)!=dev['priorTrainingUnitsSha256'] or digest(prior_audit)!=dev['priorTrainingAuditSha256']:
        raise ValueError('Prior training source audit mismatch')
    lex=train_lexicon(lexical_training_rows(training,json.loads(prior)),excluded,True)
    result=candidates(rows,values,lex,policy)
    print(json_bytes(dict(format='crispfolio-lexical-review-candidates-v1',readerPromotion=False,
        qualifiedConfirmationSha256=CONFIRMATION_SHA,policy=policy,modelSha256=MODEL,inputSha256=digest(raw),
        manifestSha256=digest(manifest),vectorSha256=vector_sha,excludedAuthorFamilies=list(excluded),
        trainWorks=list(lex.train_works),trainUnits=lex.train_units,lexiconSha256=digest(json_bytes(lex.pairs)),**result)).decode())

if __name__=='__main__':main()
