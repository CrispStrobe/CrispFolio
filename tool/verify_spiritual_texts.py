"""Verify the immutable HF files, catalogue, manifest and audit before pinning."""
import argparse
from concurrent.futures import ThreadPoolExecutor
import json
from pathlib import Path
import re
import urllib.request

from spiritual_texts import PREFIX, PIN, REG, YOGA, registry, record, sha, verify


def verify_release(read, path=REG):
    raw, works = registry(path)
    if read(f'audit/{PREFIX}-{sha(raw)}.json') != raw:
        raise ValueError('Audit differs')

    def index(path):
        values = [json.loads(x) for x in read(path).splitlines() if x.strip()]
        out = {v['id']: v for v in values}
        if len(out) != len(values):
            raise ValueError('Duplicate IDs in '+path)
        return out

    with ThreadPoolExecutor(4) as pool:
        tables = ['authors','works','sources','variants','manifest']
        paths = ['catalog/'+k+'.jsonl' for k in tables[:-1]] + ['manifest.jsonl']
        db = dict(zip(tables, pool.map(index, paths)))
        def check(r):
            rec = record(r)
            author = db['authors'][r['author_id']]
            work = db['works'][rec['works']['id']]
            if work['author'] != author['id']:
                raise ValueError('Wrong parent')
            v = rec['variants']
            for name in ('sources','variants'):
                if db[name][rec[name]['id']] != rec[name]:
                    raise ValueError('Catalogue differs '+v['id'])
            nested = dict(id=v['id'], author=author, work=work, source=rec['sources'],
                          variant={k:x for k,x in v.items() if k not in ('author','work','source')})
            if db['manifest'][v['id']] != nested:
                raise ValueError('Manifest differs '+v['id'])
            verify(r, read(v['path']))
        list(pool.map(check, works))
    return sha(raw)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('revision')
    parser.add_argument('--save', type=Path)
    parser.add_argument('--yoga', action='store_true')
    args = parser.parse_args()
    pin_path = YOGA.with_name('spiritual_yoga_revision.json') if args.yoga else PIN
    if not re.fullmatch('[a-f0-9]{40}',args.revision):
        parser.error('Immutable revision required')

    def fetch(path):
        url = 'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/'+args.revision+'/'+path
        with urllib.request.urlopen(url,timeout=120) as f:
            data = f.read()
        if path.startswith('authors/') and args.save:
            dest = args.save/path
            dest.parent.mkdir(parents=True,exist_ok=True)
            dest.write_bytes(data)
        return data

    digest = verify_release(fetch, YOGA if args.yoga else REG)
    pin = dict(revision=args.revision, registry_sha256=digest)
    if pin_path.exists() and json.loads(pin_path.read_bytes()) != pin:
        raise ValueError('Refusing to overwrite an existing pin')
    pin_path.write_text(json.dumps(pin,indent=2)+'\n')
    print('Verified',args.revision)
