"""Mirror reviewed Latin TEI and split mixed SCTA works by component grant."""
import argparse
from collections import defaultdict
import json
from pathlib import Path
import re

from mirror_medieval_priority import ET, NS, xml, sha, fetch, materialize
from mirror_lta_expansion import rows_from
from mirror_monastic import mirror

HERE = Path(__file__).parent
GRANTS = {
    'by-nc-sa': ('CC-BY-NC-SA-4.0', 'B', ''),
    'by-sa': ('CC-BY-SA-4.0', 'B', '-by-sa'),
    'by': ('CC-BY-4.0', 'A', '-by'),
    'pd': ('public_domain', 'A', '-pd'),
}
AUTHORS = {'beq3sc': 'robert-holcot', 'holcotcommentary': 'robert-holcot',
           'olivicommentary': 'peter-john-olivi', 'lombardsententia': 'peter-lombard'}
BASE = 'https://scta.info/api/corpus/v1/texts/'
CC = 'https://creativecommons.org/licenses/'


def grant(doc):
    headers = doc.findall(NS+'teiHeader')
    if len(headers) != 1 or not any(''.join(b.itertext()).strip() for b in doc.iter(NS+'body')):
        return 'hold'
    h = headers[0]
    notices = h.findall(f'{NS}fileDesc/{NS}publicationStmt/{NS}availability')
    if len(notices) != 1 or notices[0].get('status') != 'free':
        return 'hold'
    raw = ET.tostring(h, encoding='unicode')
    if re.search(r'no[ -]?deriv|by[- ](?:nc[- ])?nd\b|research.only|all rights reserved',raw,re.I):
        return 'hold'
    urls = {s.replace('http:', 'https:').rstrip('/') for s in
            re.findall(r'https?://creativecommons\.org/[^"\s<>]+',raw)}
    a = notices[0]
    label = ' '.join(''.join(a.itertext()).split())
    if not urls and label == 'Public Domain':
        return 'pd'
    for k in ('by-nc-sa', 'by-sa', 'by'):
        target = CC + k + '/4.0'
        if urls == {target} and any(r.get('target','').replace('http:', 'https:').rstrip('/') == target
                                    for r in a.iter(NS+'ref')):
            if k == 'by-nc-sa' and 'BY-NC-SA 4.0' in label:
                return k
            if k in ('by-sa','by') and label == 'Published under a Creative Commons Attribution 4.0 International':
                # The linked legal terms specify ShareAlike on the by-sa subset.
                return k
    return 'hold'


def split(work, raw):
    key = work['id']
    root = xml(raw)
    if root.tag != NS+'teiCorpus' or not len(root) or any(d.tag != NS+'TEI' for d in root):
        raise ValueError('Invalid SCTA corpus')
    groups = defaultdict(list)
    held = []
    for n, doc in enumerate(root,1):
        k = grant(doc)
        if k == 'hold':
            held.append(dict(position=n,title=doc.findtext(f'.//{NS}titleStmt/{NS}title'),
                             notice=' '.join(''.join(doc.find(f'.//{NS}availability').itertext()).split())))
        else:
            groups[k].append(doc)
    url = BASE + key + '?format=xml'
    audit = dict(**work, url=url, sha256=sha(raw), bytes=len(raw), total=len(root), held=held, parts=[])
    rows = []
    for k,(licence,tier,suffix) in GRANTS.items():
        docs = groups.get(k)
        if not docs:
            continue
        corpus = ET.Element(NS+'teiCorpus')
        corpus.extend(docs)
        data = ET.tostring(corpus,encoding='utf-8',xml_declaration=True)
        if any(grant(d) != k for d in xml(data)):
            raise ValueError('Grant lost on serialization')
        source = 'https://scta.info/resource/'+key
        credit = 'Scholastic Commentaries and Texts Archive (SCTA). '+licence+'. See retained TEI headers for individual contributors.'
        note = f'{len(docs)}/{len(root)} components of the SCTA reading text. Grouped by licence in source order. Draft readings may contain errors.'
        if k == 'by-sa':
            note += ' Attribution label links to CC BY-SA 4.0. ShareAlike retained.'
        meta = dict(author_id=AUTHORS[key], author=work['author'], title=work['title'],
                    work='scta-'+key,source='scta-reading'+suffix,year='',credit=credit,
                    edition=f"SCTA selection ({len(docs)}/{len(root)} components, {licence})",
                    source_url=source,rights_uri=url if k=='pd' else CC+k+'/4.0/',rights_evidence=url)
        common,v,_ = materialize(meta,[(dict(variant='la-tei',format='xml',url=url),data)],
                                 'reading-text-tei',licence,note)[0]
        v.update(tier=tier,reader_id='scta.'+key+suffix,components=len(docs),total_components=len(root))
        audit['parts'].append(dict(id=v['reader_id'],path=v['path'],bytes=len(data),sha256=sha(data),
                                   licence=licence,tier=tier,components=len(docs),edition=meta['edition']))
        rows.append((common,v,data))
    return audit,rows


def collect(cache=None):
    works = {w['id']:w for w in json.loads((HERE/'scta_works.json').read_text())['works']
             if w.get('language')=='la' and not w.get('excluded_reason')}
    reg = dict(checked='2026-12-29', editions=[], excluded={'summahalensis':'Legacy ND conflict unresolved'})
    rows = []
    for key in AUTHORS:
        raw = (cache/'scta'/(key+'.xml')).read_bytes() if cache else fetch(BASE+key+'?format=xml','scta.info')
        item,parts = split(works[key],raw)
        reg['editions'].append(item)
        rows.extend(parts)
    return reg,rows


if __name__ == '__main__':
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--cached',type=Path)
    p.add_argument('--publish',action='store_true')
    args=p.parse_args()
    sc = HERE/'medieval_scta_doctrina_audit.json'
    review,rows=collect(args.cached)
    if review != json.loads(sc.read_text()) or len(rows)!=8:
        raise ValueError('SCTA source, licence or coverage changed')
    if args.publish:
        mirror(rows,sc)
    lt = HERE/'medieval_lta_doctrina_audit.json'
    review=json.loads(lt.read_text())
    rows=list(rows_from(review,args.cached))
    if not rows or len(rows)!=len(review['editions']):
        raise ValueError('Incomplete LTA batch')
    if args.publish:
        mirror(rows,lt)
