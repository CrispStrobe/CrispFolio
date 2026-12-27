"""Rebuild Thaqalayn readers from archived Arabic and validate a pinned HF snapshot."""
import argparse
import json
from pathlib import Path
import re
from urllib.request import urlopen

from licence_tiers import tier_index
from mirror_arabic_vocalized import TARGET, load_jsonl, sha, stats
from thaqalayn_volumes import BASE, BATCHES, INVENTORY, build, dump


def require(condition, label):
    if not condition:
        raise ValueError(f'failed verification: {label}')


def verify(read, audit_path):
    raw = read(audit_path)
    require(audit_path == f'audit/arabic-vocalized-{sha(raw)[:16]}.json', 'audit digest')
    audit = json.loads(raw)
    keys = set(audit['inventory'])
    batch = next((name for name, books in BATCHES.items() if keys == set(books)), None)
    if batch:
        registry = json.loads(Path(__file__).with_name(f'thaqalayn_{batch}.json').read_text())
        pins = registry['sha256']
        inventory = registry['inventory']
        require(set(pins) == keys, batch)
    else:
        pins = json.loads(Path(__file__).with_name('thaqalayn_volume_hashes.json').read_text())
        inventory = INVENTORY
        require(set(pins) == {'42', '43', '44', '45'}, 'volume set')
    require(audit['inventory'] == {b: inventory[b] for b in pins}, 'chapter inventory')
    manifest = load_jsonl(read('manifest.jsonl'))
    tiers = tier_index(manifest)
    tier_path = f'audit/licence-tiers-{sha(tiers)[:16]}.jsonl'
    require(read(tier_path) == tiers, 'tier snapshot')
    tables = {k: load_jsonl(read('catalog/' + k + '.jsonl'))
              for k in ('authors', 'works', 'sources', 'variants')}
    chapters = {}
    records = []
    for book, digest in pins.items():
        if book == '14':
            work = 'al-saduq/works/al-tawhid'
        elif book == '24':
            work = 'ibn-qulawayh/works/kamil-al-ziyarat'
        elif '.' in book:
            volume, part = book.split('.')
            work = f'al-kulayni/works/al-kafi-vol-{volume}-book-{part}'
        elif book in ('11', '12'):
            work = f'al-saduq/works/uyun-akhbar-al-rida-vol-{int(book)-10}'
        else:
            work = f'al-tusi/works/tahdhib-al-ahkam-vol-{int(book)-40}'
        root = f'authors/{work}/thaqalayn/'
        original = read(root + 'source-reports.json')
        require(sha(original) == digest, root)
        entries = json.loads(original)
        start = 0
        for path, (count, _) in inventory[book].items():
            section = entries[start:start+count]
            require(len(section) == count, path)
            for i, row in enumerate(section, 1):
                ref = path.replace('/chapter/', '/hadith/') + '/' + str(i)
                require(row['reference'] == ref and row['url'] == BASE + ref, ref)
                require(row['sha256'] == sha(row['arabic'].encode()), ref)
            chapters[path] = dict(reports=count, sha256=sha(dump(section)),
                                  coverage=stats([(e['reference'], e['arabic']) for e in section]))
            start += count
        record, payload, extra = build(book, entries)
        records.append(record)
        for path, data in {**payload, **extra}.items():
            require((original if path.endswith('/source-reports.json') else read(path)) == data, path)
        for k, item in record.items():
            require(tables[k][item['id']] == item, item['id'])
        v = record['variants']
        nested = dict(id=v['id'], author=record['authors'], work=record['works'],
                      source=record['sources'],
                      variant={k: x for k, x in v.items() if k not in ('author', 'work', 'source')})
        require(manifest[v['id']] == nested, v['id'])
        require(load_jsonl(tiers)[v['id']]['licence_tier'] == 'A', v['id'])
    require(audit['records'] == records and audit['chapters'] == chapters, 'audit replay')
    print('Verified', tier_path, sum(r['variants']['passages'] for r in records), 'reports')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('revision')
    parser.add_argument('audit')
    args = parser.parse_args()
    require(re.fullmatch('[a-f0-9]{40}', args.revision), 'revision')
    require(re.fullmatch(r'audit/arabic-vocalized-[a-f0-9]{16}\.json', args.audit), 'audit path')

    def remote(path):
        with urlopen(f'https://huggingface.co/datasets/{TARGET}/resolve/{args.revision}/{path}',
                     timeout=120) as response:
            return response.read()

    verify(remote, args.audit)
