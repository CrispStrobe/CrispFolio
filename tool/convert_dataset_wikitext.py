#!/usr/bin/env python3
"""Convert the nine already licensed Arabic Wikisource raw revisions to text.

Only known navigation templates/categories and link markup are removed. Any
new/unknown wiki constructs hold that text for review; raw bytes stay pinned.
"""
from __future__ import annotations
import argparse
import json
from pathlib import Path
import re
from close_etext_gaps import REPO, read_rows, write_rows, sha

NAV = {'ترويسة', 'رأسية', 'فهرس يسار', 'نثر'}


def clean_wikitext(source):
    seen = []
    def template(m):
        name = m[1].split('|',1)[0].strip()
        seen.append(name)
        if name in NAV:
            return ''
        if name == 'بسملة' and m[1].strip() == name:
            # This source explicitly includes the basmala template; retain the
            # conventional text as a marked rendering of the template.
            return 'بسم الله الرحمن الرحيم'
        raise ValueError(f'Unreviewed template: {name}')
    text = re.sub(r'\{\{([^{}]*)\}\}', template, source)
    # The source Kindi series uses this exact leading navigation line.
    text = re.sub(r'(?m)^\s*<\[\[رسائل الكندي الفلسفية\]\]\s*$', '', text)
    def link(m):
        target, *label = m[1].split('|',1)
        if target.strip().startswith('تصنيف:'):
            return ''
        return label[0] if label else target
    text = re.sub(r'\[\[([^\[\]]+)\]\]',link,text)
    text = re.sub(r'\[https?://[^\s\]]+\s+([^\[\]]+)\]',r'\1',text)
    text = re.sub(r'(?m)^\s*={2,6}\s*(.*?)\s*={2,6}\s*$',r'\n\1\n',text)
    text = re.sub(r"'{2,5}", '', text)
    text = re.sub(r'(?m)^\*\s+', '• ', text)
    if re.search(r'\{\{|\}\}|\[\[|\]\]|\[https?://|<\/?[a-zA-Z]|^\s*<\[',text,re.M):
        raise ValueError('Unreviewed markup remains')
    text = '\n\n'.join(p.strip() for p in re.split(r'\n\s*\n',text) if p.strip())+'\n'
    letters = sum(c.isalpha() for c in text)
    if letters < 500 or letters < .80*sum(c.isalpha() for c in source):
        raise ValueError('Excessive text removal')
    return text, seen


def run(out,publish):
    from huggingface_hub import HfApi, hf_hub_download, CommitOperationAdd
    api=HfApi(); rev=api.dataset_info(REPO).sha
    out.mkdir(parents=True,exist_ok=True)
    def read(revision,path):
        return read_rows(Path(hf_hub_download(REPO,path,repo_type='dataset',revision=revision)))
    variants=read(rev,'catalog/variants.jsonl')
    sources={s['id']:s for s in read(rev,'catalog/sources.jsonl')}
    staged=[]
    for v in variants:
        path=v['path']
        if not(path.endswith('/ar-wikitext.txt') and v.get('source','').startswith('wikisource-ws-ar-')):
            continue
        s=sources.get('/'.join((v['author'],v['work'],v['source'])),{})
        if v.get('licence')!='CC-BY-SA-4.0' or s.get('licence')!='CC-BY-SA-4.0' or not v.get('credit'):
            print('HELD RIGHTS',path,flush=True);continue
        target=path.removesuffix('wikitext.txt')+'reading.txt'
        raw=Path(hf_hub_download(REPO,path,repo_type='dataset',revision=rev)).read_bytes()
        if sha(raw)!=v['sha256'] or len(raw)!=v['bytes']:
            raise ValueError('Changed payload '+path)
        try: text,templates=clean_wikitext(raw.decode('utf-8'))
        except ValueError as err:
            print('HELD MARKUP',path,str(err),flush=True);continue
        data=text.encode('utf-8'); digest=sha(data)
        local=out/(digest+'.txt');local.write_bytes(data)
        nv=dict(v, id=v['id'].rsplit('/',1)[0]+'/ar-reading', variant='ar-reading', path=target,
                bytes=len(data), sha256=digest, quality='Reading text converted from exact Wikisource revision; not independently proofread',
                credit=v['credit']+' CrispFolio transformation: removed reviewed navigation and wiki markup; retained heading text, lists and substantive content.',
                derived_from=path,derived_from_sha256=v['sha256'],conversion_type='wikitext-reading-v1',conversion_verified=True,
                notes=str(v.get('notes',''))+' Reading derivative, not a critical edition; community introduction and headings retained where present. Raw source remains available.')
        staged.append((v,nv,local,templates))
        print('SCREENED READING',target,len(data),digest,flush=True)
    if not publish or not staged:return
    from huggingface_hub.utils import HfHubHTTPError
    for attempt in range(5):
        parent=api.dataset_info(REPO).sha
        variants=read(parent,'catalog/variants.jsonl'); manifests=read(parent,'manifest.jsonl')
        vp={v['path']:v for v in variants}; mp={m['variant']['path']:m for m in manifests if isinstance(m.get('variant'),dict) and m['variant'].get('path')}
        operations=[];added=[]
        for old,new,local,templates in staged:
            existing=vp.get(new['path'])
            if existing:
                if existing['sha256']!=new['sha256']:raise ValueError('Conflicting reading '+new['path'])
                continue
            if api.file_exists(REPO,new['path'],repo_type='dataset',revision=parent):raise ValueError('Uncatalogued payload collision')
            actual=vp.get(old['path'])
            if actual is None or actual['sha256']!=old['sha256'] or actual['licence']!='CC-BY-SA-4.0':raise ValueError('Source changed')
            variants.append(new);manifests.append(dict(mp[old['path']],id=new['id'],variant=new));added.append(dict(variant=new,templates=templates))
            operations.append(CommitOperationAdd(path_in_repo=new['path'],path_or_fileobj=local))
        if not added:return
        for name,rows in [('catalog/variants.jsonl',variants),('manifest.jsonl',manifests)]:
            local=out/Path(name).name;write_rows(local,sorted(rows,key=lambda r:r['id']));operations.append(CommitOperationAdd(path_in_repo=name,path_or_fileobj=local))
        receipt=out/'receipt.json';receipt.write_text(json.dumps(dict(parent=parent,source_revision=rev,added=added),ensure_ascii=False,indent=2))
        operations.append(CommitOperationAdd(path_in_repo='audit/wikitext-readings-'+sha(receipt.read_bytes())+'.json',path_or_fileobj=receipt))
        try: commit=api.create_commit(REPO,repo_type='dataset',parent_commit=parent,operations=operations,commit_message='Convert licensed Arabic Wikisource revisions into readable e-texts')
        except HfHubHTTPError as err:
            if err.response is None or err.response.status_code not in (409,412) or attempt==4:raise
            continue
        for a in added:
            v=a['variant'];data=Path(hf_hub_download(REPO,v['path'],repo_type='dataset',revision=commit.oid)).read_bytes()
            if sha(data)!=v['sha256'] or len(data)!=v['bytes']:raise ValueError('Read-back failed')
        print('PUBLISHED AND VERIFIED',commit.oid,len(added),flush=True);return


if __name__=='__main__':
    ap=argparse.ArgumentParser(description=__doc__);ap.add_argument('--out',type=Path,default=Path('wikitext-report'));ap.add_argument('--publish',action='store_true');args=ap.parse_args();run(args.out,args.publish)
