"""Acquire public digilibLT originals with per-file provenance and exact grants.

No aggregate login/bypass; only registered public CLARIN-IT item UUIDs and
the linked ORIGINAL XML bitstreams. Preserve the *entire* original file
under its Italian ported licence, using gzip only as reversible transport.
A receipt is not a gold transcription claim.
"""
import argparse
import concurrent.futures
import gzip
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import time
import unicodedata
from urllib.parse import urlparse

from mirror_medieval_priority import materialize, merge, sha, xml, NS
from mirror_medieval_texts import REPO, TABLES, jsonl, snapshot, load_jsonl

HERE = Path(__file__).parent
CATALOGUE = HERE / 'medieval_digiliblt_catalogue_leads.json'
HOST = 'dspace-clarin-it.ilc.cnr.it'
API = 'https://' + HOST + '/server/api/core/'
GRANTS = {f'https://creativecommons.org/licenses/by-nc-sa/{v}/it/': f'LicenseRef-CC-BY-NC-SA-{v}-IT'
          for v in ('2.5','3.0')}
METADATA_GRANT = 'https://creativecommons.org/licenses/by-nc/3.0/'
PREFIX = 'medieval-tei-research.digiliblt-'
QUALITY = 'source-proofread-tei'
MAX_BYTES = 30_000_000
BATCH_SIZE = 60
NOTES = ('Original digilibLT TEI, losslessly gzip-compressed. Provider reports double complete proofreading '
         'and excludes modern apparatus, introductions, notes and commentary. Not independently collated; '
         'Greek quotations and existing source segmentation preserved. Research-tier only; exact Italian '
         'CC BY-NC-SA file-header grant prevails over broader repository metadata.')
UUID = r'[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}'


def normalize(s):
    return ' '.join(unicodedata.normalize('NFC', s).split())


def slug(s):
    out = re.sub('[^a-z0-9]+', '-', unicodedata.normalize('NFKD', s).encode('ascii', 'ignore').decode().lower()).strip('-') or 'anonymous'
    return out if len(out)<=120 else out[:100].rstrip('-')+'-'+sha(s.encode())[:12]


def text(el):
    return normalize(''.join(el.itertext())) if el is not None else ''


def uri(s):
    return s.replace('http://', 'https://', 1).rstrip('/') + '/'


def require(condition, note):
    if not condition:
        raise ValueError(note)


def catalogue():
    rows = json.loads(CATALOGUE.read_text())['records']
    require(len(rows) == len({r['handle'] for r in rows}) == len({r['uuid'] for r in rows}) == 375,
            'catalogue identity changed')
    return rows


def excluded():
    out = {}
    for p in HERE.glob('medieval_textor_*_audit.json'):
        for e in json.loads(p.read_text()).get('editions', []):
            ev = e.get('digilib_evidence', {})
            if e.get('decision') == 'publish-tier-b' and ev.get('handle'):
                out[ev['handle']] = PREFIX.replace('digiliblt-', 'textor-') + e['id']
    # Previous direct publication receipts, if any, are excluded on subsequent runs.
    for p in HERE.glob('medieval_digiliblt_*_published.json'):
        for f in json.loads(p.read_text())['files']:
            out[f['handle']] = f['reader_id']
    return out


def priority(e):
    s = (e['title'] + ' ' + ' '.join(e['authors'])).lower()
    order = ['boeth', 'cassiodor', 'calcidi', 'macrobius', 'martian', 'victorin', 'priscian',
             'donatus', 'servius', 'seruius', 'augustin', 'ambros', 'hieronym', 'isidor', 'porphy',
             'aristot', 'philosoph', 'rhetoric', 'grammat', 'dialect', 'syllog', 'logica',
             'iuris', 'ius', 'leges', 'lex', 'codex', 'theodos', 'christ', 'eccles',
             'theolog', 'sacra', 'scriptur', 'epistol', 'medic', 'hippocrat', 'galen']
    return min([i for i, t in enumerate(order) if t in s] + [len(order)]), e['handle']


def download(url, p, route, *, cache_only=False):
    require(re.fullmatch(API + route, url) is not None and urlparse(url).hostname == HOST,
            'unexpected repository resource URL')
    if not p.exists():
        if cache_only:
            raise FileNotFoundError('not retrieved')
        p.parent.mkdir(parents=True, exist_ok=True)
        tmp = p.with_suffix(p.suffix + '.download')
        try:
            # One request per public endpoint; bounded timeout, no auth, no retries
            # against a service that is rejecting requests.
            subprocess.run(['curl', '-fsSL', '--max-time', '45', '--max-filesize',
                            str(MAX_BYTES), url, '-o', str(tmp)], check=True,
                           stdout=subprocess.DEVNULL, stderr=subprocess.PIPE)
            require(tmp.stat().st_size <= MAX_BYTES, 'resource too large')
            tmp.replace(p)
        finally:
            tmp.unlink(missing_ok=True)
    require(p.stat().st_size <= MAX_BYTES, 'resource too large')
    return p.read_bytes()


def inspect(raw, lead, bitstream):
    require(len(raw) == bitstream['sizeBytes'] and len(raw) > 0, 'bitstream size mismatch')
    checksum = bitstream.get('checkSum', {})
    require(checksum.get('checkSumAlgorithm') == 'MD5' and
            hashlib.md5(raw).hexdigest() == checksum.get('value'), 'repository checksum mismatch')
    root = xml(raw)
    require(root.tag == NS+'TEI', 'not standalone TEI')
    header = root.find(NS+'teiHeader')
    require(header is not None and len(root.findall(NS+'teiHeader')) == 1, 'header missing')
    title = normalize(text(header.find('.//'+NS+'titleStmt/'+NS+'title')))
    require(title == normalize(lead['title']), 'catalogue/title mismatch')
    author = text(header.find('.//'+NS+'titleStmt/'+NS+'author'))
    if lead['authors']:
        require(author in [normalize(a) for a in lead['authors']], 'catalogue/author mismatch')
    else:
        author = author or 'Anonymous'
    p = header.find('.//'+NS+'publicationStmt')
    require(p is not None and text(p.find(NS+'publisher')).lower() in {'digiliblt', 'digiliblt project'}, 'publisher mismatch')
    source_id = text(p.find(NS+'idno')).lower()
    require(re.fullmatch(r'dlt\d{6}', source_id) and
            bitstream['name'].lower() == source_id+'.xml', 'edition id/file mismatch')
    availability = p.find(NS+'availability')
    require(availability is not None, 'missing file licence')
    grants = [uri(r.get('target', '')) for r in availability.iter(NS+'ref')]
    require(len(grants)==1 and grants[0] in GRANTS, 'unexpected or conflicting file licence')
    grant=grants[0]
    require([uri(x) for x in lead['metadata_rights']] == [METADATA_GRANT], 'unexpected metadata grant')
    # No other Creative Commons declaration in the header or rights notice.
    notices = [uri(s) for s in re.findall(r'https?://creativecommons\.org/(?:licenses|publicdomain)/[^"\s<]+', raw.decode('utf-8'))]
    require(set(notices) == {grant}, 'conflicting CC URL in source')
    editorial = text(header.find('.//'+NS+'editorialDecl')).lower()
    require('doppia rilettura integrale' in editorial and
            all(x in editorial for x in ['esclusi', 'apparati', 'introduzioni', 'note', 'commenti', 'editori moderni']),
            'proofreading/reading-only declaration missing')
    langs = {n.get('ident') for n in header.findall('.//'+NS+'langUsage/'+NS+'language')}
    require('la' in langs or (not langs and lead.get('repository_languages')==['lat']), 'Latin language not declared')
    body = root.find(NS+'text/'+NS+'body')
    require(body is not None and len(root.findall(NS+'text')) == 1, 'reading body missing/ambiguous')
    require(body.get('{http://www.w3.org/XML/1998/namespace}lang','la') in {'la','lat'},'non-Latin reading body')
    reading = text(body)
    words = len(re.findall(r'[^\W\d_]+', reading, re.UNICODE))
    require(words >= 1, 'empty reading')
    citation = text(header.find('.//'+NS+'sourceDesc'))
    require(citation, 'reference edition missing')
    responsibilities = []
    for r in header.findall('.//'+NS+'titleStmt/'+NS+'respStmt'):
        role, name = text(r.find(NS+'resp')), text(r.find(NS+'name'))
        if role and name:
            responsibilities.append([role, name])
    require(responsibilities, 'digital responsibility credits missing')
    return dict(title=title, author=author, source_id=source_id,
                year=text(p.find(NS+'date')), citation=citation,
                responsibility=responsibilities, source_bytes=len(raw), source_sha256=sha(raw),
                words=words, language='la', file_grant=grant, licence=GRANTS[grant], double_proofread=True,
                language_evidence='TEI header' if 'la' in langs else 'CLARIN Latin metadata (header lacks language tag)')


def acquire_one(lead, cache, cache_only=False):
    handle=lead['handle']
    require(re.fullmatch(r'20\.500\.11752/OPEN-\d+', handle) and
            re.fullmatch(UUID, lead['uuid']), 'unregistered handle or UUID')
    folder=cache/handle.split('/')[-1]
    d=json.loads(download(API+'items/'+lead['uuid']+'/bundles',folder/'bundles.json',
                          r'items/'+UUID+r'/bundles',cache_only=cache_only))
    originals=[b for b in d['_embedded']['bundles'] if b['name']=='ORIGINAL']
    require(len(originals)==1,'missing or ambiguous ORIGINAL bundle')
    b=originals[0]
    require(re.fullmatch(UUID,b['uuid']), 'unexpected bundle UUID')
    url=b['_links']['bitstreams']['href']
    require(url==API+'bundles/'+b['uuid']+'/bitstreams','bundle identity mismatch')
    streams=json.loads(download(url,folder/'bitstreams.json',r'bundles/'+UUID+r'/bitstreams',cache_only=cache_only))
    candidates=[f for f in streams['_embedded']['bitstreams'] if f['name'].lower().endswith('.xml')]
    require(len(candidates)==1,'missing or ambiguous original XML')
    f=candidates[0]
    require(re.fullmatch(UUID,f['uuid']), 'unexpected bitstream UUID')
    url=f['_links']['content']['href']
    require(url==API+'bitstreams/'+f['uuid']+'/content','bitstream identity mismatch')
    raw=download(url,folder/'edition.xml',r'bitstreams/'+UUID+r'/content',cache_only=cache_only)
    bitstream={k:f[k] for k in ('uuid','name','sizeBytes','checkSum')}
    ev=inspect(raw,lead,bitstream)
    return dict(lead=lead,bitstream=bitstream,content_url=url,decision='publish-tier-b',**ev),raw


def reader_id(e):
    return PREFIX+e['lead']['handle'].split('/')[-1].lower()


def make_row(e,raw):
    require(e['decision']=='publish-tier-b' and
            all(e[k]==v for k,v in inspect(raw,e['lead'],e['bitstream']).items()), 'unreviewed or modified original')
    a=e['author']
    # Preserve the source's exact author in the credit, but group established
    # authority names rather than splitting Boethius into two unrelated authors.
    aliases={'Boethius (Anicius Manlius Seuerinus Boethius)':'Boethius',
             'Cassiodorus (Flauius Magnus Aurelius Cassiodorus Senator)':'Cassiodorus'}
    name=aliases.get(a,a)
    handle=e['lead']['handle']
    source='digiliblt-'+handle.split('/')[-1].lower()
    credit=(f'{a}, {e["title"]}; {e["citation"]}; digilibLT, Università del Piemonte Orientale; '
            +'; '.join(f'{r}: {n}' for r,n in e['responsibility'])+
            f'; {e["lead"]["record"]}; CC BY-NC-SA {e["file_grant"].split("/")[-3]} Italia, {e["file_grant"]}')
    meta=dict(author_id=slug(name),author=name,work=slug(e['title']),title=e['title'],source=source,
              edition='digilibLT · source-proofread TEI',year=e['year'],credit=credit,
              source_url=e['lead']['record'],rights_uri=e['file_grant'],rights_evidence=e['content_url'])
    common,v,data=materialize(meta,[({'variant':'la-tei','format':'xml.gz','url':e['content_url']},
                                     gzip.compress(raw,mtime=0))],QUALITY,e['licence'],NOTES)[0]
    common[2]['collection']='digiliblt'
    v.update(tier='B', reader_id=reader_id(e),handle=handle,source_id=e['source_id'],
             source_sha256=e['source_sha256'],source_bytes=e['source_bytes'],
             uncompressed_sha256=sha(raw),uncompressed_bytes=len(raw))
    return common,v,data


def acquire(cache, stage, seconds, cache_only=False, limit=None):
    rows=sorted(catalogue(),key=priority)
    excluded_handles=excluded()
    pending=[r for r in rows if r['handle'] not in excluded_handles]
    require(pending, 'no nonduplicate candidates')
    selected=pending[:limit] if limit else pending
    print('Candidates:',len(selected),'already represented:',len(excluded_handles),flush=True)
    start=time.monotonic(); results={}; payloads={}; seen={}
    for path in HERE.glob('medieval_textor_*_audit.json'):
        for e in json.loads(path.read_text()).get('editions',[]):
            ev=e.get('digilib_evidence',{})
            if e.get('decision')=='publish-tier-b' and ev.get('source_sha256'):
                seen[ev['source_sha256']]=ev['handle']
    def one(lead):
        try:return acquire_one(lead,cache,cache_only=cache_only)
        except Exception as exc:
            # No text bodies in receipts, only the disposition.
            msg=str(exc)
            if isinstance(exc,subprocess.CalledProcessError):
                msg='Public endpoint unavailable: '+(exc.stderr or b'').decode('utf-8','replace')[:180]
            return dict(lead=lead,decision='hold',reason=msg[:300],network_failure=isinstance(exc,subprocess.CalledProcessError)),None
    consecutive=0
    with concurrent.futures.ThreadPoolExecutor(max_workers=3) as pool:
        for i in range(0,len(selected),3):
            if time.monotonic()-start>=seconds or (not cache_only and consecutive>=6):
                print('Stopped at bounded time/error limit',flush=True);break
            for e,raw in pool.map(one,selected[i:i+3]):
                k=e['lead']['handle']
                if raw is not None:
                    keys=[e['source_id'],e['source_sha256']]
                    dupe=next((seen[x] for x in keys if x in seen),None)
                    if dupe:
                        e=dict(lead=e['lead'],decision='hold',reason='Exact duplicate of '+dupe)
                    else:
                        for x in keys:seen[x]=k
                        payloads[k]=raw
                results[k]=e
                consecutive=consecutive+1 if e.get('network_failure') else 0
                print(k,e['decision'],e.get('title',e.get('reason','')),flush=True)
            if not cache_only:time.sleep(.6)
    for lead in pending:
        results.setdefault(lead['handle'],dict(lead=lead,decision='hold',reason='not attempted in bounded pass'))
    for lead in rows:
        k=lead['handle']
        if k in excluded_handles:
            results[k]=dict(lead=lead,decision='already-represented',reader_id=excluded_handles[k])
    require(len(results)==375,'disposition missing')
    approved=[e for e in results.values() if e['decision']=='publish-tier-b']
    require(approved,'no approved source editions')
    # Audits are sharded to comfortably fit GitHub file/API size limits.
    stage.mkdir(parents=True,exist_ok=True)
    index=[]
    for i in range(0,len(rows),BATCH_SIZE):
        chunk=[results[r['handle']] for r in rows[i:i+BATCH_SIZE]]
        registry=dict(schema=1,source='digilibLT/CLARIN-IT',scope='exact original file grant, proofread provider declaration; no gold claim',
                      batch=f'{i//BATCH_SIZE+1:02d}',editions=chunk)
        batch_rows=[make_row(e,payloads[e['lead']['handle']]) for e in chunk if e['decision']=='publish-tier-b']
        receipt=json.dumps(dict(registry=registry,published=[v for _,v,_ in batch_rows]),indent=2,ensure_ascii=False).encode()
        receipt_path='audit/'+snapshot(receipt)
        for _,v,data in batch_rows:
            p=stage/v['path'];p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(data)
        p=stage/receipt_path;p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(receipt)
        index.append(dict(batch=registry['batch'],receipt=receipt_path,approved=len(batch_rows),reviewed=len(chunk)))
    (stage/'index.json').write_text(json.dumps(index,indent=2))
    print('STAGED',len(approved),'of',len(pending),'new originals',flush=True)
    verify_stage(stage)


def verify_stage(stage):
    index=json.loads((stage/'index.json').read_text())
    seen=set();handles=set();rows=[];receipts={};leads={r['handle']:r for r in catalogue()}
    for s in index:
        path=s['receipt']; raw=(stage/path).read_bytes()
        require(path=='audit/'+snapshot(raw),'receipt hash mismatch')
        r=json.loads(raw); registry=r['registry']
        require(len(registry['editions'])==s['reviewed'], 'receipt scope mismatch')
        for e in registry['editions']:
            k=e['lead']['handle']
            require(k not in handles and e['lead']==leads[k] and e['decision'] in {'publish-tier-b','hold','already-represented'}, 'unregistered or duplicate audit row')
            handles.add(k)
        ed={reader_id(e):e for e in registry['editions'] if e['decision']=='publish-tier-b'}
        require(len(ed)==s['approved']==len(r['published']) and set(ed)=={v['reader_id'] for v in r['published']},'receipt edition mismatch')
        for v in r['published']:
            k=v['reader_id'];require(k not in seen,'duplicate reader id');seen.add(k)
            data=(stage/v['path']).read_bytes()
            row=make_row(ed[k],gzip.decompress(data))
            require(row[1]==v and row[2]==data,'staged payload/receipt mismatch')
            rows.append(row)
        receipts[path]=raw
    require(rows and handles==set(leads),'incomplete/empty verified audit')
    return rows,receipts,index


def publish(stage):
    from huggingface_hub import HfApi, CommitOperationAdd, hf_hub_download
    from huggingface_hub.utils import HfHubHTTPError
    rows,receipts,index=verify_stage(stage)
    api=HfApi(token=os.environ['HF_TOKEN'])
    def remote(path,revision):
        return Path(hf_hub_download(REPO,path,repo_type='dataset',revision=revision,token=api.token)).read_bytes()
    for attempt in range(3):
        rev=api.repo_info(REPO,repo_type='dataset').sha
        old=set(api.list_repo_files(REPO,repo_type='dataset',revision=rev))
        tables={t:load_jsonl(remote('catalog/'+t+'.jsonl',rev)) for t in TABLES}
        manifest=load_jsonl(remote('manifest.jsonl',rev))
        merge(tables,manifest,rows)
        files={v['path']:data for _,v,data in rows}
        files.update(receipts)
        files.update({f'catalog/{t}.jsonl':jsonl(tables[t]) for t in TABLES})
        files['manifest.jsonl']=jsonl(manifest)
        ops=[]
        for path,raw in files.items():
            if path in old:
                if remote(path,rev)==raw:continue
                require(path.startswith('catalog/') or path=='manifest.jsonl','refusing to overwrite '+path)
            ops.append(CommitOperationAdd(path_in_repo=path,path_or_fileobj=raw))
        try:
            if ops:
                rev=api.create_commit(repo_id=REPO,repo_type='dataset',revision='main',parent_commit=rev,
                                      operations=ops,commit_message=f'MED: {len(rows)} exact digilibLT originals').oid
            break
        except HfHubHTTPError as exc:
            if attempt==2 or exc.response.status_code not in (409,412):raise
            time.sleep(3*(attempt+1))
    bypath={v['path']:v for _,v,_ in rows}
    def check(item):
        path,raw=item;actual=remote(path,rev)
        require(sha(actual)==sha(raw),'HF read-back mismatch '+path)
        if path in bypath:
            v=bypath[path];uncompressed=gzip.decompress(actual)
            require(sha(uncompressed)==v['source_sha256'] and len(uncompressed)==v['source_bytes'],'original mismatch '+path)
        print('VERIFIED',path,flush=True)
    with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:list(pool.map(check,files.items()))
    print('DIGILIBLT_PUBLISHED '+json.dumps(dict(revision=rev,receipts=index,approved=len(rows),bytes=sum(v['bytes'] for _,v,_ in rows))),flush=True)


if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--cache',type=Path);p.add_argument('--stage',type=Path,required=True)
    p.add_argument('--cache-only',action='store_true');p.add_argument('--seconds',type=int,default=1200)
    p.add_argument('--limit',type=int);p.add_argument('--publish',action='store_true')
    a=p.parse_args()
    if a.publish:publish(a.stage)
    else:
        if not a.cache:p.error('--cache required for acquisition')
        acquire(a.cache,a.stage,a.seconds,a.cache_only,a.limit)
