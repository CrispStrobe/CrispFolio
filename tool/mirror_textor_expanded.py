"""Stage/publish reviewed Textor reading editions, retaining provenance and entity markup."""
import argparse
import copy
import gzip
import json
from pathlib import Path
import re
import time
import xml.etree.ElementTree as ET

from mirror_textor import inspect, NS, RIGHTS, LICENCE, sha, xml, read_remote
from mirror_medieval_priority import materialize, merge, publish
from mirror_medieval_texts import TABLES, jsonl, snapshot

HERE = Path(__file__).parent
REVIEW = HERE/'medieval_textor_expanded_audit.json'
PREFIX = 'catalog/textor-expanded-'
XMLID = '{http://www.w3.org/XML/1998/namespace}id'
GRANTS = {RIGHTS: LICENCE, 'https://creativecommons.org/licenses/by-sa/4.0/': 'CC-BY-SA-4.0'}
QUALITY = {
    'upstream-proofread-tei': ('source-proofread digilibLT TEI', 'source-proofread-tei'),
    'same-base-annotated': ('annotated openMGH reading', 'edition-tei'),
    'critical-reading': ('critical reading', 'critical-edition-tei'),
    'historical-print-proofread': ('source-proofread historical print', 'historical-print-proofread'),
    'historical-print-transcription': ('historical print transcription', 'historical-print-transcription'),
    'historical-print-ocr-reviewed': ('reviewed OCR, provisional', 'historical-print-ocr-reviewed'),
    'historical-print-ocr-provisional': ('corrected OCR, provisional', 'historical-print-ocr-provisional'),
    'upstream-ocr-uncollated': ('uncollated OCR, provisional', 'upstream-ocr-uncollated'),
}
KEY_FIELDS = ('path','sha256','bytes','licence','tier','language','credit','notes',
              'components','source_sha256','uncompressed_bytes','uncompressed_sha256')

def select(raw, review):
    e=inspect(review['id'],raw)
    if (review['decision']!='publish-tier-b' or e['rights_uri'] not in GRANTS
            or set(e['language_counts'])!={'la'} or (not e['editors'] and not review.get('print_editor') and not review.get('digital_editor'))
            or any(review[k]!=v for k,v in e.items())):
        raise ValueError('Uncleared or changed source '+review['id'])
    root=xml(raw)
    out=ET.Element(NS+'teiCorpus',root.attrib)
    out.append(copy.deepcopy(root.find(NS+'teiHeader')))
    tracks=[]
    for child in root.findall(NS+'TEI'):
        t=child.find(NS+'text')
        if t is not None and t.get('type')=='testo':
            if len(list(child.iter(NS+'text')))!=1:
                raise ValueError('Nested reading track')
            tracks.append(copy.deepcopy(child))
    if len(tracks)!=e['language_counts']['la']:
        raise ValueError('Incomplete original reading tracks')
    # Keep only referenced person/place/org records. Separate translations,
    # introductions, commentaries, bibliographies and stand-off analytical
    # claims are not imported. Inline analysis markup remains source-labelled.
    refs={v[1:] for track in tracks for el in track.iter()
          for attr in ('ref','corresp','who') for v in el.get(attr,'').split() if v.startswith('#')}
    st=ET.Element(NS+'standOff')
    for s in root.findall(NS+'standOff'):
        for group in s:
            if group.tag in {NS+'listPerson',NS+'listPlace',NS+'listOrg'}:
                g=ET.Element(group.tag,group.attrib)
                for item in group:
                    if item.get(XMLID) in refs:g.append(copy.deepcopy(item))
                if len(g):st.append(g)
    if len(st):out.append(st)
    out.extend(tracks)
    clean=ET.tostring(out,encoding='utf-8',xml_declaration=True)
    parsed=inspect(review['id'],clean)
    if parsed['roles']!={'testo':len(tracks)} or parsed['language_counts']!=e['language_counts']:
        raise ValueError('Unexpected reading scope')
    editors=(', '.join(e['editors'])+' (eds.)') if e['editors'] else review.get('print_editor',review.get('digital_editor',''))+' (historical print ed.)'
    if review.get('digital_editor'):editors=review['digital_editor']+' (digital eds.)'
    elif review.get('print_editor') and 'queue137' in REVIEW.name:editors=review['print_editor']+' (historical print ed.)'
    credit=editors+', CESURA Textor, '+e['licence']
    if review.get('upstream_credit'):credit+='; '+review['upstream_credit']
    if e['doi']:credit+='; https://doi.org/'+e['doi']
    if review['kind']=='same-base-annotated':
        credit+='; base: Monumenta Germaniae Historica (MGH) and Bayerische Staatsbibliothek (BSB), openMGH, CC BY 4.0; https://www.mgh.de/en/digital-mgh/openmgh'
    notes=review['review_note']+' Retains Latin reading tracks and referenced entity records; excludes separate translations, commentary and stand-off analytical claims. Inline annotations are source-supplied, not independently validated.'
    label,quality=QUALITY.get(review['kind'],QUALITY['critical-reading'])
    meta=dict(author_id=review['author_id'],author=review['reader_author'],work=review['work'],
              title=e['title'],source='cesura-textor',edition='CESURA Textor · '+label,
              year='2026',credit=credit,source_url=e['edition_url'],rights_uri=e['rights_uri'],rights_evidence=e['source_url'])
    common,v,data=materialize(meta,[({'variant':'la-tei','format':'xml.gz','url':e['source_url']},gzip.compress(clean,mtime=0))],
                    quality,GRANTS[e['rights_uri']],notes)[0]
    common[2]['collection']='cesura-textor'
    v.update(tier='B',reader_id='medieval-tei-research.textor-'+review['id'],components=len(tracks),
        source_bytes=e['source_bytes'],source_sha256=e['source_sha256'],
        uncompressed_bytes=len(clean),uncompressed_sha256=sha(clean))
    return common,v,data

def staged_files(cache,dest):
    review=json.loads(REVIEW.read_text())
    rows=[select((cache/(e['id']+'.xml')).read_bytes(),e) for e in review['editions'] if e['decision']=='publish-tier-b']
    tables={t:{} for t in TABLES};manifest={}
    merge(tables,manifest,rows)
    receipt=json.dumps(dict(registry=review,published=[v for _,v,_ in rows]),indent=2,ensure_ascii=False).encode()
    receipt_path='audit/'+snapshot(receipt)
    files={v['path']:data for _,v,data in rows}
    files[receipt_path]=receipt
    files[PREFIX+'manifest.jsonl']=jsonl(manifest)
    files.update({PREFIX+t+'.jsonl':jsonl(tables[t]) for t in TABLES})
    for path,raw in files.items():
        p=dest/path;p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(raw)
    verify_files(lambda p:(dest/p).read_bytes(),receipt_path,True)
    print(receipt_path,len(rows),sum(len(raw) for _,_,raw in rows),flush=True)

def verify_files(read,receipt_path,staged=False):
    raw=read(receipt_path);receipt=json.loads(raw);review=json.loads(REVIEW.read_text())
    if receipt_path!='audit/'+snapshot(raw) or receipt['registry']!=review:
        raise ValueError('Wrong publication receipt')
    approved={'medieval-tei-research.textor-'+e['id']:e for e in review['editions'] if e['decision']=='publish-tier-b'}
    published=receipt['published']
    if len(published)!=len(approved) or {v['reader_id'] for v in published}!=set(approved):
        raise ValueError('Incomplete expansion')
    def index(path):
        result={}
        for r in map(json.loads,read(path).splitlines()):
            if r['id'] in result:raise ValueError('Duplicate ID '+r['id'])
            result[r['id']]=r
        return result
    tables={t:index((PREFIX if staged else 'catalog/')+t+'.jsonl') for t in TABLES}
    manifest=index(PREFIX+'manifest.jsonl' if staged else 'manifest.jsonl')
    rows=[];pins=[]
    for v in published:
        e=approved[v['reader_id']]
        path=f"authors/{e['author_id']}/works/{e['work']}/cesura-textor/la-tei.xml.gz"
        if (v['path']!=path or v['licence']!=GRANTS[e['rights_uri']] or v['tier']!='B'
            or v['source_sha256']!=e['source_sha256'] or v['source_bytes']!=e['source_bytes']):
            raise ValueError('Wrong identity '+v['reader_id'])
        data=read(path);clean=gzip.decompress(data)
        if (len(data)!=v['bytes'] or sha(data)!=v['sha256'] or
                len(clean)!=v['uncompressed_bytes'] or sha(clean)!=v['uncompressed_sha256']):
            raise ValueError('Corrupt payload '+v['reader_id'])
        parsed=inspect(e['id'],clean)
        if parsed['roles']!={'testo':v['components']} or parsed['language_counts']!=e['language_counts']:
            raise ValueError('Wrong content scope')
        if tables['variants'][v['id']]!=v:raise ValueError('Variant mismatch')
        m=manifest[v['id']];common=[m[t] for t in ('author','work','source')]
        for t,c in zip(TABLES,common):
            if c!=tables[t][c['id']]:raise ValueError('Catalogue/manifest mismatch '+t)
        if m['variant']!={k:x for k,x in v.items() if k not in ('author','work','source')}:
            raise ValueError('Manifest variant mismatch')
        rows.append((common,v,data))
        pins.append(dict(id=v['reader_id'],author=e['reader_author'],title=e['title'],edition=common[2]['title'],
                         url=e['edition_url'],**{k:v[k] for k in KEY_FIELDS}))
    return rows,pins

def verify(revision,receipt):
    if not re.fullmatch('[0-9a-f]{40}',revision):raise ValueError('Expected immutable revision')
    _,pins=verify_files(lambda p:read_remote(revision,p),receipt)
    print('TEXTOR_EXPANDED_PIN',json.dumps(dict(revision=revision,receipt=receipt,files=pins),ensure_ascii=False),flush=True)

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--batch',choices=('expanded','next','further','recovered','queue81','queue137'),default='expanded')
    p.add_argument('--cache',type=Path);p.add_argument('--stage',type=Path)
    p.add_argument('--publish-stage',type=Path);p.add_argument('--receipt');p.add_argument('--revision')
    a=p.parse_args()
    REVIEW=HERE/f'medieval_textor_{a.batch}_audit.json'
    PREFIX=f'catalog/textor-{a.batch}-'
    if a.cache and a.stage:staged_files(a.cache,a.stage)
    elif a.publish_stage and a.receipt:
        from huggingface_hub.utils import HfHubHTTPError
        rows,_=verify_files(lambda p:(a.publish_stage/p).read_bytes(),a.receipt,True)
        for i in range(3):
            try:revision=publish(rows,REVIEW);break
            except HfHubHTTPError as exc:
                if i==2 or exc.response.status_code not in (409,412):raise
                time.sleep(3*(i+1))
        verify(revision,a.receipt)
    elif a.revision and a.receipt:verify(a.revision,a.receipt)
    else:p.error('Choose cache + stage, publish-stage + receipt, or revision + receipt')
