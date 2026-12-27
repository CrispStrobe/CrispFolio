"""Acquire Arabic reports only. Save a review bundle for independent verification."""
import json
from pathlib import Path
import re
import time

from mirror_arabic_vocalized import WORD, edition, sha, stats
from screen_tusi import COUNTS, fetch, screen

BASE = 'https://thaqalayn.com'
SCREEN = Path(__file__).with_name('tusi_41_screen.json')
CREDIT = ('Abū Ǧaʿfar al-Ṭūsī, Tahḏīb al-aḥkām, vol. 1. Source: Stichting Thaqalayn, '
          'https://thaqalayn.com/book/41, CC BY 4.0 https://creativecommons.org/licenses/by/4.0/. '
          'Arabic reports extracted in reference order, whitespace folded. '
          'Commentary, translations and grades excluded. No inferred marks.')


def dump(value):
    return (json.dumps(value, ensure_ascii=False, indent=2) + '\n').encode()


def reports(page, chapter, baseline):
    sample = screen(page, chapter)
    if baseline is not None and sample['hadith'] != baseline:
        raise ValueError(f'chapter {chapter}: screening counts changed')
    expected = [f'/hadith/41/1/{chapter}/{i}' for i in range(1, COUNTS[chapter][0]+1)]
    if [k for k in page.items if k.startswith('/hadith/')] != expected:
        raise ValueError(f'chapter {chapter}: report references missing or out of order')
    result = []
    for ref in expected:
        parts = page.originals[ref]
        raw = ''.join(parts).strip()
        if ref not in page.finished or not WORD.search(raw) or re.search('[a-zA-Z]', raw):
            raise ValueError(f'{ref}: cannot establish report boundary')
        if page.items[ref][0] not in raw:
            raise ValueError(f'{ref}: first Arabic block differs from screen')
        result.append(dict(reference=ref, url=BASE+ref, arabic=raw, sha256=sha(raw.encode())))
    return result, sample


def acquire():
    baseline = json.loads(SCREEN.read_text())
    if set(baseline) != {str(i) for i in range(24) if i != 4}:
        raise ValueError('incomplete screening baseline')
    index, _ = fetch('/book/41')
    paths = [f'/chapter/41/1/{n}' for n in range(len(COUNTS))]
    if {h for h in index.hrefs if h.startswith('/chapter/41/')} != set(paths):
        raise ValueError('chapter inventory changed')
    originals, chapters, errors = [], [], []
    for n, path in enumerate(paths):
        time.sleep(2)
        page, digest = fetch(path)
        try:
            entries, sample = reports(page, n, baseline.get(str(n)))
        except ValueError as exc:
            errors.append(str(exc))
            print(path, str(exc), flush=True)
            continue
        originals.extend(entries)
        chapters.append(dict(url=BASE+path, html_sha256=digest, screening=sample,
                             extracted=stats([(e['reference'], e['arabic']) for e in entries])))
        print(path, chapters[-1]['extracted'], flush=True)
    if errors:
        raise ValueError(errors)
    if len(originals) != 1541:
        raise ValueError('unexpected volume size')
    rows = [(e['reference'].removeprefix('/hadith/').replace('/', '.'),
             ' '.join(e['arabic'].split())) for e in originals]
    source = dump(originals)
    work = dict(author_id='al-tusi', author='Abū Ǧaʿfar al-Ṭūsī',
                work_id='tahdhib-al-ahkam', title='Tahḏīb al-aḥkām, vol. 1 (reports)')
    data, record = edition(work, 'thaqalayn', 'ar-vol-1-vocalized', rows, BASE+'/book/41',
                           CREDIT, 'CC-BY-4.0', 'Reports only. Source vocalization unverified. '
                           'References give volume identifier, book, chapter and report.',
                           dict(source_revision=sha(source), source_sha256=sha(source),
                                rights_evidence=BASE+'/terms', split='unassigned',
                                vocalization_origin='source-supplied-unverified'))
    path = record['variants']['path']
    root = path.rsplit('/', 1)[0]
    return {path: data, root+'/source-reports.json': source,
            root+'/LICENCE.txt': (CREDIT+'\n').encode(),
            'audit/arabic-vocalized.json': dump(dict(records=[record], chapters=chapters))}


if __name__ == '__main__':
    for name, payload in acquire().items():
        target = Path('review-tusi') / name
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(payload)
        print(name, sha(payload))
