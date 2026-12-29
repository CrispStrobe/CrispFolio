#!/usr/bin/env python3
"""Independent immutable HF readback and fail-closed multilingual VN reader index.

No release pin means no new work offers. Only the remote verifier can create a
pin: it checks all raw TEI, the exact audit receipt and every catalogue/manifest
record at a user-supplied committed revision. Local staging alone cannot pin.
"""
from __future__ import annotations

import argparse
import json
from pathlib import Path
import re
import sys
import urllib.request

ROOT=Path(__file__).resolve().parent
sys.path.insert(0,str(ROOT))
from publish_vetera_library import releases, record, validated, PIN
from vetera_catalogue import digest, key
from licence_tiers import tier
from verify_vetera_library_alignment import sections, alignment

REPO='https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/'
REV=re.compile(r'[a-f0-9]{40}\Z')
SHA=re.compile(r'[a-f0-9]{64}\Z')
LABELS={'mixed-translation-review-required':'Historical translation with separately credited additions',
        'provisional-ai-translation':'Provisional AI working translation',
        'historical-translation-review-required':'Historical translation; transcription unreviewed',
        'digital-edition-review-required':'Historical digital edition; transcription unreviewed'}


def pins(root=ROOT):
    file=root/PIN.name
    if not file.exists():return {}
    obj=json.loads(file.read_bytes());result={}
    if obj.get('schema')!=1:raise ValueError('unsupported VN publication pin')
    for p in obj['releases']:
        h=p['registry_sha256'];rev=p['hf_revision']
        if not SHA.fullmatch(h) or not REV.fullmatch(rev) or h in result:raise ValueError('invalid or duplicate VN publication pin')
        result[h]=rev
    return result


def verify(raw,read):
    reg=json.loads(raw);h=digest(raw)
    if read('audit/vetera-library-'+h+'.json')!=raw:raise ValueError('VN release audit differs')
    indexes={}
    for table in ('authors','works','sources','variants','manifest'):
        path='manifest.jsonl' if table=='manifest' else 'catalog/'+table+'.jsonl'
        values=[json.loads(line) for line in read(path).splitlines() if line.strip()]
        idx={r['id']:r for r in values}
        if len(idx)!=len(values):raise ValueError('duplicate catalog identity in '+table)
        indexes[table]=idx
    seen=set()
    for row in reg['works']:
        rec=record(row);v=rec['variants'];ident=v['id']
        if ident in seen:raise ValueError('duplicate release witness')
        seen.add(ident)
        author=indexes['authors'].get(rec['authors']['id']);work=indexes['works'].get(rec['works']['id'])
        if author is None or work is None or work.get('author')!=rec['authors']['id']:raise ValueError('catalog parent missing '+ident)
        s=rec['sources'];expected={'id':ident,'author':author,'work':work,'source':s,'variant':{k:x for k,x in v.items() if k not in ('author','work','source')}}
        if indexes['sources'].get(s['id'])!=s or indexes['variants'].get(ident)!=v or indexes['manifest'].get(ident)!=expected:raise ValueError('VN catalogue/manifest mismatch '+ident)
        data=read(v['path'])
        # Remote payload MUST be exact; date normalization is only for upstream reacquisition.
        if len(data)!=v['bytes'] or digest(data)!=v['sha256'] or validated(row,data)!=data:raise ValueError('VN raw mismatch '+ident)
    return len(seen)


def library_original(row, root=ROOT):
    """Reuse the actual pinned edition when it already has a section reader."""
    h = row['original_registry_sha256']
    revision = pins(root).get(h)
    if not revision:
        raise ValueError('unpublished VN companion')
    for _, raw, reg in releases(root):
        if digest(raw) != h:
            continue
        for work in reg['works']:
            if (work['slug'] != row['slug'] or work['language'] != row['original_language']
                    or work['language'] != work['original_language']):
                continue
            v = record(work)['variants']
            expected = dict(licence=v['licence'], credit=v['credit'], path=v['path'],
                            hf_revision=revision, sha256=v['sha256'])
            if row.get('parallel_original_evidence') != expected:
                raise ValueError('VN companion evidence differs')
            return dict(v, slug=work['slug'], file=v['path'])
    raise ValueError('missing VN companion edition')


def parallel_origins(path,reg,root=ROOT):
    """Use old edition receipts for section-view companions, never relicense them."""
    alignment_file=root/'vetera_library_alignment.json' if path.name=='vetera_library_release.json' else path.with_name(path.stem+'-alignment.json')
    pairs=json.loads(alignment_file.read_bytes())['pairs']
    by={(a['slug'],a['language']):a for a in pairs}
    if len(by)!=len(pairs):raise ValueError('duplicate alignment receipt')
    old={o['slug']:o for o in json.loads((root/'vetera_novis_works.json').read_bytes())['works']}
    for r in reg['works']:
        if r['language']==r['original_language']:continue
        a=by[(r['slug'],r['language'])];coverage=r['coverage']
        if 'original_registry_sha256' in r:
            o=library_original(r,root)
            if a['old_revision'] != r['parallel_original_evidence']['hf_revision']:
                raise ValueError('wrong VN companion revision')
        else:
            o=old[r['slug']]
        from vn_legacy_holds import held
        if held(o):raise ValueError('held legacy original cannot be a parallel companion')
        if (a['old_file'],a['old_sha256'],a['original_language'],a['new_sha256'])!=(o['file'],o['sha256'],o['language'],r['metadata']['sha256']) or not REV.fullmatch(a['old_revision']):raise ValueError('invalid original alignment pin')
        if (len(a['shared']),len(a['left_only']),len(a['right_only']),a['ordered'])!=(coverage['shared'],coverage['original_only'],coverage['translation_only'],coverage['ordered']):raise ValueError('alignment coverage mismatch')
        yield r,o,a


def clean_cells(cells):
    return [re.sub(r'[\s\x00-\x1f\x7f-\x9f\u202a-\u202e]+',' ',str(c)).strip() for c in cells]


def rows(collection,root=ROOT):
    p=pins(root);batches=list(releases(root));known={digest(raw) for _,raw,_ in batches}
    if set(p)-known:raise ValueError('VN publication pin has no reviewed registry')
    seen_origins=set()
    for path,raw,reg in batches:
        rev=p.get(digest(raw))
        if rev is None:continue
        for row in reg['works']:
            rec=record(row);v=rec['variants'];s=rec['sources']
            if s['collection']!=collection:continue
            label=LABELS[v['quality']]
            if (row.get('coverage') or {}).get('scope')=='partial':label+=' (partial)'
            kind='edition' if row['language']==row['original_language'] else 'translation'
            cells=[collection+'.'+row['slug']+'-'+row['language'],v['language'],max(1,round(v['bytes']/1000)),row['author'],row['title'],label,
                   '|'.join((v['path'],rev,v['sha256'])),v['licence'],v['credit'],'plain','','','VN '+row['slug'],
                   s['notes']+' VN witness kind: '+kind+'. '+str(v['sections'])+' source sections.',v['source_url']]
            yield clean_cells(cells)
        for r,o,a in parallel_origins(path,reg,root):
            if 'original_registry_sha256' in r:continue
            coll='vetera-library-'+str(tier(o['licence'])).lower()
            if coll!=collection:continue
            ident=(o['slug'],o['language'])
            if ident in seen_origins:continue
            seen_origins.add(ident)
            yield clean_cells([collection+'.'+o['slug']+'-'+o['language']+'-section-view',o['language'],max(1,round(o['bytes']/1000)),o['author'],o['title'],
                'Historical digital edition; transcription unreviewed (section view)',
                '|'.join((o['file'],a['old_revision'],o['sha256'])),o['licence'],o['credit'],'plain','','','VN '+o['slug'],
                'Existing original-language witness with stable source section identifiers for parallel reading; original licence unchanged. VN witness kind: edition.',o['work_url']])


def verify_remote(registry,rev,root=ROOT):
    if not REV.fullmatch(rev):raise ValueError('an immutable HF commit is required')
    raw=registry.read_bytes();h=digest(raw)
    if h not in {digest(b) for _,b,_ in releases(root)}:raise ValueError('unknown reviewed VN release')
    def read_at(revision,path):
        url=REPO+revision+'/'+path
        request=urllib.request.Request(url,headers={'User-Agent':'CrispFolio independent VN verifier/1.0'})
        with urllib.request.urlopen(request,timeout=120) as response:return response.read()
    count=verify(raw,lambda path:read_at(rev,path))
    # Verify existing originals independently, using the exact previously checked revision.
    checked={}
    for r,o,a in parallel_origins(registry,json.loads(raw),root):
        k=(a['old_revision'],o['file'])
        if k not in checked:
            data=read_at(*k)
            if len(data)!=o['bytes'] or digest(data)!=o['sha256']:raise ValueError('old VN original digest differs')
            checked[k]=sections(data,o['language'])
        actual=alignment(checked[k],r['metadata']['section_ids'])
        if any(a[f]!=actual[f] for f in ('shared','left_only','right_only','ordered')):raise ValueError('old VN alignment differs')
    existing=pins(root)
    if h in existing and existing[h]!=rev:raise ValueError('refusing to alter existing immutable pin')
    if h not in existing:
        pin=root/PIN.name
        obj=json.loads(pin.read_bytes()) if pin.exists() else {'schema':1,'releases':[]}
        obj['releases'].append({
            'registry_sha256':h, 'hf_revision':rev,
            'verification':'Independent immutable readback of audit, raw TEI, catalogues, manifest, original digests and section IDs',
        })
        obj['releases'].sort(key=lambda entry:entry['registry_sha256'])
        tmp=pin.with_suffix('.tmp')
        tmp.write_text(json.dumps(obj,indent=2)+'\n')
        tmp.replace(pin)
    print('Independently verified',count,'VN witnesses at',rev)

def sync_inventory(root=ROOT, *, check=False):
    """Advance only reviewed entries covered by an existing immutable pin."""
    dest = root / 'vetera_library_inventory.json'
    inventory = json.loads(dest.read_bytes())
    indexed = {key(r): r for r in inventory['rows']}
    if len(indexed) != len(inventory['rows']):
        raise ValueError('duplicate VN inventory identity')
    verified = pins(root)
    covered = set()
    changed = 0
    for _, raw, reg in releases(root):
        revision = verified.pop(digest(raw), None)
        if revision is None:
            continue
        for work in reg['works']:
            ident = key(work)
            covered.add(ident)
            info = indexed.get(ident, {}).get('inspection', {})
            meta = work['metadata']
            if info.get('state') not in ('reviewed-for-publication', 'published-verified'):
                raise ValueError(f'not an approved inventory entry: {ident}')
            fields = {'licence': 'licence', 'bytes': 'bytes', 'sections': 'section_count',
                      'sources': 'sources'}
            if any(info.get(k) != meta[v] for k, v in fields.items()):
                raise ValueError(f'inventory evidence differs: {ident}')
            if info.get('hf_revision', revision) != revision:
                raise ValueError(f'different inventory revision: {ident}')
            if info['state'] != 'published-verified' or 'hf_revision' not in info:
                info.update(state='published-verified', hf_revision=revision)
                changed += 1
    if verified:
        raise ValueError('VN publication pin has no reviewed registry')
    for ident, entry in indexed.items():
        if entry.get('inspection', {}).get('state') == 'published-verified' and ident not in covered:
            raise ValueError(f'no release pin for verified inventory entry: {ident}')
    if changed:
        if check:
            raise ValueError(f'{changed} published VN entries await inventory update')
        # Preserve acquisition dates, holds, and all other catalogue fields.
        tmp = dest.with_suffix('.tmp')
        tmp.write_text(json.dumps(inventory, ensure_ascii=False, separators=(',', ':')) + '\n',
                       encoding='utf-8')
        tmp.replace(dest)
    return changed


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--registry', type=Path)
    parser.add_argument('--revision')
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument('--sync-inventory', action='store_true',
                      help='Reconcile reviewed entries using verified pins only')
    mode.add_argument('--check-inventory', action='store_true',
                      help='Offline check of inventory entries against verified pins')
    args = parser.parse_args()
    if args.registry or args.revision:
        if not (args.registry and args.revision):
            parser.error('specify --registry and --revision together')
        if args.check_inventory:
            parser.error('--check-inventory is offline')
        verify_remote(args.registry, args.revision)
    elif not (args.sync_inventory or args.check_inventory):
        parser.error('specify a release and revision or an inventory operation')
    if args.sync_inventory or args.check_inventory:
        print('Updated', sync_inventory(check=args.check_inventory), 'VN inventory entries')
