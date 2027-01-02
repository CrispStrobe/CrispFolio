"""Publish reviewed MED-45 texts with a single HF lease and independent read-back."""
import argparse
import gc
import json
from pathlib import Path
import re
import time

import abelard_opera
import hammer_archive
import hammer_readings
import rem_tauler
import scholastic_readings
import swiss_readings
from mirror_medieval_priority import materialize, publish, sha
from mirror_medieval_texts import snapshot
from publish_scta_priority import verify

AUDIT=Path(__file__).with_name('author_witness_audit.json')
PINS=AUDIT.with_name('author_witness_published.json')
PD='LicenseRef-Public-Domain'
GRANTS={'historical-author-ocr':PD,'hammer-readings':PD,'swiss-readings':PD,
        'rem-readings':'CC-BY-SA-4.0','medieval-readings':'CC-BY-SA-4.0',
        'scta':'CC-BY-NC-SA-4.0','author-expansion':'CC-BY-NC-4.0'}
HOLDS=[
    dict(id='M322_norm',reason='1849 placeholder-only references',url=rem_tauler.DETAILS),
    dict(id='MWB-Seuse',reason='Free access without explicit reuse terms',
         url='https://mwb.adwmainz.net/exist/apps/mwb/pages/texts/Seuse.xml'),
    dict(id='MWB-Tauler',reason='No explicit electronic redistribution terms',
         url='https://mhdwb-online.de/Etexte/PDF/TAULER.pdf'),
    dict(id='Cousin-Abelard',reason='Wikisource credits a research-only upstream transcription',
         revisions=[170172,170190,170059],url='https://individual.utoronto.ca/pking/resources/'),
    dict(id='BSB-Hammer',reason='NoC-NC notice on corresponding digitizations. Do not treat as unrestricted.',
         identifiers=['bub_gb_FQ1RAAAAcAAJ','bub_gb_kZFMAAAAcAAJ']),
]


def convert(collection, pair):
    m,raw=pair
    ocr=collection=='historical-author-ocr'
    suffix='-'+m['reading'] if 'reading' in m else ''
    ident=m.get('reader_id',collection+'.'+m['work']+suffix)
    fmt='txt' if ocr else 'xml'
    variant=m['language']+('-ocr' if ocr else '-tei')
    if not re.fullmatch(r'[a-z0-9-]+\.[a-z0-9-]+',ident):
        raise ValueError('invalid reader ID '+ident)
    common,v,data=materialize(m,[(dict(variant=variant,format=fmt,url=m['download_url']),raw)],
                              m['quality'],m['licence'],m['notes'])[0]
    common[2]['collection']=ident.split('.')[0]
    v.update(language=m['language'],tier=m['tier'],reader_id=ident)
    for k in ('source_bytes','source_sha256','source_digest_scope','components','paragraphs','pages',
              'stanzas','distinct_notes','reading','blocks','first','last','source_pages','references_sha256',
              'prose_paragraphs','verse_lines','source_revision','edition_url','archive_date','provider_sha1'):
        if k in m:
            v[k]=m[k]
    return common,v,data


def reviewed(rows):
    seen=set()
    paths=set()
    entries=[]
    for common,v,raw in rows:
        ident=v['reader_id']
        collection=ident.split('.')[0]
        if ident in seen or v['path'] in paths:
            raise ValueError('duplicate payload '+ident)
        seen.add(ident)
        paths.add(v['path'])
        if (v['licence']!=GRANTS[collection] or v['tier']!=('A' if v['licence']==PD else 'B')
                or v['format']!=('txt' if collection=='historical-author-ocr' else 'xml')
                or v['bytes']!=len(raw) or v['sha256']!=sha(raw)
                or not all(common[2]['rights'].values())):
            raise ValueError('invalid reviewed payload '+ident)
        # Bind every source field including credit, rights evidence, scope and
        # component fingerprints, not only the derived TEI.
        digest=sha(json.dumps([common,v],ensure_ascii=False,sort_keys=True).encode())
        entries.append(dict(id=ident,path=v['path'],bytes=len(raw),sha256=v['sha256'],
                            source_sha256=v.get('source_sha256',v['sha256']),licence=v['licence'],
                            metadata_sha256=digest))
    return entries


def acquire(gams,cached=None):
    def folder(s):
        return cached/s if cached else None
    local=folder('author-fourth')
    # Avoid building the large SCTA XML trees while extracting PDF pages.
    rows=[convert('hammer-readings',p) for p in hammer_readings.acquire(local)]
    rows.extend(convert('medieval-readings',p) for p in scholastic_readings.acquire(folder('scot-new')))
    gc.collect()
    print('Checked proofread books and scholastic sources',flush=True)
    rows.extend(convert('swiss-readings',p) for p in swiss_readings.acquire(folder('swiss-new')))
    print('Checked historical German editions',flush=True)
    rows.extend(convert('rem-readings',p) for p in rem_tauler.acquire(folder('mystics-new')))
    gc.collect()
    print('Checked ReM references',flush=True)
    letters,ocr=hammer_archive.acquire(gams,local)
    rows.extend(letters)
    rows.extend(convert('historical-author-ocr',p) for p in ocr)
    rows.extend(convert('historical-author-ocr',p) for p in abelard_opera.acquire(folder('scot-new')))
    return rows


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--cached',type=Path)
    parser.add_argument('--output',type=Path)
    actions=parser.add_mutually_exclusive_group()
    actions.add_argument('--audit',action='store_true')
    actions.add_argument('--publish',action='store_true')
    actions.add_argument('--revision')
    parser.add_argument('--integrate',action='store_true')
    args=parser.parse_args()
    if args.audit:
        if not args.cached:
            parser.error('audit requires reviewed local samples')
        audit=dict(schema=1,gams=hammer_archive.review(args.cached/'author-fourth'),held=HOLDS)
    else:
        audit=json.loads(AUDIT.read_text())
    rows=acquire(audit['gams'],args.cached)
    entries=reviewed(rows)
    if args.audit:
        audit['entries']=entries
        AUDIT.write_text(json.dumps(audit,ensure_ascii=False,indent=2)+'\n')
    elif entries!=audit['entries']:
        for a,b in zip(entries,audit['entries']):
            if a!=b:
                print('Source changed',a['id'],a['sha256'],b['sha256'])
        raise ValueError('reviewed editions changed')
    print('Validated',len(entries),'reader texts',sum(v['bytes'] for _,v,_ in rows),'bytes',flush=True)
    receipt=json.dumps(dict(registry=audit,published=[v for _,v,_ in rows]),ensure_ascii=False,indent=2).encode()
    receipt_path='audit/'+snapshot(receipt)
    print('Expected',receipt_path,flush=True)
    if args.output:
        args.output.mkdir(parents=True,exist_ok=True)
        for _,v,raw in rows:
            (args.output/(v['reader_id']+'.'+v['format'])).write_bytes(raw)
        (args.output/'receipt.json').write_bytes(receipt)
        (args.output/'reader.json').write_text(json.dumps([dict(id=v['reader_id'],language=v['language'],
            author=c[0]['name'],title=c[1]['title'],edition=c[2]['title'],licence=v['licence'],credit=v['credit'],
            url=c[2]['url'],notes=v['notes'],path=v['path'],bytes=v['bytes'],sha256=v['sha256']) for c,v,_ in rows],
            ensure_ascii=False))
    if args.publish:
        from huggingface_hub.utils import HfHubHTTPError
        for attempt in range(3):
            try:
                revision=publish(rows,AUDIT)
                break
            except HfHubHTTPError as e:
                if attempt==2 or e.response.status_code not in (409,412):
                    raise
                time.sleep(3*(attempt+1))
    elif args.revision:
        revision=args.revision
    else:
        return
    batch=verify(revision,receipt_path,audit,rows)
    print('Independent verification passed',len(batch['files']),revision,receipt_path,flush=True)
    if args.integrate:
        if PINS.exists() and json.loads(PINS.read_text())!=batch:
            raise ValueError('existing verified pins differ')
        PINS.write_text(json.dumps(batch,ensure_ascii=False,indent=2)+'\n')


if __name__=='__main__':
    main()
