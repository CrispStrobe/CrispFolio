#!/usr/bin/env python3
"""Flag shared VN section IDs that merit inspection in an offline HF mirror.

Print identifiers and counts only. Findings never modify rights or section
links. Digest checks use the same release and original receipts as the reader.
"""
import argparse
from collections import Counter
import json
from pathlib import Path
import re
from statistics import median
import xml.etree.ElementTree as ET

from vetera_catalogue import ID, LANG, NS, digest
from vetera_library_index import parallel_origins, pins, record, releases


def text(node):
    """Exclude the note itself but retain following text and inline words."""
    if node.tag == NS + 'note':
        return ''
    boundary = node.tag in {NS + tag for tag in ('p', 'item', 'lb', 'cell', 'row')}
    return (' ' if boundary else '') + (node.text or '') + ''.join(
        text(child) + (child.tail or '') for child in node)


def bodies(path, expected, language):
    raw = path.read_bytes()
    if digest(raw) != expected:
        raise ValueError(f'wrong witness bytes for {path.name}')
    body = ET.fromstring(raw).find(NS + 'text/' + NS + 'body')
    if body is None:
        raise ValueError('missing TEI body')
    result = {}
    for parent in body.iter(NS + 'div'):
        for node in parent.findall(NS + 'div'):
            if node.get('type') not in ('edition', 'translation') or node.get(LANG) != language:
                continue
            ref = parent.get(ID)
            if not ref or ref in result:
                raise ValueError('missing or duplicate section')
            result[ref] = ' '.join(text(node).split())
    return result


def inspect(left, right, shared, language):
    """Size outliers and repeated translations are leads, never corrections."""
    if [ref for ref in left if ref in right] != shared or len(shared) != len(set(shared)):
        raise ValueError('shared sections disagree with receipt')
    ratios = [len(right[k])/len(left[k]) for k in shared if len(left[k]) > 150 and right[k]]
    scale = median(ratios) if len(ratios) >= 3 else None
    first = {}
    for ref in shared:
        src, dest = left[ref], right[ref]
        flags = []
        if not src or not dest:
            flags.append('empty-reading-body')
        elif scale is not None:
            if len(src) > 200 and len(dest) < 0.4 * scale * len(src):
                flags.append('short')
            if len(dest) > 250 and len(dest) > 2.5 * scale * len(src):
                flags.append('long')
        if len(dest) > 100 and src == dest:
            flags.append('identical')
        if len(dest) > 130 and dest in first and left[first[dest]] != src:
            flags.append('repeated')
        if language == 'la' and re.search(r'\b(?:divus|S\.)\s+Thom(?:as|â)\b', dest, re.I):
            flags.append('check-later-citation')
        if dest:
            first.setdefault(dest, ref)
        if flags:
            yield dict(ref=ref, source_chars=len(src), target_chars=len(dest), flags=flags)


def review(mirror):
    revisions = pins()
    counts = Counter()
    pairs = total = 0
    findings = []
    for path, data, registry in releases():
        revision = revisions.get(digest(data))
        if not revision:
            continue
        for work, original, match in parallel_origins(path, registry):
            old = mirror / match['old_revision'] / original['file']
            new = mirror / revision / record(work)['variants']['path']
            left = bodies(old, match['old_sha256'], original['language'])
            right = bodies(new, match['new_sha256'], work['language'])
            for item in inspect(left, right, match['shared'], work['language']):
                counts.update(item['flags'])
                findings.append(dict(slug=work['slug'], language=work['language'],
                                     revision=revision, **item))
            pairs += 1
            total += len(match['shared'])
    return dict(pairs=pairs, shared=total, flags=dict(counts), findings=findings)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('mirror', type=Path, help='Root of REVISION/authors/... tree')
    print(json.dumps(review(parser.parse_args().mirror), indent=2))
