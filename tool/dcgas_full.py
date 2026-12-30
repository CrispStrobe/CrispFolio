#!/usr/bin/env python3
"""Full DCGAS witness audit: exact source header/bytes, explicit licences only.
Source filename families give work-level groupings, never passage alignment.
"""
from collections import Counter, defaultdict
import argparse, hashlib, json, re, unicodedata
from pathlib import Path
import xml.etree.ElementTree as ET
from mirror_hq_etext import pointing, TABLES, load_jsonl
from mirror_alcorpus import reading_text
from arabic_coverage import entry, measure
from mirror_dcgas_arabic import BASE, PUBLISHER, merge

ROOT=Path(__file__).resolve().parents[1]
HEADER=ROOT/'tool/dcgas_header_candidates.json'
PINS=ROOT/'tool/dcgas_full_pins.json'
HF_BASE='2b064abb0c55dd8a24050381d8820dae0f63b276'
RIGHTS={'https://creativecommons.org/licenses/by-sa/4.0/':('CC-BY-SA-4.0','B'),
        'https://creativecommons.org/licenses/by/4.0/':('CC-BY-4.0','A')}
MANCHESTER={'anon_gal_desectis-summ_alexsumm-ar1.xml':('2025','B'),
 'gal_inhippaphor-transl-ar1.xml':('2017','A'), 'gal_inhippaphor_pt1-transl-ar1.xml':('2017','A'),
 'gal_inhippaphor_pt2-transl-ar1.xml':('2017','A'), 'ibnridwan_gal_inhippaphor-summ_fawaid-ar1.xml':('2017','B')}
DUP_PARTS={'gal_inhippaphor_pt1-transl-ar1.xml','gal_inhippaphor_pt2-transl-ar1.xml'}
EXTRA=set(MANCHESTER)|{'apoll_conica-transl-ar1.xml'}
PATTERN=re.compile(r'([a-z0-9_.]+)[.-](orig|transl|comm_[a-z0-9_]+|summ_[a-z0-9_]+)-(ar|gr)\d+\.xml$')
HEND=re.compile(rb'</(?:[A-Za-z0-9_]+:)?teiHeader\s*>')
XML_LANG='{http://www.w3.org/XML/1998/namespace}lang'
NS='http://www.tei-c.org/ns/1.0'
GREEK=re.compile(r'[\u0370-\u03ff\u1f00-\u1fff]')
ARABIC=re.compile(r'[\u0621-\u064a\u0671-\u06d3]')

def sha(raw):return hashlib.sha256(raw).hexdigest()
def rawjson(x):return (json.dumps(x,ensure_ascii=False,sort_keys=True,separators=(',',':'))+'\n').encode()
def txt(e):return ' '.join(''.join(e.itertext()).split()) if e is not None else ''
def slug(s):return re.sub(r'[^a-z0-9]+','-',unicodedata.normalize('NFKD',s).encode('ascii','ignore').decode().lower()).strip('-')
def group(name):
    m=PATTERN.fullmatch(name)
    if not m:raise ValueError('unsupported source filename')
    stem,role,lang=m.groups()
    return stem.replace('_','-').replace('.','-')+('-'+role.replace('_','-') if role not in ('orig','transl') else ''),role,('ar' if lang=='ar' else 'grc')
def source_id(name):return 'dcgas-2025-'+name.removesuffix('.xml').replace('_','-').replace('.','-')

def repaired(name,raw):
    # One reviewed upstream omission. Do not repair arbitrary malformed XML.
    if name!='anon_gal_detemp-summ_jumal-ar1.xml':return raw
    before=b'</head>\n\t\t\t<div1 type="sentence" n="1">'
    after=b'</head>\n\t\t\t</div1>\n\t\t\t<div1 type="sentence" n="1">'
    if raw.count(before)!=1:raise ValueError('reviewed closing-tag omission changed')
    try:ET.fromstring(raw)
    except ET.ParseError: return raw.replace(before,after,1)
    raise ValueError('upstream XML repair no longer needed; re-review')

def inspect(name,raw,header):
    family,role,lang=group(name)
    if len(raw)>25_000_000 or b'<!DOCTYPE' in raw.upper() or b'<!ENTITY' in raw.upper():raise ValueError('unsafe XML')
    m=HEND.search(raw)
    if not m or sha(raw[:m.end()])!=header['header_sha256']:raise ValueError('source header changed')
    original_sha=sha(raw);original_bytes=len(raw);raw=repaired(name,raw)
    root=ET.fromstring(raw);n=root.tag.removesuffix('TEI')
    if root.tag not in ('TEI','{'+NS+'}TEI') and not (name=='apoll_conica-transl-ar1.xml' and root.tag=='{http؛//www.tei-c.org/ns/1.0}TEI'):
        raise ValueError('unrecognized TEI root')
    h=root.find(n+'teiHeader');d=h.find(n+'fileDesc') if h is not None else None
    if d is None:raise ValueError('missing TEI header')
    pub=d.find(n+'publicationStmt');ts=d.find(n+'titleStmt');sd=d.find(n+'sourceDesc')
    if pub is None or ts is None or not txt(sd):raise ValueError('missing individual attribution/bibliography')
    licences=pub.findall(n+'availability/'+n+'licence');uri=licences[0].get('target') if len(licences)==1 else None
    if uri not in RIGHTS:raise ValueError('no approved individual licence')
    licence,tier=RIGHTS[uri];year=txt(pub.find(n+'date'));publisher=txt(pub.find(n+'distributor')) or txt(pub.find(n+'publisher'))
    if name in MANCHESTER:
        if (year,tier)!=MANCHESTER[name] or publisher!='University of Manchester' or not txt(pub.find(n+'author')):raise ValueError('Manchester grant or credits changed')
    elif publisher!=PUBLISHER or year!='2025' or tier!='B':raise ValueError('DCGAS grant changed')
    title=txt(ts.find(n+'title'));author=txt(ts.find(n+'author'));titles=[{'lang':x.get(XML_LANG),'title':txt(x)} for x in ts.findall(n+'title') if txt(x)]
    contributors=[{'role':txt(r.find(n+'resp')),'names':[txt(x) for x in r if x.tag in (n+'name',n+'orgName') and txt(x)]} for r in h.findall('.//'+n+'respStmt')]
    grant_authors=[txt(x) for a in pub.findall(n+'author') for x in a.findall(n+'name') if txt(x)]
    editors=[txt(x) for x in ts.findall(n+'editor') if txt(x)]
    principals=[txt(x) for principal in ts.findall(n+'principal') for x in principal.findall(n+'name') if txt(x)]
    # The named project principals and the edition editor are sufficient
    # attribution for the one source whose respStmt lists a role but no name.
    if not title or not author or (not any(c['names'] for c in contributors) and not grant_authors and not (name=='pscebes_tabulacebetis-transl-ar2.xml' and principals and editors)):raise ValueError('missing title/author/contributors')
    if header.get('author') and header['author']!=author or header.get('title') and header['title']!=title:raise ValueError('header identity changed')
    body=root.find('./'+n+'text/'+n+'body')
    if body is None:raise ValueError('missing body')
    text=reading_text(body);script=ARABIC if lang=='ar' else GREEK; count=len(script.findall(text));other=len((GREEK if lang=='ar' else ARABIC).findall(text))
    if count<10 or count<other:raise ValueError('missing expected body script')
    if not any(x.tag.rsplit('}',1)[-1] in ('p','l','ab','head','div','div1') for x in body.iter()):raise ValueError('no reading structure')
    # The historic Manchester full witness exactly contains both split views;
    # only publish the full text, recording both checksums as redundant views.
    notes='Original TEI bytes; individual '+licence+' grant. Work identity only; no inferred passage alignment.'
    if original_sha!=sha(raw):notes='Reader TEI derived from upstream bytes: added one missing closing div1 tag; no textual changes. Original preserved under audit/dcgas-original-'+original_sha+'.xml. '+notes.removeprefix('Original TEI bytes; ')
    if name=='apoll_conica-transl-ar1.xml':notes+=' Upstream TEI namespace contains a typographical error; preserved as supplied (XML local-name reader).'
    if role!='orig':notes+=' Source relationship: '+role.replace('_',' ')+'.'
    if lang=='ar':notes+=' Supplied marks only; possible deliberate removal of vocalization; not gold.'
    return dict(name=name,source_id=source_id(name),family=family,role=role,language=lang,title=title,author=author,titles=titles,editors=editors,contributors=contributors,grant_authors=grant_authors,principals=principals,original_sha256=original_sha,original_bytes=original_bytes,publisher=publisher,year=year,bibliography=txt(sd),editorial=txt(h.find('.//'+n+'editorialDecl')),sampling=txt(h.find('.//'+n+'samplingDecl')),rights=uri,licence=licence,tier=tier,bytes=len(raw),sha256=sha(raw),header_sha256=header['header_sha256'],body_sha256=sha(' '.join(text.split()).encode()),script_letters=count,coverage=pointing(text) if lang=='ar' else None,notes=notes)

def base_catalog(base):return {t:load_jsonl((base/(t+'.jsonl')).read_bytes()) for t in ('authors','works','variants')}

def identities(metas,base):
    existing={r['source']:r for r in base['variants'].values() if r['source'].startswith('dcgas-2025-')}
    groups={};group_stems=defaultdict(set)
    # Attach to an existing DCGAS family only by exact source family match.
    for r in existing.values():
        name=r.get('source_url','').rsplit('/',1)[-1]
        if not PATTERN.fullmatch(name):continue
        family,_,_=group(name);group_stems[family].add((r['author'],r['work']))
    for k,v in group_stems.items():
        if len(v)==1:groups[k]=next(iter(v))
    authors_by_name=defaultdict(list);works_by_title=defaultdict(list)
    for a in base['authors'].values():authors_by_name[a['name'].casefold()].append(a['id'])
    for w in base['works'].values():works_by_title[(w['author'],w['title'].casefold())].append(w['work'])
    by_family=defaultdict(list)
    for m in metas:by_family[m['family']].append(m)
    for k,items in sorted(by_family.items()):
        if len({m['author'] for m in items})!=1:raise ValueError('ambiguous authors in family '+k)
        if k not in groups:
            author=items[0]['author'];aid=slug(author)
            if author=='anon.':aid='dcgas-anonymous'
            elif aid in base['authors'] and base['authors'][aid]['name'].casefold()!=author.casefold():
                aid='dcgas-'+aid
            elif aid not in base['authors']:
                matches=[x for x in authors_by_name[author.casefold()] if not x.startswith('alcorpus-')]
                if len(matches)==1:aid=matches[0]
            # Exact title match, only if unique and unambiguous. Distinct
            # commentary/summary/partial family is not mapped to parent work.
            titles={m['title'].casefold() for m in items};matches={w for t in titles for w in works_by_title[(aid,t)]}
            wid=next(iter(matches)) if len(matches)==1 and all(m['role'] in ('orig','transl') for m in items) else 'dcgas-'+k
            groups[k]=(aid,wid)
    return groups

def record(m,identity,base,work_title):
    a,w=identity; s=m['source_id'];sid=f'{a}/{w}/{s}';vid=m['language']+'-tei';path=f'authors/{a}/works/{w}/{s}/{vid}.xml'
    author=base['authors'].get(a,dict(id=a,name=m['author'],works_path=f'authors/{a}/works'))
    work=base['works'].get(f'{a}/{w}',dict(id=f'{a}/{w}',author=a,work=w,title=work_title,directory=f'authors/{a}/works/{w}'))
    credit=m['publisher']+' ('+m['year']+'); '+m['bibliography']+'; '+'; '.join(c['role']+': '+', '.join(c['names']) for c in m['contributors'] if c['names'])
    if m['grant_authors']:credit+='; publication authors: '+', '.join(m['grant_authors'])
    if m['editors']:credit+='; editors: '+', '.join(m['editors'])
    if m['principals']:credit+='; project principals: '+', '.join(m['principals'])
    credit+='; '+m['rights'];url=BASE+m['name'];notes=m['notes']
    source=dict(id=sid,author=a,work=w,source=s,title=m['title'],publisher=m['publisher'],year=m['year'],licence=m['licence'],tier=m['tier'],credit=credit,url=url,collection='dcgas-full',quality='scholarly-tei',rights={'uri':m['rights'],'evidence':'Individual TEI publicationStmt/availability/licence'},bibliography=m['bibliography'],contributors=m['contributors'],editorial=m['editorial'],sampling=m['sampling'],alternate_titles=m['titles'],notes=notes,source_family=m['family'],relationship=m['role'])
    variant=dict(id=f'{sid}/{vid}',author=a,work=w,source=s,variant=vid,path=path,language=m['language'],format='xml',licence=m['licence'],tier=m['tier'],credit=credit,bytes=m['bytes'],sha256=m['sha256'],quality='scholarly-tei',source_url=url,notes=notes,coverage=m['coverage'] if m['language']=='ar' else None)
    if m['language']=='ar':variant['vocalization_origin']='source-supplied'
    if m['original_sha256']!=m['sha256']:variant.update(original_sha256=m['original_sha256'],original_bytes=m['original_bytes'],original_path='audit/dcgas-original-'+m['original_sha256']+'.xml',modification='one missing closing div1 tag inserted; no text changed')
    return dict(authors=author,works=work,sources=source,variants=variant)

def scan(headers,cache,base,output):
    meta=[];holds=[];files={}
    for h in headers['records']:
        name=h['name']
        if h['existing_variant']:continue
        if not h['status'].startswith('candidate') and name not in EXTRA:
            holds.append({'name':name,'reason':'no explicit individual publication grant'});continue
        p=cache/name
        if not p.is_file():holds.append({'name':name,'reason':'full file unavailable'});continue
        try:
            raw=p.read_bytes();m=inspect(name,raw,h);meta.append(m);files[name]=p
        except (ValueError,ET.ParseError) as err:holds.append({'name':name,'reason':str(err)})
    # Verify both redundant split bodies against the complete text, rather
    # than treating different markup/header hashes as unique reader editions.
    names={m['name']:m for m in meta}
    if DUP_PARTS<=names.keys() and 'gal_inhippaphor-transl-ar1.xml' in names:
        def text(name):return ' '.join(reading_text(ET.fromstring(files[name].read_bytes()).find('.//{*}body')).split())
        whole=text('gal_inhippaphor-transl-ar1.xml');parts=[text(n) for n in sorted(DUP_PARTS)]
        if whole==' '.join(parts):
            for n in sorted(DUP_PARTS):holds.append({'name':n,'reason':'exact body subdivision of full Manchester CC BY witness','sha256':names[n]['sha256'],'body_sha256':names[n]['body_sha256'],'licence':names[n]['licence']})
            meta=[m for m in meta if m['name'] not in DUP_PARTS]
    # Skip exact raw duplicates; preserve distinct source editions even when
    # source-normalized readings overlap. Use source basename as unique ID.
    old_urls={v.get('source_url'):v for v in base['variants'].values() if 'dcgas-2025-' in v['source']};old_hash={v['sha256'] for v in old_urls.values()};seen=set();fresh=[]
    for m in sorted(meta,key=lambda x:x['name']):
        if BASE+m['name'] in old_urls or m['sha256'] in old_hash or m['sha256'] in seen:
            holds.append({'name':m['name'],'reason':'exact existing source or raw hash','sha256':m['sha256']});continue
        seen.add(m['sha256']);fresh.append(m)
    groups=identities(fresh,base);titles={}
    for m in sorted(fresh,key=lambda x:(x['role']!='orig',x['name'])):titles.setdefault(m['family'],m['title'])
    result=[];pins=[];coverage=[]
    for m in fresh:
        identity=groups[m['family']];r=record(m,identity,base,titles[m['family']]);v=r['variants'];original=files[m['name']].read_bytes();raw=repaired(m['name'],original);
        if m['original_sha256']!=m['sha256']:
            original_path=output/v['original_path'];original_path.parent.mkdir(parents=True,exist_ok=True);original_path.write_bytes(original)
        p=output/v['path'];p.parent.mkdir(parents=True,exist_ok=True)
        if p.exists() and p.read_bytes()!=raw:raise ValueError('local payload collision')
        p.write_bytes(raw);result.append(r)
        pins.append({'name':m['name'],'sha256':m['sha256'],'original_sha256':m['original_sha256'],'original_bytes':m['original_bytes'],'header_sha256':m['header_sha256'],'bytes':m['bytes'],'author':identity[0],'work':identity[1],'work_title':titles[m['family']],'record_sha256':sha(rawjson(r))})
        if m['language']=='ar':coverage.append(entry('dcgas.'+m['source_id'],v,measure(raw,'xml',v['sha256'])))
    return {'schema':1,'baseline':HF_BASE,'records':result,'withheld':sorted(holds,key=lambda x:x['name']),'coverage':coverage}, {'schema':1,'baseline':HF_BASE,'pins':pins}


def restore(output,tables):
    # Per-batch immutable receipts allow rebuild after a partially published job.
    records={}
    for p in sorted((output/'audit').glob('dcgas-full-batch-*.json')):
        raw=p.read_bytes()
        if not p.name.endswith('-'+sha(raw)+'.json'):raise ValueError('DCGAS receipt digest mismatch')
        for r in json.loads(raw)['records']:
            v=r['variants'];data=(output/v['path']).read_bytes()
            if v['sha256']!=sha(data) or v['bytes']!=len(data):raise ValueError('DCGAS staged payload mismatch')
            if 'original_path' in v:
                original=(output/v['original_path']).read_bytes()
                if sha(original)!=v['original_sha256'] or len(original)!=v['original_bytes']:raise ValueError('DCGAS original evidence mismatch')
            if records.setdefault(v['id'],r)!=r:raise ValueError('DCGAS receipt conflict')
    prior=output/'catalog/variants.jsonl'
    if prior.is_file():
        for v in load_jsonl(prior.read_bytes()).values():
            if '/dcgas-2025-' in v['path'] and v.get('id') not in records and ('Original TEI bytes; individual ' in v.get('notes','') or 'Reader TEI derived from upstream bytes:' in v.get('notes','')):raise ValueError('missing DCGAS receipt for '+v['id'])
    merge(tables,{},list(records.values()));return len(records)


def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('headers',type=Path);p.add_argument('cache',type=Path);p.add_argument('base',type=Path);p.add_argument('output',type=Path);p.add_argument('audit',type=Path);p.add_argument('pins',type=Path);a=p.parse_args()
    audit,pins=scan(json.loads(a.headers.read_bytes()),a.cache,base_catalog(a.base),a.output);a.audit.write_bytes(rawjson(audit));a.pins.write_bytes(rawjson(pins));print('cleared',len(audit['records']),Counter((r['variants']['language'],r['variants']['tier']) for r in audit['records']),'held',[(h['name'],h['reason']) for h in audit['withheld']])
if __name__=='__main__':main()
