"""Publish reviewed SCTA reading texts, omitting individually restricted components."""
import argparse
import json
from pathlib import Path

from mirror_medieval_followup import scta
from mirror_medieval_priority import fetch, sha, NCSA
from mirror_monastic import mirror

HERE = Path(__file__).parent
REGISTRY = HERE / 'medieval_scta_sentences_audit.json'


def rows(registry, cached=None):
    works = json.loads((HERE / 'scta_works.json').read_text())['works']
    allow = {w['id']: w for w in works if w.get('language') == 'la' and not w.get('excluded_reason')}
    seen = set()
    for e in registry['editions']:
        key = e['id']
        if (key.lower() in seen or key in registry['holds'] or key not in allow
                or any(e.get(k) != v for k, v in allow[key].items())
                or e['url'] != f'https://scta.info/api/corpus/v1/texts/{key}?format=xml'
                or set(e['coverage']) != {NCSA} or e['coverage'][NCSA] <= 0
                or e['held'] != registry['excluded_components'].get(key, {}).get('titles', [])):
            raise ValueError('Unapproved SCTA work ' + key)
        seen.add(key.lower())
        raw = (cached / (key+'.xml')).read_bytes() if cached else fetch(e['url'], 'scta.info')
        (row,) = scta(e, raw, allow)
        if sha(row[2]) != e['selection_sha256' if e['held'] else 'sha256']:
            raise ValueError('Changed selection ' + key)
        yield row


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--cached', type=Path)
    parser.add_argument('--publish', action='store_true')
    args = parser.parse_args()
    batch = list(rows(json.loads(REGISTRY.read_text()), args.cached))
    if not batch:
        raise ValueError('Empty publication')
    if args.publish:
        mirror(batch, REGISTRY)
