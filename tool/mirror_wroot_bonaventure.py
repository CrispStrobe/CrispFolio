"""Convert the pinned Wroot Bonaventure working draft to Tier B reading TEI.

The original admitted Markdown, source indexes and grant are retained in a
separate archive. Only exact chunk IDs are bilingual alignment anchors.
"""
import argparse
import collections
import csv
import hashlib
import io
import json
from pathlib import Path
import re
import subprocess
import tempfile
import zipfile
from xml.etree import ElementTree as ET

try:
    import yaml
    _YAML_ERROR = yaml.YAMLError
    _yaml_load = yaml.safe_load
except ModuleNotFoundError:  # pragma: no cover - stdlib fallback when PyYAML is absent
    class _YAML_ERROR(ValueError):
        pass

    def _yaml_load(text):
        out = {}
        for line in text.splitlines():
            stripped = line.strip()
            if not stripped or stripped.startswith('#'):
                continue
            if ':' not in stripped:
                raise _YAML_ERROR(f'invalid YAML line: {line}')
            key, raw_val = stripped.split(':', 1)
            key, val = key.strip(), raw_val.strip()
            if not key:
                raise _YAML_ERROR(f'missing YAML key: {line}')
            if val.startswith('"'):
                if len(val) < 2 or not val.endswith('"'):
                    raise _YAML_ERROR(f'unterminated quote: {line}')
                inner = val[1:-1]
                if re.search(r'(?<!\\)"', inner):
                    raise _YAML_ERROR(f'unescaped quote: {line}')
                out[key] = inner.replace('\\"', '"')
            elif val.startswith("'"):
                if len(val) < 2 or not val.endswith("'"):
                    raise _YAML_ERROR(f'unterminated quote: {line}')
                inner = val[1:-1]
                if "'" in inner.replace("''", ''):
                    raise _YAML_ERROR(f'unescaped quote: {line}')
                out[key] = inner.replace("''", "'")
            elif re.fullmatch(r'-?\d+', val):
                out[key] = int(val)
            elif val in ('true', 'True'):
                out[key] = True
            elif val in ('false', 'False'):
                out[key] = False
            elif val in ('null', 'Null', '~', ''):
                out[key] = None
            else:
                out[key] = val
        return out

from mirror_medieval_priority import materialize, checked_tei, NC, sha
from mirror_medieval_priority import publish, REPO
from urllib.request import urlopen

SOURCE = 'https://github.com/wilsonpruitt/bonaventure-sentences'
REV = '87d489b1cc3eedff5883055d764dbb82a367a1ca'
LICENSE_SHA = 'f2ff13a99249e1d5080b95fc73de5a50406b79583a3708f420d69ccccd3ab402'
CREDIT = 'Wilson Pruitt (Wroot Press), CC BY-NC 4.0; Latin: Quaracchi Opera Omnia'
GRANT = NC + '/'
REGISTRY = Path(__file__).with_name('wroot_bonaventure_acquisition.json')
NS = 'http://www.tei-c.org/ns/1.0'
XML = '{http://www.w3.org/XML/1998/namespace}'
ET.register_namespace('', NS)
REPAIR = {'vol1/bon-sent-I-d32-littera.md', 'vol5/bon-serm-s3.md', 'vol5/bon-serm-s4.md'}
ALIASES = {'vol1/bon-sent-I-d41-divisio.md': 'bon-sent-I-d41-p1-divisio'}
SECTION = re.compile(r'^## (Latin|English|Apparatus|Notes)\s*$', re.M)
PAGE = re.compile(r'<!--\s*page\s+([^>]+?)\s*-->', re.I)
ANCHOR = re.compile(r'\[\^([^\]\n]+)\]')


def tag(parent, name, text=None, **attrs):
    node = ET.SubElement(parent, '{'+NS+'}'+name, attrs)
    node.text = text
    return node


def load_chunk(path, raw):
    text = raw.decode('utf-8')
    m = re.match(r'\A---\s*\n(.*?)\n---\s*\n', text, re.S)
    if not m:
        raise ValueError('missing YAML')
    header = m[1]
    try:
        meta = _yaml_load(header)
    except _YAML_ERROR:
        # Review of these three pinned files found only malformed quoting in
        # the single-line transcription_status value; leave original bytes in
        # archive and parse that value literally, never repair text readings.
        if path not in REPAIR:
            raise
        status = re.findall(r'^transcription_status: "(.*)"$', header, re.M)
        if len(status) != 1:
            raise ValueError('status repair not applicable')
        meta = _yaml_load(re.sub(r'^transcription_status: .*$', '', header, flags=re.M))
        meta['transcription_status'] = status[0]
    if not isinstance(meta, dict) or meta.get('id') != ALIASES.get(path, Path(path).stem) or not re.fullmatch(r'bon-[a-zA-Z0-9-]+', meta['id']):
        raise ValueError('chunk identity')
    matches = list(SECTION.finditer(text, m.end()))
    names = [s[1] for s in matches]
    if names[:2] != ['Latin', 'English'] or len(set(names)) != len(names):
        raise ValueError('missing or duplicate bilingual sections')
    sections = {s[1]: text[s.end():matches[i+1].start() if i+1<len(matches) else len(text)].strip()
                for i,s in enumerate(matches)}
    if not all(sections[k] for k in ('Latin','English')):
        raise ValueError('empty bilingual sections')
    return meta, sections


def text_clean(s):
    # Conservative display normalization: no spelling or word changes. The
    # source Markdown (including any unsupported markup) is in the archive.
    s = re.sub(r'^\s*#{1,6}\s+', '', s)
    s = re.sub(r'\*\*([^*\n]+)\*\*', r'\1', s)
    s = re.sub(r'(?<!\*)\*([^*\n]+)\*(?!\*)', r'\1', s)
    return s


def append_text(node, s):
    if len(node):
        node[-1].tail = (node[-1].tail or '') + s
    else:
        node.text = (node.text or '') + s


def apparatus_definitions(text):
    result = {}
    matches = list(re.finditer(r'^\[\^([^\]\n]+)\]:\s*', text, re.M))
    for i,m in enumerate(matches):
        value = text[m.end():matches[i+1].start() if i+1<len(matches) else len(text)].strip()
        if m[1] in result:  # no falsely resolved duplicate labels
            result[m[1]] = None
        else:
            result[m[1]] = value
    return result


def add_chunk(body, meta, sections, lang):
    chunk = meta['id']
    # One explicit numbered block per source chunk; same IDs in both texts.
    # Paragraph breaks are retained in the XML but are not alignment claims.
    ab = tag(body, 'ab', n=chunk, type=str(meta.get('type','chunk')))
    ab.set(XML+'id', chunk)
    if meta.get('attribution'):
        ab.set('ana', str(meta['attribution']))
        tag(ab, 'note', 'Source attribution: '+str(meta['attribution']), type='attribution')
    tag(ab, 'note', str(meta.get('source','')), type='source')
    if meta.get('transcription_status'):
        tag(ab, 'note', str(meta['transcription_status']), type='revision-status')
    defs = apparatus_definitions(sections.get('Apparatus',''))
    body_text = sections['Latin' if lang == 'la' else 'English']
    pattern = re.compile(PAGE.pattern+'|'+ANCHOR.pattern, re.I)
    for line in body_text.splitlines():
        if re.fullmatch(r'\s*(?:---+|\*\*\*+)\s*', line):
            continue
        line = text_clean(line)
        last = 0
        for m in pattern.finditer(line):
            append_text(ab, line[last:m.start()])
            if m[1] is not None:
                tag(ab, 'pb', n=m[1].strip())
            else:
                label = m[2]
                note = defs.get(label)
                tag(ab, 'note', note or 'Unresolved or duplicate source apparatus label; consult original Markdown.', n=label, type='apparatus')
            last = m.end()
        if last == 0:
            append_text(ab, line)
        else:
            append_text(ab, line[last:])
        append_text(ab, '\n')
    if not ''.join(ab.itertext()).strip():
        raise ValueError('empty reading chunk '+chunk)


def make_tei(work, chunks, lang):
    root = ET.Element('{'+NS+'}TEI', {XML+'lang':lang})
    header = tag(root,'teiHeader')
    desc = tag(header,'fileDesc')
    stmt = tag(desc,'titleStmt')
    tag(stmt,'title',work['title'])
    tag(stmt,'author','Bonaventura' if not work['attribution'] else 'Pseudo-Bonaventura / doubtful attribution')
    if lang == 'en':
        resp = tag(stmt,'respStmt'); tag(resp,'resp','English translation (working draft)'); tag(resp,'name','Wilson Pruitt')
    pub = tag(desc,'publicationStmt'); tag(pub,'publisher','CrispFolio, noncommercial research corpus')
    tag(tag(pub,'availability'), 'licence', CREDIT, target=GRANT)
    source = tag(desc,'sourceDesc'); tag(source,'bibl', 'Quaracchi, Opera Omnia, tome '+work['tome']+'; Wroot Press working draft '+REV)
    tag(source,'p', 'Original Markdown and indices: '+SOURCE+'/tree/'+REV)
    tag(tag(header,'revisionDesc', status='draft'),'change','Converted to reading TEI; exact source chunk IDs, no inferred paragraph links.')
    body = tag(tag(root,'text'),'body')
    for path, meta, sections, raw in chunks:
        add_chunk(body, meta, sections, lang)
    out = ET.tostring(root, encoding='utf-8', xml_declaration=True)
    checked_tei(out, NC)
    return out


def archive(chunks, root):
    """Keep exact originals, with source index rows restricted to admitted chunks."""
    buf = io.BytesIO()
    ids = {meta['id'] for _,meta,_,_ in chunks}
    counts = {}
    with zipfile.ZipFile(buf,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=6) as z:
        def write(name,data):
            info = zipfile.ZipInfo(name, date_time=(1980,1,1,0,0,0))
            info.compress_type = zipfile.ZIP_DEFLATED
            z.writestr(info,data)
        write('LICENSE', (root/'LICENSE').read_bytes())
        write('index/works.tsv',(root/'index/works.tsv').read_bytes())
        for path,_,_,raw in sorted(chunks):
            write(path,raw)
        for name in ('citations.tsv','authorities.tsv'):
            lines = (root/'index'/name).read_bytes().splitlines(keepends=True)
            keep = [line for line in lines[1:] if line.split(b'\t',1)[0].decode('utf-8') in ids]
            write('index/'+name,b''.join(lines[:1]+keep)); counts[name] = len(keep)
        write('CRISPFOLIO.json', json.dumps({'source':SOURCE,'revision':REV,'changes':'Subset to admitted chunks; Markdown bytes unchanged; index source rows filtered; target links not adjudicated.', 'chunks':len(ids),'index_rows':counts},sort_keys=True).encode())
    return buf.getvalue(),counts


def page_key(meta):
    pages = meta.get('printed_pages')
    nums = re.findall(r'\d+',str(pages))
    # Same-page ties use numeric source-ID ordering, not guessed printed order.
    return (int(nums[0]) if nums else 0, tuple(int(x) if x.isdigit() else x.lower() for x in re.split(r'(\d+)',meta['id'])))


def build(root):
    if sha((root/'LICENSE').read_bytes()) != LICENSE_SHA:
        raise ValueError('unreviewed Wroot grant')
    works = list(csv.DictReader((root/'index/works.tsv').open(encoding='utf-8'),delimiter='\t'))
    if len(works)!=57 or len({w['id_prefix'] for w in works})!=57:
        raise ValueError('unexpected work register')
    groups = collections.defaultdict(list); held=[]; seen=set(); admitted=[]
    for vol in range(1,10):
        for p in sorted((root/f'vol{vol}').glob('*.md')):
            path = p.relative_to(root).as_posix(); raw = p.read_bytes()
            try:
                meta,sections=load_chunk(path,raw)
            except (ValueError, _YAML_ERROR) as exc:
                held.append({'path':path,'reason':str(exc).splitlines()[0]}); continue
            ident = meta['id']
            if ident in seen or meta['volume'] != vol:
                raise ValueError('duplicate or misplaced chunk '+ident)
            seen.add(ident)
            prefixes=[w['id_prefix'] for w in works if ident==w['id_prefix'] or ident.startswith(w['id_prefix']+'-')]
            if not prefixes:
                raise ValueError('unregistered chunk '+ident)
            entry=(path,meta,sections,raw)
            groups[max(prefixes,key=len)].append(entry); admitted.append(entry)
    if set(groups)!={w['id_prefix'] for w in works}:
        raise ValueError('missing work coverage')
    rows=[]
    for work in works:
        prefix=work['id_prefix']; chunks=sorted(groups[prefix],key=lambda x: page_key(x[1]))
        notes=f"Wroot working draft; {len(chunks)} source chunks; chunk-level bilingual addresses only. Same-page ties use source ID order; see original Markdown for apparatus, exact layout and revision notes."
        if work['attribution']:
            notes+=' Source attribution: '+work['attribution']+'.'
        meta=dict(author_id='bonaventure',author='Bonaventura',work='wroot-'+prefix.lower(),source='wroot-'+REV[:12],title=work['title'],edition='Wroot Press / Quaracchi tome '+work['tome']+' (working draft)',year='',credit=CREDIT,source_url='https://bonaventure.wrootpress.com/'+work['slug'],rights_uri=GRANT,rights_evidence=SOURCE+'/blob/'+REV+'/LICENSE')
        for lang in ('la','en'):
            data=make_tei(work,chunks,lang)
            row=materialize(meta,[({'variant':lang+'-tei','format':'xml','url':SOURCE+'/tree/'+REV},data)],'working-draft-tei','CC-BY-NC-4.0',notes)[0]
            row[1].update(language=lang,tier='B',reader_id='wroot-bonaventure.'+prefix.lower()+'-'+lang,components=len(chunks),attribution=work['attribution'])
            rows.append(row)
    packed,counts=archive(admitted,root)
    archive_meta=dict(author_id='bonaventure',author='Bonaventura',work='wroot-opera-omnia',source='wroot-'+REV[:12],title='Wroot Bonaventure admitted source archive',edition='Wroot source archive (working draft)',year='',credit=CREDIT,source_url=SOURCE+'/tree/'+REV,rights_uri=GRANT,rights_evidence=SOURCE+'/blob/'+REV+'/LICENSE')
    row=materialize(archive_meta,[({'variant':'source-archive','format':'zip','url':SOURCE+'/tree/'+REV},packed)],'source-archive','CC-BY-NC-4.0','Original admitted Markdown, source grant and filtered citation/authority indices; archival only.')[0]
    row[1].update(language='mul',tier='B',components=len(admitted)); rows.append(row)
    report={'source':SOURCE,'revision':REV,'license_sha256':LICENSE_SHA,'works':len(groups),'chunks':len(admitted),'index_rows':counts,'held':held,'metadata_repairs':sorted(REPAIR),'filename_aliases':ALIASES,'admitted':[{'path':p,'id':m['id'],'sha256':sha(raw),'bytes':len(raw)} for p,m,_,raw in sorted(admitted)]}
    return rows,report


def main():
    p=argparse.ArgumentParser(description=__doc__); p.add_argument('--source',type=Path); p.add_argument('--output',type=Path); p.add_argument('--publish',action='store_true'); a=p.parse_args()
    with tempfile.TemporaryDirectory() as temp:
        root=a.source or Path(temp)/'source'
        if not a.source:
            subprocess.run(['git','init','-q',str(root)],check=True)
            subprocess.run(['git','-C',str(root),'fetch','--depth=1',SOURCE+'.git',REV],check=True)
            subprocess.run(['git','-C',str(root),'checkout','--detach','FETCH_HEAD'],check=True)
        if subprocess.check_output(['git','-C',str(root),'rev-parse','HEAD'],text=True).strip()!=REV:
            raise ValueError('unexpected Wroot revision')
        if subprocess.check_output(['git','-C',str(root),'status','--porcelain','--untracked-files=no'],text=True).strip():
            raise ValueError('dirty Wroot source')
        rows,report=build(root)
        expected=json.loads(REGISTRY.read_text())
        summary={k:v for k,v in report.items() if k!='admitted'}
        summary['source_manifest_sha256']=sha(json.dumps(report['admitted'],sort_keys=True).encode())
        print(json.dumps(summary,ensure_ascii=False,indent=2),flush=True)
        if summary!=expected:
            raise ValueError('source audit differs from reviewed registry')
        if a.output:
            a.output.mkdir(parents=True,exist_ok=True)
            for _,v,raw in rows:
                dest=a.output/v['path']; dest.parent.mkdir(parents=True,exist_ok=True); dest.write_bytes(raw)
            (a.output/'prepared.json').write_text(json.dumps({'registry':report,'published':[v for _,v,_ in rows]},ensure_ascii=False,indent=2))
        if a.publish:
            from huggingface_hub.utils import HfHubHTTPError
            for _,v,_ in rows:
                print("Verified",v["path"],v["bytes"],v["sha256"],flush=True)
            for attempt in range(3):
                try:
                    revision=publish(rows,REGISTRY); break
                except HfHubHTTPError as exc:
                    if attempt==2 or exc.response.status_code not in (409,412): raise
            for _,v,_ in rows:
                with urlopen(f'https://huggingface.co/datasets/{REPO}/resolve/{revision}/{v["path"]}',timeout=120) as response:
                    digest=hashlib.sha256(); size=0
                    while block:=response.read(1024*1024):
                        digest.update(block); size+=len(block)
                if size!=v['bytes'] or digest.hexdigest()!=v['sha256']:
                    raise ValueError('independent read-back mismatch '+v['path'])
            print('Independent verification passed',len(rows),revision,flush=True)


if __name__=='__main__': main()
