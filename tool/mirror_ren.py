"""ReN 1.1 provider diplomatic reading export, not reconstructed corpus tokens."""
import argparse, gzip, hashlib, html, io, json, re, unicodedata, zipfile
from pathlib import Path, PurePosixPath
from xml.etree import ElementTree as ET
from mirror_scholarly_etexts import get, packed_row, verify, receipt_bytes
from mirror_medieval_priority import sha, publish, merge
from mirror_medieval_texts import REPO, TABLES, load_jsonl, snapshot, jsonl

ROOT=Path(__file__).parent
AUDIT=ROOT/'scholarly_etext_ren-first_audit.json'
RECORD='https://www.fdr.uni-hamburg.de/api/records/9195'
DOI='https://doi.org/10.25592/uhhfdm.9195'
BASE='https://www.fdr.uni-hamburg.de/record/9195/files/'
ARCHIVES={'html_1.1.zip':'d409b0b6fdbee78612f54f2513e9db7c',
          'CorAXML_1.1.zip':'2bd9fc1ba540b9048b9c9586ed5a6736',
          'tei_1.1.zip':'bc63dbf7a83d108c60c5de92cd7a72e3'}
H='{http://www.w3.org/1999/xhtml}'
NS='{http://www.tei-c.org/ns/1.0}'
ET.register_namespace('',NS[1:-1])
LIC='https://creativecommons.org/licenses/by/4.0/'

def check_record(raw):
 r=json.loads(raw);m=r['metadata']
 if str(r['id'])!='9195' or r['doi']!='10.25592/uhhfdm.9195' or m['version']!='1.1' or m['license']['id']!='CC-BY-4.0' or m['creators']!=[{'name':'ReN-Team'}]:
  raise ValueError('ReN archive identity or licence changed')

def archive(cache,name):
 p=cache/name
 if not p.exists(): p.write_bytes(get(BASE+name+'?download=1'))
 data=p.read_bytes()
 if hashlib.md5(data).hexdigest()!=ARCHIVES[name]:raise ValueError('provider archive checksum changed '+name)
 return zipfile.ZipFile(io.BytesIO(data))

def metadata(cora):
 # XML header is a distinct source from the TEI and diplomatic reading export.
 a=re.search(rb'<header>(.*?)</header>',cora,re.S); b=re.search(rb'<cora-header[^>]+/>',cora)
 if not a or not b: raise ValueError('missing CorA header')
 raw=ET.fromstring(b'<header>'+a[1]+b'</header>').text or ''
 meta={}
 for line in raw.splitlines():
  k,sep,v=line.partition(':')
  if sep:meta[k]=html.unescape(v.strip())
  elif line.strip():meta[k]+='\n'+html.unescape(line)
 sig=ET.fromstring(b[0]).get('sigle')
 return sig,meta

def clean(x):return ''.join(x.itertext())

def read_html(raw, item):
 if raw.count(b'<!DOCTYPE html>')!=1: raise ValueError('unexpected HTML doctype')
 data=raw.replace(b'<!DOCTYPE html>',b'',1)
 if re.search(rb'<!\s*(DOCTYPE|ENTITY)\b',data,re.I):raise ValueError('external declaration')
 x=ET.fromstring(data); body=x.find(H+'body')
 if body is None or [e.tag.removeprefix(H) for e in body] not in (['header','table'],['header','table','section']):raise ValueError('unknown reading export')
 if x.findtext(H+'head/'+H+'title')!=item['html_title']:raise ValueError('changed reading title')
 table=body.find(H+'table'); trs=table.findall(H+'tbody/'+H+'tr')
 if not trs or len(trs)!=len(table.findall('.//'+H+'tr')):raise ValueError('missing/nested lines')
 section=body.find(H+'section'); notes={}
 if section is not None:
  if section.get('class')!='footnotes':raise ValueError('unrecognized notes')
  for li in section.findall('.//'+H+'li'):
   ident=li.get('id'); kids=li.findall('.//'+H+'a')
   if not ident or ident in notes or any(a.get('class')!='footnote-back' or a.get('href')!='#fnref'+ident.removeprefix('fn') for a in kids):raise ValueError('unknown footnote')
   # Keep note content except generated back-link arrow; note paragraphs stay distinct.
   def note_text(node):
    s=node.text or ''
    for child in node:
     if child.tag!=H+'a':s+=note_text(child)
     s+=child.tail or ''
    return s
   notes[ident]='\n'.join(note_text(p) for p in li.findall(H+'p'))
   if not notes[ident].strip():raise ValueError('empty note')
 doc=ET.Element(NS+'TEI'); header=ET.SubElement(doc,NS+'teiHeader'); fd=ET.SubElement(header,NS+'fileDesc'); ts=ET.SubElement(fd,NS+'titleStmt'); ET.SubElement(ts,NS+'title').text=item['title']; ET.SubElement(ts,NS+'author').text=item['author']; ps=ET.SubElement(fd,NS+'publicationStmt'); ET.SubElement(ps,NS+'publisher').text='ReN-Team'; ET.SubElement(ET.SubElement(ps,NS+'availability'),NS+'licence',target=LIC).text='CC BY 4.0'; sd=ET.SubElement(fd,NS+'sourceDesc'); ET.SubElement(sd,NS+'p').text=item['notes']; ET.SubElement(sd,NS+'p').text=item['edition_url']; ET.SubElement(sd,NS+'p').text=item['credit']
 tx=ET.SubElement(doc,NS+'text',{'{http://www.w3.org/XML/1998/namespace}lang':'gml'}); out=ET.SubElement(tx,NS+'body'); seen=[]; line_count=0; count=0; digest=hashlib.sha256(); prev_page=None
 def convert(src,dst):
  dst.text=src.text
  for e in src:
   tag=e.tag.removeprefix(H)
   if tag=='a':
    target=(e.get('href') or '').removeprefix('#')
    if e.get('class')!='footnote-ref' or target not in notes or e.get('id')!='fnref'+target.removeprefix('fn') or target in seen:raise ValueError('unresolved footnote')
    n=ET.SubElement(dst,NS+'note',{'type':'editorial','n':target}); n.text=notes[target];seen.append(target)
   elif tag in ('em','strong','del','span','sup'):
    if tag=='span' and e.get('class')!='math inline':raise ValueError('unknown span style')
    n=ET.SubElement(dst,NS+{'em':'ex','strong':'hi','del':'del','span':'note','sup':'hi'}[tag]);
    if tag=='strong':n.set('rend','bold')
    if tag=='sup':n.set('rend','superscript')
    if tag=='span':n.set('type','source-marker')
    convert(e,n)
   else:raise ValueError('unsupported inline element '+tag)
   n.tail=e.tail
 def text_without_refs(node,html_side):
  s=node.text or ''
  for e in node:
   exclude=(e.tag==H+'a' if html_side else e.tag==NS+'note' and e.get('type')=='editorial')
   if not exclude:s+=text_without_refs(e,html_side)
   s+=e.tail or ''
  return s
 for tr in trs:
  if len(tr)!=2 or any(e.tag!=H+'td' for e in tr): raise ValueError('unexpected row')
  loc=clean(tr[0]); page=loc.rsplit(',',1)[0] if ',' in loc else loc
  if page!=prev_page:
   ET.SubElement(out,NS+'pb',n=page);prev_page=page
  p=ET.SubElement(out,NS+'p',n=loc or str(line_count+1));convert(tr[1],p)
  exact=text_without_refs(tr[1],True)
  if exact!=text_without_refs(p,False):raise ValueError('reading characters changed')
  digest.update(json.dumps([loc,exact],ensure_ascii=False).encode()+b'\n');line_count+=1;count+=len(exact.split())
 if set(seen)!=set(notes):raise ValueError('unlinked editorial notes')
 return ET.tostring(doc,encoding='utf-8',xml_declaration=True),line_count,count,digest.hexdigest()

def rows(audit,cache):
 raw=(cache/'record.json').read_bytes() if (cache/'record.json').exists() else get(RECORD);check_record(raw)
 hz=archive(cache,'html_1.1.zip'); cz=archive(cache,'CorAXML_1.1.zip'); tz=archive(cache,'tei_1.1.zip')
 for name in ARCHIVES:
  if sha((cache/name).read_bytes())!=audit['release']['archives'][name]['sha256']:raise ValueError('reviewed archive SHA-256 changed '+name)
 out=[]
 for e in audit['editions']:
  h=hz.read(e['html_member']);c=cz.read(e['cora_member']);t=tz.read(e['tei_member']);sig,meta=metadata(c)
  if sig!=e['sigle'] or meta!=e['metadata'] or meta['base_for_transcription']!='Handschrift/Druck' or meta['language']!='mittelniederdeutsch' or e['licence']!='CC-BY-4.0' or e['decision']!='publish-tier-a' or len(h)!=e['source_bytes'] or sha(h)!=e['source_sha256'] or sha(c)!=e['cora_sha256'] or sha(t)!=e['tei_sha256']:raise ValueError('original witness changed '+e['id'])
  data,lines,count,digest=read_html(h,e)
  if (lines,count,digest,sha(data))!=(e['lines'],e['body_units'],e['reading_sha256'],e['uncompressed_sha256']):raise ValueError('reader conversion changed '+e['id'])
  row=packed_row(e,gzip.compress(data,compresslevel=9,mtime=0),count,sha(h),len(h))
  if row[1]['path']!=e['path']:raise ValueError('changed path')
  out.append(row)
 if len({v['reader_id'] for _,v,_ in out})!=len(out) or len({v['source_sha256'] for _,v,_ in out})!=len(out):raise ValueError('duplicate witnesses')
 return out

def reconcile(tables,manifest,rs):
 prev=list(tables['variants'].values()); hashes={v.get(k) for v in prev for k in ('source_sha256','uncompressed_sha256','sha256')};paths={v.get('path') for v in prev};ids={v.get('reader_id') for v in prev}
 for common,v,_ in rs:
  if v['path'] in paths or v['reader_id'] in ids or v['source_sha256'] in hashes or v['uncompressed_sha256'] in hashes:raise ValueError('existing exact reading '+v['reader_id'])
 merge(tables,manifest,rs)

def main():
 p=argparse.ArgumentParser(description=__doc__);p.add_argument('--cache',type=Path,required=True);p.add_argument('--catalogue',type=Path);p.add_argument('--publish',action='store_true');p.add_argument('--revision');p.add_argument('--receipt');args=p.parse_args();args.cache.mkdir(parents=True,exist_ok=True)
 audit=json.loads(AUDIT.read_text());rs=rows(audit,args.cache);print('Qualified',len(rs),'readings',sum(v['body_units'] for _,v,_ in rs),'body units',flush=True)
 if args.catalogue:reconcile({t:load_jsonl((args.catalogue/(t+'.jsonl')).read_bytes()) for t in TABLES},load_jsonl((args.catalogue/'manifest.jsonl').read_bytes()),rs)
 rev=args.revision
 if args.publish:
  import os
  from huggingface_hub import HfApi, hf_hub_download, CommitOperationAdd
  api=HfApi(token=os.environ['HF_TOKEN'])
  for attempt in range(3):
   head=api.repo_info(REPO,repo_type='dataset').sha
   def read(path):return Path(hf_hub_download(REPO,path,repo_type='dataset',revision=head,token=api.token)).read_bytes()
   tables={t:load_jsonl(read(f'catalog/{t}.jsonl')) for t in TABLES};manifest=load_jsonl(read('manifest.jsonl'))
   reconcile(tables,manifest,rs)
   rec=receipt_bytes(audit,rs); receiptname='audit/'+snapshot(rec)
   files={v['path']:data for _,v,data in rs}; files[receiptname]=rec
   files.update({f'catalog/{t}.jsonl':jsonl(tables[t]) for t in TABLES});files['manifest.jsonl']=jsonl(manifest)
   existing=set(api.list_repo_files(REPO,repo_type='dataset',revision=head))
   if any(v['path'] in existing for _,v,_ in rs) or receiptname in existing:raise ValueError('existing payload path or receipt')
   ops=[CommitOperationAdd(path_in_repo=path,path_or_fileobj=raw) for path,raw in files.items()]
   try:
    rev=api.create_commit(repo_id=REPO,repo_type='dataset',revision='main',parent_commit=head,operations=ops,commit_message='ReN: 80 reviewed diplomatic reading witnesses').oid
    for path,raw in files.items():
     remote=Path(hf_hub_download(REPO,path,repo_type='dataset',revision=rev,token=api.token)).read_bytes()
     if sha(remote)!=sha(raw):raise ValueError('HF readback mismatch '+path)
    break
   except Exception as e:
    if getattr(getattr(e,'response',None),'status_code',0) not in (409,412) or attempt==2:raise
 if rev:
  receipt=args.receipt or 'audit/'+snapshot(receipt_bytes(audit,rs));pins=verify(rev,receipt,audit,rs)
  raw=get(f'https://huggingface.co/datasets/{REPO}/resolve/{rev}/{receipt}');assert receipt=='audit/'+snapshot(raw)
  AUDIT.with_name(AUDIT.name.replace('_audit.json','_receipt.json')).write_bytes(raw)
  AUDIT.with_name(AUDIT.name.replace('_audit.json','_published.json')).write_text(json.dumps(pins,indent=2,ensure_ascii=False)+'\n')
  print('Verified revision',rev)
if __name__=='__main__':main()
