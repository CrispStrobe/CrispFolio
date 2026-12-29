"""Publish reviewed original Latin TEI batches with independent revision checks."""
import argparse
import json
from pathlib import Path
import time

from integrate_lta_expansion import verify_payload
from mirror_lta_expansion import rows_from
from mirror_medieval_followup import scta
from mirror_medieval_priority import fetch, publish, NCSA

HERE = Path(__file__).parent


def scholastic(registry, cached=None):
    works = json.loads((HERE / 'scta_works.json').read_text())['works']
    allow = {w['id']: w for w in works if not w.get('excluded_reason') and w.get('language') == 'la'}
    seen = set()
    for e in registry['editions']:
        key = e['id']
        if (key in seen or key in registry['holds'] or key not in allow
                or any(e.get(k) != v for k, v in allow[key].items())
                or e['url'] != f'https://scta.info/api/corpus/v1/texts/{key}?format=xml'
                or e['held'] or set(e['coverage']) != {NCSA}):
            raise ValueError('Unapproved corpus ' + key)
        seen.add(key)
        raw = (cached / 'scta' / (key + '.xml')).read_bytes() if cached else fetch(e['url'], 'scta.info')
        yield from scta(e, raw, allow)


def mirror(rows, registry):
    from huggingface_hub.utils import HfHubHTTPError
    for attempt in range(3):
        try:
            revision = publish(rows, registry)
            break
        except HfHubHTTPError as exc:
            if attempt == 2 or exc.response.status_code not in (409, 412):
                raise
            time.sleep(3 * (attempt + 1))
    for _, variant, _ in rows:
        verify_payload(revision, variant)
    print('Independent verification passed', len(rows), revision, flush=True)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--cached', type=Path)
    parser.add_argument('--publish', action='store_true')
    args = parser.parse_args()
    for name, build in [('lta', rows_from), ('scta', scholastic)]:
        path = HERE / f'medieval_{name}_monastic_audit.json'
        audit = json.loads(path.read_text())
        rows = list(build(audit, args.cached))
        if not rows or len({v['path'] for _, v, _ in rows}) != len(audit['editions']):
            raise ValueError('Incomplete batch ' + name)
        print('Checked', name, len(rows), flush=True)
        if args.publish:
            mirror(rows, path)
