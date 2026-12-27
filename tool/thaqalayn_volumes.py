"""Arabic report bodies from the public Thaqalayn chapter pages."""
import argparse
from html.parser import HTMLParser
import json
from pathlib import Path
import re
import time
from urllib.request import Request, urlopen

from mirror_arabic_vocalized import WORD, edition, publish, sha, stats

BASE = 'https://thaqalayn.com'
INVENTORY = json.loads(Path(__file__).with_name('thaqalayn_inventory.json').read_text())
TOTALS = {'42': 1598, '43': 1047, '44': 1051, '45': 1771, '49': 190}


class Reports(HTMLParser):
    def __init__(self):
        super().__init__()
        self.anchor = None
        self.ref = None
        self.depth = 0
        self.entries = {}

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        href = attrs.get('href', '')
        if tag == 'a':
            self.anchor = href
        if tag == 'h2' and self.anchor and re.fullmatch(r'/(hadith|commentary)/\d+/\d+/\d+/\d+', self.anchor):
            href = self.anchor
            if self.depth or href in self.entries:
                raise ValueError(f'overlapping or duplicate reference {href}')
            self.ref = href
            self.entries[href] = []
        if tag == 'div':
            if 'hadith-body-ar' in attrs.get('class', '').split():
                if not self.ref or self.depth or attrs.get('lang') != 'ar':
                    raise ValueError('unexpected Arabic body')
                self.depth = 1
                self.entries[self.ref].append([])
            elif self.depth:
                self.depth += 1
        if self.depth and (tag == 'br' or 'data-markdown-break' in attrs):
            self.handle_data('\n')

    def handle_endtag(self, tag):
        if tag == 'a':
            self.anchor = None
        if tag == 'div' and self.depth:
            self.depth -= 1

    def handle_data(self, data):
        if self.depth:
            self.entries[self.ref][-1].append(data)


def extract(html, path, counts):
    parser = Reports()
    parser.feed(html)
    parser.close()
    if parser.depth:
        raise ValueError(f'truncated body {path}')
    rows = []
    for role, count in zip(('hadith', 'commentary'), counts):
        prefix = path.replace('/chapter/', '/' + role + '/') + '/'
        expected = [prefix + str(i+1) for i in range(count)]
        actual = [k for k in parser.entries if k.startswith('/' + role + '/')]
        if actual != expected:
            raise ValueError(f'{path} {role}: expected {count}, found {len(actual)}')
        if role == 'commentary':
            continue
        for ref in actual:
            parts, = parser.entries[ref]
            raw = ''.join(parts)
            if not WORD.search(raw):
                raise ValueError(f'empty Arabic report {ref}')
            rows.append(dict(reference=ref, url=BASE+ref, arabic=raw, sha256=sha(raw.encode())))
    return rows


def dump(value):
    return (json.dumps(value, ensure_ascii=False, indent=2) + '\n').encode()


def fetch(path, cache):
    dest = cache / ('cache' + path.replace('/', '_'))
    if not dest.exists():
        for attempt in range(3):
            time.sleep(1 + 4*attempt)
            try:
                request = Request(BASE+path, headers={'User-Agent': 'CrispFolio/1.0 (https://github.com/CrispStrobe/CrispFolio)'})
                with urlopen(request, timeout=60) as response:
                    data = response.read()
                dest.write_bytes(data)
                break
            except OSError:
                if attempt == 2:
                    raise
    return dest.read_text(encoding='utf-8')


def build(book, entries):
    if len(entries) != TOTALS[book]:
        raise ValueError('incomplete volume')
    if book == '49':
        work = dict(author_id='ali-ibn-babawayh', author='ʿAlī ibn Bābawayh',
                    work_id='al-imama-wal-tabsira', title='Al-Imāma wa-l-tabṣira min al-ḥayra (reports)')
        translator = 'Haseeb Hassan'
    else:
        vol = int(book)-40
        work = dict(author_id='al-tusi', author='Abū Ǧaʿfar al-Ṭūsī',
                    work_id=f'tahdhib-al-ahkam-vol-{vol}', title=f'Tahḏīb al-aḥkām, vol. {vol} (reports)')
        translator = 'Haydar Ali Shaykh ibn Muhammad'
    url = BASE+'/book/'+book
    credit = (work['author'] + ', ' + work['title'] + '. Stichting Thaqalayn, ' + url +
              ', CC BY 4.0 https://creativecommons.org/licenses/by/4.0/. '
              'Arabic reports extracted in reference order, whitespace folded. '
              'Translation by ' + translator + ' excluded along with commentary and grades.')
    original = dump(entries)
    rows = [(e['reference'][8:].replace('/', '.'), ' '.join(e['arabic'].split())) for e in entries]
    data, record = edition(work, 'thaqalayn', 'ar-vocalized', rows, url, credit, 'CC-BY-4.0',
                           'Arabic reports only. Source markings unverified. References give Thaqalayn volume ID, book, chapter and report.',
                           dict(source_revision=sha(original), source_sha256=sha(original),
                                rights_evidence=BASE+'/terms', split='unassigned',
                                vocalization_origin='source-supplied-unverified'))
    path = record['variants']['path']
    root = path.rsplit('/', 1)[0]
    return record, {path: data}, {root+'/source-reports.json': original,
                                  root+'/LICENCE.txt': (credit+'\n').encode()}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--cache', type=Path, required=True)
    parser.add_argument('--output', type=Path, required=True)
    parser.add_argument('--publish', action='store_true')
    parser.add_argument('--screen', action='store_true', help='measure every candidate without publishing')
    args = parser.parse_args()
    args.cache.mkdir(parents=True, exist_ok=True)
    pins = Path(__file__).with_name('thaqalayn_volume_hashes.json')
    expected = json.loads(pins.read_text()) if pins.exists() else {}
    if args.publish and (args.screen or set(expected) != {'42', '43', '44', '45'}):
        raise ValueError('missing reviewed source hashes')
    records, payload, extra, chapters = [], {}, {}, {}
    for book in (INVENTORY if args.screen else expected):
        entries = []
        for path, counts in INVENTORY[book].items():
            section = extract(fetch(path, args.cache), path, counts)
            chapters[path] = dict(reports=len(section), sha256=sha(dump(section)),
                                  coverage=stats([(e['reference'], e['arabic']) for e in section]))
            entries.extend(section)
        if args.screen:
            print(book, len(entries), sha(dump(entries)),
                  stats([(e['reference'], e['arabic']) for e in entries]))
            continue
        record, csv, auxiliary = build(book, entries)
        variant = record['variants']
        print(book, variant['source_sha256'], variant['coverage'], flush=True)
        if expected and expected[book] != variant['source_sha256']:
            raise ValueError('source changed: ' + book)
        records.append(record)
        payload.update(csv)
        extra.update(auxiliary)
    if args.screen:
        return
    if not records:
        raise ValueError('no pinned sources')
    audit = dump(dict(records=records, chapters=chapters, inventory={b: INVENTORY[b] for b in expected}))
    for path, data in {**payload, **extra, 'audit/arabic-vocalized.json': audit}.items():
        dest = args.output / path
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_bytes(data)
        print(path, sha(data))
    if args.publish:
        publish(payload, records, audit, tier_metadata=True, auxiliary=extra)


if __name__ == '__main__':
    main()
