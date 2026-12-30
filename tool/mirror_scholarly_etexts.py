"""Edition-specific scholarly e-text acquisition; no OCR or image downloads.

The allowlist binds exact source bytes. Historical reading selections preserve
every character and structural node of the selected bodies; changes to source,
selection, or grant fail closed. XML entities / external subsets are not loaded.
"""
import argparse
import copy
import gzip
import json
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import re
import urllib.request
from xml.etree import ElementTree as ET

from mirror_medieval_priority import materialize, publish, sha
from mirror_medieval_texts import REPO, TABLES, load_jsonl, snapshot

AUDIT = Path(__file__).with_name('scholarly_etext_audit.json')
PINS = AUDIT.with_name('scholarly_etext_published.json')
NS = '{http://www.tei-c.org/ns/1.0}'
XML_LANG = '{http://www.w3.org/XML/1998/namespace}lang'
PD = 'LicenseRef-Public-Domain'
GRANTS = {'CC0-1.0': 'https://creativecommons.org/publicdomain/zero/1.0/',
          'CC-BY-4.0': 'https://creativecommons.org/licenses/by/4.0/',
          'CC-BY-3.0': 'https://creativecommons.org/licenses/by/3.0/',
          PD: 'https://creativecommons.org/publicdomain/mark/1.0/'}
DBNL_DOCTYPE = b'<!DOCTYPE TEI.2 PUBLIC "-//DBNL//DTD TEI.2 XML//NL" "https://www.dbnl.org/xml/dtd/teixlite.dtd">'
ET.register_namespace('', NS[1:-1])


def get(url):
    with urllib.request.urlopen(urllib.request.Request(url, headers={
            'User-Agent': 'CrispFolio scholarly edition mirror/1.0'}), timeout=120) as f:
        return f.read()


def xml(raw, source):
    if source in ('dbnl','cme'):
        declaration = DBNL_DOCTYPE if source=='dbnl' else b'<!DOCTYPE ETS SYSTEM "http://www.textpartnership.net/docs/code/eebo2prf.xml.dtd">'
        if raw.count(declaration) != 1:
            raise ValueError('unexpected legacy doctype')
        raw = raw.replace(declaration, b'', 1)
    if re.search(rb'<!\s*(DOCTYPE|ENTITY)\b', raw, re.I):
        raise ValueError('unexpected external XML declaration')
    return ET.fromstring(raw)


def string(node):
    return ' '.join(' '.join(node.itertext()).split()) if node is not None else ''


def body(root, source):
    path = {'croala': NS+'text/'+NS+'body', 'dbnl': 'text/body',
            'cme': 'EEBO/TEXT/BODY', 'rbt': NS+'text/'+NS+'body'}[source]
    node = root.find(path)
    if node is None or not string(node):
        raise ValueError('missing reading body')
    return node


def normalize_cme(node):
    """Adapt legacy Michigan ETS upper-case tags to TEI without editing text."""
    node = copy.deepcopy(node)
    for x in node.iter():
        key = x.tag.lower()
        # TEI permits generic divs, with original level recorded.
        level = re.fullmatch(r'div([1-9])', key)
        x.tag = NS+('div' if level else key)
        x.attrib = {k.lower(): v for k,v in x.attrib.items()}
        if level:
            x.set('subtype', 'source-div'+level[1])
    return node


def selected_xml(root, item):
    source = item['provider']
    if source == 'croala':
        if root.tag != NS+'TEI':
            raise ValueError('not CroALa TEI')
        # Preserve every upstream byte, including inline historical quotations,
        # editorial readings, original metadata and notes.
        return None, len(string(body(root, source)).split())
    if source == 'rbt':
        return rbt_latin(root, item)
    if 'group_index' in item or 'group_path' in item:
        group_path = item.get('group_path')
        index = item.get('group_index')
        if (source != 'cme' or group_path not in ('EEBO/TEXT/GROUP', 'EEBO/GROUP')
                or type(index) is not int or index < 0
                or root.find('EEBO/TEXT/BODY') is not None):
            raise ValueError('invalid explicit CME grouped reading')
        group = root.find(group_path)
        if (group is None or any(x.tag != 'TEXT' for x in group)
                or index >= len(group)):
            raise ValueError('grouped CME witness changed')
        witness = group[index]
        if len(witness.findall('BODY')) != 1 or witness.get('LANG', 'enm').lower() not in ('enm','eng'):
            raise ValueError('not an explicit Middle English reading body')
        b = witness.find('BODY')
        if not string(b):
            raise ValueError('empty grouped CME reading')
    else:
        b = body(root, source)
    if 'reading_paths' in item:
        if source != 'cme' or 'indices' in item:
            raise ValueError('nested selection requires CME and no competing indices')
        paths = item['reading_paths']
        if (not paths or paths != sorted(paths) or len({tuple(p) for p in paths}) != len(paths)
                or any(not p or any(type(i) is not int or i < 0 for i in p) for p in paths)
                or any(p == q[:len(p)] for p in paths for q in paths if p != q)):
            raise ValueError('invalid or overlapping reading paths')
        chosen = []
        for path in paths:
            node = b
            for i in path:
                if i >= len(node):
                    raise ValueError('nested reading path outside source')
                node = node[i]
            if not re.fullmatch(r'DIV[1-9]', node.tag):
                raise ValueError('nested reading selection must be an explicit division')
            chosen.append(node)
    else:
        indices = item['indices']
        if sorted(set(indices)) != indices or not indices or indices[-1] >= len(b) or indices[0]<0:
            raise ValueError('invalid explicit reading selection')
        chosen = [b[i] for i in indices]
    # Source XML may include separate modern introductions, glossaries or
    # translated tracks. Only the exact reviewed historical sections go in the
    # reader. Source header is kept (legacy tag normalization solely for CME).
    doc = ET.Element(NS+'TEI' if source=='cme' else 'TEI')
    header = root.find('HEADER' if source=='cme' else 'teiHeader')
    if header is None:
        raise ValueError('missing original header')
    if source=='cme':
        header = normalize_cme(header)
        header.tag=NS+'teiHeader'
        for node in header.iter():
            if node.tag == NS+'filedesc': node.tag=NS+'fileDesc'
            if node.tag == NS+'titlestmt': node.tag=NS+'titleStmt'
            if node.tag == NS+'publicationstmt': node.tag=NS+'publicationStmt'
            if node.tag == NS+'sourcedesc': node.tag=NS+'sourceDesc'
    else:
        header=copy.deepcopy(header)
    doc.append(header)
    ns=NS if source=='cme' else ''
    out=ET.SubElement(ET.SubElement(doc,ns+'text',{XML_LANG:item['language']}),ns+'body')
    for node in chosen:
        out.append(normalize_cme(node) if source=='cme' else copy.deepcopy(node))
    # All selected text nodes must survive byte-for-byte as Unicode content,
    # including punctuation, abbreviations, notes and whitespace.
    if ''.join(out.itertext()) != ''.join(''.join(n.itertext())+(n.tail or '') for n in chosen):
        raise ValueError('reading selection changed source characters')
    return ET.tostring(doc,encoding='utf-8',xml_declaration=True), len(string(out).split())


def rbt_latin(root, item):
    """Isolate the audited Latin source segments, never the translated track.

    Each segment becomes a paragraph with its original stable id; chapter
    attributes survive, and only inter-segment XML formatting is discarded.
    Reading divisions and apparatus lemmas are deliberately unsupported here.
    """
    if root.tag != NS+'TEI' or item['language'] != 'la':
        raise ValueError('not Latin RBT TEI')
    header = root.find(NS+'teiHeader')
    if header is None:
        raise ValueError('missing RBT header')
    b = body(root, 'rbt')
    xid = '{http://www.w3.org/XML/1998/namespace}id'
    segments = [x for x in b.iter(NS+'seg')
                if x.get(XML_LANG)=='la' and x.get('type')=='source']
    ids = [x.get(xid) for x in segments]
    if not ids or any(not x for x in ids) or len(set(ids))!=len(ids) or ids!=item['segment_ids']:
        raise ValueError('RBT Latin track changed')
    if any(len(x) or not x.text or not x.text.strip() for x in segments):
        raise ValueError('unsupported nested RBT source')
    parents = {child:parent for parent in b.iter() for child in parent}
    doc = ET.Element(NS+'TEI')
    doc.append(copy.deepcopy(header))
    out = ET.SubElement(ET.SubElement(doc,NS+'text',{XML_LANG:'la'}),NS+'body')
    last = None
    target = None
    seen = set()
    for x in segments:
        chapter = parents[parents[x]]
        if parents[x].tag!=NS+'ab' or chapter.tag!=NS+'div' or not chapter.get(xid):
            raise ValueError('unexpected RBT chapter structure')
        if chapter is not last:
            if chapter in seen:
                raise ValueError('discontinuous RBT chapter')
            seen.add(chapter)
            target=ET.SubElement(out,NS+'div',dict(chapter.attrib))
            last=chapter
        p=ET.SubElement(target,NS+'p',{k:v for k,v in x.attrib.items() if k != 'type'})
        p.text=x.text
    if [p.text for p in out.iter(NS+'p')]!=[x.text for x in segments]:
        raise ValueError('RBT reading text changed')
    return ET.tostring(doc,encoding='utf-8',xml_declaration=True), sum(len(x.text.split()) for x in segments)


def check_grant(root, item, rights=None):
    provider = item['provider']; licence=item['licence']
    if licence not in GRANTS:
        raise ValueError('unknown approved grant')
    if provider=='croala':
        p=root.find('.//'+NS+'publicationStmt')
        if p is None: raise ValueError('no publication statement')
        text=string(p)
        if re.search(r'non.?commercial|share.?alike|no.?derivatives|namensnennung|all rights reserved',text,re.I):
            raise ValueError('conflicting component grant')
        exact='CC0-1.0' if 'CC0 1.0 Universal Licence applies to this document' in text else (
              'CC-BY-3.0' if 'CC BY 3.0' in text else 'CC-BY-4.0')
        if exact != licence: raise ValueError('changed component licence')
    elif provider=='dbnl':
        if not rights or not re.search(rb'Je mag het werk downloaden, printen en verder verspreiden',rights):
            raise ValueError('DBNL reuse terms absent')
        if licence != PD or b'Auteursrechtvrij' not in rights:
            raise ValueError('DBNL public-domain grant absent')
    elif provider=='rbt':
        pub=root.find('.//'+NS+'publicationStmt')
        availability=pub.find(NS+'availability') if pub is not None else None
        grant=availability.find(NS+'licence') if availability is not None else None
        if (licence!='CC-BY-4.0' or grant is None or grant.get('target')!=GRANTS[licence]
                or 'The Latin text is in the public domain.' not in string(availability)
                or 'notes and editorial matter are licensed under CC BY 4.0' not in string(availability)
                or string(pub.find(NS+'publisher'))!='Regula Benedicti Trust'):
            raise ValueError('RBT edition-specific grant absent')
    elif provider=='cme':
        text=string(root.find('.//PUBLICATIONSTMT'))
        if licence!=PD or not all(t in text for t in ('public domain, free of known restrictions',
                 'copy, modify, distribute and perform the work, even for commercial purposes')):
            raise ValueError('CME edition-specific reuse grant absent')
    else:
        raise ValueError('unknown provider')


def check_review(item, digest):
    """Require the independent comparison evidence for reviewed RBT source tracks."""
    if item['provider'] != 'rbt':
        return
    ev=item.get('collation',{})
    n,r,m=(ev.get(k,0) for k in ('source_words','reference_words','matched_words'))
    if (ev.get('source_sha256')!=digest or not re.fullmatch(r'[a-f0-9]{64}',ev.get('reference_sha256',''))
            or not re.fullmatch(r'[a-f0-9]{40}',ev.get('reference_revision',''))
            or not ev.get('reference_path') or not (0<m<=min(n,r))
            or m/n<.99 or m/r<.94
            or ev.get('source_match_fraction')!=m/n or ev.get('reference_match_fraction')!=m/r):
        raise ValueError('RBT independent review evidence absent or below threshold')


def payload(item, raw, rights=None, *, reviewing=False):
    if not reviewing and (len(raw)!=item['source_bytes'] or sha(raw)!=item['source_sha256']):
        raise ValueError('source changed '+item['id'])
    check_review(item,sha(raw))
    root=xml(raw,item['provider'])
    check_grant(root,item,rights)
    selection, count=selected_xml(root,item)
    data=raw if selection is None else selection
    # Exact gzip bytes are independent of filename and wall clock.
    packed=gzip.compress(data,compresslevel=9,mtime=0)
    if count<100:
        raise ValueError('empty or tiny reading '+item['id'])
    if not reviewing and (count!=item['body_units'] or sha(data)!=item['uncompressed_sha256']):
        raise ValueError('reader selection changed '+item['id'])
    return packed_row(item,packed,count,sha(raw),len(raw))


def packed_row(item,packed,count,source_sha,source_bytes):
    meta=dict(author_id=item['author_id'], author=item['author'],work=item['work'],
              source=item['provider'],title=item['title'],edition=item['edition'],
              year=item['year'],credit=item['credit'],source_url=item['edition_url'],
              rights_uri=item['rights_uri'],rights_evidence=item['rights_evidence'])
    common,v,data=materialize(meta,[({'variant':item['language']+'-tei','format':'xml.gz',
               'url':item['url']},packed)],item['quality'],item['licence'],item['notes'])[0]
    common[2]['collection']='scholarly-etexts'
    v.update(language=item['language'],tier='A',reader_id='scholarly-etexts.'+item['id'],
             source_sha256=source_sha,source_bytes=source_bytes,body_units=count,
             uncompressed_sha256=sha(gzip.decompress(data)))
    return common,v,data


def acquire(audit, cached=None):
    selected=[e for e in audit['editions'] if e['decision']=='publish-tier-a']
    requests={}
    for item in selected:
        requests[item['cache']]=item['url']
        if item['provider']=='dbnl':
            requests[item['rights_cache']]=item['rights_evidence']
    def fetch(pair):
        name,url=pair
        return name,(cached/name).read_bytes() if cached else get(url)
    with ThreadPoolExecutor(max_workers=3) as pool:
        raw=dict(pool.map(fetch,requests.items()))
    rows=[payload(item,raw[item['cache']],raw.get(item.get('rights_cache'))) for item in selected]
    if len({v['path'] for _,v,_ in rows})!=len(rows) or len({v['reader_id'] for _,v,_ in rows})!=len(rows):
        raise ValueError('duplicate payload')
    if not rows: raise ValueError('empty reviewed batch')
    return rows


def stage(audit, cached, directory):
    """Build a bounded-chunk archive only from rights-checked source selections."""
    import io
    import zipfile
    rows=acquire(audit,cached)
    archive=io.BytesIO()
    with zipfile.ZipFile(archive,'w',compression=zipfile.ZIP_STORED) as z:
        for _,v,data in rows:
            z.writestr(v['reader_id']+'.gz',data)
    directory.mkdir(parents=True,exist_ok=True)
    data=archive.getvalue()
    for i in range(0,len(data),384*1024):
        (directory/f'part-{i//(384*1024):03d}').write_bytes(data[i:i+384*1024])


def staged_rows(audit,directory):
    """Review was performed locally; verify exact staged bytes against its audit."""
    import io
    import zipfile
    parts=sorted(directory.glob('part-*'))
    if not parts or [p.name for p in parts]!=[f'part-{i:03d}' for i in range(len(parts))]:
        raise ValueError('incomplete staged archive')
    selected=[e for e in audit['editions'] if e['decision']=='publish-tier-a']
    rows=[]
    with zipfile.ZipFile(io.BytesIO(b''.join(p.read_bytes() for p in parts))) as z:
        if sorted(z.namelist())!=sorted('scholarly-etexts.'+e['id']+'.gz' for e in selected):
            raise ValueError('unexpected staged files')
        for e in selected:
            check_review(e,e['source_sha256'])
            packed=z.read('scholarly-etexts.'+e['id']+'.gz')
            if (len(packed)!=e['bytes'] or sha(packed)!=e['sha256']
                    or sha(gzip.decompress(packed))!=e['uncompressed_sha256']
                    or e['licence'] not in GRANTS):
                raise ValueError('staged exact-byte or grant mismatch '+e['id'])
            row=packed_row(e,packed,e['body_units'],e['source_sha256'],e['source_bytes'])
            if row[1]['path']!=e['path']:
                raise ValueError('staged path mismatch')
            rows.append(row)
    return rows


def receipt_bytes(audit,rows):
    return json.dumps(dict(registry=audit,published=[v for _,v,_ in rows]),indent=2,ensure_ascii=False).encode()


def verify(revision, receipt, audit, rows):
    if not re.fullmatch('[a-f0-9]{40}',revision) or not re.fullmatch('audit/medieval_[a-f0-9]{64}\\.json',receipt):
        raise ValueError('invalid immutable HF identity')
    def remote(path):
        return get(f'https://huggingface.co/datasets/{REPO}/resolve/{revision}/{path}')
    receipt_raw=remote(receipt)
    record=json.loads(receipt_raw)
    if receipt!='audit/'+snapshot(receipt_raw) or record['registry']!=audit:
        raise ValueError('receipt mismatch')
    recorded=record['published']
    if len(recorded)!=len(rows):
        raise ValueError('receipt work count mismatch')
    # Compression libraries differ across hosts. Verify exact source/selected
    # bytes locally and the actual published gzip bytes against their receipt.
    for (_,v,_),r in zip(rows,recorded):
        if {k:x for k,x in v.items() if k not in ('sha256','bytes')} != {k:x for k,x in r.items() if k not in ('sha256','bytes')}:
            raise ValueError('receipt metadata mismatch '+v['path'])
    tables={t:load_jsonl(remote('catalog/'+t+'.jsonl')) for t in TABLES}
    manifest=load_jsonl(remote('manifest.jsonl'))
    def check(row):
        (common,_,raw),v=row
        compressed=remote(v['path'])
        if len(compressed)!=v['bytes'] or sha(compressed)!=v['sha256'] or gzip.decompress(compressed)!=gzip.decompress(raw):
            raise ValueError('independent exact payload mismatch '+v['path'])
        for t,r in zip(TABLES,[*common,v]):
            old=tables[t].get(r['id'])
            if old is None or (t in ('sources','variants') and old!=r):
                raise ValueError('catalogue mismatch '+r['id'])
        expected_man=dict(id=v['id'],author=tables['authors'][common[0]['id']],
            work=tables['works'][common[1]['id']],source=common[2],
            variant={k:value for k,value in v.items() if k not in ('author','work','source')})
        if manifest.get(v['id'])!=expected_man:
            raise ValueError('manifest mismatch '+v['id'])
        return dict(id=v['reader_id'],language=v['language'],author=common[0]['name'],
            title=common[1]['title'],edition=common[2]['title'],licence=v['licence'],
            credit=v['credit'],url=common[2]['url'],notes=v['notes'],path=v['path'],
            bytes=v['bytes'],sha256=v['sha256'],source_sha256=v['source_sha256'],
            tier=v['tier'],body_units=v['body_units'])
    with ThreadPoolExecutor(max_workers=3) as pool:
        files=list(pool.map(check,zip(rows,recorded)))
    print('Independent scholarly e-text verification passed',len(files),flush=True)
    return dict(revision=revision,receipt=receipt,files=files)


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--batch',help='Optional independently reviewed batch name (e.g. wave2)')
    parser.add_argument('--cached',type=Path)
    parser.add_argument('--stage',type=Path)
    parser.add_argument('--staged',type=Path)
    parser.add_argument('--publish',action='store_true')
    parser.add_argument('--revision')
    parser.add_argument('--receipt')
    parser.add_argument('--integrate',action='store_true')
    args=parser.parse_args()
    if args.batch and not re.fullmatch(r'[a-z0-9][a-z0-9-]*',args.batch):
        raise ValueError('invalid batch name')
    audit_path=AUDIT.with_name(f'scholarly_etext_{args.batch}_audit.json') if args.batch else AUDIT
    pins_path=audit_path.with_name(audit_path.name.replace('_audit.json','_published.json'))
    audit=json.loads(audit_path.read_text())
    if args.stage:
        if not args.cached: raise ValueError('--stage requires the original reviewed source cache')
        stage(audit,args.cached,args.stage)
        return
    rows=staged_rows(audit,args.staged) if args.staged else acquire(audit,args.cached)
    receipt='audit/'+snapshot(receipt_bytes(audit,rows))
    print('Validated',len(rows),'texts',sum(v['bytes'] for _,v,_ in rows),'compressed bytes',receipt,flush=True)
    revision=args.revision
    if args.publish:
        from huggingface_hub.utils import HfHubHTTPError
        for attempt in range(3):
            try: revision=publish(rows,audit_path);break
            except HfHubHTTPError as e:
                if attempt==2 or e.response.status_code not in (409,412):raise
    if revision:
        if not args.publish and not args.receipt: raise ValueError('exact remote receipt required')
        pins=verify(revision,args.receipt or receipt,audit,rows)
        if args.integrate:
            # Preserve the exact receipt for offline catalogue-generation checks.
            receipt_path=args.receipt or receipt
            raw=get(f'https://huggingface.co/datasets/{REPO}/resolve/{revision}/{receipt_path}')
            if receipt_path!='audit/'+snapshot(raw):
                raise ValueError('receipt changed after verification')
            pins_path.with_name(pins_path.name.replace('_published.json','_receipt.json')).write_bytes(raw)
            pins_path.write_text(json.dumps(pins,indent=2,ensure_ascii=False)+'\n')
        print('Verified HF revision:',revision,flush=True)


if __name__=='__main__':main()
