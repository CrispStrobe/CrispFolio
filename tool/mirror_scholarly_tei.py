"""Reproducibly acquire two born-digital scholarly TEI editions.

Only the transcription/translation is mirrored, not facsimile images. HumaReC
is CC BY 4.0, CERES is CC BY-SA 4.0. No automatic vocalization or OCR.
"""
import argparse
from collections import Counter
import hashlib
import json
from pathlib import Path
import re
import urllib.request
from urllib.parse import urlparse
import xml.etree.ElementTree as ET

from mirror_hq_etext import pointing

ROOT = Path(__file__).parent
REGISTRY = ROOT / 'scholarly_tei_works.json'
NS = '{http://www.tei-c.org/ns/1.0}'
ID = '{http://www.w3.org/XML/1998/namespace}id'
HUMA_README_GRANT = 'The transcription is under the license CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/)'
CERES_RIGHTS = 'http://creativecommons.org/licenses/by-sa/4.0/'
HUMA_RIGHTS = 'https://creativecommons.org/licenses/by/4.0/'
HUMA_LANGS = {'gr':'grc','la':'la','ar':'ar'}
HUMA_BOOKS = {'B06_Rom_Humarec.xml':'romans','B07_1Cor_Humarec.xml':'1-corinthians',
              'B09_Gal_Humarec.xml':'galatians','B13_1Thes_Humarec.xml':'1-thessalonians'}
HOSTS = {'raw.githubusercontent.com', 'git.noc.ruhr-uni-bochum.de'}
CREDIT_H = ('Sara Schulthess (transcription and TEI encoding); HumaReC, DH+ and Swiss Institute of Bioinformatics; '
            'Claire Clivaz (director); Marciana Gr. Z. 11 (379), estimated 12th–13th century. '
            'CC BY 4.0 https://creativecommons.org/licenses/by/4.0/. Reading text derived from the supplied TEI.')
CREDIT_C = ('Walter Edward Young (edition and translation), Frederik Elwert and Walter Edward Young (TEI encoding); '
            'Center for Religious Studies, Bochum, 2019. CC BY-SA 4.0 https://creativecommons.org/licenses/by-sa/4.0/. '
            'Reading text derived from the supplied TEI.')


def sha(data):
    return hashlib.sha256(data).hexdigest()


def pin(data):
    return dict(bytes=len(data), sha256=sha(data))


def check(raw, p):
    if pin(raw) != {k:p[k] for k in ('bytes','sha256')}:
        raise ValueError('source or payload digest changed')


def tei(data):
    if len(data)>4_000_000 or b'<!DOCTYPE' in data.upper() or b'<!ENTITY' in data.upper():
        raise ValueError('unsafe XML')
    r=ET.fromstring(data)
    if r.tag!=NS+'TEI' or r.find('./'+NS+'teiHeader') is None or r.find('./'+NS+'text/'+NS+'body') is None:
        raise ValueError('not full TEI')
    return r


def txt(el):
    return ' '.join(''.join(el.itertext()).split()) if el is not None else ''


def normalize(s):
    # Source whitespace only: preserve spelling, vowel marks, punctuation
    # and manuscript spelling; do not generate words or marks.
    return ' '.join(s.split())


def local(el):
    return el.tag.removeprefix(NS)


def chosen(el, audit):
    if local(el)=='app':
        lem=el.findall(NS+'lem')
        if len(lem)!=1: raise ValueError('ambiguous apparatus lemma')
        return lem
    if local(el)=='choice':
        for name in ('reg','expan','ex','corr','orig','abbr','am','sic'):
            found=el.findall(NS+name)
            if found:
                audit['choice_'+name]+=1
                if len(found)>1: audit['multiple_'+name]+=1
                return found[:1]
        raise ValueError('unrecognized choice')


# The original print/TEI remains upstream. These events preserve source
# verse boundaries even inside markup, choose one editorial reading per
# apparatus/choice, and never leak rejected readings, notes or facsimiles.
def events(el,audit):
    tag=local(el)
    if tag in ('note','rdg','del','surplus','ptr','metamark','pb','cb'):
        return
    if tag=='milestone':
        if el.get('unit')=='verse':
            n=el.get('n','')
            clean=re.sub(r'\s+','',n)
            if clean!=n:audit['verse_whitespace']+=1
            n=clean
            if not re.fullmatch(r'\d+:\d+',n):raise ValueError('unexpected verse milestone')
            yield ('verse',n)
        return
    if tag=='lb':
        # The manuscript transcribes line breaks, not always word breaks.
        # Keep a boundary; only explicitly nonbreaking lines are joined.
        yield ('text','' if el.get('break')=='no' else ' ')
        return
    if tag in ('app','choice'):
        for c in chosen(el,audit):
            yield from events(c,audit)
        return
    if tag=='subst':
        for c in el.findall(NS+'add'):
            yield from events(c,audit)
        return
    if el.text: yield ('text',el.text)
    for c in el:
        yield from events(c,audit)
        if c.tail:yield ('text',c.tail)


def content(el,audit):
    return normalize(''.join(v for k,v in events(el,audit) if k=='text'))


def ayn(raw,lang):
    r=tei(raw);h=r.find('./'+NS+'teiHeader')
    pub=h.find('.//'+NS+'publicationStmt')
    licences=pub.findall(NS+'availability/'+NS+'licence')
    if len(licences)!=1 or licences[0].get('target')!=CERES_RIGHTS or '2019' not in txt(pub) or 'Center for Religious Studies' not in txt(pub):
        raise ValueError('CERES edition rights changed')
    if 'Walter' not in txt(h) or 'Samarqandī' not in txt(h):
        raise ValueError('CERES edition credit changed')
    body=r.find('./'+NS+'text/'+NS+'body'); audit=Counter(); rows=[]
    for el in body:
        n=el.get('n')
        if local(el) not in ('opener','ab') or not n:continue
        if not n.isdecimal() or int(n)!=len(rows)+1:raise ValueError('discontinuous CERES numbered main text')
        if lang=='en' and el.get('corresp')!='ayn-al-nazar.xml#ayn.'+n:raise ValueError('translation alignment changed')
        if lang=='ar' and el.get(ID)!='ayn.'+n:raise ValueError('Arabic segment ID changed')
        value=content(el,audit)
        if not value:raise ValueError('empty numbered CERES segment')
        rows.append((n,value))
    if len(rows)!=56:raise ValueError('incomplete CERES main text')
    return rows,dict(audit)


def humarec(raw,grant):
    if HUMA_README_GRANT not in grant.decode('utf-8'):
        raise ValueError('missing HumaReC transcription grant')
    r=tei(raw);h=r.find('./'+NS+'teiHeader')
    if 'Sara Schulthess' not in txt(h) or 'Marciana Gr. Z. 11 (379)' not in txt(h):
        raise ValueError('wrong HumaReC edition')
    body=r.find('./'+NS+'text/'+NS+'body')
    if len(body)==1 and body[0].tag==NS+'div':body=body[0]
    state={lang:{'ref':None,'text':[],'rows':[],'audit':Counter(),'columns':0} for lang in HUMA_LANGS.values()}
    column=None; forthcoming=0
    def flush(s):
        value=normalize(''.join(s['text']))
        if value and s['ref'] is not None:s['rows'].append((s['ref'],value))
        s['text']=[]
    for el in body:
        tag=local(el)
        if tag=='pb':column=None;continue
        if tag=='cb':
            marker=el.get(ID,'').rsplit('_',1)[-1]
            if marker not in HUMA_LANGS or el.get('n')!=str(list(HUMA_LANGS).index(marker)+1):
                raise ValueError('ambiguous language column')
            column=HUMA_LANGS[marker];state[column]['columns']+=1
            continue
        if tag=='p' and column is None and not len(el) and txt(el)=='forthcoming':
            forthcoming+=1
            continue
        if tag!='p' or column is None:raise ValueError('unexpected body structure')
        s=state[column]
        # At a new column the previous verse may continue across a folio.
        s['text'].append(' ')
        for typ,value in events(el,s['audit']):
            if typ=='verse':
                flush(s);s['ref']=value
            elif typ=='text':s['text'].append(value)
    out={}
    for lang,s in state.items():
        flush(s)
        if not s['rows'] or not s['columns']:raise ValueError('empty HumaReC language')
        refs=[r for r,_ in s['rows']]
        s['audit'].update(columns=s['columns'],forthcoming_pages=forthcoming,verse_rows=len(refs),duplicate_refs=len(refs)-len(set(refs)))
        out[lang]=(s['rows'],dict(s['audit']))
    return out


def render(rows):
    # Stable one-line source references. Missing/repeated source markers
    # are kept exactly; never fill a verse from another edition.
    return ''.join(f'{ref}\t{text}\n' for ref,text in rows).encode('utf-8')


class Redirects(urllib.request.HTTPRedirectHandler):
    def redirect_request(self,req,fp,code,msg,headers,newurl):
        u=urlparse(newurl)
        if u.scheme!='https' or u.hostname not in HOSTS:raise ValueError('untrusted redirect')
        return super().redirect_request(req,fp,code,msg,headers,newurl)


def fetch(spec,cache=None):
    if urlparse(spec['url']).scheme!='https' or urlparse(spec['url']).hostname not in HOSTS:raise ValueError('unexpected origin')
    if not 0<spec['bytes']<=4_000_000:raise ValueError('invalid source length')
    if cache is not None and (cache/spec['cache']).exists():
        data=(cache/spec['cache']).read_bytes()
    else:
        with urllib.request.build_opener(Redirects()).open(spec['url'],timeout=60) as f:
            data=f.read(spec['bytes']+1)
    check(data,spec)
    return data


def record(p):
    collection=p['collection'];lang=p['language'];a=p['author_id'];w=p['work_id'];s=p['source_id'];v=lang+'-etext'
    for k in (collection,lang,a,w,s):
        if not re.fullmatch(r'[a-z0-9][a-z0-9-]*',k):raise ValueError('unsafe catalog identity')
    is_h=collection=='humarec';lic='CC-BY-4.0' if is_h else 'CC-BY-SA-4.0'
    if collection not in ('humarec','ayn-nazar') or p['licence']!=lic:raise ValueError('incorrect edition licence')
    tier='A' if is_h else 'B';rights=HUMA_RIGHTS if is_h else CERES_RIGHTS
    credit=CREDIT_H if is_h else CREDIT_C
    sid=f'{a}/{w}/{s}';path=f'authors/{a}/works/{w}/{s}/{v}.txt'
    scope=p['scope'];url=p['source_url']
    source=dict(id=sid,author=a,work=w,source=s,title=p['title'],publisher='HumaReC, SIB' if is_h else 'Center for Religious Studies, Bochum',
        year='2017' if is_h else '2019',licence=lic,tier=tier,credit=credit,url=url,collection=collection,
        quality='scholarly-edition',rights={'uri':rights,'evidence':'Pinned project README transcription grant' if is_h else 'Pinned TEI publicationStmt licence'},notes=scope)
    variant=dict(id=f'{sid}/{v}',author=a,work=w,source=s,variant=v,path=path,language=lang,format='txt',
        licence=lic,tier=tier,credit=credit,bytes=p['bytes'],sha256=p['sha256'],quality='scholarly-edition',
        source_url=url,notes=scope,vocalization_origin='source-supplied-unverified',**({'pointing':p['pointing']} if lang=='ar' else {}))
    return dict(authors=dict(id=a,name=p['author_name'],works_path=f'authors/{a}/works'),
        works=dict(id=f'{a}/{w}',author=a,work=w,title=p['work_title'],directory=f'authors/{a}/works/{w}'),
        sources=source,variants=variant)


def derive(registry,cache=None):
    raw={k:fetch(p,cache) for k,p in registry['inputs'].items()}
    output={}
    for p in registry['works']:
        rec=record(p);v=rec['variants'];name=p['input'];lang=p['language']
        if p['collection']=='humarec':
            if name not in HUMA_BOOKS or HUMA_BOOKS[name]!=p['work_key']:raise ValueError('misidentified HumaReC book')
            rows,audit=humarec(raw[name],raw['humarec-readme'])[lang]
        else:
            rows,audit=ayn(raw[name],lang)
        data=render(rows);check(data,p)
        if audit!=p['audit'] or len(rows)!=p['segments'] or (lang=='ar' and pointing(data.decode())!=p['pointing']):
            raise ValueError('edition extraction changed')
        if v['path'] in output:raise ValueError('duplicate payload')
        output[v['path']]=(rec,data)
    return output


def restore(output, tables, registry=REGISTRY):
    """Keep immutable scholarly releases on catalogue rebuild, fail on partial data."""
    from mirror_dcgas_arabic import merge
    raw=registry.read_bytes()
    expected=[record(p) for p in json.loads(raw)['works']]
    paths=[output/r['variants']['path'] for r in expected]
    audits=list((output/'audit').glob('scholarly-tei-*.json'))
    previous=output/'catalog'/'variants.jsonl'
    ids={r['variants']['id'] for r in expected}
    indexed=previous.is_file() and any(json.loads(line)['id'] in ids for line in previous.read_text().splitlines() if line.strip())
    if not audits and not any(p.exists() for p in paths) and not indexed:return 0
    if len(audits)!=1 or audits[0].name!='scholarly-tei-'+sha(raw)+'.json' or audits[0].read_bytes()!=raw:
        raise ValueError('missing or changed scholarly TEI audit')
    for path,rec in zip(paths,expected,strict=True):
        if not path.is_file():raise ValueError('missing scholarly TEI payload: '+str(path))
        check(path.read_bytes(),rec['variants'])
    merge(tables,{},expected)
    return len(expected)


def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('--cache',type=Path);p.add_argument('--output',type=Path,required=True);p.add_argument('--publish',action='store_true');args=p.parse_args()
    audit=REGISTRY.read_bytes();data=derive(json.loads(audit),args.cache)
    for path,(_,payload) in data.items():
        dest=args.output/path;dest.parent.mkdir(parents=True,exist_ok=True)
        if dest.exists() and dest.read_bytes()!=payload:raise ValueError('local payload changed')
        dest.write_bytes(payload)
    print('Verified',len(data),'scholarly reading witnesses;',sum(len(p) for _,p in data.values()),'text bytes',flush=True)
    if args.publish:
        from mirror_dcgas_arabic import publish
        publish(args.output,[r for r,_ in data.values()],audit,audit_prefix='scholarly-tei',message='HumaReC trilingual and CERES dialectical logic reading witnesses')


if __name__=='__main__':main()
