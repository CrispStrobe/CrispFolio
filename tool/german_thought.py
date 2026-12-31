#!/usr/bin/env python3
"""Takes the German philosophy and theology before 1901 from the Deutsches Textarchiv.

    python3 -I tool/german_thought.py dta_komplett_2026-02-10.zip OUTPUT

The archive is https://www.deutschestextarchiv.de/media/download/dta_komplett_2026-02-10.zip, of 10 February
2026. tool/german_thought_works.json names the works by their numbers there, with the author and the title under
which people look for them. This writes the TEI files as they are to OUTPUT, for the mirror of the sources, and
their editions, licences and digests to that list. Luther's New Testament is divided into its books by
tool/september_testament.py.

Files under a licence that forbids commercial use are refused, and so is one without a licence.
"""
import hashlib
import html
import json
import os
import re
import sys
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import september_testament  # noqa: E402

LIST = os.path.join(HERE, 'german_thought_works.json')
ARCHIVE = '21731464d8a42692106d4bea636b0dd6'
LICENCES = {
    'creativecommons.org/publicdomain/zero/1.0/': 'CC0-1.0',
    'creativecommons.org/licenses/by/4.0/deed.de': 'CC-BY-4.0',
    'creativecommons.org/licenses/by-sa/4.0/deed.de': 'CC-BY-SA-4.0',
    'creativecommons.org/licenses/by-sa/3.0/': 'CC-BY-SA-3.0',
    'creativecommons.org/licenses/by-sa/3.0/de/': 'CC-BY-SA-3.0',
    'creativecommons.org/licenses/by-sa/2.0/de/': 'CC-BY-SA-2.0',
}
TESTAMENT = 'luther_septembertestament_1522'


def plain(xml):
    return re.sub(r'\s+', ' ', html.unescape(re.sub(r'<[^>]+>', '', xml))).strip()


def facts(source):
    """The edition and the licence that the header of a file gives."""
    header = source[:source.index('</teiHeader>')]
    links = set(re.findall(r'target="https?://([^"]*creativecommons\.org/[^"]*)"', header))
    if len(links) != 1 or (licence := LICENCES.get(re.sub(r'^www\.', '', *links))) is None:
        raise ValueError(f'Unexpected licence: {links}')
    printed = header[header.index('<sourceDesc'):]
    title = plain(re.search(r'<title[^>]*type="main"[^>]*>(.*?)</title>', printed, re.S)[1])
    places = [plain(p) for p in re.findall(r'<pubPlace>(.*?)</pubPlace>', printed, re.S)]
    year = plain(re.search(r'<date[^>]*type="publication"[^>]*>(.*?)</date>', printed, re.S)[1])
    which = re.search(r'<edition[^>]*>(.*?)</edition>', printed, re.S)
    house = [plain(p) for p in re.findall(r'<publisher><name>(.*?)</name></publisher>', printed, re.S)]
    if which and len(plain(which[1])) > 2:
        title += '. ' + plain(which[1]).rstrip('.')
    where = ', '.join(dict.fromkeys(filter(None, places))) + (': ' + ', '.join(dict.fromkeys(house)) if house else '')
    edition = title.rstrip('.') + ('' if title.endswith('?') else '.') + f' {where} {year}'.replace('  ', ' ')
    return edition, licence


def main(archive, output):
    with open(archive, 'rb') as f:
        if hashlib.file_digest(f, 'md5').hexdigest() != ARCHIVE:
            raise ValueError('Not the archive of 10 February 2026')
    with open(LIST, encoding='utf-8') as f:
        data = json.load(f)

    def save(work, content):
        path = os.path.join(output, work['file'])
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, 'wb') as f:
            f.write(content)
        work['bytes'] = len(content)
        work['sha256'] = hashlib.sha256(content).hexdigest()

    with zipfile.ZipFile(archive) as z:
        def read(name):
            return z.read(f'dta_komplett_2026-02-10/{name}.TEI-P5.xml')

        for work in data['works']:
            content = read(work['id'])
            work['edition'], work['licence'] = facts(content.decode('utf-8'))
            work['file'] = f"deutsches-textarchiv/{work['id']}.xml"
            save(work, content)
        source = read(TESTAMENT).decode('utf-8')
        testament = data['testament']
        testament['edition'], testament['licence'] = facts(source)
        testament['books'] = []
        for slug, content in september_testament.divided(source):
            work = {'id': slug, 'file': f'deutsches-textarchiv/{TESTAMENT}/{slug}.xml'}
            save(work, content)
            testament['books'].append(work)
    with open(LIST, 'w', encoding='utf-8') as f:
        json.dump(data, f, ensure_ascii=False, indent=1)
        f.write('\n')


if __name__ == '__main__':
    main(*sys.argv[1:])
