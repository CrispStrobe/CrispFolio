"""Publish checked EIW metadata and separately licensed original OpenITI files."""
import argparse
import json
import os
from pathlib import Path
from mirror_eiw import EDITIONS, OPENITI_REV, BASE, dump, sha, fetch, edition_url, build
from mirror_arabic_vocalized import merge, load_jsonl, jsonl, TABLES
from licence_tiers import tier_index

REPO='cstr/crispfolio-sources'
LICENCE='CC-BY-NC-SA-4.0'
CREDIT='OpenITI: L. Nigst, M. Romanov, S. B. Savant and M. Seydi'
TITLE={
    'al-asl':('Muḥammad ibn al-Ḥasan al-Šaybānī','Kitāb al-Aṣl'),
    'al-umm':('Muḥammad ibn Idrīs al-Šāfiʿī','al-Umm'),
    'gharib-al-hadith':('Abū ʿUbayd al-Qāsim ibn Sallām','Ġarīb al-ḥadīṯ'),
    'al-radd-ala-al-nasara':('al-Qāsim al-Rassī','al-Radd ʿalā l-Naṣārā')}
def editions(cache):
    payloads={};records=[]
    for a,w,name,edition,size,digest in EDITIONS:
        local=cache/name
        raw=local.read_bytes() if local.exists() else fetch(edition_url(name))
        body=raw.decode('utf-8-sig')
        if len(raw)!=size or sha(raw)!=digest or not body.startswith('######OpenITI#') or body.count('#META#Header#End#')!=1:
            raise ValueError('edition changed '+name)
        source='eiw-openiti-'+digest[:12];key=f'{a}/{w}/{source}'
        root=f'authors/{a}/works/{w}/{source}'
        path=root+'/original.txt'
        author,title=TITLE[w]
        notes='Original OpenITI mARkdown with structural/page markers; cleaned primary release; exact print collation not independently verified. Tier B only.'
        v=dict(id=key+'/ar-original', author=a, work=w, source=source, variant='ar-original',path=path,format='txt',language='ar',licence=LICENCE,credit=CREDIT,source_revision=OPENITI_REV,source_sha256=digest,source_url=edition_url(name),notes=notes,bytes=size,sha256=digest,licence_tier='B',store_eligible=False,commercial_training_candidate=False,split='unassigned',quality='source-etext')
        records.append(dict(authors=dict(id=a,name=author,works_path=f'authors/{a}/works'),works=dict(id=a+'/'+w,author=a,work=w,title=title,directory=f'authors/{a}/works/{w}'),sources=dict(id=key,author=a,work=w,source=source,title=edition,licence=LICENCE,credit=CREDIT,url=edition_url(name),notes=notes,quality='source-etext',collection='early-islamic-works'),variants=v))
        payloads[path]=raw
        payloads[root+'/attribution.json']=dump(dict(credit=CREDIT,licence=LICENCE,source=edition_url(name),revision=OPENITI_REV,edition=edition,rights='https://openiti.org/documentation/',notes=notes))
        payloads[root+'/LICENCE.txt']=(CREDIT+'\nhttps://creativecommons.org/licenses/by-nc-sa/4.0/\n').encode()
    return payloads,records

def publish(cache,metadata,supplement=None,reviewed_editions=None):
    from huggingface_hub import HfApi, CommitOperationAdd, hf_hub_download
    api=HfApi(token=os.environ['HF_TOKEN'])
    raw, records=editions(cache)
    if supplement is not None:
        from publish_eiw_supplement import prepare
        extra_records, extra_payloads = prepare(supplement)
        records.extend(extra_records); raw.update(extra_payloads)
    if reviewed_editions is not None:
        from eiw_reviewed_editions import prepare_reviewed
        extra_records, extra_payloads = prepare_reviewed(reviewed_editions, cache)
        records.extend(extra_records); raw.update(extra_payloads)
    receipt=(metadata/'receipt.json').read_bytes()
    doc=json.loads(receipt); prefix='catalog/early-islamic-works/'+sha(receipt)[:16]+'/'
    for p,info in doc['files'].items():
        b=(metadata/p).read_bytes()
        if sha(b)!=info['sha256'] or len(b)!=info['bytes']: raise ValueError('catalogue hash mismatch')
        raw[prefix+p]=b
    raw[prefix+'receipt.json']=receipt
    def remote(path,revision):
        return Path(hf_hub_download(REPO,path,repo_type='dataset',revision=revision,token=os.environ['HF_TOKEN'])).read_bytes()
    for attempt in range(5):
        base=api.repo_info(REPO,repo_type='dataset').sha
        files=set(api.list_repo_files(REPO,repo_type='dataset',revision=base))
        tables={t:load_jsonl(remote('catalog/'+t+'.jsonl',base)) for t in TABLES}
        manifest=load_jsonl(remote('manifest.jsonl',base))
        merge(tables,manifest,records)
        index=tier_index(manifest)
        updates={f'catalog/{t}.jsonl':jsonl(tables[t]) for t in TABLES}
        updates['manifest.jsonl']=jsonl(manifest)
        immutable={**raw, f'audit/licence-tiers-{sha(index)[:16]}.jsonl':index}
        for path,b in immutable.items():
            if path in files:
                if remote(path,base)!=b: raise ValueError('payload collision '+path)
            else: updates[path]=b
        updates={p:b for p,b in updates.items() if p not in files or remote(p,base)!=b}
        try:
            rev=api.create_commit(REPO,repo_type='dataset',parent_commit=base,operations=[CommitOperationAdd(path_in_repo=p,path_or_fileobj=b) for p,b in updates.items()],commit_message='EIW CC BY catalogue and reviewed e-text witnesses').oid if updates else base
            break
        except Exception:
            if attempt==4 or api.repo_info(REPO,repo_type='dataset').sha==base: raise
    for p,b in raw.items():
        # No token on the verification downloads: these must be public.
        public=fetch('https://huggingface.co/datasets/'+REPO+'/resolve/'+rev+'/'+p)
        if sha(public)!=sha(b): raise ValueError('remote digest mismatch '+p)
    print(json.dumps({'revision':rev,'catalogue':prefix,'metadata_counts':doc['counts'],'editions':[r['variants']['path'] for r in records],'verified_payloads':len(raw)}),flush=True)

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('--cache',type=Path,required=True);p.add_argument('--metadata',type=Path,required=True);p.add_argument('--check-only',action='store_true'); p.add_argument('--supplement',type=Path); p.add_argument('--reviewed-editions',type=Path); a=p.parse_args()
    if a.check_only:
        raw,records=editions(a.cache);print('verified editions',len(records),'bytes',sum(len(v) for v in raw.values()))
    else: publish(a.cache,a.metadata,a.supplement,a.reviewed_editions)
