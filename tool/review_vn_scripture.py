"""Audit local VN English TEIs against the pinned eBible engDRA USFM. No publication."""
import argparse
import json
from pathlib import Path
import re
import xml.etree.ElementTree as ET
from zipfile import ZipFile

from verify_vn_scripture import book_map, markers, PINS, HERE, read_usfm
from vetera_catalogue import parse_export, digest, NS


def normalize(text):
    return ' '.join(text.split())


def usfm(text):
    book, expected = markers(text)
    verses = {}
    for part in re.split(r'(?m)^\\c\s+', text)[1:]:
        chapter = part.split()[0]
        for verse in re.split(r'(?m)^\\v\s+', part)[1:]:
            n, _, content = verse.partition(' ')
            plain = re.sub(r'\\w ([^|]+)\|[^\\]+\\w\*', r'\1', content)
            plain = re.sub(r'\\(?:q1|p)\b', ' ', plain)
            if '\\' in plain:
                raise ValueError(f'Unexpected marker in {book} {chapter}:{n}')
            verses[f'{book}.{chapter}.{n}'] = normalize(plain)
    if verses.keys() != expected:
        raise ValueError(f'Unparsed verse in {book}')
    return book, verses


def readings(root, book):
    result = {}
    for section in root.findall(f'.//{NS}body//{NS}div[@type="translation"]'):
        for p in section:
            if p.tag != NS+'p' or normalize(p.text or '') or not len(p):
                raise ValueError(f'Unaddressed reading in {book}')
            for node in p:
                address = node.get('n', '')
                key = book + '.' + address.replace(':', '.')
                if (node.tag != NS+'milestone' or node.get('unit') != 'verse' or
                        not re.fullmatch('[0-9]+:[0-9]+', address) or key in result or
                        node.text or len(node)):
                    raise ValueError(f'Unexpected or repeated milestone {key}')
                result[key] = normalize(node.tail or '')
    if not result:
        raise ValueError(f'No readings in {book}')
    return result


def reflow(left, right):
    """Report only exact contiguous same-chapter concatenations or shifted readings."""
    matches = {}
    previous = None
    for key, text in left.items():
        chapter = key.rsplit('.', 1)[0]
        if (previous and previous.rsplit('.', 1)[0] == chapter and text and
                left[previous] and right.get(previous) == left[previous] + ' ' + text
                and key not in right):
            matches[previous] = [previous, key]
        if text and right.get(key) != text:
            other = chapter + '.' + str(int(key.rsplit('.', 1)[1]) + 1)
            if right.get(other) == text and other not in matches:
                matches[other] = [key]
        previous = key
    return matches


def compare(archive, latin, cache):
    if digest(archive.read_bytes()) != PINS['engDRA'] or digest(latin.read_bytes()) != PINS['latVUC']:
        raise ValueError('Different eBible snapshot')
    codes, _ = book_map()
    latin_keys = read_usfm(latin, set(codes.values()))
    with ZipFile(archive) as z:
        books = dict(usfm(z.read(path).decode('utf-8-sig')) for path in z.namelist()
                     if path.endswith('.usfm'))
    rows = json.loads((HERE / 'vetera_library_inventory.json').read_bytes())['rows']
    report = {}
    for row in rows:
        slug = row['slug']
        if slug not in codes or row['language'] != 'en':
            continue
        code = codes[slug]
        data = (cache / (slug + '.en.xml')).read_bytes()
        m = parse_export(row, data)
        if (m['holds'] or m['licence'] != 'LicenseRef-Public-Domain' or
                [s['id'] for s in m['sources']] != ['src-douay-rheims-challoner-1899'] or
                m['sources'][0]['url'] != 'https://ebible.org/Scriptures/details.php?id=engDRA'):
            raise ValueError(f'Unreviewed source in {slug}')
        left, right = books[code], readings(ET.fromstring(data), code)
        if right.keys() != {k for k in latin_keys if k.startswith(code+'.')}:
            raise ValueError(f'VN addresses differ from Vulgate in {code}')
        shared = left.keys() & right.keys()
        report[slug] = dict(book=code, sha256=m['sha256'], sections=m['section_count'],
                            verses=len(right), shared=len(shared),
                            empty_vn=sorted(k for k in right if not right[k]),
                            empty_usfm=sorted(k for k in left if not left[k]),
                            vn_only=sorted(right.keys()-left.keys()),
                            usfm_only=sorted(left.keys()-right.keys()),
                            exact_reflow=reflow(left, right),
                            changed=sorted(k for k in shared if left[k] != right[k]),
                            ordered=[k for k in left if k in shared] == [k for k in right if k in shared])
    if report.keys() != codes.keys():
        raise ValueError('Incomplete comparison')
    return report


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('archive', type=Path)
    parser.add_argument('latin', type=Path)
    parser.add_argument('cache', type=Path)
    parser.add_argument('--check', action='store_true')
    args = parser.parse_args()
    result = compare(args.archive, args.latin, args.cache)
    if args.check:
        if result != json.loads(Path(__file__).with_suffix('.json').read_bytes()):
            raise ValueError('VN English comparison changed')
        print('Verified', len(result), 'books')
    else:
        print(json.dumps(result, indent=2))
