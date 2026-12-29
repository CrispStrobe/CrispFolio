"""Publish historical translations; a separately requested PDF can be included."""
import hashlib
import json
import os
from pathlib import Path
import tempfile
from urllib.request import Request, urlopen
from mirror_eiw import sha, dump
from mirror_arabic_vocalized import merge, load_jsonl, jsonl, TABLES
from licence_tiers import tier, tier_index

REPO='cstr/crispfolio-sources'
PDF_URL='https://upload.wikimedia.org/wikipedia/commons/8/80/Or._298.pdf'
PDF_SHA='261244e8032ea3ac824618abbc6684e9207229897ee9e0b4d9622412b18f8af8'
PDF_SIZE=434814734
AUTHORS={
 'constitution-of-medina':('early-islamic-documents','Early Islamic documents','Constitution of Medina'),
 'farewell-sermon':('early-islamic-documents','Early Islamic documents','Farewell Sermon'),
 'banat-suad':('kab-ibn-zuhayr','Kaʿb ibn Zuhayr','Bānat Suʿād'),
}
def record(a,author,w,title,s,edition,v,path,lang,fmt,licence,credit,source,size,digest,notes,quality):
    key=f'{a}/{w}/{s}'
    return dict(authors=dict(id=a,name=author,works_path=f'authors/{a}/works'),
        works=dict(id=a+'/'+w,author=a,work=w,title=title,directory=f'authors/{a}/works/{w}'),
        sources=dict(id=key,author=a,work=w,source=s,title=edition,licence=licence,credit=credit,url=source,notes=notes,quality=quality,collection='early-islamic-works'),
        variants=dict(id=key+'/'+v,author=a,work=w,source=s,variant=v,path=path,language=lang,format=fmt,licence=licence,credit=credit,source_url=source,notes=notes,bytes=size,sha256=digest,licence_tier=tier(licence),store_eligible=tier(licence)=='A',commercial_training_candidate=False,split='unassigned',quality=quality))
def digest(path):
    h=hashlib.sha256()
    with Path(path).open('rb') as f:
        for chunk in iter(lambda:f.read(1024*1024),b''): h.update(chunk)
    return h.hexdigest()
def download(url,path):
    with urlopen(Request(url, headers={'User-Agent':'CrispFolio/1.0 scholarly source mirroring (https://github.com/CrispStrobe/CrispFolio)'}),timeout=180) as r, Path(path).open('wb') as f:
        for chunk in iter(lambda:r.read(1024*1024),b''): f.write(chunk)
def prepare(folder,pdf=None):
    records=[]; payloads={}
    for m in json.loads((folder/'receipt.json').read_bytes()):
        w,lang=m['work'],m['language'];a,author,title=AUTHORS[w]; s='eiw-historical-'+m['sha256'][:12]; root=f'authors/{a}/works/{w}/{s}'
        content=(folder/w/lang/'readings.tsv').read_bytes()
        if sha(content)!=m['sha256'] or len(content)!=m['bytes']: raise ValueError('translation changed')
        # A CSV with precisely the same references for generic HF consumers.
        import csv,io
        file=io.StringIO(newline='');writer=csv.writer(file,lineterminator='\n',quoting=csv.QUOTE_ALL)
        for line in content.decode().splitlines(): writer.writerow(line.split('\t',1))
        data=file.getvalue().encode();path=root+'/'+lang+'.csv'
        records.append(record(a,author,w,title,s,m['edition'],lang,path,lang,'csv',m['licence'],m['credit'],m['source'],len(data),sha(data),m['extent']+'; print collation pending; source-provided poem parallel references only','source-etext'))
        payloads[path]=data
        payloads[root+'/readings.tsv']=content
        payloads[root+'/attribution.json']=dump(m)
        payloads[root+'/LICENCE.txt']=(m['credit']+'\n'+m['licence']+'\n').encode()
    payloads['catalog/early-islamic-works/supplement/banat-suad-alignment.json']=(folder/'banat-suad/alignment.json').read_bytes()
    # A facsimile is optional and never fetched by the default e-text job.
    if pdf is None:
        return records,payloads
    if not pdf.exists(): download(PDF_URL,pdf)
    if pdf.stat().st_size!=PDF_SIZE or digest(pdf)!=PDF_SHA:
        raise ValueError('Leiden facsimile differs from independently checked bytes')
    a='abu-ubayd';w='gharib-al-hadith';s='leiden-or-298';root=f'authors/{a}/works/{w}/{s}';path=root+'/ar-facsimile.pdf'
    credit='Leiden University Libraries, Or. 298 (item 2000455), Wikimedia Commons, CC BY 4.0'
    records.append(record(a,'Abū ʿUbayd al-Qāsim ibn Sallām',w,'Ġarīb al-ḥadīṯ',s,'Leiden Or. 298, 252 AH / 866 CE','ar-facsimile',path,'ar','pdf','CC-BY-4.0',credit,'https://commons.wikimedia.org/wiki/File:Or._298.pdf',PDF_SIZE,PDF_SHA,'252 scans; incomplete manuscript; digital facsimile, not a transcription','facsimile'))
    payloads[path]=pdf
    payloads[root+'/LICENCE.txt']=(credit+'\nhttps://creativecommons.org/licenses/by/4.0/\n').encode()
    return records,payloads
def publish(folder,pdf):
    from huggingface_hub import HfApi, CommitOperationAdd, hf_hub_download
    records,payloads=prepare(folder,pdf)
    api=HfApi(token=os.environ['HF_TOKEN'])
    def remote(path,rev):return Path(hf_hub_download(REPO,path,repo_type='dataset',revision=rev,token=os.environ['HF_TOKEN']))
    for attempt in range(5):
        base=api.repo_info(REPO,repo_type='dataset').sha
        files=set(api.list_repo_files(REPO,repo_type='dataset',revision=base))
        tables={t:load_jsonl(remote('catalog/'+t+'.jsonl',base).read_bytes()) for t in TABLES}
        manifest=load_jsonl(remote('manifest.jsonl',base).read_bytes())
        merge(tables,manifest,records)
        index=tier_index(manifest)
        updates={f'catalog/{t}.jsonl':jsonl(tables[t]) for t in TABLES}
        updates['manifest.jsonl']=jsonl(manifest)
        for path,b in {**payloads,f'audit/licence-tiers-{sha(index)[:16]}.jsonl':index}.items():
            if path in files:
                expected=digest(b) if isinstance(b,Path) else sha(b)
                if digest(remote(path,base))!=expected: raise ValueError('payload collision '+path)
            else: updates[path]=b
        try:
            rev=api.create_commit(REPO,repo_type='dataset',parent_commit=base,operations=[CommitOperationAdd(path_in_repo=p,path_or_fileobj=str(b) if isinstance(b,Path) else b) for p,b in updates.items()],commit_message='EIW historical translations'+(' and Leiden Or. 298' if pdf is not None else '')).oid
            break
        except Exception:
            if attempt==4 or api.repo_info(REPO,repo_type='dataset').sha==base: raise
    with tempfile.TemporaryDirectory() as tmp:
        f=Path(tmp)/'verify'
        for path,b in payloads.items():
            download('https://huggingface.co/datasets/'+REPO+'/resolve/'+rev+'/'+path,f)
            if digest(f)!=(digest(b) if isinstance(b,Path) else sha(b)): raise ValueError('public verification failed '+path)
    print(json.dumps({'revision':rev,'paths':[r['variants']['path'] for r in records],'verified_payloads':len(payloads)}))
if __name__=='__main__':
    import argparse
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('folder',type=Path);p.add_argument('pdf',type=Path,nargs='?',help='Optional explicit local facsimile path; omit for e-text only');p.add_argument('--check-only',action='store_true'); a=p.parse_args()
    if a.check_only:
        records,payloads=prepare(a.folder,a.pdf); print(len(records),'verified variant payloads')
    else: publish(a.folder,a.pdf)
