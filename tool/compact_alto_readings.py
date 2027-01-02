#!/usr/bin/env python3
"""Create compact, text-equivalent ALTO readers from oversized licensed BLB OCR.

The original remains the authoritative source of per-word geometry. Preserve
page and region structure, line coordinates, exact importer text, and mean
word confidence. Never claim correction or recalculate OCR.
"""
from __future__ import annotations
import argparse
import hashlib
import json
import time
from pathlib import Path
from lxml import etree as ET
from build_dataset_index import dataset_parser, generic_reader_hold, reviewed_openiti

REPO = 'cstr/crispfolio-sources'
LIMIT = 50_000_000
TOKEN_TAGS = {'String', 'SP', 'HYP'}
MAX_COMMIT_ATTEMPTS = 10


def commit_retry_delay(attempt):
    """Let concurrent corpus writers finish; bounded exponential backoff."""
    return min(180, 15 * (2 ** attempt))


def lname(node):
    return ET.QName(node).localname if isinstance(node.tag, str) else ''


def line_text(line):
    spaced = any(lname(c) == 'SP' for c in line)
    parts, confs = [], []
    for c in line:
        k = lname(c)
        if k == 'String':
            if not spaced and any(parts):
                parts.append(' ')
            parts.append(c.get('CONTENT', ''))
            try:
                wc = float(c.get('WC', ''))
                if 0 <= wc <= 1:
                    confs.append(wc)
            except ValueError:
                pass
        elif k == 'SP':
            parts.append(' ')
        elif k == 'HYP':
            parts.append(c.get('CONTENT', '-'))
    return ''.join(parts).strip(), sum(confs) / len(confs) if confs else None


def update_digest(digest, record):
    digest.update(json.dumps(record, ensure_ascii=False, separators=(',', ':')).encode())
    digest.update(b'\n')


def page_signature(page, digest, counts):
    counts['pages'] += 1
    update_digest(digest, ['page', sorted(page.attrib.items())])
    for block in (e for e in page.iter() if lname(e) == 'TextBlock'):
        counts['blocks'] += 1
        update_digest(digest, ['block', sorted(block.attrib.items()),
                               [lname(p) for p in block.iterancestors() if lname(p) in {'TopMargin','BottomMargin','LeftMargin','RightMargin'}]])
        for line in (e for e in block if lname(e) == 'TextLine'):
            counts['lines'] += 1
            text, confidence = line_text(line)
            counts['characters'] += len(text)
            shapes = [sorted(p.attrib.items()) for e in line if lname(e) == 'Shape'
                      for p in e if lname(p) == 'Polygon']
            update_digest(digest, ['line', sorted(line.attrib.items()), text, confidence, shapes])


def compact(input_path, output_path):
    before = hashlib.sha256(); after = hashlib.sha256()
    base_counts = dict(pages=0, blocks=0, lines=0, characters=0)
    counts = dict(base_counts); checked = dict(base_counts)
    with open(input_path, 'rb') as stream:
        parser = ET.iterparse(stream, events=('start', 'end'),
                              resolve_entities=False, no_network=True, load_dtd=False, huge_tree=True)
        event, root = next(parser)
        if event != 'start' or lname(root) != 'alto' or root.getroottree().docinfo.doctype:
            raise ValueError('Not a safe ALTO root')
        namespace = ET.QName(root).namespace
        def tag(local): return f'{{{namespace}}}{local}' if namespace else local
        layout_open = False
        with ET.xmlfile(str(output_path), encoding='utf-8') as writer:
            writer.write_declaration()
            with writer.element(root.tag, attrib=dict(root.attrib), nsmap=root.nsmap):
                layout = None
                for event, elem in parser:
                    name = lname(elem)
                    if event == 'start' and name == 'Layout' and elem.getparent() is root:
                        if layout_open or layout is not None:
                            raise ValueError('Unexpected repeated Layout')
                        layout = writer.element(elem.tag, attrib=dict(elem.attrib))
                        layout.__enter__(); layout_open = True
                    elif event == 'end' and name == 'Page' and layout_open:
                        page_signature(elem, before, counts)
                        for block in (e for e in elem.iter() if lname(e) == 'TextBlock'):
                            for line in (e for e in block if lname(e) == 'TextLine'):
                                text, conf = line_text(line)
                                for token in list(line):
                                    if lname(token) in TOKEN_TAGS: line.remove(token)
                                if text or conf is not None:
                                    attrs = {'CONTENT': text}
                                    if conf is not None: attrs['WC'] = repr(conf)
                                    line.append(ET.Element(tag('String'), attrib=attrs))
                        page_signature(elem, after, checked)
                        writer.write(elem, with_tail=False)
                        parent = elem.getparent()
                        elem.clear()
                        while elem.getprevious() is not None:
                            del parent[0]
                    elif event == 'end' and name == 'Layout' and elem.getparent() is root:
                        if not layout_open: raise ValueError('Missing Layout')
                        layout.__exit__(None, None, None); layout_open = False
                        elem.clear()
                    elif event == 'end' and elem.getparent() is root and name != 'Layout':
                        if layout_open: raise ValueError('Unexpected top level ALTO element')
                        writer.write(elem, with_tail=False); elem.clear()
                if layout_open: raise ValueError('Unclosed Layout')
    if counts != checked or before.digest() != after.digest() or min(counts.values()) <= 0:
        raise ValueError('Page/line text or layout signature mismatch or empty text')
    # Independently parse output and confirm page signatures persisted to disk.
    persisted = hashlib.sha256(); persisted_counts = dict(base_counts)
    for _, page in ET.iterparse(str(output_path), events=('end',),
                                 tag=tag('Page'), resolve_entities=False, no_network=True, load_dtd=False):
        page_signature(page, persisted, persisted_counts)
        parent = page.getparent(); page.clear()
        while page.getprevious() is not None: del parent[0]
    if persisted_counts != counts or persisted.digest() != before.digest():
        raise ValueError('Serialized output failed exact reading-signature round trip')
    return dict(counts, reading_sha256=before.hexdigest())


def file_sha(path):
    digest = hashlib.sha256()
    with open(path, 'rb') as stream:
        for chunk in iter(lambda: stream.read(1024*1024), b''): digest.update(chunk)
    return digest.hexdigest()


def rows(path): return [json.loads(line) for line in Path(path).read_bytes().splitlines() if line.strip()]


def write_rows(path, data):
    with open(path, 'w', encoding='utf-8') as stream:
        for row in data: stream.write(json.dumps(row, ensure_ascii=False, separators=(',', ':'))+'\n')


def run(out, publish, limit):
    from huggingface_hub import HfApi, hf_hub_download, CommitOperationAdd
    from huggingface_hub.utils import HfHubHTTPError
    api = HfApi(); rev = api.dataset_info(REPO).sha
    out.mkdir(parents=True, exist_ok=True)
    def read(revision, path): return rows(hf_hub_download(REPO,path,repo_type='dataset',revision=revision))
    variants=read(rev,'catalog/variants.jsonl'); sources=read(rev,'catalog/sources.jsonl')
    names={a['id']:a.get('name') for a in read(rev,'catalog/authors.jsonl')}
    works={w['id']:w for w in read(rev,'catalog/works.jsonl')}
    sm={s['id']:s for s in sources}; vp={v['path']:v for v in variants}; reviewed=reviewed_openiti()
    staged=[]; held=[]; candidates=[]
    for v in variants:
        if dataset_parser(v)!='alto' or v.get('bytes',0)<=LIMIT or v.get('licence')!='public_domain': continue
        target=v['path'].removesuffix('-alto.xml')+'-lines-alto.xml'
        if target in vp: continue
        if generic_reader_hold(v,names,works,sm,vp,reviewed)[0]!='oversized-text': continue
        candidates.append((v,target))
    for v,target in sorted(candidates,key=lambda x:x[0]['bytes'])[:limit]:
        try:
            original=Path(hf_hub_download(REPO,v['path'],repo_type='dataset',revision=rev))
            if original.stat().st_size!=v['bytes'] or file_sha(original)!=v['sha256']: raise ValueError('Original bytes changed')
            digest=hashlib.sha256(target.encode()).hexdigest()
            local=out/(digest+'.xml')
            coverage=compact(original,local)
            size=local.stat().st_size
            if size>=LIMIT or size>=v['bytes']: raise ValueError('Output remains oversized or not compacted')
            new=dict(v, id=v['id']+'-lines', variant=v['variant']+'-lines', path=target, bytes=size,
                     sha256=file_sha(local), quality='Uncorrected ALTO OCR; line-preserving compact e-text, not proofread',
                     credit=v['credit']+' CrispFolio transformation: removed per-word geometry; preserved exact line text, pages, zones, line geometry and mean OCR confidence.',
                     derived_from=v['path'], derived_from_sha256=v['sha256'], conversion_type='alto-line-reading-v1',
                     conversion_verified=True, conversion_coverage=coverage, store_eligible=False, commercial_training_candidate=False)
            staged.append((v,new,local)); print('SCREENED',target,v['bytes'],size,coverage,flush=True)
        except Exception as exc:
            held.append(dict(path=v['path'],reason=str(exc)[:400]));print('HELD',v['path'],str(exc)[:400],flush=True)
    (out/'screening.json').write_text(json.dumps(dict(source_revision=rev,candidates=len(candidates),staged=[v for _,v,_ in staged],held=held),ensure_ascii=False,indent=2))
    if not publish or not staged: return
    for attempt in range(MAX_COMMIT_ATTEMPTS):
        parent=api.dataset_info(REPO).sha
        variants=read(parent,'catalog/variants.jsonl'); manifests=read(parent,'manifest.jsonl')
        current_sources={s['id']:s for s in read(parent,'catalog/sources.jsonl')}
        vp={v['path']:v for v in variants}; mp={m['variant']['path']:m for m in manifests if isinstance(m.get('variant'),dict) and m['variant'].get('path')}
        operations=[];added=[]
        for old,new,local in staged:
            existing=vp.get(new['path'])
            if existing:
                if existing['sha256']!=new['sha256']:raise ValueError('Conflicting output '+new['path'])
                remote=Path(hf_hub_download(REPO,new['path'],repo_type='dataset',revision=parent))
                if remote.stat().st_size!=new['bytes'] or file_sha(remote)!=new['sha256']:
                    raise ValueError('Existing derivative read-back mismatch '+new['path'])
                continue
            if api.file_exists(REPO,new['path'],repo_type='dataset',revision=parent):raise ValueError('Uncatalogued payload collision')
            actual=vp.get(old['path'])
            if not actual or actual['sha256']!=old['sha256'] or actual['licence']!=old['licence']:raise ValueError('Source changed')
            sid='/'.join((old['author'],old['work'],old['source']))
            if current_sources.get(sid)!=sm.get(sid):raise ValueError('Source rights or metadata changed')
            variants.append(new); manifests.append(dict(mp[old['path']],id=new['id'],variant=new));added.append(new)
            operations.append(CommitOperationAdd(path_in_repo=new['path'],path_or_fileobj=local))
        if not added:return
        for name,data in [('catalog/variants.jsonl',variants),('manifest.jsonl',manifests)]:
            local=out/Path(name).name;write_rows(local,data);operations.append(CommitOperationAdd(path_in_repo=name,path_or_fileobj=local))
        receipt=out/'receipt.json';receipt.write_text(json.dumps(dict(parent=parent,source_revision=rev,added=added,held=held),ensure_ascii=False,indent=2))
        operations.append(CommitOperationAdd(path_in_repo='audit/compact-alto-'+file_sha(receipt)+'.json',path_or_fileobj=receipt))
        try: commit=api.create_commit(REPO,repo_type='dataset',parent_commit=parent,operations=operations,commit_message=f'Publish {len(added)} exact line-preserving oversized ALTO OCR reading derivatives')
        except HfHubHTTPError as err:
            if err.response is None or err.response.status_code not in (409,412) or attempt+1==MAX_COMMIT_ATTEMPTS:raise
            delay=commit_retry_delay(attempt)
            print(f'Concurrent dataset writer; retry {attempt+2}/{MAX_COMMIT_ATTEMPTS} in {delay}s against a fresh parent',flush=True)
            time.sleep(delay)
            continue
        for name in ('catalog/variants.jsonl','manifest.jsonl'):
            remote=Path(hf_hub_download(REPO,name,repo_type='dataset',revision=commit.oid))
            if file_sha(remote)!=file_sha(out/Path(name).name):raise ValueError('Catalogue read-back failed '+name)
        remote=Path(hf_hub_download(REPO,'audit/compact-alto-'+file_sha(receipt)+'.json',repo_type='dataset',revision=commit.oid))
        if file_sha(remote)!=file_sha(receipt):raise ValueError('Receipt read-back failed')
        for v in added:
            path=Path(hf_hub_download(REPO,v['path'],repo_type='dataset',revision=commit.oid))
            if path.stat().st_size!=v['bytes'] or file_sha(path)!=v['sha256']:raise ValueError('Read-back failed')
        print('PUBLISHED AND VERIFIED',commit.oid,len(added),flush=True);return


if __name__=='__main__':
    ap=argparse.ArgumentParser(description=__doc__);ap.add_argument('--out',type=Path,default=Path('compact-alto-report'));ap.add_argument('--publish',action='store_true');ap.add_argument('--limit',type=int,default=3);args=ap.parse_args()
    if not 1<=args.limit<=56:ap.error('limit must be 1–56')
    run(args.out,args.publish,args.limit)
