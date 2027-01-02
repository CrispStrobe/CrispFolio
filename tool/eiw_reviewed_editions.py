"""Mirror only explicitly reviewed, pinned early-Islamic OpenITI edition records."""
import json
from pathlib import Path
import re
from mirror_eiw import sha, dump, fetch, edition_url, OPENITI_REV
from publish_eiw_supplement import record

CREDIT = 'OpenITI: L. Nigst, M. Romanov, S. B. Savant and M. Seydi'
LICENCE = 'CC-BY-NC-SA-4.0'

def prepare_reviewed(receipt, cache, fetcher=fetch):
    review = json.loads(Path(receipt).read_bytes())
    if review['revision'] != OPENITI_REV:
        raise ValueError('unexpected OpenITI release')
    records, payloads, seen = [], {}, set()
    for m in review['editions']:
        if m['licence'] != LICENCE or m['attestation'] not in ('Widely accepted', 'Rigorous consensus'):
            raise ValueError('edition not cleared: '+m['work'])
        if m['file'] in seen or not re.fullmatch(r'[\w.-]+',m['file']):
            raise ValueError('duplicate or invalid source file')
        seen.add(m['file'])
        def acquire(name):
            # Cache uses an explicit path, never a path taken from a remote listing.
            if not re.fullmatch(r'[\w.-]+',name):
                raise ValueError('invalid filename')
            direct=Path(cache)/name
            nested=Path(cache)/m['work']/name
            if direct.is_file(): return direct.read_bytes()
            if nested.is_file(): return nested.read_bytes()
            return fetcher(edition_url(name))
        data=acquire(m['file']); metadata=acquire(m['metadata_file'])
        if len(data)!=m['bytes'] or sha(data)!=m['sha256'] or sha(metadata)!=m['metadata_sha256']:
            raise ValueError('reviewed text or metadata changed: '+m['work'])
        text=data.decode('utf-8-sig')
        if not text.startswith('######OpenITI#') or text.count('#META#Header#End#')!=1 or '\ufffd' in text:
            raise ValueError('invalid OpenITI markup')
        if b'PRIMARY_VERSION' not in metadata or b'CLEANED_VERSION' not in metadata:
            raise ValueError('source is not the reviewed cleaned primary version')
        source='eiw-openiti-'+m['sha256'][:12]
        root=f"authors/{m['author']}/works/{m['work']}/{source}"
        url=edition_url(m['file'])
        notes=m['review']+' EIW attestation: '+m['attestation']+'. Optional Tier B.'
        r=record(m['author'],m['author_name'],m['work'],m['title'],source,m['edition'],'ar-original',root+'/original.txt','ar','txt',LICENCE,CREDIT,url,len(data),sha(data),notes,m['quality'])
        r['variants'].update(source_revision=OPENITI_REV,source_sha256=sha(data))
        records.append(r)
        payloads[root+'/original.txt']=data
        payloads[root+'/source-version.yml']=metadata
        payloads[root+'/attribution.json']=dump(dict(m,source_url=url,revision=OPENITI_REV,credit=CREDIT))
        payloads[root+'/LICENCE.txt']=(CREDIT+'\nhttps://creativecommons.org/licenses/by-nc-sa/4.0/\n').encode()
    payloads['catalog/early-islamic-works/reviews/'+sha(Path(receipt).read_bytes())[:16]+'.json']=Path(receipt).read_bytes()
    return records,payloads
