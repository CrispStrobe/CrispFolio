"""Review and mirror independently licensed CESURA Textor original-language TEI.

The live export embeds a generation date; reader pins must target archived bytes.
Edition-level explicit grants and provenance review are required. The initial
batch is deliberately limited to independently edited, born-digital witnesses.
"""
import argparse
import hashlib
import gzip
import json
from pathlib import Path
import re
from collections import Counter
import xml.etree.ElementTree as ET

from mirror_medieval_priority import materialize, xml, NS, merge, publish
from mirror_medieval_texts import TABLES, jsonl, snapshot, fetch
from integrate_lta_expansion import remote

HERE = Path(__file__).parent
REGISTRY = HERE / 'medieval_textor_audit.json'
PINS = HERE / 'medieval_textor_published.json'
BASE = 'https://www.cesura.info/textor/'
LICENCE = 'CC-BY-NC-SA-4.0'
RIGHTS = 'https://creativecommons.org/licenses/by-nc-sa/4.0/'
LANG = '{http://www.w3.org/XML/1998/namespace}lang'
XMLID = '{http://www.w3.org/XML/1998/namespace}id'
APPROVED = {
    'dante-monarchia': ('dante-alighieri', 'Dante Alighieri', 'monarchia'),
    'dante-epistole': ('dante-alighieri', 'Dante Alighieri', 'epistolae'),
    'dante-questio-de-aqua-et-terra': ('dante-alighieri', 'Dante Alighieri', 'quaestio-de-aqua-et-terra'),
    'boto-da-vigevano-liber-florum': ('boto-da-vigevano', 'Boto da Vigevano', 'liber-florum'),
    'annales-cavenses': ('anonymous', 'Anonymous', 'annales-cavenses'),
    'annales-breves-terra-sancta': ('anonymous', 'Anonymous', 'annales-breves-terra-sancta'),
    'breve-chronicon-de-rebus-siculis': ('anonymous', 'Anonymous', 'breve-chronicon-de-rebus-siculis'),
    'cronichetta-praga': ('anonymous', 'Anonymous', 'cronichetta-sub-specie-dictaminis'),
    'itinerarium-federico-ii': ('anonymous', 'Anonymous (Apulian)', 'itinerarium-federico-ii'),
    'panormita-dicta': ('antonio-beccadelli', 'Antonio Beccadelli (Panormita)', 'alfonsi-regis-dicta'),
    'pietro-da-eboli': ('peter-of-eboli', 'Peter of Eboli', 'de-rebus-siculis-carmen'),
}
ET.register_namespace('', NS[1:-1])


def sha(data):
    return hashlib.sha256(data).hexdigest()


def string(node):
    return ' '.join(''.join(node.itertext()).split()) if node is not None else ''


def source_url(key):
    if not re.fullmatch('[a-z0-9-]+',key):
        raise ValueError('Bad Textor ID')
    return BASE+'sito.php?e='+key+'&data=tei&lang=en'


def inspect(key, raw):
    root = xml(raw)
    if root.tag != NS+'teiCorpus':
        raise ValueError('Not a Textor corpus')
    header = root.find(NS+'teiHeader')
    if header is None:
        raise ValueError('No Textor header')
    pub = header.find(f'{NS}fileDesc/{NS}publicationStmt')
    title = header.find(f'{NS}fileDesc/{NS}titleStmt')
    if pub is None or title is None or string(pub.find(NS+'publisher')) != 'CESURA':
        raise ValueError('Wrong Textor publisher')
    uri = [string(x) for x in pub.findall(NS+'idno') if x.get('type')=='URI']
    if uri != [BASE+key]:
        raise ValueError('Wrong edition identity')
    avail = pub.findall(NS+'availability')
    grants = [(string(n), n.get('target')) for a in avail for n in a.findall(NS+'licence')]
    if len(avail)!=1 or avail[0].get('status')!='free' or len(grants)!=1:
        raise ValueError('Ambiguous Textor grant')
    label, target = grants[0]
    if (label,target) not in (('CC BY-NC-SA 4.0',RIGHTS),
                             ('CC BY-SA 4.0','https://creativecommons.org/licenses/by-sa/4.0/')):
        raise ValueError('Unapproved Textor grant')
    # Never accept a conflicting component grant. Headers and metadata for other
    # editions may not silently override the parent publication statement.
    for a in root.iter(NS+'availability'):
        if a is not avail[0]:
            raise ValueError('Additional component grant requires review')
    texts = list(root.iter(NS+'text'))
    mains = [t for t in texts if t.get('type')=='testo']
    languages = Counter(t.get(LANG) for t in mains)
    if not mains or None in languages or any(not string(t.find(NS+'body')) for t in mains):
        raise ValueError('Missing original reading')
    pages = [string(t) for t in texts if t.get('type')=='pagina']
    flags = [term for term in ('ALIM','OCR','Tesseract','riconoscimento ottico')
             if any(re.search(r'\b'+term+r'\b',p,re.I) for p in pages)]
    if any(re.search(r'A\.L\.I\.M\.',p,re.I) for p in pages) and 'ALIM' not in flags:
        flags.append('ALIM')
    return dict(id=key,title=string(title.find(NS+'title')),
                author=string(title.find(NS+'author')),
                editors=[string(n) for n in title.findall(NS+'editor')],
                doi=next((string(n) for n in pub.findall(NS+'idno') if n.get('type')=='DOI'),''),
                source_url=source_url(key),edition_url=uri[0],
                licence=label,rights_uri=target,language_counts=dict(languages),
                provenance_flags=flags,source_bytes=len(raw),source_sha256=sha(raw),
                roles=dict(Counter(t.get('type') for t in texts)))


def selection(key, raw):
    e=inspect(key,raw)
    if (key not in APPROVED or e['rights_uri'] != RIGHTS or e['licence']!='CC BY-NC-SA 4.0'
            or set(e['language_counts'])!={'la'} or not e['editors']
            or (e['provenance_flags'] and not (key=='pietro-da-eboli' and e['provenance_flags']==['ALIM']))):
        raise ValueError('Original critical edition not cleared: '+key)
    root=xml(raw)
    out=ET.Element(NS+'teiCorpus',root.attrib)
    header=root.find(NS+'teiHeader')
    out.append(header)
    # Keep header and complete original-language TEI including its inline
    # apparatus/notes. Omit other reading tracks and corpus-wide standOff
    # analysis; those may reference translation and omitted texts.
    for child in root.findall(NS+'TEI'):
        text=child.find(NS+'text')
        if text is not None and text.get('type')=='testo' and text.get(LANG)=='la':
            if len(list(child.iter(NS+'text')))!=1:
                raise ValueError('Nested mixed reading '+key)
            out.append(child)
    if len(out)-1 != e['language_counts']['la']:
        raise ValueError('Unaccounted original text '+key)
    raw_out=ET.tostring(out,encoding='utf-8',xml_declaration=True)
    author_id,author,work=APPROVED[key]
    credit=', '.join(e['editors'])+' (eds.), CESURA Textor, CC BY-NC-SA 4.0'
    if e['doi']:
        credit+='; https://doi.org/'+e['doi']
    notes='Original Latin reading track(s), with source inline editorial apparatus/notes. Excluded separate translations, commentary, introductory pages and corpus-wide standOff analysis. See the edition for its editorial method and revision status.'
    if key=='pietro-da-eboli':
        notes+=' Revised 2024 edition with new markup by the same named scholarly editor; this is the explicitly licensed Textor edition, not the earlier ALIM download.'
    if key=='panormita-dicta':
        notes+=' Books I–IV and Triumphus; the separate commentary is not part of this selection.'
    if key=='itinerarium-federico-ii':
        notes+=' Same editor as the cited 1998 critical edition.'
    if key=='boto-da-vigevano-liber-florum':
        notes+=' Provisional automatic witness collation requires review.'
    meta=dict(author_id=author_id,author=author,work=work,title=e['title'],source='cesura-textor',
              edition='CESURA Textor digital edition',year='2026',credit=credit,
              source_url=e['edition_url'],rights_uri=RIGHTS,rights_evidence=e['source_url'])
    common,v,data=materialize(meta,[(dict(variant='la-tei',format='xml.gz',url=e['source_url']),gzip.compress(raw_out,mtime=0))],
                              'critical-edition-tei',LICENCE,notes)[0]
    common[2]['collection']='cesura-textor'
    v.update(tier='B',reader_id='medieval-tei-research.textor-'+key,components=len(out)-1,
             source_bytes=e['source_bytes'],source_sha256=e['source_sha256'],
             uncompressed_bytes=len(raw_out),uncompressed_sha256=sha(raw_out))
    e.update(decision='publish-tier-b',review_note=notes,path=v['path'],bytes=v['bytes'],sha256=v['sha256'],reader_id=v['reader_id'],
             uncompressed_bytes=v['uncompressed_bytes'],uncompressed_sha256=v['uncompressed_sha256'])
    return e,(common,v,data)


def write_stage(cache,out):
    review=[]; rows=[]
    for p in sorted(cache.glob('*.xml')):
        if p.stem in APPROVED:
            e,row=selection(p.stem,p.read_bytes()); rows.append(row)
        else:
            e=inspect(p.stem,p.read_bytes())
            e['decision']='hold-provenance-review'
            if e['provenance_flags']:
                e['decision']='hold-source-licence-or-ocr-review'
        review.append(e)
    if {r['id'] for r in review if r['decision']=='publish-tier-b'}!=set(APPROVED):
        raise ValueError('Incomplete reviewed original editions')
    registry=dict(checked='2026-12-29',editions=review)
    REGISTRY.write_text(json.dumps(registry,ensure_ascii=False,indent=2)+'\n')
    tables={t:{} for t in TABLES}; manifest={}
    merge(tables,manifest,rows)
    receipt=json.dumps(dict(registry=registry,published=[v for _,v,_ in rows]),ensure_ascii=False,indent=2).encode()
    files={v['path']:data for _,v,data in rows}
    files.update({f'catalog/textor-{t}.jsonl':jsonl(tables[t]) for t in TABLES})
    files['catalog/textor-manifest.jsonl']=jsonl(manifest)
    receipt_path='audit/'+snapshot(receipt); files[receipt_path]=receipt
    for path,data in files.items():
        dest=out/path; dest.parent.mkdir(parents=True,exist_ok=True); dest.write_bytes(data)
    print('Stage:', len(rows),sum(v['bytes'] for _,v,_ in rows),receipt_path,flush=True)
    return rows,receipt_path


def read_remote(revision,path):
    with remote(revision,path) as stream:
        return stream.read()


def validated(read_bytes, receipt_path, staged=False):
    """Validate exact receipt, catalogue, manifest and original reading bytes."""
    if not re.fullmatch(r'audit/medieval_[0-9a-f]{64}\.json',receipt_path):
        raise ValueError('Expected immutable receipt path')
    raw=read_bytes(receipt_path)
    receipt=json.loads(raw)
    if receipt_path!='audit/'+snapshot(raw) or receipt['registry']!=json.loads(REGISTRY.read_text()):
        raise ValueError('Wrong Textor receipt')
    approved={e['reader_id']:e for e in receipt['registry']['editions'] if e['decision']=='publish-tier-b'}
    variants={v['id']:v for v in receipt['published']}
    if len(variants)!=len(approved):
        raise ValueError('Incomplete Textor receipt')
    prefix='catalog/textor-' if staged else 'catalog/'
    # Read only the relevant catalogue records from merged indexes.
    wanted={t:set() for t in TABLES}
    wanted['variants']=set(variants)
    for v in variants.values():
        wanted['authors'].add(v['author'])
        wanted['works'].add(v['author']+'/'+v['work'])
        wanted['sources'].add(v['author']+'/'+v['work']+'/'+v['source'])
    tables={t:{r['id']:r for r in map(json.loads,read_bytes(prefix+t+'.jsonl').splitlines()) if r['id'] in wanted[t]} for t in TABLES}
    mp='catalog/textor-manifest.jsonl' if staged else 'manifest.jsonl'
    manifests={r['id']:r for r in map(json.loads,read_bytes(mp).splitlines()) if r['id'] in variants}
    if set(tables['variants'])!=set(manifests) or set(manifests)!=set(variants):
        raise ValueError('Incomplete Textor catalogue')
    rows=[]; pins=[]; seen=set()
    for v in receipt['published']:
        key=v['reader_id']; e=approved[key]
        if key in seen or v!=tables['variants'][v['id']] or v['licence']!=LICENCE or v['tier']!='B':
            raise ValueError('Wrong Textor catalogue entry')
        seen.add(key)
        if any(v[k]!=e[k] for k in ('path','sha256','bytes','source_bytes','source_sha256','source_url','uncompressed_bytes','uncompressed_sha256')):
            raise ValueError('Wrong Textor payload identity')
        m=manifests[v['id']]
        common=[m[t] for t in ('author','work','source')]
        if any(c!=tables[t][c['id']] for c,t in zip(common,TABLES)):
            raise ValueError('Wrong Textor catalogue metadata')
        if m['variant']!={k:x for k,x in v.items() if k not in ('author','work','source')}:
            raise ValueError('Wrong Textor manifest')
        data=read_bytes(v['path'])
        if sha(data)!=v['sha256'] or len(data)!=v['bytes']:
            raise ValueError('Textor read-back mismatch '+key)
        original=gzip.decompress(data)
        if len(original)!=v['uncompressed_bytes'] or sha(original)!=v['uncompressed_sha256']:
            raise ValueError('Wrong uncompressed Textor XML '+key)
        parsed=inspect(e['id'],original)
        if parsed['rights_uri']!=RIGHTS or parsed['language_counts']!={'la':v['components']} or set(parsed['roles'])!={'testo'}:
            raise ValueError('Wrong Textor reading scope')
        rows.append((common,v,data))
        pins.append(dict(id=key,author=APPROVED[e['id']][1],title=e['title'],edition=common[2]['title'],
                         url=e['edition_url'],**{k:v[k] for k in ('path','sha256','bytes','licence','tier','language','credit','notes','components','uncompressed_bytes','uncompressed_sha256')}))
        print('Verified',key,v['bytes'],flush=True)
    if seen!=set(approved):
        raise ValueError('Incomplete Textor receipt')
    return rows,pins


def verify(revision,receipt_path):
    if not re.fullmatch('[0-9a-f]{40}',revision):
        raise ValueError('Expected immutable HF revision')
    _,pins=validated(lambda path: read_remote(revision,path),receipt_path)
    PINS.write_text(json.dumps(dict(revision=revision,receipt=receipt_path,files=pins),ensure_ascii=False,indent=2)+'\n')
    print('Independent Textor verification passed',len(pins),revision,flush=True)


def publish_stage(stage,receipt_path):
    from huggingface_hub.utils import HfHubHTTPError
    import time
    rows,_=validated(lambda path:(stage/path).read_bytes(),receipt_path,staged=True)
    for attempt in range(3):
        try:
            revision=publish(rows,REGISTRY)
            break
        except HfHubHTTPError as exc:
            if attempt==2 or exc.response.status_code not in (409,412):
                raise
            time.sleep(3*(attempt+1))
    verify(revision,receipt_path)



if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--cache',type=Path);p.add_argument('--stage',type=Path)
    p.add_argument('--revision');p.add_argument('--receipt');p.add_argument('--publish-stage',type=Path);p.add_argument('--check-stage',type=Path)
    a=p.parse_args()
    if a.stage and a.cache: write_stage(a.cache,a.stage)
    elif a.revision and a.receipt: verify(a.revision,a.receipt)
    elif a.publish_stage and a.receipt: publish_stage(a.publish_stage,a.receipt)
    elif a.check_stage and a.receipt: validated(lambda path:(a.check_stage/path).read_bytes(),a.receipt,staged=True)
    else: p.error('Choose cache + stage or immutable revision + receipt')
