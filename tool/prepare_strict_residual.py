#!/usr/bin/env python3
"""Prepare held-out paired-sentence and verse-reference controls, locally only.

Only reference metadata and aggregate outcomes belong in the repository.
Ugarit rows are new to the passage-retrieval experiments, not to all prior
word-alignment experiments. The Bible panels use independent edition verse
references (not exhaustive semantic annotations).
"""
import argparse
from collections import Counter
import json
from pathlib import Path
import re
import unicodedata

from prepare_parallel_robustness import pack, digest
from prepare_parallel_stress import UGARIT, checked, keyed, select
from prepare_bible_boundary_panels import checked as bible_checked, verses, PINS, STEP_URL
from prepare_window_support import add_cross_work_cases

ROOT = Path(__file__).resolve().parent.parent / 'docs' / 'benchmarks'
UG = {'eng': (167981, '20f274234b87e05aa04b43f3f7f4a3069e24d792856bfd01f0c5cc5622e2ce45', 274),
      'lat': (51376, '281ba6e9b0e49d08c21d0b3b303b76c700dda9f8c098579521395a102a362978', 100)}
LICENCE = 'f68d5a3f2bcfd9d310380132048d079898d0b67c7e457bfc3ee60397b6a3c8bd'
PRIOR = ('window-support-development.json', 'window-support-sentences.json')
BIBLE = (('Rom', 'ROM', 12, 21), ('Eph', 'EPH', 4, 32))
BIBLE2 = (('Col', 'COL', 3, 25), ('1Co', '1CO', 13, 13))


def norm(text):
    return ' '.join(unicodedata.normalize('NFKC', text).split())


def prepare_ugarit(source, generation=1):
    checked(source, 'LICENSE-CC-BY-SA.md', 20132, LICENCE)
    sources = {}
    for language, (size, sha, n) in UG.items():
        data = json.loads(checked(source, f'grc-{language}-goldstandards.json', size, sha))
        if len(data) != n or not all(r['alignment'] for r in data):
            raise ValueError('Unexpected independent annotation census')
        sources[language] = data
    excluded = set()
    for name in PRIOR + (('strict-residual-qualification.json',) if generation==2 else ()):
        previous = json.loads((ROOT / name).read_bytes())
        for p in previous['panels']:
            if p['id'].startswith('ugarit-'):
                language = p['pair'].split('-')[-1]
                language = {'la': 'lat', 'lat': 'lat', 'eng': 'eng'}[language]
                for ref in p['selectedRefs']:
                    r = sources[language][int(ref)]
                    excluded.update(norm(r[k]) for k in ('grc', language))
    panels = []
    for language, data in sources.items():
        size, sha, _ = UG[language]
        a, b = [Counter(norm(r[k]) for r in data) for k in ('grc', language)]
        use = [(str(i), r) for i, r in enumerate(data)
               if a[norm(r['grc'])] == b[norm(r[language])] == 1
               and not ({norm(r['grc']), norm(r[language])} & excluded)]
        rows = select(keyed((i, r['grc']) for i, r in use),
                      keyed((i, r[language]) for i, r in use), 16)
        excluded.update(norm(r[k]) for r in rows for k in ('source', 'target'))
        panels.append(dict(id=('ugarit-strict-grc-' if generation==1 else 'ugarit-strict2-grc-')+language, pair='grc-'+('la' if language == 'lat' else language),
                           labelKind='independent sentence pairs; retrieval-held-out rows',
                           availablePairs=len(use), rows=rows,
                           inputs=[dict(url=UGARIT+f'grc-{language}/grc-{language}-goldstandards.json',
                                        bytes=size, sha256=sha, licence='CC-BY-SA-4.0 annotations; local only',
                                        credit='Palladino, Shamsian, Yousef, Wright, d’Orange Ferreira and dos Reis'),
                                   dict(url=UGARIT+'LICENSE-CC-BY-SA.md', bytes=20132, sha256=LICENCE)]))
    return panels


def prepare_bible(source, generation=1):
    step = bible_checked(source, 'step-tvtms.txt').decode('utf-8-sig')
    if 'Data created by www.STEPBible.org based on work at Tyndale House Cambridge (CC BY 4.0)' not in step:
        raise ValueError('Missing versification grant')
    a, b = verses(source, 'arb-vd'), verses(source, 'latVUC')
    panels = []
    for abbreviation, book, chapter, last in BIBLE if generation==1 else BIBLE2:
        if re.search(r'\b'+abbreviation+r'\.'+str(chapter)+r':', step):
            raise ValueError('Verse-reference exception in chosen chapter')
        sides = []
        for data in (a, b):
            v = {str(n): t for (bk, ch, n), t in data.items() if bk == book and ch == chapter}
            if set(v) != {str(n) for n in range(1, last+1)}:
                raise ValueError('Different chapter census')
            sides.append(keyed((f'{book}.{chapter}:{n}', v[str(n)]) for n in range(1,last+1)))
        rows = select(*sides, 8)
        panels.append(dict(id=f'bible-strict{"2" if generation==2 else ""}-{book.lower()}{chapter}', pair='ar-la',
                           labelKind='common edition verse-reference proxy; no listed TVTMS exceptions in chapter',
                           availablePairs=last, rows=rows,
                           inputs=[dict(url='https://ebible.org/Scriptures/'+name, sha256=PINS[name],
                                        licence='Public Domain', credit=credit)
                                   for name,credit in [('arb-vd_vpl.zip','Arabic Van Dyck'),
                                                       ('latVUC_vpl.zip','Clementine Vulgate')]]+
                                  [dict(url=STEP_URL, sha256=PINS['step-tvtms.txt'], licence='CC-BY-4.0',
                                        credit='Tyndale House Cambridge and STEPBible.org')]))
    return panels


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('ugarit', type=Path); p.add_argument('bible', type=Path); p.add_argument('output', type=Path)
    p.add_argument('--generation',type=int,choices=(1,2),default=1)
    a = p.parse_args()
    panels = prepare_ugarit(a.ugarit,a.generation) + prepare_bible(a.bible,a.generation)
    pack(panels, a.output, 'qualification')
    add_cross_work_cases(a.output, [(panels[-2]['id'], panels[-1]['id'])])


if __name__ == '__main__':
    main()
