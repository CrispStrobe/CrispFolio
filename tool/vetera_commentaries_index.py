"""Generate reader rows only after verifying the immutable paired TEI release."""
import json
from pathlib import Path
import re
import sys
ROOT=Path(__file__).resolve().parent
sys.path.insert(0,str(ROOT))
from mirror_vetera_commentaries import record, sha, check, inspect
def registry(root=ROOT):
    raw=(root/'vetera_commentaries.json').read_bytes()
    reg=json.loads(raw)
    pin=json.loads((root/'vetera_commentaries_revision.json').read_bytes())
    if pin['registry_sha256']!=sha(raw) or not re.fullmatch(r'[a-f0-9]{40}',pin['hf_revision']):raise ValueError('invalid commentary release pin')
    return reg,pin
def rows(collection,root=ROOT):
    reg,pin=registry(root)
    for p in reg['works']:
        # The published declaration marks Taylor PD but credits modern supplements.
        # Keep the immutable release receipt; hold this composite from reader offers.
        if p['slug']=='proclus-in-platonis-cratylum' and p['language']=='en':continue
        rec=record(p);v=rec['variants'];s=rec['sources']
        if s['collection']!=collection:continue
        old=p.get('reuse')
        if old:path,revision,digest,size=old['file'],old['revision'],old['sha256'],old['bytes']
        else:path,revision,digest,size=v['path'],pin['hf_revision'],v['sha256'],v['bytes']
        edition={'provisional-ai-translation':'Provisional AI working translation',
                 'historical-human-translation':'Historical human translation',
                 'corrected-digital-edition':'Corrected digital Greek edition',
                 'digital-edition-review-required':'Greek edition; digitization review required'}[p['quality']]
        cells=[collection+'.'+p['slug']+'-'+p['language'],v['language'],max(1,round(size/1000)),p['author'],p['title'],edition,
               '|'.join([path,revision,digest]),v['licence'],v['credit'],'plain','','','Vetera Novis Greek/English commentary pairs',
               s['notes']+' Source section IDs preserved for reading alongside the matching witness. '+str(p['sections'])+' sections.',v['source_url']]
        yield [re.sub(r'[\s\x00-\x1f\x7f-\x9f\u202a-\u202e]+',' ',str(c)).strip() for c in cells]
def verify(snapshot,old_cache,root=ROOT):
    reg,pin=registry(root);raw=(root/'vetera_commentaries.json').read_bytes()
    if (snapshot/'audit'/('vetera-commentaries-'+sha(raw)+'.json')).read_bytes()!=raw:raise ValueError('audit mismatch')
    catalogue={x['id']:x for x in map(json.loads,(snapshot/'catalog/variants.jsonl').read_text().splitlines())}
    manifest={x['id']:x for x in map(json.loads,(snapshot/'manifest.jsonl').read_text().splitlines())}
    for p in reg['works']:
        if 'reuse' in p:
            b=(old_cache/(p['slug']+'.'+p['language']+'.xml')).read_bytes();check(b,p['reuse'])
        else:
            rec=record(p);v=rec['variants']
            if catalogue.get(v['id'])!=v or manifest.get(v['id'],{}).get('source')!=rec['sources']:raise ValueError('catalogue or manifest mismatch '+v['id'])
            b=(snapshot/v['path']).read_bytes();check(b,v)
        if inspect(b,p)!=p['metrics']:raise ValueError('edition structure mismatch')
    return len(reg['works'])
if __name__=='__main__':
    if len(sys.argv)!=3:raise SystemExit('usage: vetera_commentaries_index.py SNAPSHOT OLD_CACHE')
    print('Verified',verify(Path(sys.argv[1]),Path(sys.argv[2])),'Greek/English reader witnesses')
