#!/usr/bin/env python3
"""Audit the missing Creuzer endings without modifying either witness."""

import argparse
import hashlib
import json
from pathlib import Path
import xml.etree.ElementTree as ET

from verify_neoplatonic_greek_sample import Q, edits, tokens, verify

SUPPLEMENT = Path(__file__).with_name('creuzer_continuations.json')
# Page numbers refer to the printed Greek. Leaves identify uncompressed
# archive members, independent of how a viewer numbers the front matter.
PAGES = {12: (22, 37), 57: (92, 107), 171: (256, 271)}


def digest(text):
    return hashlib.sha256(text.encode('utf-8')).hexdigest()


def joined_proof(unit, continuation):
    """Check the Wroot selection before appending the separate print reading."""
    n = continuation['proposition']
    if (n not in PAGES or (continuation['page'], continuation['leaf']) != PAGES[n]
            or unit['locator']['prop'] != n or unit['id'] != f'el.{n}'
            or continuation['base_id'] != unit['id']):
        raise ValueError('wrong Creuzer proposition or page')
    base, tail = unit['text'], continuation['text']
    if digest(base) != continuation['base_text_sha256']:
        raise ValueError('changed Creuzer selection')
    if not tail.strip() or digest(tail) != continuation['text_sha256']:
        raise ValueError('changed continuation')
    result = base + '\n\n' + tail
    if digest(result) != continuation['joined_text_sha256']:
        raise ValueError('joined proof mismatch')
    return result


def verify_scans(scans, supplements):
    """Accept extracted archival JP2 files named as in the repository notes."""
    for s in supplements:
        image = scans / f"leaf{s['leaf']}.jp2"
        if hashlib.sha256(image.read_bytes()).hexdigest() != s['scan_sha256']:
            raise ValueError(f'wrong Creuzer image: {image}')


def check_boundaries(units, supplements, scans=None):
    data = json.loads(SUPPLEMENT.with_name('creuzer_boundaries.json').read_bytes())
    registry = json.loads(SUPPLEMENT.with_name('neoplatonic_witnesses.json').read_bytes())
    greek, = [w for w in registry['works'] if w['language'] == 'grc']
    if data['source_sha256'] != greek['sha256']:
        raise ValueError('wrong Greek release')
    pages = data['checked_pages']
    if len(units) != 13 or len(pages) != 20:
        raise ValueError('incomplete page audit')
    tails = {s['proposition']: s for s in supplements}
    for unit, check in zip(units, data['propositions'], strict=True):
        n = check['n']
        if (unit['id'] != f'el.{n}' or digest(unit['text']) != check['proof_sha256']
                or check['last_print_page'] not in check['pages_examined']
                or not all(str(p) in pages for p in check['pages_examined'])):
            raise ValueError('wrong proof or page boundary')
        if check['missing_terminal_words'] != len(tokens(tails.get(n, {}).get('text', ''))):
            raise ValueError('unexpected continuation length')
        if n in tails:
            joined_proof(unit, tails[n])
            page = pages[str(check['last_print_page'])]
            if (page['jp2_sha256'], page['leaf']) != (tails[n]['scan_sha256'], tails[n]['leaf']):
                raise ValueError('supplement scan disagrees with boundary audit')
    if scans is not None:
        verify_scans(scans, [dict(leaf=p['leaf'], scan_sha256=p['jp2_sha256'])
                             for p in pages.values()])


def audit(wroot, dodds, scans=None):
    """Read only the three previously identified proposition bodies for comparison."""
    # The earlier audit checks the byte pins, position and Roman head numerals.
    sample = verify(wroot, dodds)
    supplements = json.loads(SUPPLEMENT.read_bytes())['continuations']
    if [s['proposition'] for s in supplements] != list(PAGES):
        raise ValueError('missing or duplicate Creuzer continuation')
    units = json.loads(wroot)['passages']['proclus-elements-creuzer-1822']
    check_boundaries(units, supplements, scans)
    root = ET.fromstring(dodds)
    rows = []
    for n in (12, 56, 57):
        unit, = [u for u in units if u['locator']['prop'] == n]
        div, = [d for d in root.iter(Q('div'))
                if d.get('type') == 'propositio' and d.get('n') == str(n - 1)]
        reference = tokens(''.join(div.find(Q('div')).itertext()))
        current = tokens(unit['text'])
        internal, boundary = edits(current, reference, prefix=True)
        suffix = reference[boundary:]
        joined = current
        if n in PAGES:
            supplement, = [s for s in supplements if s['proposition'] == n]
            joined = tokens(joined_proof(unit, supplement))
        rows.append(dict(proposition=n, wroot_words=len(current),
                         dodds_words=len(reference), dodds_prefix_words=boundary,
                         prefix_edits=internal, dodds_suffix_words=len(suffix),
                         wroot_full_comparison_edits=edits(current, reference)[0],
                         added_print_words=len(joined)-len(current),
                         continuation_edits=edits(joined[len(current):], suffix)[0],
                         joined_full_comparison_edits=edits(joined, reference)[0]))
    return dict(source_sha256=sample['source_sha256'], scans_checked=scans is not None,
                benchmark_gold=False, propositions=rows)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('wroot', type=Path)
    parser.add_argument('dodds', type=Path)
    parser.add_argument('--scans', type=Path, help='Directory with the 20 examined JP2 leaves')
    args = parser.parse_args()
    print(json.dumps(audit(args.wroot.read_bytes(), args.dodds.read_bytes(), args.scans), indent=2))
