#!/usr/bin/env python3
"""Seven individually licensed DCGAS witnesses related to ALCorpus.
Preserve raw bytes; generate a rights-checked catalog supplement. Tier B only."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import xml.etree.ElementTree as ET

BASE='https://www.graeco-arabic-studies.org/fileadmin/user_upload/xml_files/'
RIGHTS='https://creativecommons.org/licenses/by-sa/4.0/'
LICENCE='CC-BY-SA-4.0'
PUBLISHER='A Digital Corpus for Graeco-Arabic Studies (DCGAS)'
NS='{http://www.tei-c.org/ns/1.0}'
XML_LANG='{http://www.w3.org/XML/1998/namespace}lang'
REGISTRY=Path(__file__).with_name('alcorpus_supplement.json')
SPECS={
 'gal_deelem-transl-ar1.xml':('galen','Galen','de-elementis','On the Elements','ar','translation-of',['alcorpus-galen-elem.la'],'whole work'),
 'gal_deelem-orig-gr1.xml':('galen','Galen','de-elementis','On the Elements','grc','translation-of',['alcorpus-galen-elem.la'],'whole work'),
 'gal_decris-orig-gr1.xml':('galen','Galen','de-crisibus','On Crises','grc','translation-of',['alcorpus-galen-crisi.la'],'whole work'),
 'gal_detemp-orig-gr1.xml':('galen','Galen','de-temperamentis','On the Temperaments','grc','translation-of',['alcorpus-galen-complexion.la'],'whole work'),
 'gal_desimplmedtempetfac-orig-gr1.xml':('galen','Galen','de-simplicium-medicamentorum','On Simple Medicines','grc','translation-fragment-of',['alcorpus-galen-simplmed1-5.la','alcorpus-galen-simplmed6.la'],'Greek whole work; Latin books 1–5 and 6 separately'),
 'arist_deinterpret-transl-ar1.xml':('aristotle','Aristotle','int','De Interpretatione','ar','commentary-on',['alcorpus-aver-mcint.ar','alcorpus-aver-mcint.la'],'base work, not Averroes commentary'),
 'arist_poetica-transl-ar1.xml':('aristotle','Aristotle','poet','Poetics','ar','commentary-on',['alcorpus-aver-mcpoet.la'],'base work, not Averroes commentary'),
}

def sha(data):return hashlib.sha256(data).hexdigest()
def txt(el):return ' '.join(''.join(el.itertext()).split()) if el is not None else ''

def record(name,raw):
    if name not in SPECS or len(raw)>8_000_000 or b'<!DOCTYPE' in raw.upper() or b'<!ENTITY' in raw.upper():raise ValueError('unsafe or unlisted TEI')
    a,author,w,title,lang,rel,related,scope=SPECS[name]
    root=ET.fromstring(raw);header=root.find(NS+'teiHeader')
    if root.tag!=NS+'TEI' or header is None:raise ValueError('not namespaced TEI')
    pub=header.find('.//'+NS+'publicationStmt')
    if pub is None or txt(pub.find(NS+'distributor'))!=PUBLISHER or txt(pub.find(NS+'date'))!='2025':raise ValueError('publisher/date not verified')
    licences=pub.findall(NS+'availability/'+NS+'licence')
    if len(licences)!=1 or licences[0].get('target')!=RIGHTS:raise ValueError('rights not verified')
    text=root.find(NS+'text');body=text.find(NS+'body')
    if text.get(XML_LANG)!=('gr' if lang=='grc' else lang) or body is None or len(txt(body))<500:raise ValueError('body language/extent mismatch')
    script=r'[\u0370-\u03ff\u1f00-\u1fff]' if lang=='grc' else r'[\u0621-\u064a]'
    if len(re.findall(script,txt(body)))<500:raise ValueError('expected script absent')
    ts=header.find('.//'+NS+'titleStmt');bibl=txt(header.find('.//'+NS+'sourceDesc'))
    titles=[{'lang':t.get(XML_LANG),'title':txt(t)} for t in ts.findall(NS+'title') if txt(t)]
    contributors=[{'role':txt(r.find(NS+'resp')),'names':[txt(n) for n in r if n.tag in (NS+'name',NS+'orgName')]} for r in header.findall('.//'+NS+'respStmt')]
    if not bibl or not titles or not any(c['names'] for c in contributors):raise ValueError('attribution absent')
    credit=PUBLISHER+' (2025); '+bibl+'; '+'; '.join(c['role']+': '+', '.join(c['names']) for c in contributors)+'; '+RIGHTS
    s='dcgas-2025-'+name.removesuffix('.xml').replace('_','-');sid=f'{a}/{w}/{s}';vid=lang+'-tei';path=f'authors/{sid}/{vid}.xml'
    notes=scope+'; original scholarly TEI, optional Tier B. Relation is work-level only.'
    source=dict(id=sid,author=a,work=w,source=s,title=title,publisher=PUBLISHER,year='2025',licence=LICENCE,tier='B',credit=credit,url=BASE+name,collection='dcgas-supplement',quality='scholarly-tei',rights={'uri':RIGHTS,'evidence':'Individual TEI publicationStmt/availability/licence'},bibliography=bibl,contributors=contributors,editorial=txt(header.find('.//'+NS+'editorialDecl')),alternate_titles=titles,notes=notes)
    variant=dict(id=f'{sid}/{vid}',author=a,work=w,source=s,variant=vid,path=path,language=lang,format='xml',licence=LICENCE,tier='B',credit=credit,bytes=len(raw),sha256=sha(raw),quality='scholarly-tei',source_url=BASE+name,notes=notes)
    return dict(authors=dict(id=a,name=author,works_path=f'authors/{a}/works'),works=dict(id=f'{a}/{w}',author=a,work=w,title=title,directory=f'authors/{a}/works/{w}'),sources=source,variants=variant,relationship={'alcorpus_editions':related,'relation_from_alcorpus':rel,'scope':scope,'status':'work-level only'})

def acquire(cache,output):
    result=[]
    for name in sorted(SPECS):
        raw=(cache/name).read_bytes();r=record(name,raw);p=output/r['variants']['path'];p.parent.mkdir(parents=True,exist_ok=True)
        if p.exists() and p.read_bytes()!=raw:raise ValueError('payload collision')
        p.write_bytes(raw);result.append(r)
    return {'schema':1,'licence':LICENCE,'tier':'B','records':result}

def restore(output,tables,registry=REGISTRY):
    from mirror_dcgas_arabic import merge
    raw=registry.read_bytes();reg=json.loads(raw);recs=reg['records']
    audit=output/'audit'/('alcorpus-supplement-'+sha(raw)+'.json')
    paths=[output/r['variants']['path'] for r in recs]
    if not audit.exists() and not any(p.exists() for p in paths):
        previous=output/'catalog'/'variants.jsonl'
        expected={r['variants']['id'] for r in recs}
        if previous.is_file() and any(json.loads(line)['id'] in expected for line in previous.read_text().splitlines() if line.strip()):
            raise ValueError('previous supplement catalog exists but staged data are absent')
        return 0
    if not audit.is_file() or audit.read_bytes()!=raw:raise ValueError('supplement audit absent or changed')
    for r,p in zip(recs,paths,strict=True):
        if not p.is_file() or record(r['variants']['source_url'].rsplit('/',1)[-1],p.read_bytes())!=r:raise ValueError('supplement payload mismatch '+str(p))
    merge(tables,{},recs)
    return len(recs)

def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('cache',type=Path);p.add_argument('output',type=Path);p.add_argument('--publish',action='store_true');a=p.parse_args()
    reg=acquire(a.cache,a.output);raw=(json.dumps(reg,ensure_ascii=False,indent=2,sort_keys=True)+'\n').encode()
    if a.publish:
        from mirror_dcgas_arabic import publish
        if REGISTRY.read_bytes()!=raw:raise ValueError('registry mismatch; refusing publication')
        publish(a.output,reg['records'],raw,audit_prefix='alcorpus-supplement',message='ALCorpus related DCGAS Greek and Arabic Tier B supplement')
    else:print(raw.decode(),end='')
if __name__=='__main__':main()
