#!/usr/bin/env python3
"""Makes the index of the collections, packages/folio_import/lib/src/works/.

    python3 -I tool/generate_works.py <folder with the sources> [collection…]

The folder holds a checkout of each repository, named as on GitHub, at the
commit that packages/folio_import/lib/src/collections.dart names, and
Diorisis.zip, PG.zip, EDCS.json and glaux/metadata.txt. Works that hold no
readable text are listed in tool/works_without_text.txt, which
packages/folio_import/tool/check_works.dart makes.
"""
import collections
import glob
import hashlib
import html
import json
import os
import re
import runpy
import sys
import urllib.parse
import zipfile
from concurrent.futures import ProcessPoolExecutor

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = sys.argv[1].rstrip('/') + '/'
OUT = HERE + '/packages/folio_import/lib/src/works/'
MOST = 450_000  # bytes in one file of the index


def read(path, most=-1):
    with open(path, encoding='utf-8', errors='replace') as f:
        return f.read(most)


def clean(s):
    return re.sub(r'\s+', ' ', html.unescape(re.sub(r'<[^>]+>', '', s or ''))).strip()


def find(pattern, s):
    m = re.search(pattern, s, re.S)
    return clean(m[1]) if m else ''


def slug(s):
    return re.sub(r'[^a-z0-9]+', '-', s.lower()).strip('-')


def short(s, most=110):
    """The text up to the end of a word."""
    s = re.sub(r'\s+', ' ', s)
    return s if len(s) <= most else s[:most].rsplit(' ', 1)[0].rstrip(' ,;:.(') + '…'


def natural(s):
    return [int(p) if p.isdigit() else p for p in re.split(r'(\d+)', s)]


def numbered(part):
    """The rows of a part in Wikimedia's dump, `7`, with the chapter, if each has one, `7*2`."""
    if 'chapters' not in part:
        return map(str, part['rows'])
    return (f'{row}*{chapter}' for row, chapter in zip(part['rows'], part['chapters'], strict=True))


def ranges(numbers):
    """`7 20-23` for [7, 20, 21, 22, 23]; other names stay as they are."""
    out, run = [], []

    def close():
        if len(run) > 2:
            out.append(f'{run[0]}-{run[-1]}')
        else:
            out.extend(map(str, run))
        run.clear()

    plain = sorted({int(n) for n in numbers if n.isdigit()})
    for n in plain:
        if run and n != run[-1] + 1:
            close()
        run.append(n)
    close()
    return ' '.join(out + sorted(n for n in numbers if not n.isdigit()))


# Works whose misread words are corrected are offered as finished packs.
with open(HERE + '/tool/corrected_works.json', encoding='utf-8') as corrected:
    CORRECTED = json.load(corrected)['works']


def row(id, language, size, author, title, edition='', place='', licence='', credit='', refs='',
        book='', numbering='', group='', description='', source_url=''):
    if made := CORRECTED.get(id.lower()):
        size, place = made['bytes'], 'pack:' + made['scan']
    cells = [id.lower(), language, max(1, round(size / 1000)), author, title, edition, place,
             licence, credit, refs, book, numbering, group, description, source_url]
    while cells[-1] == '' and len(cells) > 10:
        cells.pop()
    return [re.sub(r'[\s\x00-\x1f\x7f-\x9f]+', ' ', str(c)).strip() for c in cells]


# Editions with canonical references

LANGUAGES = {'grc': 'grc', 'gre': 'grc', 'lat': 'la', 'eng': 'en', 'fre': 'fr', 'ger': 'de', 'ita': 'it',
             'spa': 'es', 'mul': 'la', 'far': 'fa', 'heb': 'he', 'ara': 'ar', 'cop': 'cop', 'por': 'pt'}


# The books in each volume of the Greek Anthology, which have one title.
ANTHOLOGY = {
    'tlg7000.tlg001.perseus-grc6': 'Books 1–6',
    'tlg7000.tlg001.perseus-grc7': 'Books 7–8',
    'tlg7000.tlg001.perseus-grc8': 'Book 9',
    'tlg7000.tlg001.perseus-grc9': 'Books 10–12',
    'tlg7000.tlg001.perseus-grc10': 'Books 13–16',
}

# Authors with a number of their own and the name of another one: this is the commentator on
# the Psalms from the fifth century, not Arnobius of Sicca.
NAMESAKES = {'stoa0034a': 'Arnobius the Younger'}


def cts(repo, taken=''):
    base = SRC + repo.split('/')[1]
    for f in sorted(glob.glob(base + '/data/*/*/*.xml')):
        name = os.path.basename(f)[:-4]
        if name == '__cts__':
            continue
        head = read(f, 30_000)
        head = head[:head.find('</teiHeader>')]
        work = os.path.dirname(f) + '/__cts__.xml'
        group = os.path.dirname(os.path.dirname(f)) + '/__cts__.xml'
        w = read(work) if os.path.exists(work) else ''
        g = read(group) if os.path.exists(group) else ''
        m = re.search(r'<ti:(edition|translation|commentary)\b[^>]*urn="[^"]*:' + re.escape(name) + r'"(.*?)</ti:\1>',
                      w, re.S)
        entry = m[2] if m else ''
        author = find(r'<ti:groupname[^>]*>(.*?)</ti:groupname>', g) or find(r'<author\b[^>]*>(.*?)</author>', head)
        author = NAMESAKES.get(name.split('.')[0], author)
        title = find(r'<ti:title[^>]*>(.*?)</ti:title>', w) or find(r'<title\b[^>]*>(.*?)</title>', head)
        about = find(r'<ti:description[^>]*>(.*?)</ti:description>', entry)
        if not about:
            source = find(r'<sourceDesc\b.*?>(.*?)</sourceDesc>', head)
            about = source or find(r'<editor\b[^>]*>(.*?)</editor>', head)
        # The description repeats the author and the title.
        about = about.lstrip(' ,.:;')
        for known in (author, title):
            # But "Platonis Opera" and "Plato in twelve volumes" are names of books.
            if known and about.lower().startswith(known.lower()) and re.match(r'\s*([,.:;]|$)', about[len(known):]):
                about = about[len(known):].lstrip(' ,.:;')
        language = LANGUAGES.get(re.sub(r'\d.*', '', name.split('-')[-1]))
        # The licence of the repository holds unless a file has its own.
        terms = find(r'(<availability\b.*?</availability>|<licence\b.*?</licence>)', re.sub(r'target=', '>', head))
        if not language or terms and not re.search(r'by-sa|Attribution.Share', terms, re.I):
            print('  left out:', name, terms[:80])
            continue
        parts = name.split('.')
        derived = f'data/{parts[0]}/{parts[1]}/{name.lower().replace("1st1k", "1st1K")}.xml'
        path = os.path.relpath(f, base)
        prefix = 'pl.' if taken and os.path.exists(f'{SRC}{taken}/{path}') else ''
        place = '' if path == derived and not prefix else f'{repo}/{path}'
        about = '. '.join(filter(None, (ANTHOLOGY.get(name), short(about))))
        yield row(prefix + name, language, os.path.getsize(f), author, short(title, 150), about, place)


FURTHER = {
    'cag-dev': ('e06e72ba34932631383686041c25c65635328531', 'grc'),
    'fragmentary-dev': ('f0072f78f6c577805b41ab5b5a0b5fb01a684229', 'grc'),
    'catenae-dev': ('a519a3b4ce3e7b52b6b4d10f5cce4839af1c179a', 'grc'),
    'philo-dev': ('32621226b15070f7d16c043884b035ec6ecc83cb', 'grc'),
    'libanius-dev': ('c8a12179de821c5906ae1e012f3677fb53c3aab5', 'grc'),
    'athenaeus-dev': ('e0fee93671ff85df80436b9c5f83e1a07bb06f97', 'grc'),
    'church_fathers-dev': ('dc4bf30e86c407ee18fb109fac788200f7e90a9e', 'grc'),
}


# The collections of fragments: some have the name of the editor in two forms, no number of the
# volume, or `GRACORUM`.
FRAGMENTS = {
    'comicorumatticorum-1': ('Theodor Kock', 'Comicorum Atticorum Fragmenta, vol. 1', 'Antiquae Comoediae Fragmenta, 1880'),
    'comicorumatticorum-2': ('Theodor Kock', 'Comicorum Atticorum Fragmenta, vol. 2', 'Novae Comoediae Fragmenta, 1884'),
    'comicorumatticorum-3': ('Theodor Kock', 'Comicorum Atticorum Fragmenta, vol. 3', '1888'),
    'fragmentevorsokratiker-1': ('Hermann Diels', 'Die Fragmente der Vorsokratiker, vol. 1', '1912'),
    'fragmentevorsokratiker-2': ('Hermann Diels', 'Die Fragmente der Vorsokratiker, vol. 2', '1912'),
    'kinkel-epicorum': ('Gottfried Kinkel', 'Epicorum Graecorum Fragmenta', '1877'),
    'meineke-fcg1': ('August Meineke', 'Fragmenta Comicorum Graecorum, vol. 1', '1839'),
    'meineke-fcg2': ('August Meineke', 'Fragmenta Comicorum Graecorum, vol. 2', '1839'),
    'meineke-fcg3': ('August Meineke', 'Fragmenta Comicorum Graecorum, vol. 3', '1840'),
    'meineke-fcg4': ('August Meineke', 'Fragmenta Comicorum Graecorum, vol. 4', '1841'),
    'nauck-tragicorvm-graecorvm-fragmenta': ('August Nauck', 'Tragicorum Graecorum Fragmenta', '1889'),
    'poetae-lyrici-graeci-1-pindari-carmina': ('Pindar', 'Carmina', 'Poetae Lyrici Graeci 1, ed. Otto Schroeder, 1923'),
    'poetae-lyrici-graeci-3': ('Theodor Bergk', 'Poetae Lyrici Graeci, vol. 3', '1882'),
    'poetaelyrici-2': ('Theodor Bergk', 'Poetae Lyrici Graeci, vol. 2', '1882'),
    'romanorumreliquiae-1': ('Hermann Peter', 'Historicorum Romanorum Reliquiae, vol. 1', '1914'),
    'romanorumreliquiae-2': ('Hermann Peter', 'Historicorum Romanorum Reliquiae, vol. 2', '1906'),
    'stoicorumveterum-1': ('Hans von Arnim', 'Stoicorum Veterum Fragmenta, vol. 1', '1964'),
    'stoicorumveterum-2': ('Hans von Arnim', 'Stoicorum Veterum Fragmenta, vol. 2', '1964'),
    'stoicorumveterum-3': ('Hans von Arnim', 'Stoicorum Veterum Fragmenta, vol. 3', '1964'),
    'the-fragments-of-sophocles-1': ('Sophocles', 'Fragments, vol. 1', 'ed. A. C. Pearson, 1917'),
    'the-fragments-of-sophocles-2': ('Sophocles', 'Fragments, vol. 2', 'ed. A. C. Pearson, 1917'),
    'the-fragments-of-sophocles-3': ('Sophocles', 'Fragments, vol. 3', 'ed. A. C. Pearson, 1917'),
}


def editions():
    yield from cts('OpenGreekAndLatin/Latin/260baf3e528ad97733f25801a32524d4a47bbc21')
    for repo, (commit, language) in FURTHER.items():
        for f in sorted(glob.glob(f'{SRC}{repo}/**/*.xml', recursive=True)):
            head = read(f, 40_000)
            head = head[:head.find('</teiHeader>')]
            titles = [clean(t) for t in re.findall(r'<title\b[^>]*>(.*?)</title>', head, re.S)]
            series, own = titles[0], list(dict.fromkeys(t for t in titles[1:] if t != titles[0]))
            author = find(r'<author\b[^>]*>(.*?)</author>', head) or find(r'<editor\b[^>]*>(.*?)</editor>', head)
            author = author.title() if author.isupper() else author
            own = [t.capitalize() if t.isupper() else t for t in own]
            number = re.fullmatch(r'commentaria_(.*)', os.path.basename(f)[:-4])
            if number:
                series = 'Commentaria in Aristotelem Graeca ' + number[1].replace('_', ', ')
                own = [t for t in own if 'in aristotelem graeca' not in t.lower()] or [series]
            date = find(r'<sourceDesc\b.*?<date\b[^>]*>(.*?)</date>', head)
            name = os.path.basename(f)[:-4]
            lang = 'la' if 'romanorum' in name else language
            author, title, edition = FRAGMENTS.get(slug(name), (
                author, short('; '.join(own) or series, 150), ', '.join(p for p in (series if own else '', date) if p)))
            yield row(f'ogl.{slug(name)}', lang, os.path.getsize(f), author, title, edition,
                      f'OpenGreekAndLatin/{repo}/{commit}/{os.path.relpath(f, SRC + repo)}')
    yield row('marmor-parium', 'grc', os.path.getsize(SRC + 'DigitalMarmorParium/EpiDoc_versions/dmp_ig_12_5_444.xml'),
              '', 'Marmor Parium', 'IG XII 5, 444, after F. Hiller von Gaertringen',
              'OpenGreekAndLatin/DigitalMarmorParium/52a595ec650a86c4b89cdaf2f6ada2e045cb065e/'
              'EpiDoc_versions/dmp_ig_12_5_444.xml', '', 'Digital Marmor Parium, Monica Berti, CC BY-SA 4.0')
    yield row('ldlt.bellum-alexandrinum', 'la', os.path.getsize(SRC + 'caesar-balex/ldlt-balex.xml'), 'Pseudo-Caesar',
              'Bellum Alexandrinum', 'ed. Cynthia Damon and others, Library of Digital Latin Texts, 2022',
              'DigitalLatin/caesar-balex/f4ae56bfb28ff462434cf67ec5f60ceac6c86dd6/ldlt-balex.xml', '',
              'Library of Digital Latin Texts, Cynthia Damon and others, CC BY-SA 4.0')
    yield row('ldlt.calpurnius-siculus', 'la', os.path.getsize(SRC + 'Calpurnius_Siculus/editio.xml'),
              'Calpurnius Siculus', 'Bucolica', 'ed. Samuel J. Huskey, Library of Digital Latin Texts',
              'DigitalLatin/Calpurnius_Siculus/e2a86387815e4f20e932caeffc34622d82aa8313/editio.xml', '',
              'Library of Digital Latin Texts, Samuel J. Huskey, CC BY-SA 4.0')


# Analysed corpora

TERMS = {'CC BY-SA 4.0': '', 'CC-BY-SA 4.0': '', 'CC-BY-SA 3.0': '', 'CC BY-SA 3.0': '', 'CC BY 4.0': '',
         'CC BY-SA 2.0': '', 'CC BY-SA 2.5': '', 'CC BY-NC-SA 4.0': 'CC-BY-NC-SA-4.0'}


def century(start, end):
    if not re.fullmatch(r'-?\d+', start) or not re.fullmatch(r'-?\d+', end):
        return ''
    names = []
    for year in (int(start), int(end)):
        n = (abs(year) + 99) // 100 or 1
        names.append(f'{n}{"th" if 10 < n < 20 else {1: "st", 2: "nd", 3: "rd"}.get(n % 10, "th")} c. '
                     f'{"BC" if year < 0 else "AD"}')
    return ' to '.join(dict.fromkeys(names))


def glaux():
    lines = read(SRC + 'glaux/metadata.txt').splitlines()
    names = lines[0].split('\t')
    for line in lines[1:]:
        r = dict(zip(names, line.split('\t')))
        # The terms of the source text, and of a treebank that went into it.
        if r['SOURCE_LICENSE'] not in TERMS:
            continue
        licence, trees = TERMS[r['SOURCE_LICENSE']], r['TREEBANK_ANNOTATIONS']
        if re.search(r'PROIEL|Gorman', trees):
            licence = 'CC-BY-NC-SA-4.0'
        source = re.sub(r'^https?://(www\.)?([^/]*).*', r'\2', r['SOURCE'])
        edition = ' · '.join(p for p in (
            'GLAUx, after ' + source, century(r['STARTDATE'], r['ENDDATE']),
            '' if trees in ('', 'NA') else 'syntax by hand: ' + trees) if p)
        credit = 'GLAUx, Alek Keersmaekers, KU Leuven'
        if trees not in ('', 'NA'):
            credit += f'; {trees}'
        credit += f'; text: {source}, {r["SOURCE_LICENSE"].replace("CC-BY", "CC BY")}'
        yield row(f'glaux.{r["TLG"]}', 'grc', int(r['TOKENS']) * 165, r['AUTHOR_STANDARD'].replace('NA', ''),
                  r['TITLE_STANDARD'], edition, r['TLG'], licence, credit)


def data_start(archive, info):
    archive.fp.seek(info.header_offset + 26)
    name, extra = archive.fp.read(2), archive.fp.read(2)
    return info.header_offset + 30 + int.from_bytes(name, 'little') + int.from_bytes(extra, 'little')


def diorisis():
    with zipfile.ZipFile(SRC + 'Diorisis.zip') as z:
        for i in sorted(z.infolist(), key=lambda i: i.filename):
            m = re.fullmatch(r'(?:.*/)?(.*?) \((\w+)\) - (.*?) \((\w+)\)\.xml', i.filename)
            if m:
                yield row(f'diorisis.{m[2]}-{m[4]}', 'grc', i.compress_size, m[1], m[3], 'Diorisis',
                          f'{data_start(z, i)}+{i.compress_size}')


# What the volumes hold, as the title pages say.
MIGNE = {
    '3': 'Dionysius the Areopagite', '5': 'Ignatius, Polycarp and other fathers of the second century',
    '6': 'Justin and other apologists', '9': 'Clement of Alexandria', '16_3': 'Origen, Hexapla and Philosophumena',
    '42': 'Epiphanius of Salamis',
    '71': 'Cyril of Alexandria', '73': 'Cyril of Alexandria, On John', '87_1': 'Procopius of Gaza',
    '101': 'Photius', '107': 'Leo VI and others', '109': 'Historians after Theophanes', '112': 'Constantine Porphyrogenitus, On ceremonies',
    '113': 'Constantine Porphyrogenitus', '118': 'Oecumenius', '121': 'George Cedrenus',
    '122': 'George Cedrenus, Michael Psellus and others', '123': 'Theophylact of Ohrid',
    '124': 'Theophylact of Ohrid', '125': 'Theophylact of Ohrid', '126': 'Theophylact of Ohrid',
    '134': 'John Zonaras', '139': 'Nicetas Choniates and others', '146': 'Nicephorus Callistus Xanthopulus',
    '148': 'Nicephorus Gregoras', '151': 'Gregory Palamas and others', '153': 'John Cantacuzenus',
    '155': 'Symeon of Thessalonica', '157': 'Codinus, Ducas and others', '158': 'Michael Glycas and others',
}


def patrologia_graeca():
    for id in sorted((id for id in CORRECTED if id.startswith('pg.')), key=lambda id: float(id[3:])):
        volume = id[3:]
        yield row(id, 'grc', 0, '', f'Patrologia Graeca {volume.replace(".", ", ")}', MIGNE[volume.replace('.', '_')],
                  source_url='https://doi.org/10.5281/zenodo.19915273')


DFHG = {'volume_1': 'dea88ec3fc690f812ee9c0079ea3d8b95bc64145', 'volume_2': '6e7bec658b5c42621005242d4393166813ec6b07',
        'volume_3': 'ab82b8fe22446a4d35903461450264521447bd0c', 'volume_4': '9db0765ceecf574a1168455beb791e2e0dffd3e3',
        'volume_5_1': 'a74dd01eebcaf7a56db3b96f0bde7fcf630df9f6',
        'volume_5_2': '6f85e7439a2de7b2ff24bbbaee903ddb15a047f7'}


def dfhg():
    seen = collections.Counter()
    for volume, commit in DFHG.items():
        for f in sorted(glob.glob(f'{SRC}{volume}/data/xml/*.xml')):
            name, text = os.path.basename(f)[:-4], read(f)
            author = find(r'<author>(.*?)</author>', text) or name.replace('_', ' ')
            author = author.title() if author.isupper() else author
            id = 'dfhg.' + slug(name)
            seen[id] += 1
            if seen[id] > 1:
                id += f'-{seen[id]}'
            edition = f'Karl Müller, Fragmenta historicorum Graecorum {volume[7:].replace("_", ", ")}'
            for suffix, language, tag in (('', 'grc', 'text'), ('.la', 'la', 'translation')):
                yield row(id + suffix, language, os.path.getsize(f), author,
                          'Fragmenta' + (' in Latin' if suffix else ''), edition,
                          f'{volume}/{commit}/{name}' + ('/la' if suffix else ''))


# Texts from the web

LACUS = {
    'Pliny_the_Elder': 'Naturalis historia', 'Vitruvius': 'De architectura', 'Celsus': 'De medicina',
    'Curtius': 'Historiae Alexandri Magni', 'Quintilian': 'Institutio oratoria', 'Gellius': 'Noctes Atticae',
    'Valerius_Maximus': 'Facta et dicta memorabilia', 'Velleius_Paterculus': 'Historia Romana',
    'Ammian': 'Res gestae', 'Censorinus': 'De die natali', 'Macrobius': 'Saturnalia', 'Columella': 'De re rustica',
    'Frontinus': '', 'Florus': 'Epitome', 'Cato': 'De agri cultura', 'Obsequens': 'De prodigiis',
    'Ampelius': 'Liber memorialis', 'Dicuil': 'De mensura orbis terrae', 'Statius': 'Silvae',
    'Historia_Augusta': 'Historia Augusta', 'Suetonius/12Caesars': 'De vita Caesarum', 'Varro': 'Res rusticae, Liber III',
    'Aelian': 'De natura animalium', 'Polemius_Silvius': 'Laterculus', 'Cassius_Dio': 'Historia Romana',
}


def spaced(s):
    return re.sub(r'\s+', ' ', re.sub(r'(?<=[a-z])(?=[A-Z])', ' ', s.replace('_', ' '))).strip()


# Folders that have the name of the author alone, or a wrong one.
LACUS_WORKS = {
    'Aetna': ('Appendix Vergiliana', 'Aetna'), 'Excerpta_Valesiana': ('Anonymus Valesianus', 'Excerpta Valesiana'),
    'Rutilius_Namatianus': ('Rutilius Namatianus', 'De reditu suo'),
    'Aeneas-Tacitus': ('Aeneas Tacticus', 'Poliorcetica'), 'Aeneas-Tacitus/Fragments': ('Aeneas Tacticus', 'Fragments'),
    'Diodorus-Siculus': ('Diodorus Siculus', 'Historical Library'),
}


def lacus():
    for repo, language in (('latin_text_lacus_curtius', 'la'), ('greek_text_lacus_curtius', 'grc')):
        base = f'{SRC}{repo}/html/'
        works = collections.defaultdict(list)
        for d, _, files in os.walk(base):
            for f in files:
                # The site marks what is in the public domain with one asterisk.
                if not re.fullmatch(r'[^*]*\*\.html', f):
                    continue
                path, name = os.path.relpath(os.path.join(d, f), base), f[:-6]
                folder = os.path.dirname(path)
                piece = re.fullmatch(r'\d*[A-Z]?|\d+-\d+|pr|praefatio|Prooemium|Praefatio|Preface|text', name)
                whole = folder if piece or folder in LACUS and folder.count('/') and LACUS[folder] else path[:-6]
                # Essays about the work, and a second copy of a folder.
                if whole == 'Cato/De_Agricultura' and name.isalpha() or path.startswith('dio-chrysostom'):
                    continue
                works[whole].append((path, name))
        for whole, files in sorted(works.items()):
            author, *rest = whole.split('/')
            title = LACUS.get(whole) or spaced(' '.join(r for r in rest if r != 'text')) or spaced(author)
            named = not re.match(r'\d|[A-Z]$|pr|P|text', files[0][1])
            files.sort(key=lambda f: natural(('0' if f[1][:1] in 'pP' and not named else '') + f[1]))
            # The anchors of a page count from the book that it is, or part of.
            part = lambda n: n if named else (re.match(r'\d+(?![\d-])', n) or [''])[0]
            place = '|'.join(p + (f'={part(n)}' if len(files) > 1 and part(n) else '') for p, n in files)
            author, title = spaced(author.replace('-', '_').replace('Maentho', 'Manetho')), title.replace('-', ' ')
            if author == 'Historia_Augusta':
                author, title = '', 'Historia Augusta' + (f': {title}' if rest else '')
            author, title = LACUS_WORKS.get(
                whole, ('' if not rest and whole not in LACUS else spaced(author), title))
            yield row(f'lacus-curtius.{slug(whole)}', language, sum(os.path.getsize(base + p) for p, _ in files),
                      author, title, 'LacusCurtius', place)


ROMAN = r'(?:M{0,3}(?:CM|CD|D?C{0,3})(?:XC|XL|L?X{0,3})(?:IX|IV|V?I{0,3}))'
ORDINALS = (r'(?:Primus|Secundus|Tertius|Quartus|Quintus|Prima|Secunda|Tertia|Primum|Secundum|Tertium|'
            r'PRIMVS|NONVS|One|Two|Three)')
LIBRARY = {'sha': 'Historia Augusta', 'nepos': 'Nepos', 'caesar': 'Caesar', 'cicero': 'Cicero', 'livy': 'Livy',
           'ovid': 'Ovid', 'sen': 'Seneca', 'vergil': 'Vergil', 'tacitus': 'Tacitus', 'suetonius': 'Suetonius',
           'martial': 'Martial', 'juvenal': 'Juvenal', 'justin': 'Justin', 'isidore': 'Isidore of Seville',
           'aquinas': 'Thomas Aquinas', 'augustine': 'Augustine', 'bede': 'Bede', 'plautus': 'Plautus',
           'gellius': 'Gellius', 'ammianus': 'Ammianus Marcellinus', 'statius': 'Statius', 'lucan': 'Lucan',
           'silius': 'Silius Italicus', 'tertullian': 'Tertullian', 'voragine': 'Jacobus de Voragine',
           'justinian': 'Justinian', 'theodosius': 'Theodosius', 'eutropius': 'Eutropius', 'curtius': 'Curtius Rufus',
           'columella': 'Columella', 'frontinus': 'Frontinus', 'prudentius': 'Prudentius', 'quintilian': 'Quintilian',
           'orosius': 'Orosius', 'gregorytours': 'Gregory of Tours', 'williamtyre': 'William of Tyre',
           'leothegreat': 'Leo the Great', 'arnobius': 'Arnobius', 'cassiodorus': 'Cassiodorus',
           'pauldeacon': 'Paul the Deacon', 'kempis': 'Thomas à Kempis', 'bacon': 'Francis Bacon',
           'apuleius': 'Apuleius', 'cato': 'Cato', 'claudian': 'Claudian', 'alcuin': 'Alcuin', 'may': 'Thomas May',
           'mirandola': 'Pico della Mirandola', 'campion': 'Thomas Campion', 'erasmus': 'Erasmus',
           'melanchthon': 'Melanchthon', 'martinbraga': 'Martin of Braga', 'ambrose': 'Ambrose',
           'albertofaix': 'Albert of Aix', 'fulcher': 'Fulcher of Chartres', 'hyginus': 'Hyginus',
           'sigebert': 'Sigebert of Gembloux', 'propertius': 'Propertius', 'manilius': 'Manilius'}
# Works of people who died less than seventy years ago, and what is no Latin text.
MODERN = r'^(ency\.|smarius|1644|index|README|readme|classics|neo|christian|medieval|misc|ius|imperialism|about|' \
         r'readme|cred|licinius|nuntii|harrius|caesar/index|kremer|vaticana|paulvi|johnpaul|ratzinger|creditur|walton|bill\.rights|declaratio|iabervocius|indices)'


def library_titles():
    """Author and title of the texts that do not say them where `latin_library` looks."""
    titles = {}
    for line in read(HERE + '/tool/latin_library_titles.txt').splitlines():
        if line and not line.startswith('#'):
            id, author, title = (part.strip() for part in line.split('|'))
            titles['latin-library.' + id] = author, title
    return titles


def latin_library():
    titles = library_titles()
    base = SRC + 'lat_text_latin_library/'
    works = collections.defaultdict(list)
    for f in sorted(glob.glob(base + '**/*.txt', recursive=True), key=natural):
        path = os.path.relpath(f, base)
        # The Vulgate is in the catalogue already.
        if path.startswith('bible/') or re.match(MODERN, path):
            continue
        works[re.sub(r'[\d.]*(-\d+)?\.txt$', '', path) or path[:-4]].append(path)
    # Where many files have the same first line, it names the author alone.
    common_heads = collections.Counter()
    first = {}
    for stem, files in works.items():
        first[stem] = next((l.strip() for l in read(base + files[0], 3000).splitlines() if l.strip()), '')
        common_heads[first[stem]] += 1
    for stem, files in sorted(works.items()):
        heads = [next((l.strip() for l in read(base + p, 3000).splitlines() if l.strip()), '') for p in files]
        # Files are parts of one work only if their names count and their titles agree.
        plain = [re.sub(rf'[\s,.:;-]+(?:(?:Book|Liber|LIBER)\s+)?(?:{ROMAN}|\d+|{ORDINALS})[\s.]*$', '', h) for h in heads]
        numbers = [re.search(r'(\d+(?:[.-]\d+)*)\.txt$', p) for p in files]
        heads = [h.title() if h.isupper() else h for h in heads]
        plain = [h.title() if h.isupper() else h for h in plain]
        same = len({p.split(':')[-1].strip().lower() for p in plain}) == 1
        folder = stem.split('/')[0] if '/' in stem else ''
        if len(files) > 1 and not same and not (folder in LIBRARY and all(numbers)):
            groups = [([p], h) for p, h in zip(files, heads)]
        else:
            common = collections.Counter(plain).most_common(1)[0][0]
            groups = [(files, common if len(files) > 1 else heads[0])]
        for some, head in groups:
            head = re.sub(r'[\x00-\x08\x0e-\x1f\x7f-\x9f]+', '', head).strip(' :')
            title = short(re.sub(r'\s{2,}.*', '', head) or spaced(os.path.basename(stem)), 90)
            author, _, own = title.partition(':')
            if not own or len(author) > 40:
                author, own = LIBRARY.get(folder, ''), title
            author = LIBRARY.get(folder, author) if folder else author
            if common_heads[first[stem]] > 1:
                author = author or own.strip()
                own = ''
            if not re.search(r'\w', own) or own.strip() == author:
                name = os.path.basename(stem.rstrip('/'))
                own = {'justin': 'Epitome of Pompeius Trogus', 'juvenal': 'Satires'}.get(
                    name, spaced(name.split('.')[-1] or name).title())
            # Its file has the heading of the one before.
            own = {'livy/liv.per17.txt': 'Periocha XVII'}.get(some[0], own)
            id = 'latin-library.' + slug(re.sub(r'\.txt$', '', some[0]) if len(groups) > 1 or len(some) == 1 else stem)
            author, own = titles.get(id, (author, own))
            parts = [re.search(r'(\d+(?:[.-]\d+)*)\.txt$', p) for p in some]
            place = '|'.join(p + (f'={m[1].replace(".", "_") if m else 0}' if len(some) > 1 else '')
                             for p, m in zip(some, parts))
            yield row(id, 'la', sum(os.path.getsize(base + p) for p in some), author, own.strip(' .'),
                      'The Latin Library', place)


# Documents

def papyrus(f):
    s = read(f)
    own = re.search(r'type="(?:ddb|dclp)-hybrid">([^<]*)', s)
    at = s.find('type="edition"')
    text = re.split(r'<div\b[^>]*type="(?:bibliography|commentary|translation|apparatus)', s[at:])[0] if at > 0 else ''
    text = text.partition('>')[2]
    if not re.search(r'\w', re.sub(r'<[^>]+>', '', text)):
        return None
    if not re.search(r'licenses/by/3\.0', s):
        return None
    language = re.search(r'<div\b(?=[^>]*type="edition")[^>]*xml:lang="([\w-]+)', s)
    series = re.search(r'<bibl type="publication" subtype="principal">.*?<title level="s" type="abbreviated">([^<]*)', s, re.S)
    described = re.search(r'type="HGV">([^<\s]*)', s)
    description, abbreviation = None, series and series[1]
    if described and re.match(r'\d', described[1]):
        name = described[1]
        path = f'{SRC}idp.data/HGV_meta_EpiDoc/HGV{int(re.match(r"[0-9]+", name)[0]) // 1000 + 1}/{name}.xml'
        if os.path.exists(path):
            h = read(path)
            description = len(h)
            m = re.search(r'<title level="s" type="abbreviated">([^<]*)', h)
            abbreviation = m[1] if m else abbreviation
    return (os.path.relpath(f, SRC + 'idp.data')[:-4], (own[1] if own else ';;') + ';;',
            language[1].split('-')[0] if language else 'grc', len(s) + (description or 0),
            description is not None or not described, clean(abbreviation or ''))


def papyri():
    files = [d + '/' + f for c in ('DDbDP', 'DCLP') for d, _, fs in os.walk(f'{SRC}idp.data/{c}')
             for f in fs if re.match(r'\d+[a-z]*\.xml$', f)]
    with ProcessPoolExecutor() as pool:
        found = [r for r in pool.map(papyrus, sorted(files), chunksize=1000) if r]
    series = collections.defaultdict(lambda: collections.defaultdict(list))
    for r in found:
        name, volume, *_ = r[1].split(';')
        series[(r[0].split('/')[0], name)][volume].append(r)
    for (corpus, name), volumes in sorted(series.items()):
        every = [r for v in volumes.values() for r in v]
        abbreviation = collections.Counter(r[5] for r in every if r[5]).most_common(1)
        title = abbreviation[0][0] if abbreviation else '.'.join(p.capitalize() for p in name.split('.'))
        title = {'tm': 'Literary papyri outside the great editions', 'sb': 'SB'}.get(name, title)
        title = {'Cde': 'CDE', 'Basp': 'BASP', 'Bgu': 'BGU', 'Chla': 'ChLA', '': 'Single literary papyri'}.get(title, title)
        name = name or 'single'
        apart = len(every) > 150 and len(volumes) > 1
        groups = sorted(volumes.items(), key=lambda v: natural(v[0])) if apart else [('', every)]
        for volume, documents in groups:
            language = collections.Counter(r[2] for r in documents).most_common(1)[0][0]
            prefix = 'dclp.' if corpus == 'DCLP' else 'ddb.'
            files = ranges([os.path.basename(r[0]) + ('' if r[4] else '!') for r in documents])
            mode = 'whole' if apart or len(volumes) == 1 else 'volumes'
            yield row(prefix + '.'.join(filter(None, (slug(name.replace('.', '-')), slug(volume)))), language,
                      sum(r[3] for r in documents), '', title + (f' {volume.replace("_", ".")}' if volume else ''),
                      f'{len(documents)} {"literary text" if corpus == "DCLP" else "document"}'
                      f'{"s" if len(documents) > 1 else ""}, papyri.info',
                      f'{corpus}/{mode}/{files}')


def persian():
    """The Persian Digital Library, as tool/persian_works.json lists it. The place names the file and
    its chapters, with the numbers and titles that they have here."""
    listed = json.loads(read(HERE + '/tool/persian_works.json'))
    for w in listed['works']:
        chapters = ['='.join(c) for c in w.get('chapters', [])]
        assert not any('|' in c or c.count('=') != 2 for c in chapters), w['id']
        through = ['+'] if w.get('couplets') else []
        yield row(w['id'], 'fa', os.path.getsize(f"{SRC}PDL/data/{w['file']}"), w['author'], w['title'],
                  f"{w['persian_title']}، {w['persian_author']}", '|'.join([w['file'], *through, *chapters]))


def ganjoor():
    """What the Persian Digital Library lacks, from Ganjoor, made into TEI by tool/ganjoor_tei.py."""
    for w in json.loads(read(HERE + '/tool/ganjoor_works.json'))['works']:
        yield row(w['id'], 'fa', os.path.getsize(f"{SRC}crispfolio-sources/{w['file']}"), w['author'], w['title'],
                  f"{w['persian_title']}، {w['persian_author']}", w['file'])


def church_fathers():
    """The English Church Fathers of Philip Schaff's volumes, made into TEI by tool/fathers_tei.py."""
    series = {'ANF': ('Ante-Nicene Fathers', 'Roberts, Donaldson and Coxe'),
              'NPNF1': ('Nicene and Post-Nicene Fathers I', 'Schaff'),
              'NPNF2': ('Nicene and Post-Nicene Fathers II', 'Schaff and Wace')}
    for w in json.loads(read(HERE + '/tool/fathers_works.json'))['works']:
        volumes = []
        for name, _ in w['from']:
            kind, number = re.fullmatch(r'(ANF|NPNF\d)_?(\d+)', name).groups()
            volumes.append((*series[kind], int(number)))
        title, editors, _ = volumes[0]
        assert {v[0] for v in volumes} == {title}, w['id']
        numbers = ', '.join(str(n) for n in dict.fromkeys(v[2] for v in volumes))
        yield row(w['id'], 'en', os.path.getsize(f"{SRC}crispfolio-sources/fathers/{w['file']}"), w['author'], w['title'],
                  f'{title}, {numbers}, ed. {editors}' + (f"; tr. {' and '.join(w['translators'])}" if 'translators' in w else ''),
                  'fathers/' + w['file'])


def early_writings():
    """Older English translations of early Christian and Jewish writings, made into TEI by tool/early_tei.py."""
    for w in json.loads(read(HERE + '/tool/early_works.json'))['works']:
        yield row(w['id'], 'en', os.path.getsize(f"{SRC}crispfolio-sources/fathers/{w['file']}"), w['author'], w['title'],
                  w['source'] + (f"; tr. {' and '.join(w['translators'])}" if 'translators' in w else ''), 'fathers/' + w['file'])


def wikisource_translations(file='wikisource_works.json', language='en'):
    """Translations of ancient and medieval works from Wikisource, made into TEI by tool/wikisource_tei.py."""
    for w in json.loads(read(f'{HERE}/tool/{file}'))['works']:
        licence = credit = source_url = ''
        place = w['file']
        description = ''
        if w.get('form') == 'raw-ocr':
            if not re.fullmatch(r'[a-f0-9]{40}', w['revision']) or not re.fullmatch(r'[a-f0-9]{64}', w['sha256']):
                raise ValueError(f"Unpinned OCR edition: {w['id']}")
            place = f"{place}|{w['revision']}|{w['sha256']}"
            licence, credit, source_url = 'LicenseRef-Public-Domain', w['credit'], w['source_url']
            description = 'Uncorrected independent print OCR; no Persian passage alignment.'
        elif 'perseus' in w:
            licence = 'CC-BY-SA-3.0-US'
            credit = 'Perseus Digital Library, Maryam Foradi and Saeed Majidi, CC BY-SA 3.0 US'
            source_url = f"https://github.com/PerseusDL/canonical-farsiLit/blob/master/data/hafez/divan/{w['perseus']}.xml"
        elif file == 'persian_translations_works.json':
            if 'gutenberg' in w:
                credit = f"Project Gutenberg eBook {w['gutenberg']}; public-domain historical translation; see https://www.gutenberg.org/license for the Gutenberg terms"
                source_url = f"https://www.gutenberg.org/ebooks/{w['gutenberg']}"
            elif 'archive' in w or 'scans' in w:
                scans = w.get('archive') or w['scans']
                credit = f'Internet Archive, {scans}; public-domain historical translation'
                source_url = f"https://archive.org/details/{scans.split(',')[0].strip()}"
        yield row(w['id'], w.get('language', language), os.path.getsize(f"{SRC}crispfolio-sources/{w['file']}"), w['author'], w['title'],
                  w['source'] + (f"; tr. {' and '.join(w['translators'])}" if 'translators' in w else ''), place, licence, credit,
                  description=description, source_url=source_url)


def german_fathers():
    """German translations of the Church Fathers, made into TEI by tool/german_fathers_tei.py."""
    from german_fathers_tei import source
    for w in json.loads(read(f'{HERE}/tool/german_fathers_works.json'))['works']:
        book, translator = source(w)
        yield row(w['id'], 'de', os.path.getsize(f"{SRC}crispfolio-sources/{w['file']}"), w['author'], w['title'], f'{book}; tr. {translator}', w['file'])


def german_scans():
    """German translations of the Church Fathers, read from scans and made into TEI by tool/fraktur_scans."""
    d = json.loads(read(f'{HERE}/tool/german_scans_works.json'))
    sys.path.insert(0, f'{HERE}/tool/fraktur_scans')
    from tei import source
    for w in d['works']:
        book, translator = source(w, d['volumes'])
        yield row(w['id'], 'de', os.path.getsize(f"{SRC}crispfolio-sources/{w['file']}"), w['author'], w['title'], f'{book}; tr. {translator}', w['file'])


def isicily():
    """By place. Places with few inscriptions share one text."""
    places = collections.defaultdict(list)
    for f in sorted(glob.glob(SRC + 'ISicily/inscriptions/ISic*.xml')):
        s, name = read(f), os.path.basename(f)[4:-4]
        m = re.search(r'<div\b[^>]*type="edition"[^>]*>(.*?)</div>', s, re.S)
        if not name.isdigit() or not m or not re.search(r'\w', re.sub(r'<[^>]+>', '', m[1])):
            continue
        if not re.search(r'licenses/by/4\.0', s):
            continue
        place = find(r'<origPlace>.*?<placeName[^>]*type="ancient"[^>]*>(.*?)</placeName>', s)
        language = re.search(r'<textLang[^>]*mainLang="([a-z]+)', s)
        places[place or 'Unknown place'].append((name, len(s), language[1] if language else 'la'))
    few = [p for p, d in places.items() if len(d) < 6]
    places['places with few inscriptions'] = [d for p in few for d in places.pop(p)]
    for place, documents in sorted(places.items()):
        language = collections.Counter(d[2] for d in documents).most_common(1)[0][0]
        yield row('isicily.' + slug(place), language, sum(d[1] for d in documents), '', f'Inscriptions of {place}',
                  f'I.Sicily, {len(documents)} inscription{"s" if len(documents) > 1 else ""}', ranges([str(int(d[0])) for d in documents]))


def edcs():
    """The records are sorted by province. A part starts at a record."""
    data = open(SRC + 'EDCS.json', 'rb').read()
    runs = []
    for m in re.finditer(rb'"province": ?("(?:[^"\\]|\\.)*"|null|NaN)', data):
        province = m[1].decode()
        if not runs or runs[-1][0] != province:
            start = data.rfind(b'"EDCS-ID"', 0, m.start())
            runs.append([province, data.rfind(b'{', 0, start), 0])
        runs[-1][2] += 1
    ends = [r[1] for r in runs[1:]] + [len(data)]
    merged = collections.defaultdict(list)
    for (province, start, count), end in zip(runs, ends):
        merged[province].append((start, end, count))
    for province, parts in merged.items():
        name = json.loads(province) if province.startswith('"') else 'Unknown province'
        name = re.sub(r'\s*\|\s*', ', ', name)
        for i, (start, end, count) in enumerate(parts):
            title = re.sub(r'\s*/\s*Regio.*', '', name).strip()
            yield row('edcs.' + slug(title) + (f'-{i + 1}' if i else ''), 'la', end - start, '',
                      f'Inscriptions of {name}', f'EDCS, {count} inscriptions', f'{start}+{end - start}')


# Works of the East

def syriac():
    folder = SRC + 'syriac-corpus/data/tei/'
    for f in sorted(os.listdir(folder), key=natural):
        head = read(folder + f)
        size, head = len(head.encode()), head[:head.find('</teiHeader>')]
        titles = [t for t in re.findall(r'<title\b[^>]*level="a"[^>]*>(.*?)</title>', head, re.S)]
        series = [clean(t) for t in re.findall(r'<title\b[^>]*level="s"[^>]*>(.*?)</title>', head, re.S)]
        series = [t for t in series if t and t != 'Digital Syriac Corpus']
        title = clean(re.split(r'\s[-–—]\s*<foreign', titles[0], flags=re.S)[0]) if titles else ''
        author = find(r'<author\b[^>]*>(.*?)</author>', head).replace('Anonymous', '')
        yield row(f'syriac.{f[:-4]}', 'syc', size, author, short(title or f'Text {f[:-4]}', 150),
                  ', '.join([*map(short, series[:1]), 'Digital Syriac Corpus']), f[:-4])


COPTIC = {
    'AP': 'Apophthegmata Patrum', 'abraham': 'Abraham our father', 'acts-pilate': 'Acts of Pilate',
    'besa-letters': 'Letters', 'bohairic-lausiac': 'Lausiac history', 'bohairic-life-isaac': 'Life of Isaac',
    'bohairic-life-shenoute': 'Life of Shenoute', 'johannes-canons': 'Canons', 'john-constantinople': 'On penitence',
    'lit-fragments': 'Literary fragments', 'doc-papyri': 'Documentary papyri', 'proclus-homilies': 'Homilies',
    'pseudo-ephrem': 'Asceticon and letter', 'shenoute-a22': 'Acephalous work 22', 'thomas-gospel': 'Gospel of Thomas',
    'shenoute-uncertain-xr': 'Uncertain work, codex XR', 'shenoute-unknown5_1': 'Unknown work 5, 1',
    'theodosius-alexandria': 'Encomium on Michael', 'pistis-sophia': 'Pistis Sophia', 'shenoute-dirt': 'Because of the dirt',
}
NEW = ['MAT', 'MRK', 'LUK', 'JHN', 'ACT', 'ROM', '1CO', '2CO', 'GAL', 'EPH', 'PHP', 'COL', '1TH', '2TH', '1TI', '2TI',
       'TIT', 'PHM', 'HEB', 'JAS', '1PE', '2PE', '1JN', '2JN', '3JN', 'JUD', 'REV']
SINGLE = {'bohairic-habakkuk': 'HAB', 'bohairic-jonah': 'JON', 'sahidic.jonah': 'JON', 'sahidic.ruth': 'RUT',
          'sahidica.mark': 'MRK', 'sahidica.1corinthians': '1CO', 'bohairic.mark': 'MRK', 'bohairic.1corinthians': '1CO'}


def coptic():
    base = SRC + 'coptic/'
    for folder in sorted(glob.glob(base + '*/*_CONLLU')):
        path, name = os.path.relpath(folder, base), os.path.relpath(folder, base).split('/')[0]
        # Its own terms allow no copies; and what is in the treebanks is elsewhere too.
        if name in ('sahidica.nt', 'coptic-treebank', 'bohairic-treebank'):
            continue
        files = sorted((f[:-7] for f in os.listdir(folder) if f.endswith('.conllu')), key=natural)
        head = [read(f, 6000) for f in glob.glob(folder.replace('_CONLLU', '_TEI') + '/*.xml')]
        if not all('CC-BY 4.0' in h or '<licence' not in h for h in head):
            print('  left out:', name)
            continue
        authors = collections.Counter(find(r'<author\b[^>]*>(.*?)</author>', h) for h in head).most_common(1)
        author = authors[0][0] if authors and authors[0][0].lower() not in ('unknown', 'none', 'anonymous') else ''
        if name.startswith('shenoute-') or name == 'abraham':
            author = 'Shenoute'
        author = {'besa-letters': 'Besa'}.get(name, author)
        dialect, refs = 'Bohairic' if name.startswith('bohairic') else 'Sahidic', ''
        if name == 'bohairic.nt':
            title, refs = 'New Testament, Bohairic', 'bible'
            place = [f'{f}={NEW[int(f[:2]) - 1]}_{int(f.rsplit("_", 1)[1])}' for f in files]
        elif name == 'bohairic.ot':
            title = 'Old Testament, Bohairic'
            place = [f'{f}={f.split("_")[1]}_{int(f.rsplit("_", 1)[1])}' for f in files]
        elif name in SINGLE:
            book = SINGLE[name]
            title = {'HAB': 'Habakkuk', 'JON': 'Jonah', 'RUT': 'Ruth', 'MRK': 'Mark', '1CO': '1 Corinthians'}[book]
            title, author, refs = f'{title}, {dialect}', '', 'bible'
            place = [f'{f}={book}_{int(f.rsplit("_", 1)[1])}' for f in files]
        else:
            title = COPTIC.get(name) or re.sub(r'^(Life|Lament|Martyrdom|Mysteries|Book|Dormition) ', r'\1 of ', re.sub(
                r'^Shenoute ', '', name.replace('-', ' ').replace('.', ' ').title()))
            start = os.path.commonprefix(files) if len(files) > 1 else files[0]
            start = re.sub(r'\d+$', '', start)
            place = [f'{f}={re.sub(r"[^A-Za-z0-9]+", "_", f[len(start):]).strip("_") if len(files) > 1 else ""}'
                     for f in files]
        yield row('coptic.' + slug(name), 'cop', sum(os.path.getsize(f'{folder}/{f}.conllu') for f in files), author,
                  title, 'Coptic Scriptorium', '|'.join([path, *place]), '', '', refs)


SEFARIA = {
    'Mishnah': ('Mishnah, ed. Romm, Vilna 1913', '', 'Sefaria: Mishnah, ed. Romm, Vilna 1913', 'he', 'mishnah'),
    'Bavli': ('Wikisource Talmud Bavli', 'CC-BY-SA-4.0', 'Hebrew Wikisource, by way of Sefaria, CC BY-SA 4.0', 'arc',
              'bavli'),
    'Yerushalmi': ('The Jerusalem Talmud, edition by Heinrich W. Guggenheimer. Berlin, De Gruyter, 1999-2015',
                   'CC-BY-4.0', 'Heinrich W. Guggenheimer, De Gruyter, by way of Sefaria, CC BY 4.0', 'arc', 'yerushalmi'),
}


def sefaria():
    books = json.loads(read(SRC + 'Sefaria-Export/books.json'))
    books = books['books'] if isinstance(books, dict) else books
    audited_mishnah = {
        (r['title'], r['edition'], r['path'])
        for r in json.loads(read(HERE + '/tool/torahcloud_tractate_rights.json'))['tractates']
        if r['id'].startswith('sefaria.mishnah.') and r.get('current_license') == 'Public Domain'
    }
    for b in books:
        c = b.get('categories', [])
        kind = c[0] if c[:1] == ['Mishnah'] and len(c) == 2 else c[1] if c[:1] == ['Talmud'] and len(c) < 4 else ''
        if kind not in SEFARIA or b['language'] != 'Hebrew' or b['versionTitle'] != SEFARIA[kind][0]:
            continue
        edition, licence, credit, language, name = SEFARIA[kind]
        if kind == 'Mishnah':
            key = (b['title'], edition, b['json_url'].split('/json/')[1])
            licence = 'LicenseRef-Public-Domain' if key in audited_mishnah else 'LicenseRef-Unknown'
        title = re.sub(r'^(Mishnah|Jerusalem Talmud) ', '', b['title'])
        whole = {'mishnah': 'Mishnah', 'bavli': 'Babylonian Talmud', 'yerushalmi': 'Jerusalem Talmud'}[name]
        size = {'mishnah': 60_000, 'bavli': 900_000, 'yerushalmi': 500_000}[name]
        yield row(f'sefaria.{name}.{slug(title)}', language, size, '', f'{whole}, {title}',
                  re.sub(r'^The Jerusalem Talmud, ', '', edition), b['json_url'].split('/json/')[1], licence, credit)


def digitised_by(source):
    name = {'archive.org': 'Internet Archive', 'bkv_epub': 'Bibliothek der Kirchenväter',
            'project_gutenberg': 'Project Gutenberg'}[source['kind']]
    return f"{name}, {source['page_url']}"


def bonaventure():
    data = json.loads(read(HERE + '/tool/hf_clearance.json'))
    for item in data['items']:
        if not item.get('mirror') or not item['id'].startswith('bonaventure-'):
            continue
        ed = item['edition']
        parts = [ed.get('edition') or '', ed.get('translator') or ed.get('editor') or '',
                 ed.get('publisher') or '', ed.get('year') or '']
        edition = ' · '.join(p for p in parts if p)
        size = item['mirror_bytes']
        yield row('bonaventure.' + item['id'].removeprefix('bonaventure-'), item['language'], size,
                  item['author'], item['title'], edition, item['mirror_path'],
                  'LicenseRef-Public-Domain', digitised_by(item['source']))
    # Both collection entries must follow the same reviewed SCTA witness.
    witness = next(r for r in medieval_witnesses('scta') if r[0] == 'scta.bonaventurecommentary')
    witness[0] = 'bonaventure.sentences-scta'
    witness[4] = 'Commentaria in quatuor libros Sententiarum'
    witness[5] = 'Quaracchi 1882–1889, SCTA transcription'
    yield witness


def wroot_bonaventure():
    path = HERE + '/tool/wroot_bonaventure_published.json'
    if not os.path.exists(path):
        raise ValueError('Wroot reader requires a verified immutable publication receipt')
    receipt = json.loads(read(path))
    revision = receipt['revision']
    if not re.fullmatch(r'[0-9a-f]{40}', revision) or len(receipt['files']) != 114:
        raise ValueError('Unverified Wroot publication')
    for w in receipt['files']:
        if not (w['licence'] == 'CC-BY-NC-4.0' and w['path'].endswith('-tei.xml')
                and re.fullmatch(r'[0-9a-f]{64}', w['sha256']) and w['bytes'] > 0):
            raise ValueError('Unverified Wroot edition ' + w['id'])
        yield row(w['id'], w['language'], w['bytes'], w['author'], w['title'], w['edition'],
                  '|'.join((w['path'], revision, w['sha256'])), w['licence'], w['credit'],
                  description=w['notes'], source_url=w['url'])


def public_domain():
    data = json.loads(read(HERE + '/tool/hf_clearance.json'))
    for item in data['items']:
        if not item.get('mirror') or item['id'].startswith('bonaventure-'):
            continue
        ed = item['edition']
        parts = [ed.get('edition') or '', ed.get('translator') or ed.get('editor') or '',
                 ed.get('publisher') or '', ed.get('year') or '']
        edition = ' · '.join(p for p in parts if p)
        size = item['mirror_bytes']
        yield row('public-domain.' + item['id'], item['language'], size,
                  item['author'], item['title'], edition, item['mirror_path'],
                  'LicenseRef-Public-Domain', digitised_by(item['source']))


def scta():
    data = json.loads(read(HERE + '/tool/scta_works.json'))
    pins = {}
    for r in medieval_witnesses('scta'):
        if r[0] in pins:
            raise ValueError('Duplicate SCTA pin ' + r[0])
        pins[r[0]] = r
    review = json.loads(read(HERE + '/tool/medieval_scta_sentences_audit.json'))
    for e in review['editions']:
        key = 'scta.' + e['id'].lower()
        pin = pins.get(key)
        digest = e['selection_sha256' if e['held'] else 'sha256']
        if not pin or pin[7] != 'CC-BY-NC-SA-4.0' or pin[6].split('|')[-1] != digest:
            raise ValueError('Missing or changed SCTA selection ' + key)
    if not os.path.exists(HERE + '/tool/medieval_scta_remaining_published.json'):
        raise ValueError('Missing verified SCTA publication')
    for work in data['works']:
        if work.get('excluded_reason') or work['id'] in review['holds']:
            continue
        key = 'scta.' + work['id'].lower()
        if key in pins:
            yield pins.pop(key)
    yield from pins.values()
    if os.path.exists(HERE + '/tool/hallberg_scta_reader.json'):
        yield from runpy.run_path(HERE + '/tool/hallberg_reader_index.py')['rows']('scta')


def patrologia_latina_migne():
    data = json.loads(read(HERE + '/tool/migne_latina_volumes.json'))
    scans = json.loads(read(HERE + '/tool/corrected_works.json'))['works']
    for w in data['volumes']:
        n = w['volume']
        # A scan may have two volumes. By the edition a citation finds its volume.
        volumes = scans[f'migne-latina.{n}']['columns']
        yield row(f'migne-latina.{n}', 'la', w['bytes'], 'Patres Ecclesiae Latinae',
                  f'Patrologia Latina, vol. {n}',
                  f"Migne, Patrologia Latina {'–'.join(volumes)}",
                  f"ia:{w['identifier']}", 'LicenseRef-Public-Domain', '')


GREEK_READ = ('J.-P. Migne, Patrologiae cursus completus, Series Graeca (public domain); Greek read with the CLLG '
              'Polytonic Greek Model (Karamolegkou, Angleraud, Sagot, Laurent, Smith, Gabay, Clérice, CC BY 4.0, '
              'https://doi.org/10.5281/zenodo.23999544)')


def patrologia_graeca_migne():
    data = json.loads(read(HERE + '/tool/migne_graeca_volumes.json'))
    commit = data['clement315']['commit']
    for w in data['volumes']:
        n, part = w['volume'], w.get('part')
        title = f'Patrologia Graeca, vol. {n}' + (f', pars {part}' if part else '')
        id = f'migne-graeca.{n}' + (f'.{part}' if part else '')
        edition = 'J.-P. Migne, Patrologiae cursus completus, Series Graeca (1857–1866)'
        # The text recognition of the Internet Archive knew no Greek: only the Latin columns are legible.
        language = 'grc'
        if w['origin'] == 'clement315':
            place = f"gh:{commit}:{w['path']}"
            licence = 'CC-BY-4.0'
            credit = 'clement315, Patrologiae Graecae Patris Migne, CC BY 4.0, https://github.com/clement315/Patrologiae-Graecae-Patris-Migne'
        else:
            place = f"ia:{w['identifier']}"
            licence = 'LicenseRef-Public-Domain'
            credit = 'J.-P. Migne, Patrologiae cursus completus, Series Graeca (public domain); OCR Internet Archive'
            # These three were read as Greek throughout, so there the Latin is illegible.
            language = 'grc' if n in (41, 42, 43) else 'la'
            # By the edition a citation finds the columns that are marks.
            if id in CORRECTED:
                edition = f"Migne, Patrologia Graeca {'–'.join(CORRECTED[id]['columns'])}"
        if 'read' in CORRECTED.get(id, {}):
            # The same, but its Greek was read again.
            credit = GREEK_READ
        yield row(id, language, w['bytes'], 'Patres Ecclesiae Graecae', title, edition, place, licence, credit)
        if (greek := id + '.grc') in CORRECTED and 'read' in CORRECTED[greek]:
            yield row(greek, 'grc', CORRECTED[greek]['bytes'], 'Patres Ecclesiae Graecae', title + ', textus Graecus',
                      edition, place, licence, GREEK_READ)
        # The Latin columns of a volume whose Greek is there from elsewhere, and further parts.
        parts = [(f'{id}.{p}', f', pars {p}') for p in (2, 3)] if n == 16 else []
        # Of these the Internet Archive has another scan whose Greek is legible.
        greek = [(i + '.grc', more + ', textus Graecus') for i, more in [(id, '')] + parts
                 if i != id or 'read' not in CORRECTED.get(i + '.grc', {})]
        for more_id, more in [(id + '.la', ', textus Latinus')] + parts + greek:
            if more_id in CORRECTED:
                yield row(more_id, 'grc' if more_id.endswith('.grc') else 'la', CORRECTED[more_id]['bytes'],
                          'Patres Ecclesiae Graecae', title + more,
                          f"Migne, Patrologia Graeca {'–'.join(CORRECTED[more_id]['columns'])}",
                          f"ia:{CORRECTED[more_id]['scan']}", 'LicenseRef-Public-Domain',
                          GREEK_READ if 'read' in CORRECTED[more_id] else
                          'J.-P. Migne, Patrologiae cursus completus, Series Graeca (public domain); OCR Internet Archive')


# Volumes of the Patrologia Graeca that belong to one author, whom their titles do not name.
MIGNE_AUTHORS = {
    'Clemens Alexandrinus': [8, 9], 'Origenes': range(11, 18), 'Eusebius Caesariensis': range(20, 23),
    'Athanasius Alexandrinus': range(25, 29), 'Basilius Caesariensis': range(29, 33),
    'Gregorius Nazianzenus': range(35, 39), 'Gregorius Nyssenus': range(44, 47),
    'Joannes Chrysostomus': range(47, 65), 'Cyrillus Alexandrinus': range(68, 77),
    'Joannes Damascenus': range(94, 97),
}
# Others in these volumes.
MIGNE_OTHERS = {
    'Adamantius', 'Constantinus', 'Eunomius', 'Elias Cretensis', 'Nicetas Serronius', 'Nonnus abbas',
    'Basilius Minimus', 'Cosmas Hierosolymitanus', 'Nicetas David', 'S. Caesarius (Pseudo-Caesarius)', 'Palladius',
    'Joannes CP. patriarcha', 'Joannes Nicaenus', 'Joannes Euboeensis',
}
# What titles of the other volumes begin with that is no author.
MIGNE_TITLES = re.compile(
    r'Constitutiones|Clementina|Scriptores|Fragmenta|Appendix|Vita |Prolegomena|Spuria|Incerti|Acta |Chronologica|'
    r'Opus ad|Excerpta|Miracula|Menologium|Sententiae|Responsa|Mandata|Liturgia|Ecclesiae|Presbyteri')
MIGNE_NAMES = {
    'S. Maximus': 'Maximus Confessor', 'S. Nilus': 'Nilus Ancyranus', 'S. Nilus (Evagrius)': 'Evagrius Ponticus',
    'S. Cyrillus Alexandrinus': 'Cyrillus Alexandrinus', 'S. Isidorus Pelusiota': 'Isidorus Pelusiota',
    'S. Cyrillus Alexandrinus (dubia)': 'Cyrillus Alexandrinus (dubia)', 'S. Cyrillus et alii': 'Cyrillus Alexandrinus et alii',
    'S. Caesarius (Pseudo-Caesarius)': 'Pseudo-Caesarius', 'Cyrillus': 'Cyrillus Hierosolymitanus',
    'Justinus': 'Justinus Martyr', 'Theodoretus': 'Theodoretus Cyrrhensis', 'Constantinus': 'Constantinus imperator',
}


def printed_columns(work, columns):
    """The first and last column of a work as Migne has them, by the list that `importMigneGreek` uses."""
    line = re.search(rf'^{re.escape(work)} (.+)$', read(HERE + '/packages/folio_import/lib/src/migne_columns.dart'), re.M)
    out = []
    for c in map(int, columns.split('-')):
        for m in re.finditer(r'(?:(\d*)-(\d*):)?([+-]\d+)(?: |$)', line[1] if line else ''):
            if int(m[1] or 0) <= c <= int(m[2] or 9999):
                c += int(m[3])
                break
        out.append(str(c))
    return '-'.join(out)


def patrologia_graeca_works():
    top = SRC + 'Patrologiae-Graecae-Patris-Migne/texts/'
    for file in sorted(glob.glob(top + 'PG*/works.tsv')):
        folder = file.split('/')[-2]
        volume, _, part = folder[2:].lstrip('0').partition('_')
        own = next((a for a, vs in MIGNE_AUTHORS.items() if int(volume) in vs), '')
        for line in read(file).splitlines()[1:]:
            name, title, _, columns, _, _ = line.split('\t')
            text = f'{top}{folder}/works/{name}.md'
            # Four that lie between the columns of others are there without text.
            if '[col. ' not in read(text).split('\n\n', 2)[2]:
                continue
            m = re.match(r'([^,:;]{3,60})[,:] (.+)', title)
            if m and (m[1] in MIGNE_OTHERS or not own and not MIGNE_TITLES.match(m[1])):
                author, title = MIGNE_NAMES.get(m[1], m[1]), m[2]
            else:
                # What the editor added is by someone else.
                author = '' if re.search(r'^(?:Prolegomena|Appendix|Testimonia selecta)|, auctore|\(auctore', title) else own
            # What the files say about their making.
            title = re.sub(r' \((?:the|later) starts [^()]*\)', '', title)
            number = volume + (f'.{part}' if part else '')
            if folder == 'PG087_2':
                # The files count from 22, and Migne from 1545, as `importMigneGreek` does.
                columns = '-'.join(str(int(c) + 1523) for c in columns.split('-'))
            columns = printed_columns(f'pg{number.replace(".", "-")}.{slug(name)}', columns)
            yield row(f'pg{number.replace(".", "-")}.{slug(name)}', 'grc', os.path.getsize(text), author, title,
                      f'PG {number}, {columns.replace("-", "–")}', f'{folder}/works/{name}.md')


# The books of the New Testament and of the Vulgate, by the names that the sources give them. The
# parts of a book of the Bible are its verses, so that it can stand beside any other Bible.
GREEK_BOOKS = dict(zip(
    'matthew mark luke john acts romans 1-corinthians 2-corinthians galatians ephesians philippians '
    'colossians 1-thessalonians 2-thessalonians 1-timothy 2-timothy titus philemon hebrews james 1-peter '
    '2-peter 1-john 2-john 3-john jude revelation'.split(),
    'MAT MRK LUK JHN ACT ROM 1CO 2CO GAL EPH PHP COL 1TH 2TH 1TI 2TI TIT PHM HEB JAS 1PE 2PE 1JN 2JN '
    '3JN JUD REV'.split(), strict=True))
LATIN_BOOKS = dict(zip(
    'genesis exodus leviticus numeri deuteronomium iosue iudices ruth regum-i regum-ii regum-iii regum-iv '
    'paralipomenon-i paralipomenon-ii esdras nehemias tobias iudith esther iob psalmi proverbia '
    'ecclesiastes canticum-canticorum sapientia ecclesiasticus isaias ieremias lamentationes baruch '
    'ezechiel daniel osee ioel amos abdias ionas michaeas nahum habacuc sophonias aggaeus zacharias '
    'malachias machabaeorum-i machabaeorum-ii matthaeus marcus lucas ioannes actus-apostolorum '
    'epistula-ad-romanos epistula-i-ad-corinthios epistula-ii-ad-corinthios epistula-ad-galatas '
    'epistula-ad-ephesios epistula-ad-philippenses epistula-ad-colossenses '
    'epistula-i-ad-thessalonicenses epistula-ii-ad-thessalonicenses epistula-i-ad-timotheum '
    'epistula-ii-ad-timotheum epistula-ad-titum epistula-ad-philemonem epistula-ad-hebraeos '
    'epistula-catholica-iacobi epistula-i-petri epistula-ii-petri epistula-i-ioannis '
    'epistula-ii-ioannis epistula-iii-ioannis epistula-iudae apocalypsis-ioannis'.split(),
    'GEN EXO LEV NUM DEU JOS JDG RUT 1SA 2SA 1KI 2KI 1CH 2CH EZR NEH TOB JDT EST JOB PSA PRO ECC SNG WIS '
    'SIR ISA JER LAM BAR EZK DAN HOS JOL AMO OBA JON MIC NAM HAB ZEP HAG ZEC MAL 1MA 2MA MAT MRK LUK JHN '
    'ACT ROM 1CO 2CO GAL EPH PHP COL 1TH 2TH 1TI 2TI TIT PHM HEB JAS 1PE 2PE 1JN 2JN 3JN JUD REV'.split(),
    strict=True))


def vetera_novis(collection):
    data = json.loads(read(HERE + '/tool/vetera_novis_works.json'))
    for w in data['works']:
        # Some are there in translation only: their files have headings and no text.
        if w['collection'] != collection or w['language'] not in w['available_languages']:
            continue
        # The Dodds source credit clears only propositions 1–65, but the
        # historical HF payload contains all 211. No reader offer until a
        # separately verified scope-limited witness is published (VN-12).
        if (w['slug'], w['language']) == ('elementatio-theologica-proclus', 'grc'):
            continue
        credit = w.get('credit') or ''
        if credit in ('', 'Vetera Novis (veteranovis.org)'):
            credit = f"Vetera Novis, {w['work_url']}"
        prefix = 'vetera-novis-sa' if collection == 'vetera-novis-sa' else 'vetera-novis'
        yield row(prefix + '.' + w['slug'], w['language'], max(1, w.get('bytes') or 1),
                  w.get('author') or '', w['title'],
                  w.get('original_title') or 'Vetera Novis transcription',
                  w['file'], w['licence'], credit,
                  *(('bible', LATIN_BOOKS[w['slug']], 'vul') if w.get('author') == 'Sacred Scripture' else ()))


# What the text of these editions is in that the mirror has as `mul`, because their editor, some lines or
# the margin have another language. Counted by common words: of the charters, 14 to 18 of 100 words are such
# Latin ones and less than 1 German. Of those, only Alexander of Roes (bsb00000646) is in two languages.
# Without a language there are no dictionaries and no forms of words.
MAIN_LANGUAGE = {
    **{f'bsb{n:08d}': 'la' for n in (356, 359, 361, 435, 457, 458, 459, 461, 463, 464, 617, 628, 634,
                                     695, 723, 2026, 2027, 66349)},
    'W0005': 'es', 'W0029': 'la', 'W0053': 'es', 'W0112': 'es',
}


def medieval_etexts(provider):
    data = json.loads(read(HERE + '/tool/medieval_etexts.json'))
    for w in data['editions']:
        if w['provider'] != provider:
            continue
        for v in w['variants']:
            if not v['readable']:
                continue
            volume = v.get('volume')
            suffix = ('-v' + v['variant'].rsplit('-v', 1)[1]) if volume else ''
            title = w['title'] + (f' (vol. {volume})' if volume else '')
            label = w['edition'] + ((' · ' + w['year']) if w['year'] else '')
            language = v['language']
            if language == 'mul':
                language = MAIN_LANGUAGE.get(w['id'], language)
            yield row(provider + '.' + w['id'].lower() + suffix, language, v['bytes'],
                      w['author'], title, label, v['path'], w['licence'], w['credit'],
                      group=w['title'] if volume else '', description=w['quality'],
                      source_url=w['source_url'])


def vetera_novis_safe():
    yield from vetera_novis('vetera-novis')
    for w in json.loads(read(HERE + '/tool/medieval_latin.json')):
        yield row('vetera-novis.' + w['slug'] + '.la', 'la', w['bytes'], w['author'],
                  w['title'], 'PG 3 (1857) · Latin TEI', w['file'], w['licence'], w['credit'])


def blb_prints():
    lines = [l.split('\t') for l in read(HERE + '/tool/blb_prints.txt').splitlines() if l and l[0] != '#']
    prints = {'medieval-ocr.blb-' + number: rest for number, *rest in lines}
    if len(prints) != len(lines) or any(len(p) != 3 or not all(p) for p in prints.values()):
        raise ValueError('blb_prints.txt')
    return prints


def medieval_witnesses(collection):
    prints = blb_prints() if collection == 'medieval-ocr' else {}
    batches = json.loads(read(HERE + '/tool/medieval_witness_published.json'))
    if collection == 'scta':
        prefix = HERE + '/tool/medieval_scta_doctrina_'
        split_batch = json.loads(read(prefix + 'published.json'))
        review = json.loads(read(prefix + 'audit.json'))
        parts = {p['id']:p for e in review['editions'] for p in e['parts']}
        if (not re.fullmatch(r'audit/medieval_[0-9a-f]{64}\.json', split_batch['receipt'])
                or len(split_batch['files']) != len(parts)
                or {w['id'] for w in split_batch['files']} != set(parts)):
            raise ValueError('Incomplete SCTA selection')
        for w in split_batch['files']:
            part = parts[w['id']]
            licence = 'LicenseRef-Public-Domain' if part['licence'] == 'public_domain' else part['licence']
            if licence != w['licence'] or any(w[k] != part[k] for k in ('path','bytes','sha256','edition')):
                raise ValueError('Unverified SCTA selection')
        batches.append(split_batch)
        sentences = json.loads(read(HERE + '/tool/medieval_scta_sentences_published.json'))
        if not re.fullmatch(r'audit/medieval_[0-9a-f]{64}\.json', sentences['receipt']):
            raise ValueError('Missing SCTA receipt')
        batches.append(sentences)
        remaining_path = HERE + '/tool/medieval_scta_remaining_published.json'
        remaining_batch = None
        if os.path.exists(remaining_path):
            remaining_batch = json.loads(read(remaining_path))
            remainder = json.loads(read(HERE + '/tool/medieval_scta_remaining_audit.json'))
            parts = {p['id']:p for e in remainder['editions'] for p in e.get('parts', [])}
            if (not re.fullmatch(r'audit/medieval_[0-9a-f]{64}\.json', remaining_batch['receipt'])
                    or len(remaining_batch['files']) != len(parts)
                    or {w['id'] for w in remaining_batch['files']} != set(parts)):
                raise ValueError('Incomplete remaining SCTA selections')
            for w in remaining_batch['files']:
                p = parts[w['id']]
                licence = 'LicenseRef-Public-Domain' if p['licence']=='public_domain' else p['licence']
                if w['licence'] != licence or any(w[k] != p[k] for k in
                        ('path','bytes','sha256','edition','language','components','tier')):
                    raise ValueError('Unverified remaining SCTA selection '+w['id'])
            batches.append(remaining_batch)
    for batch in batches:
        revision = batch['revision']
        if not re.fullmatch(r'[0-9a-f]{40}', revision):
            raise ValueError('Unpinned witness batch')
        for w in batch['files']:
            if w['id'].split('.')[0] != collection:
                continue
            ocr = collection == 'medieval-ocr'
            expected = ({'LicenseRef-Public-Domain'} if ocr else
                        {'CC-BY-NC-SA-4.0', 'CC-BY-SA-4.0'} if collection == 'scta' else {'CC0-1.0'})
            if collection == 'scta' and (batch is split_batch or batch is remaining_batch):
                expected |= {'LicenseRef-Public-Domain', 'CC-BY-4.0'}
            if (w['licence'] not in expected or not w['path'].endswith('-ocr.txt' if ocr else '-tei.xml')
                    or not re.fullmatch(r'[0-9a-f]{64}', w['sha256']) or w['bytes'] <= 0):
                raise ValueError('Unverified witness ' + w['id'])
            place = '|'.join((w['path'], revision, w['sha256']))
            if ocr and w['id'] not in prints:
                raise ValueError(w['id'] + ' is not in blb_prints.txt')
            language, author, title = prints.get(w['id'], (w['language'], w['author'], w['title']))
            edition = w['edition']
            # The title of the library where ours is another one, for it is what the print has.
            if ocr and re.sub(r' \(.*', '', title) not in w['title'] and w['title'][:40] not in edition:
                edition = w['title'].replace('||', ' ').replace('//', '') + ' · ' + edition
            yield row(w['id'], language, w['bytes'], author, title, edition,
                      place, w['licence'], w['credit'], description=w['notes'], source_url=w['url'])


def reichenau_ground_truth():
    receipt = json.loads(read(HERE + '/tool/reichenau_ground_truth_published.json'))
    revision = receipt['revision']
    if not re.fullmatch(r'[0-9a-f]{40}', revision):
        raise ValueError('Unpinned Reichenau ground truth')
    titles = {'de': 'German', 'mul': 'Latin–German', 'la': 'Latin'}
    seen = set()
    for w in receipt['files']:
        lang = w['language']
        if (lang not in titles or w['licence'] != 'CC-BY-SA-4.0' or w['tier'] != 'B'
                or w['quality'] != 'ground-truth-excerpts'
                or not re.fullmatch(r'[0-9a-f]{64}', w['sha256']) or w['bytes'] <= 0):
            raise ValueError('Unverified Reichenau ground truth ' + w['id'])
        if w['variant'] == lang + '-page-xml':
            continue  # Preserve source PAGE separately; do not make a duplicate reader entry.
        if (w['variant'] != lang + '-tei' or not w['path'].endswith('/' + lang + '-tei.xml')
                or lang in seen):
            raise ValueError('Unexpected Reichenau reading edition ' + w['id'])
        seen.add(lang)
        yield row('reichenau-ground-truth.' + lang, lang, w['bytes'], '',
                  'Reichenau ground truth: ' + titles[lang] + ' training excerpts',
                  'BLB corrected training pages, v1 (2024)', '|'.join((w['path'], revision, w['sha256'])),
                  w['licence'], w['credit'], description=w['notes'], source_url=w['source_url'])
    if seen != set(titles):
        raise ValueError('Missing Reichenau reading partition')


def lta_annotated():
    yield from _lta_batch('expansion')
    if os.path.exists(HERE + '/tool/medieval_lta_monastic_published.json'):
        yield from _lta_batch('monastic')
    if os.path.exists(HERE + '/tool/medieval_lta_doctrina_published.json'):
        yield from _lta_batch('doctrina')


def _lta_batch(batch):
    receipt = json.loads(read(HERE + f'/tool/medieval_lta_{batch}_published.json'))
    revision = receipt['revision']
    if (not re.fullmatch(r'[0-9a-f]{40}', revision)
            or not re.fullmatch(r'audit/medieval_[0-9a-f]{64}\.json', receipt['receipt'])):
        raise ValueError('Unpinned LTA expansion')
    audit = json.loads(read(HERE + f'/tool/medieval_lta_{batch}_audit.json'))
    approved = {'lta-annotated.' + e['id'].lower().replace('_', '-'): e
                for e in audit['editions'] if e['decision'] == 'publish-tier-b'}
    if len(receipt['files']) != len(approved) or {w['id'] for w in receipt['files']} != set(approved):
        raise ValueError('Incomplete LTA expansion receipt')
    for w in receipt['files']:
        e = approved[w['id']]
        if (w['bytes'] != e['bytes'] or w['sha256'] != e['sha256']
                or w['licence'] != 'CC-BY-NC-4.0'
                or w['tier'] != 'B' or w['language'] != 'la'
                or w['quality'] not in ('annotated-analytical-tei', 'annotated-edition-tei')
                or w['path'] != f"authors/{e['author_id']}/works/{e['work_id']}/lta-{e['id'].replace('_','-')}/la-tei.xml" or w['bytes'] <= 0
                or not re.fullmatch(r'[0-9a-f]{64}', w['sha256'])):
            raise ValueError('Unverified LTA reader edition ' + w['id'])
        yield row(w['id'], 'la', w['bytes'], w['author'], w['title'], w['edition'],
                  '|'.join((w['path'], revision, w['sha256'])), w['licence'], w['credit'],
                  description=w['notes'], source_url=w['url'])

def author_expansion():
    receipt=json.loads(read(HERE+'/tool/author_expansion_published.json'))
    h=json.loads(read(HERE+'/tool/hammer_correspondence_audit.json'))
    lta=json.loads(read(HERE+'/tool/medieval_lta_chartres_audit.json'))
    revision=receipt['revision']
    if not re.fullmatch(r'[0-9a-f]{40}',revision) or not re.fullmatch(r'audit/medieval_[0-9a-f]{64}\.json',receipt['receipt']):
        raise ValueError('Unpinned author expansion')
    expected={e['path']:e for e in h['editions'] if e['decision']=='publish-tier-b'}
    for e in lta['editions']:
        if e['decision']=='publish-tier-b':
            expected[f"authors/{e['author_id']}/works/{e['work_id']}/lta-{e['id'].replace('_','-')}/la-tei.xml"]=e
    if len(receipt['files'])!=len(expected) or {v['path'] for v in receipt['files']}!=set(expected):
        raise ValueError('Incomplete author expansion receipt')
    for v in receipt['files']:
        e=expected[v['path']]
        if (v['sha256']!=e['sha256'] or v['bytes']!=e['bytes'] or v['licence']!='CC-BY-NC-4.0'
                or v['tier']!='B' or v['language']!=e.get('language','la') or v['format']!='xml'
                or not re.fullmatch(r'[0-9a-f]{64}',v['sha256']) or v['bytes']<=0):
            raise ValueError('Unverified author edition '+v['path'])
        is_letter='letter_characters' in e
        ident=('letter-' if is_letter else 'lta-')+e['id'].replace('_','-')
        title=v['reader_title']+(' (attributed)' if e['id']=='70585_188_4491' else '')
        yield row('author-expansion.'+ident,v['language'],v['bytes'],v['reader_author'],title,
                  v['reader_edition'],'|'.join((v['path'],revision,v['sha256'])),v['licence'],v['credit'],
                  description=v['notes'],source_url=v['reader_source'])


    # Additional GAMS letters are independently pinned; the original 42-entry
    # receipt and its exact expected set remain untouched.
    extra_path=HERE+'/tool/hammer_expansion_published.json'
    if os.path.exists(extra_path):
        extra=json.loads(read(extra_path))
        audit=json.loads(read(HERE+'/tool/scta_priority_audit.json'))['hammer']
        expected={e['path']:e for e in audit['editions'] if e['decision']=='publish-tier-b'}
        if not re.fullmatch(r'[0-9a-f]{40}',extra['revision']) or not re.fullmatch(r'audit/medieval_[0-9a-f]{64}\.json',extra['receipt']):
            raise ValueError('Unpinned further Graz letters')
        if len(extra['files'])!=len(expected) or {v['path'] for v in extra['files']}!=set(expected):
            raise ValueError('Incomplete further Graz letters')
        for v in extra['files']:
            e=expected[v['path']]
            if (v['sha256']!=e['sha256'] or v['bytes']!=e['bytes'] or v['licence']!='CC-BY-NC-4.0'
                    or v['id']!='author-expansion.letter-'+e['id'] or v['language']!=e['language']):
                raise ValueError('Unverified further Graz letter '+v['path'])
            yield row(v['id'],v['language'],v['bytes'],v['author'],v['title'],v['edition'],
                      '|'.join((v['path'],extra['revision'],v['sha256'])),v['licence'],v['credit'],
                      description=v['notes'],source_url=v['url'])


def ref_transcriptions():
    receipt = json.loads(read(HERE+'/tool/ref_transcriptions_published.json'))
    audit = json.loads(read(HERE+'/tool/ref_transcriptions_audit.json'))
    revision = receipt['revision']
    if not re.fullmatch(r'[0-9a-f]{40}',revision) or not re.fullmatch(r'audit/medieval_[0-9a-f]{64}\.json',receipt['receipt']):
        raise ValueError('Unpinned ReF publication')
    expected = {e['path']:e for e in audit['editions']}
    if len(receipt['files']) != len(expected) or {v['path'] for v in receipt['files']} != set(expected):
        raise ValueError('Incomplete ReF publication')
    for v in receipt['files']:
        e=expected[v['path']]
        if (v['sha256']!=e['sha256'] or v['bytes']!=e['bytes'] or v['licence']!='CC-BY-SA-4.0'
                or v['tier']!='B' or v['language']!='de' or v['format']!='xml'
                or v['source_pdf_sha256']!=e['source_pdf_sha256']
                or not re.fullmatch(r'[0-9a-f]{64}',v['sha256']) or v['bytes']<=0):
            raise ValueError('Unverified ReF witness '+v['path'])
        yield row('ref-transcriptions.'+e['id'],'de',v['bytes'],v['reader_author'],v['reader_title']+' (excerpt)',
                  v['reader_edition'],'|'.join((v['path'],revision,v['sha256'])),v['licence'],v['credit'],
                  description=v['notes'],source_url=v['reader_source'])


def zwingli_oll():
    receipt = json.loads(read(HERE+'/tool/zwingli_oll_published.json'))
    audit = json.loads(read(HERE+'/tool/zwingli_oll_audit.json'))
    revision = receipt['revision']
    if not re.fullmatch(r'[0-9a-f]{40}',revision) or not re.fullmatch(r'audit/medieval_[0-9a-f]{64}\.json',receipt['receipt']):
        raise ValueError('Unpinned Zwingli publication')
    expected = {e['path']:e for e in audit['editions']}
    if len(receipt['files']) != len(expected) or {v['path'] for v in receipt['files']} != set(expected):
        raise ValueError('Incomplete Zwingli publication')
    for v in receipt['files']:
        e=expected[v['path']]
        if (v['sha256']!=e['sha256'] or v['bytes']!=e['bytes'] or v['licence']!='LicenseRef-Public-Domain'
                or v['tier']!='A' or v['language']!='en' or v['format']!='xml'
                or v['source_epub_sha256']!=e['source_epub_sha256']
                or not re.fullmatch(r'[0-9a-f]{64}',v['sha256']) or v['bytes']<=0):
            raise ValueError('Unverified Zwingli witness '+v['path'])
        yield row('zwingli-oll.'+e['id'],'en',v['bytes'],v['reader_author'],v['reader_title'],
                  v['reader_edition'],'|'.join((v['path'],revision,v['sha256'])),v['licence'],v['credit'],
                  description=v['notes'],source_url=v['reader_source'])


def scholarly_etexts():
    """Only enable reader rows from independently verified immutable receipts."""
    seen=set()
    seen_paths=set()
    for pins in sorted(glob.glob(HERE+'/tool/scholarly_etext*_published.json')):
        base=pins.removesuffix('published.json')
        for cells in scholarly_etext_batch(base):
            path=cells[6].split('|')[0]
            if cells[0] in seen or path in seen_paths:
                raise ValueError('Duplicate scholarly witness '+cells[0])
            seen.add(cells[0])
            seen_paths.add(path)
            yield cells


def scholarly_etext_batch(base):
    audit=json.loads(read(base+'audit.json'))
    pin=json.loads(read(base+'published.json'))
    with open(base+'receipt.json','rb') as f:
        raw=f.read()
    receipt=json.loads(raw)
    expected={'scholarly-etexts.'+e['id']:e for e in audit['editions']
              if e['decision']=='publish-tier-a'}
    recorded={v['reader_id']:v for v in receipt['published']}
    if (receipt['registry']!=audit
            or pin['receipt']!='audit/medieval_'+hashlib.sha256(raw).hexdigest()+'.json'
            or not re.fullmatch(r'[0-9a-f]{40}',pin['revision'])
            or len(recorded)!=len(receipt['published'])
            or len(expected)!=len(pin['files'])
            or set(recorded)!=set(expected)
            or {v['id'] for v in pin['files']}!=set(expected)):
        raise ValueError('Unverified scholarly e-text batch')
    for v in pin['files']:
        e=expected[v['id']]
        r=recorded[v['id']]
        if (v['tier']!='A' or v['licence'] not in
                ('CC0-1.0','CC-BY-3.0','CC-BY-4.0','LicenseRef-Public-Domain')
                or any(v[k]!=r[k] for k in ('path','sha256','bytes','credit','notes','tier',
                                           'language','licence','source_sha256','body_units'))
                or any(v[k]!=e[k] for k in ('path','credit','notes','language','licence',
                                            'source_sha256','body_units','author','edition'))
                or v['title']!=e['title'] or v['url']!=e['edition_url']
                or r['uncompressed_sha256']!=e['uncompressed_sha256']
                or not v['path'].endswith('/'+v['language']+'-tei.xml.gz')
                or v['bytes']<=0 or not re.fullmatch(r'[0-9a-f]{64}',v['sha256'])):
            raise ValueError('Unverified scholarly e-text '+v['id'])
        yield row(v['id'],v['language'],v['bytes'],v['author'],v['title'],v['edition'],
                  '|'.join((v['path'],pin['revision'],v['sha256'])),v['licence'],v['credit'],
                  description=v['notes'],source_url=v['url'])


def medieval_priority(collection):
    receipt = json.loads(read(HERE + '/tool/medieval_priority_published.json'))
    for w in receipt['files']:
        if w['id'].split('.')[0] != collection:
            continue
        expected = ('CC-BY-4.0',) if collection == 'medieval-tei' else ('CC-BY-NC-4.0', 'CC-BY-NC-SA-4.0')
        if w['licence'] not in expected or not re.fullmatch(r'[0-9a-f]{64}', w['sha256']):
            raise ValueError('Unverified medieval edition ' + w['id'])
        # LTA has a separate importer for its source-declared lexical analyses.
        # Pin its bytes in addition to the immutable revision.
        place = ('|'.join((w['path'], receipt['revision'], w['sha256']))
                 if w['id'].startswith('medieval-tei-research.lta-') else w['path'])
        yield row(w['id'], 'la', w['bytes'], w['author'], w['title'], w['edition'],
                  place, w['licence'], w['credit'], description=w['notes'], source_url=w['url'])
    if collection == 'medieval-tei-research' and os.path.exists(HERE + '/tool/medieval_textor_published.json'):
        batch = json.loads(read(HERE + '/tool/medieval_textor_published.json'))
        review = json.loads(read(HERE + '/tool/medieval_textor_audit.json'))
        expected = {w['reader_id']: w for w in review['editions'] if w['decision']=='publish-tier-b'}
        if (not re.fullmatch(r'[0-9a-f]{40}', batch['revision'])
                or not re.fullmatch(r'audit/medieval_[0-9a-f]{64}\.json', batch['receipt'])
                or len(batch['files']) != len(expected)
                or {w['id'] for w in batch['files']} != set(expected)):
            raise ValueError('Incomplete Textor publication')
        for w in batch['files']:
            e = expected[w['id']]
            if (w['licence'] != 'CC-BY-NC-SA-4.0' or w['tier'] != 'B' or w['language'] != 'la'
                    or any(w[k] != e[k] for k in ('path','sha256','bytes','uncompressed_bytes','uncompressed_sha256'))
                    or not w['path'].endswith('/la-tei.xml.gz') or w['bytes'] <= 0):
                raise ValueError('Unverified Textor witness ' + w['id'])
            yield row(w['id'], 'la', w['bytes'], w['author'], w['title'], w['edition'],
                      '|'.join((w['path'], batch['revision'], w['sha256'])), w['licence'], w['credit'],
                      description=w['notes'], source_url=w['url'])
    if collection == 'medieval-tei-research':
        yield from verified_textor_batches()
        yield from verified_digiliblt_batches()
    if collection == 'medieval-tei':
        yield from medieval_witnesses(collection)


def verified_textor_batches():
    """Only import immutable publication receipts and their matching reader pins."""
    seen = set()
    for pins_path in sorted(glob.glob(HERE + '/tool/medieval_textor_*_published.json')):
        base = pins_path.removesuffix('_published.json')
        with open(base + '_receipt.json', 'rb') as f:
            raw = f.read()
        receipt = json.loads(raw)
        batch = json.loads(read(pins_path))
        review = json.loads(read(base + '_audit.json'))
        expected = {w['reader_id']: w for w in receipt['published']}
        if (receipt['registry'] != review
                or batch['receipt'] != 'audit/medieval_' + hashlib.sha256(raw).hexdigest() + '.json'
                or not re.fullmatch(r'[0-9a-f]{40}', batch['revision'])
                or len(expected) != len(receipt['published'])
                or len(batch['files']) != len(expected)
                or {w['id'] for w in batch['files']} != set(expected)):
            raise ValueError('Unverified Textor batch: ' + pins_path)
        for w in batch['files']:
            e = expected[w['id']]
            if (w['id'] in seen or not w['id'].startswith('medieval-tei-research.textor-')
                    or w['licence'] not in ('CC-BY-NC-SA-4.0','CC-BY-SA-4.0')
                    or w['tier'] != 'B' or w['language'] != 'la'
                    or any(w[k] != e[k] for k in ('path','sha256','bytes','licence','tier','language',
                                                  'uncompressed_bytes','uncompressed_sha256','source_sha256',
                                                  'credit','notes'))
                    or not w['path'].endswith('/la-tei.xml.gz') or w['bytes'] <= 0):
                raise ValueError('Unverified Textor witness ' + w['id'])
            seen.add(w['id'])
            yield row(w['id'], 'la', w['bytes'], w['author'], w['title'], w['edition'],
                      '|'.join((w['path'], batch['revision'], w['sha256'])), w['licence'], w['credit'],
                      description=w['notes'], source_url=w['url'])


def verified_digiliblt_batches():
    """Only activate exact original digilibLT receipts with ported file grants."""
    from mirror_digiliblt import GRANTS, PREFIX, reader_id
    seen = set()
    for pins_path in sorted(glob.glob(HERE + '/tool/medieval_digiliblt_*_published.json')):
        base = pins_path.removesuffix('_published.json')
        batch = json.loads(read(pins_path))
        rev = batch['revision']
        expected = {f['reader_id']: f for f in batch['files']}
        if (not re.fullmatch(r'[0-9a-f]{40}', rev) or
                len(expected) != len(batch['files']) or len(expected) != batch['approved']):
            raise ValueError('Unverified digilibLT batch: ' + pins_path)
        activated = set()
        for shard in batch['receipts']:
            with open(base + '_receipt_' + shard['batch'] + '.json', 'rb') as f:
                raw = f.read()
            receipt = json.loads(raw)
            if shard['receipt'] != 'audit/medieval_' + hashlib.sha256(raw).hexdigest()+'.json':
                raise ValueError('Wrong digilibLT receipt hash')
            ed = {reader_id(e): e for e in receipt['registry']['editions'] if e['decision']=='publish-tier-b'}
            if (len(receipt['registry']['editions']) != shard['reviewed'] or
                    len(ed) != len(receipt['published']) or len(ed)!=shard['approved'] or
                    set(ed) != {v['reader_id'] for v in receipt['published']}):
                raise ValueError('Incomplete digilibLT receipt')
            for v in receipt['published']:
                k = v['reader_id']
                e = ed[k]
                pin = expected[k]
                if (k in seen or not k.startswith(PREFIX) or
                        v['tier']!='B' or v['language']!='la' or
                        e['file_grant'] not in GRANTS or v['licence']!=GRANTS[e['file_grant']] or
                        not e['double_proofread'] or
                        v['source_sha256']!=e['source_sha256'] or
                        v['uncompressed_sha256']!=e['source_sha256'] or
                        v['uncompressed_bytes']!=e['source_bytes'] or
                        v['handle']!=e['lead']['handle'] or
                        any(pin[p]!=v[p] for p in ('reader_id','handle','path','sha256','licence')) or
                        not re.fullmatch(r'[0-9a-f]{64}',v['sha256']) or
                        not v['path'].endswith('/la-tei.xml.gz') or v['bytes']<=0):
                    raise ValueError('Unverified digilibLT witness '+k)
                seen.add(k);activated.add(k)
                name={'Boethius (Anicius Manlius Seuerinus Boethius)':'Boethius',
                      'Cassiodorus (Flauius Magnus Aurelius Cassiodorus Senator)':'Cassiodorus'}.get(e['author'],e['author'])
                yield row(k,'la',v['bytes'],name,e['title'],'digilibLT · source-proofread TEI',
                          '|'.join((v['path'],rev,v['sha256'])),v['licence'],v['credit'],
                          description=v['notes'],source_url=e['lead']['record'])
        if activated != set(expected):
            raise ValueError('Unactivated digilibLT receipt records')


def medieval_ocr():
    for batch in ('text_sources', 'dionysius', 'scholastic'):
        for w in json.loads(read(HERE + '/tool/medieval_' + batch + '.json'))['texts']:
            if w['rights_uri'].replace('http:', 'https:').rstrip('/') != 'https://creativecommons.org/publicdomain/mark/1.0':
                raise ValueError('Uncleared OCR record ' + w['identifier'])
            raw = row('medieval-ocr.' + w['source'], w['language'], w['bytes'], w['author_name'],
                      w['work_title'], str(w['year']) + ' · ' + w['identifier'] + ' · OCR',
                      w['path'], 'LicenseRef-Public-Domain', w['credit'] + ' · ' + w['source_url'],
                      description=w['notes'], source_url=w['source_url'])

            yield raw
            if w['identifier'] == 'bub_gb_r8nJpc49KY8C':
                reviewed = raw.copy()
                reviewed[0] += '-headings'
                reviewed[5] += ' · distinction outline and ten heading corrections'
                reviewed[13] = ('46 openings checked against the scan. Distinctions XX and XL '
                                'resume after gaps. Only ten heading blocks corrected. Body remains OCR.')
                yield reviewed
            if w['identifier'] == 'bub_gb_Cgsyeo2oVmAC':
                reviewed = raw.copy()
                reviewed[0] += '-headings'
                reviewed[5] += ' · outline and seven heading corrections'
                reviewed[13] = ('Only seven heading blocks corrected against the scan. Body remains OCR. '
                                'Repeated leaves retained. '
                                'Printed collection attribution only. Individual texts may have other authors.')
                yield reviewed

    yield from medieval_witnesses('medieval-ocr')


def vetera_novis_sa():
    yield from vetera_novis('vetera-novis-sa')


def migne(file, prefix):
    # Versions of the pages of Latin Wikisource. A division is explained in lib/src/migne.dart. `mended` pages
    # come from our dataset, see `_mendedPages` in lib/src/collections.dart.
    for w in json.loads(read(f'{HERE}/tool/{file}.json')):
        pages = '|'.join(('m' if p.get('mended') else '') + str(p['revision'])
                         + (f"={p['part']}" if 'part' in p else '') for p in w['pages'])
        yield row(prefix + w['id'], 'la', w['kilobytes'] * 1000, w.get('author', 'Augustinus Hipponensis'),
                  w['title'], 'Migne, Patrologia Latina ' + '–'.join(w['volumes']), w['division'] + ';' + pages)


def idealism_edition():
    data = json.loads(read(HERE + '/tool/idealism_works.json'))
    for w in data['works']:
        edition = w.get('original_title') or w.get('edition_title') or 'Edition Deutscher Idealismus'
        yield row(f"idealism-edition.{w['author']}.{w['work_slug']}", 'de', w['bytes'],
                  w['author_name'], w['title'], edition, w['file'], 'CC-BY-4.0', w['credit'])


def german_thought():
    data = json.loads(read(HERE + '/tool/german_thought_works.json'))
    archive = 'Deutsches Textarchiv, Berlin-Brandenburgische Akademie der Wissenschaften, '
    credit = {n: f'{archive}https://www.deutschestextarchiv.de/{n}'
              for n in [w['id'] for w in data['works']] + ['luther_septembertestament_1522']}

    def place(w):
        if not re.fullmatch('[0-9a-f]{64}', w['sha256']):
            raise ValueError(f"Unexpected work: {w['id']}")
        return f"{w['file']}|{data['revision']}|{w['sha256']}"

    for w in data['works']:
        yield row('german-thought.' + w['id'], 'de', w['bytes'], w['author'], w['title'], w['edition'],
                  place(w), w['licence'], credit[w['id']])
    new = data['testament']
    greek = json.loads(read(HERE + '/tool/byztxt_works.json'))['works']
    titles = {w['work_id']: w['title'] for w in greek}
    for w in new['books']:
        name = 'german-thought.luther-1522-' + w['id']
        rights = new['licence'], credit['luther_septembertestament_1522']
        if w['id'] == 'prefaces':
            yield row(name, 'de', w['bytes'], 'Martin Luther', 'Vorreden zum Neuen Testament', new['edition'],
                      place(w), *rights)
        else:
            yield row(name, 'de', w['bytes'], 'New Testament', titles[w['id']], new['edition'] + '; tr. Martin Luther',
                      place(w), *rights, 'bible', GREEK_BOOKS[w['id']])


def french_thought():
    data = json.loads(read(HERE + '/tool/french_thought_works.json'))
    for w in data['works']:
        if not re.fullmatch('[0-9a-f]{64}', w['sha256']):
            raise ValueError(f"Unexpected work: {w['id']}")
        page = 'https://fr.wikisource.org/wiki/Livre:' + w['index'].replace(' ', '_')
        yield row('french-thought.' + w['id'], 'fr', w['bytes'], w['author'], w['title'], w['edition'],
                  f"{w['file']}|{data['revision']}|{w['sha256']}", 'LicenseRef-Public-Domain',
                  'The volunteers of the French Wikisource, ' + page)


def italian_thought():
    data = json.loads(read(HERE + '/tool/italian_thought_works.json'))
    for w in data['works']:
        if not re.fullmatch('[0-9a-f]{64}', w['sha256']):
            raise ValueError(f"Unexpected work: {w['id']}")
        page = 'https://it.wikisource.org/wiki/Indice:' + w['index'].replace(' ', '_')
        yield row('italian-thought.' + w['id'], 'it', w['bytes'], w['author'], w['title'], w['edition'],
                  f"{w['file']}|{data['revision']}|{w['sha256']}", 'LicenseRef-Public-Domain',
                  'The volunteers of the Italian Wikisource, ' + page)


def spanish_thought():
    data = json.loads(read(HERE + '/tool/spanish_thought_works.json'))
    for w in data['works']:
        if not re.fullmatch('[0-9a-f]{64}', w['sha256']):
            raise ValueError(f"Unexpected work: {w['id']}")
        page = 'https://es.wikisource.org/wiki/Índice:' + w['index'].replace(' ', '_')
        yield row('spanish-thought.' + w['id'], 'es', w['bytes'], w['author'], w['title'], w['edition'],
                  f"{w['file']}|{data['revision']}|{w['sha256']}", 'LicenseRef-Public-Domain',
                  'The volunteers of the Spanish Wikisource, ' + page)


def byztxt():
    data = json.loads(read(HERE + '/tool/byztxt_works.json'))
    for w in data['works']:
        yield row('byzantine-nt.' + w['work_id'], w['language'], w['bytes'], w['author'],
                  w['title'], data.get('edition') or '', w['file'], w['licence'], w['credit'],
                  'bible', GREEK_BOOKS[w['work_id']])


def ben_yehuda():
    data = json.loads(read(HERE + '/tool/ben_yehuda_works.json'))
    authors = data['authors']
    for w in data['works']:
        a = authors[w['author_id']]
        name = a.get('english') or a.get('name') or w['author_id']
        place = f"authors/{w['author_id']}/works/{w['work_id']}/project-ben-yehuda/he-plain.txt"
        edition = f"Project Ben-Yehuda; {w.get('source_edition') or ''}".strip()
        yield row('ben-yehuda.' + w['work_id'], 'he', w['bytes'], name, w['title'], edition, place,
                  'LicenseRef-Public-Domain', data.get('credit') or 'Project Ben-Yehuda volunteers')


def ben_yehuda_pointed():
    data = json.loads(read(HERE + '/tool/ben_yehuda_pointed_works.json'))
    for w in data['works']:
        if not re.fullmatch('[0-9a-f]{64}', w['sha256']) or max(w['deaths']) > 1955:
            raise ValueError(f"Unexpected work: {w['title']}")
        edition = w['edition']
        if w['translators']:
            edition = f"Hebrew by {', '.join(w['translators'])} · {edition}"
        yield row(f"ben-yehuda-pointed.pby-{w['pby_id']}", 'he', w['bytes'], ', '.join(w['authors']),
                  w['title'], edition, f"{w['path']}|{w['sha256']}")


def ben_yehuda_classics():
    data = json.loads(read(HERE + '/tool/ben_yehuda_classics.json'))
    for w in data['works']:
        if not re.fullmatch('[0-9a-f]{64}', w['sha256']) or max(w['deaths']) > 1925:
            raise ValueError(f"Unexpected work: {w['title']}")
        editions = w['editions']
        edition = '; '.join(editions[:3]) + (f'; {len(editions) - 3} more' if len(editions) > 3 else '')
        if w['translators']:
            edition = f"Hebrew by {', '.join(w['translators'])} · {edition}"
        yield row(f"ben-yehuda-classics.{w['id']}", 'he', w['bytes'], ', '.join(w['authors']), w['title'],
                  edition, f"{','.join(w['paths'])}|{w['sha256']}")


def greek_nt_editions():
    data = json.loads(read(HERE + '/tool/greek_editions_works.json'))
    editions = data['editions']
    for w in data['works']:
        ed = editions[w['edition_id']]
        yield row('greek-nt-editions.' + w['edition_id'] + '.' + w['work_id'], 'grc', w['bytes'],
                  w['author'], f"{w['title']} ({ed['title']})", ed['edition'], w['file'],
                  w['licence'], w['credit'], 'bible', GREEK_BOOKS[w['work_id']])


def sefaria_hebrew(collection):
    data = json.loads(read(HERE + '/tool/sefaria_hebrew_works.json'))
    rights = runpy.run_path(f'{HERE}/tool/judaica_rights_holds.py')
    holds = rights['holds'](f'{HERE}/tool')
    for w in data['works']:
        if w['collection'] != collection:
            continue
        if rights['pinned_held'](holds, collection + '.' + w['work_id'], dict(w, path=w['file'])):
            continue
        edition = ' · '.join(x for x in (w.get('source_title'), w.get('edition_title')) if x)
        yield row(collection + '.' + w['work_id'], w['language'], w['bytes'], w['author'],
                  w['title'], edition, w['file'], w['licence'], w['credit'])


def tafsir_rows(collection):
    index = json.loads(read(HERE + '/tool/tafsir_index.json'))
    for item in index:
        if item['collection'] != collection:
            continue
        place = '|'.join([item['path'], item['sha256'], item['revision']])
        yield row(collection + '.' + item['id'].replace('/', '.'), 'ar', item['bytes'],
                  item['author'], item['title'], item['edition'], place, item['licence'],
                  item['credit'], 'plain', group=item['source'], description=item['notes'],
                  source_url=item['source_url'])


def arabic_vocalized():
    for item in json.loads(read(HERE + '/tool/arabic_vocalized_index.json')):
        source = item['source']
        if source == 'hadith-api':
            edition = 'Hadith API'
        elif source == 'clartts':
            edition = 'ClArTTS / ' + item['variant']
        elif source == 'thaqalayn':
            edition = 'Thaqalayn / volume 8' if item['variant'] == 'ar-vol-8-vocalized' else 'Thaqalayn'
        elif source == 'tashkeela':
            edition = 'Tashkeela 0.3 · Tier B'
        elif source == 'arabic-wikisource':
            edition = 'Arabic Wikisource · Tier B'
        else:
            raise ValueError(f'Unknown vocalized Arabic source: {source}')
        yield row('arabic-vocalized.' + item['id'].replace('/', '.'), 'ar', item['bytes'],
                  item['author'], item['title'], edition, item['path'] + '|' + item['sha256'] + ('|' + item['revision'] if item.get('revision') else ''),
                  item['licence'], item['credit'], 'plain', '', '', source, item['notes'], item['source_url'])


def historical_arabic_judaica():
    data = json.loads(read(HERE + '/tool/historical_islamic_works.json'))
    for w in data['texts']:
        if (w['rights_uri'] != 'https://creativecommons.org/publicdomain/mark/1.0'
                or not w['path'].endswith('-ocr.txt')
                or not re.fullmatch('[0-9a-f]{64}', w['sha256'])):
            raise ValueError(f"Uncleared OCR witness: {w['identifier']}")
        yield row('historical-arabic-judaica.' + w['source'], w['language'], w['bytes'],
                  w['author_name'], w['work_title'], f"{w['year']} · {w['identifier']} · raw OCR",
                  w['path'] + '|' + w['sha256'], 'LicenseRef-Public-Domain', w['credit'],
                  description=w['notes'], source_url=w['source_url'])


def sefaria_vocalized():
    data = json.loads(read(HERE + '/tool/sefaria_vocalized_works.json'))
    prefix = 'https://storage.googleapis.com/sefaria-export/json/'
    for w in data['works']:
        if (w['collection'] != 'sefaria-vocalized' or w['language'] != 'he'
                or w['licence'] not in ('LicenseRef-Public-Domain', 'CC0-1.0')
                or w['rights']['pass'] is not True or not w['source_url'].startswith(prefix)
                or w['file'] != f"authors/{w['author_id']}/works/{w['work_id']}/sefaria-vocalized/he-json.json"
                or not re.fullmatch('[0-9a-f]{64}', w['sha256'])):
            raise ValueError(f"Unexpected Sefaria edition: {w['title']}")
        # Carry both paths and their common digest in the ticket, even in an offline build.
        place = '|'.join((w['file'], w['sha256'], w['source_url'][len(prefix):]))
        edition = [w['original_title'], w['edition_title']]
        if w['work_id'] == 'duties-of-the-heart':
            edition.append('Hebrew translation by Judah ibn Tibbon')
        yield row('sefaria-vocalized.' + w['work_id'], 'he', w['bytes'], w['author'],
                  w['title'], ' · '.join(edition), place, w['licence'], w['credit'])


def sefaria_files(collection, snapshot='sefaria_bible_works'):
    data = json.loads(read(f'{HERE}/tool/{snapshot}.json'))
    rights = runpy.run_path(f'{HERE}/tool/judaica_rights_holds.py')
    holds = rights['holds'](f'{HERE}/tool')
    for w in data['works']:
        if w['collection'] != collection:
            continue
        if rights['direct_held'](holds, f"{collection}.{w['id']}", w):
            continue
        w['files'] = {code: {**data.get('usual', {}), **f} for code, f in w['files'].items()}
        # Beside a file without a name, there is only the text that it explains, for the places.
        files = {'': w['files']['']} if '' in w['files'] else w['files']
        versions = list(dict.fromkeys(re.sub(r' (?:on|to) .*? ?-- ?', ', ', f['version']) for f in files.values()))
        few = versions if len(versions) < 5 else versions[:3] + [f'and {len(versions) - 3} more']
        after = ([' Metsudah Publications and others'] if any('Metsudah' in v for v in versions) else []) + (
            [' Hebrew Wikisource'] if any('wikisource' in f['source'].lower() for f in files.values()) else [])
        yield row(f"{collection}.{w['id']}", 'arc' if collection == 'targums' else 'he',
                  sum(f['bytes'] for f in w['files'].values()), w['author'], w['title'], 'Sefaria: ' + '; '.join(few),
                  '|'.join(f"{code}={f['path']}" for code, f in w['files'].items()), w['licence'],
                  'Sefaria, https://www.sefaria.org' + (', after' + ' and'.join(after) if after else ''),
                  {'targums': 'bible', 'bible-commentaries': 'commentary'}.get(collection, ''))


def on_maimonides():
    # These two are from Hebrew Wikisource. They are the best known, so they come first.
    works = json.loads(read(f'{HERE}/tool/wikisource_maimonides.json'))
    for work, author, title in (('kessef-mishneh', 'Joseph Karo', 'Kessef Mishneh'),
                                ('maggid-mishneh', 'Vidal of Tolosa', 'Maggid Mishneh, some chapters,')):
        for slug, book in works[work].items():
            parts = book['treatises']
            yield row(f'mishneh-torah-commentaries.{work}.{slug}', 'he', sum(p['bytes'] for p in parts.values()),
                      author, f"{title} on Mishneh Torah: {book['title']}", 'Hebrew Wikisource, December 2023',
                      '|'.join(f"{name}={'+'.join(numbered(p))}:{p['sha256']}:{p['text']}"
                               for name, p in parts.items()), 'CC-BY-SA-4.0',
                      'Hebrew Wikisource contributors, CC BY-SA 4.0, https://he.wikisource.org')
    yield from sefaria_files('mishneh-torah-commentaries', 'sefaria_maimonides_works')


def wikisource(language, code, kinds):
    """The place is `digest;Name=row:number*pages|…`, by the order for reading; see wikisource.dart."""
    def verses(absent, twice):
        return '~' + '.'.join(map(str, absent)) + '+' * bool(twice) + '.'.join(map(str, twice))

    for w in json.loads(read(f'{HERE}/tool/{language.lower()}_wikisource.json'))['works']:
        parts = '|'.join(f"{name}={at}" + (f':{number}' if number else '') + (f'*{pages}' if pages > 1 else '')
                         + (verses(*lines) if any(lines) else '') for name, at, number, pages, *lines in w['parts'])
        r = row(f"{language.lower()}-wikisource.{w['id']}", w.get('lang', code), w['bytes'], w['author'], w['title'],
                f'{language} Wikisource, December 2023' + (f", {w['edition']}" if w['edition'] else '')
                + (f"; tr. {w['translator']}" if w.get('translator') else ''), f"{w['sha256']};{parts}")
        yield [*r, *[''] * (12 - len(r)), kinds[w['kind']], '',
               f'https://{code}.wikisource.org/wiki/' + urllib.parse.quote(w['page'].replace(' ', '_'))]


def hebrew_wikisource():
    return wikisource('Hebrew', 'he', {'midrash': 'Midrash', 'thought': 'Thought', 'bible': 'On the Bible', 'law': 'Law',
                                       'talmud': 'On the Talmud', 'mysticism': 'Kabbalah and Hasidism', 'poetry': 'Poetry',
                                       'history': 'History'})


def arabic_wikisource():
    return wikisource('Arabic', 'ar', {'history': 'History', 'geography': 'Geography and travel', 'literature': 'Literature',
                                       'language': 'Language', 'thought': 'Law, theology and philosophy',
                                       'law': 'Law and its principles', 'hadith': 'Hadith and its scholars',
                                       'science': 'Science and learning'})


def persian_wikisource():
    return wikisource('Persian', 'fa', {'literature': 'Literature', 'religion': 'Religion', 'history': 'History'})


def latin_wikisource():
    return wikisource('Latin', 'la', {'ancient': 'Antiquity', 'philosophy': 'Philosophy', 'religion': 'Religion',
                                      'history': 'History and travel', 'law': 'Law', 'literature': 'Literature',
                                      'poetry': 'Poetry and drama', 'science': 'Science'})


def greek_wikisource():
    return wikisource('Greek', 'el', {'translation': 'Translations', 'history': 'History, essays and travel', 'story': 'Novels and stories',
                                      'drama': 'Drama and poetry', 'patristic': 'Patristic and Byzantine Greek'})


def hadith():
    data = json.loads(read(HERE + '/tool/hadith_works.json'))
    for w in data['works']:
        yield row('hadith.' + w['author_id'] + '.' + w['work_id'], w['language'], w['bytes'],
                  w['author'], w['title'], w['edition_title'], w['file'], w['licence'], w['credit'])


ARISTOTLE_SHELVES = {
    'Α · Logic and language (Organon)': ['Cat', 'Int', 'Isa', 'APr', 'APo', 'Top', 'SE'],
    'Β · Nature, life and soul': [
        'Phys', 'Cael', 'GC', 'Mete', 'DA', 'Sens', 'Mem', 'Somn', 'Insomn', 'DivSomn',
        'Long', 'Juv', 'HA', 'PA', 'MA', 'IA', 'GA'],
    'Γ · Metaphysics': ['Meta'],
    'Δ · Ethics and politics': ['EN', 'EE', 'MM', 'VV', 'Pol', 'Oec', 'AthPol'],
    'Ε · Rhetoric and poetics': ['Rhet', 'Poet'],
    'Ϛ · Spurious and physical problems': [
        'DM', 'Mech', 'Prob', 'Col', 'Phgn', 'Plant', 'MXG', 'Aud', 'Lin', 'Spir', 'Vent',
        'Mirab', 'RhetAl'],
}
ARISTOTLE_SHELF_OF = {wid: shelf for shelf, ids in ARISTOTLE_SHELVES.items() for wid in ids}


def aristotle():
    data = json.loads(read(HERE + '/tool/aristotle_works.json'))
    for w in data['works']:
        shelf = ARISTOTLE_SHELF_OF.get(w['id'], '')
        note = w.get('blurb') or ''
        if w.get('authenticity'):
            note = f"{w['authenticity'].capitalize()}. {note}".strip()
        for v in w['variants'].values():
            if v['licence'] == 'LicenseRef-Unknown':
                continue  # retain source receipt for audit, not download
            edition = v.get('edition') or ''
            if v.get('translator') and v['translator'] not in edition:
                edition = (edition + '; ' if edition else '') + v['translator']
            place, source_url = v['file'], ''
            if v.get('format') == 'peters-tei':
                place = '|'.join(('peters-tei', v['hf_revision'], v['sha256'], place))
                source_url = v['source_url']
            yield row(f"{w['base_id']}.{v['pack_suffix']}", v['language'], v['bytes'], w['author'],
                      w['title'], edition, place, v['licence'], v['credit'],
                      group=shelf, description=note, source_url=source_url)


PLATO_SHELVES = {
    'Α · The Trial and Death of Socrates': [
        'Euthyphro', 'Apology', 'Crito', 'Phaedo'],
    'Β · Searching for Definitions': [
        'Charmides', 'Laches', 'Lysis', 'Euthydemus', 'Meno', 'HippiasMajor', 'HippiasMinor', 'Ion'],
    'Γ · Love, Rhetoric, and the Sophists': [
        'Cratylus', 'Symposium', 'Phaedrus', 'Protagoras', 'Gorgias', 'Menexenus'],
    'Δ · The Republic and Politics': [
        'Statesman', 'Clitophon', 'Republic', 'Critias', 'Minos', 'Laws'],
    'Ε · Knowledge and Being': [
        'Theaetetus', 'Sophist', 'Parmenides', 'Philebus', 'Timaeus'],
    'Ϛ · Letters and Disputed Works': [
        'Alcibiades1', 'Alcibiades2', 'Hipparchus', 'Lovers', 'Theages', 'Epinomis', 'Letters'],
}
PLATO_SHELF_OF = {wid: shelf for shelf, ids in PLATO_SHELVES.items() for wid in ids}


def plato():
    data = json.loads(read(HERE + '/tool/plato_works.json'))
    german = {w['tlg']: w for w in json.loads(read(HERE + '/tool/schleiermacher_works.json'))['works']}
    for w in data['works']:
        tlg = w['tlg'].split('-')[-1]
        base = f'tlg0059.tlg{tlg}.plato'
        shelf = PLATO_SHELF_OF.get(w['id'], '')
        note = w.get('blurb') or ''
        if w.get('authenticity'):
            note = f"{w['authenticity'].capitalize()}. {note}".strip()
        for vid in ('grc', 'eng', 'jowett'):
            v = w['variants'].get(vid)
            if not v:
                continue
            yield row(f"{base}-{vid}", v['language'], v['bytes'], w['author'], w['title'],
                      v.get('edition') or '', v['file'], v['licence'], v['credit'],
                      group=shelf, description=note)
        if v := german.get(tlg):
            yield row(f'tlg0059.tlg{tlg}.schleiermacher-deu', 'de', v['bytes'], w['author'], v['title'],
                      v.get('edition') or f"Platons Werke, {v['part']}. Friedrich Schleiermacher (Berlin, {v['year']})",
                      f"pack:{v['scan']}", 'LicenseRef-Public-Domain',
                      'Friedrich Schleiermacher (1768–1834), Platons Werke, public domain; text recognition: '
                      f"Internet Archive, https://archive.org/details/{v['scan']}; divided by CrispFolio",
                      group=shelf, description=f"{note} {v.get('note', '')}".strip())


def classical_history():
    data = json.loads(read(HERE + '/tool/classical_history_works.json'))
    for w in data['works']:
        yield row('classical-history.' + w['id'], w.get('language', 'en'), w['bytes'], w['author'],
                  w['title'], w['edition_title'], w['mirror_path'], w['licence'], w['credit'])


def world_literature():
    data = json.loads(read(HERE + '/tool/world_literature_works.json'))
    for w in data['works']:
        yield row('world-literature.' + w['id'], w.get('language', 'en'), w['bytes'], w['author'],
                  w['title'], w['edition_title'], w['mirror_path'], w['licence'], w['credit'])


def philosophy_translations():
    data = json.loads(read(HERE + '/tool/philosophy_works.json'))
    for w in data['works']:
        edition = w.get('edition_title') or ''
        if w.get('contents'):
            edition = f"{edition}; {w['contents']}"
        yield row('philosophy-translations.' + w['id'], w['language'], w['bytes'], w['author'],
                  w['title'], edition, w['mirror_path'], w['licence'], w['credit'])


def political_philosophy():
    data = json.loads(read(HERE + '/tool/political_philosophy_works.json'))
    for w in data['works']:
        yield row('political-philosophy.' + w['id'], w['language'], w['bytes'], w['author'],
                  w['title'], w.get('edition_title') or '', w['mirror_path'], w['licence'], w['credit'])


def early_modern_thought():
    data = json.loads(read(HERE + '/tool/early_modern_works.json'))
    for w in data['works']:
        yield row('early-modern-thought.' + w['id'], w['language'], w['bytes'], w['author'],
                  w['title'], w.get('edition_title') or '', w['mirror_path'], w['licence'], w['credit'])


def christian_gutenberg(collection):
    """Offer the exact published plain text, with its licence attached."""
    data = json.loads(read(HERE + '/tool/christian_gutenberg_works.json'))
    revision = data['revision']
    if not re.fullmatch(r'[0-9a-f]{40}', revision):
        raise ValueError('Invalid Gutenberg publication revision')
    seen = set()
    for work in data['collections'][collection]:
        ident, path, digest = (work[key] for key in ('id', 'mirror_path', 'sha256'))
        number = re.fullmatch(r'pg([1-9][0-9]+)', ident)
        if (number is None or ident in seen
                or not re.fullmatch(rf'authors/[a-z0-9-]+/works/[a-z0-9-]+/project-gutenberg/en-{ident}\.txt', path)
                or not re.fullmatch(r'[0-9a-f]{64}', digest)
                or type(work['bytes']) is not int or work['bytes'] <= 0
                or work['source_page'] != 'https://www.gutenberg.org/ebooks/' + number[1]):
            raise ValueError('Invalid Gutenberg edition pin ' + ident)
        seen.add(ident)
        source = f'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/{revision}/{path}'
        description = ' '.join(filter(None, (data['notice'], work['notes'], work['rights_basis'])))
        yield row(f'{collection}.{ident}', 'en', work['bytes'], work['author'],
                  work['title'], work['edition_title'], f'{path}|{revision}|{digest}',
                  'LicenseRef-Public-Domain', work['credit'], description=description,
                  source_url=source)


def hq_editions(name):
    # The generator also runs under python -I, without tool/ on sys.path.
    return runpy.run_path(HERE + '/tool/hq_etext_index.py')['rows'](name)


def mtp_editions(*modules):
    # Load audited imports with their sibling dependencies under python -I.
    sys.path.insert(0, HERE + '/tool')
    try:
        for module in modules:
            yield from runpy.run_path(HERE + '/tool/' + module + '.py')['rows']()
    finally:
        sys.path.pop(0)


COLLECTIONS = {
    **({'mtp-classics-a': lambda: mtp_editions('publish_mtp_macaulay')}
       if os.path.exists(HERE + '/tool/mtp_macaulay_revision.json') else {}),
    **({'mtp-sanskrit-a': lambda: mtp_editions('mirror_mtp_ambuda', 'mirror_mtp_shankara', 'mirror_mtp_venkatesha', 'mirror_mtp_hymns')}
       if any(os.path.exists(HERE + '/tool/mtp_' + batch + '_revision.json')
              for batch in ('ambuda_a01', 'shankara_a01', 'venkatesha_a01', 'hymns_a01')) else {}),
    **({'mtp-sanskrit-b': lambda: mtp_editions('mirror_mtp_sarit', 'mirror_mtp_cowell')}
       if os.path.exists(HERE + '/tool/mtp_sarit_b01_revision.json') else {}),
    'arabic-vocalized': arabic_vocalized,
    'tafsir': lambda: tafsir_rows('tafsir'),
    'quran-studies': lambda: tafsir_rows('quran-studies'),
    'hq-arabic': lambda: hq_editions('hq-arabic'),
    'alcorpus': lambda: runpy.run_path(HERE + '/tool/alcorpus_index.py')['rows'](),
    'vetera-library-a': lambda: runpy.run_path(HERE + '/tool/vetera_library_index.py')['rows']('vetera-library-a'),
    'vetera-library-b': lambda: runpy.run_path(HERE + '/tool/vetera_library_index.py')['rows']('vetera-library-b'),
    'reformed-library-a': lambda: runpy.run_path(HERE + '/tool/reformed_library_index.py')['rows']('reformed-library-a'),
    'reformed-library-b': lambda: runpy.run_path(HERE + '/tool/reformed_library_index.py')['rows']('reformed-library-b'),
    'early-modern-tcp': lambda: runpy.run_path(HERE + '/tool/early_modern_tcp_index.py')['rows']('early-modern-tcp'),
    'creeds-and-councils': lambda: runpy.run_path(HERE + '/tool/early_modern_tcp_index.py')['rows']('creeds-and-councils'),
    'neoplatonic': lambda: runpy.run_path(HERE + '/tool/neoplatonic_index.py')['rows'](),
    **({'vn-independent-replacements': lambda: runpy.run_path(HERE + '/tool/vn_replacements_index.py')['rows']()}
       if os.path.exists(HERE + '/tool/vn_replacements_revision.json') else {}),
    **({'spiritual-texts': lambda: runpy.run_path(HERE + '/tool/spiritual_texts.py')['rows']()}
       if os.path.exists(HERE + '/tool/spiritual_texts.json') else {}),
    **({'vn-spanish-wikisource': lambda: runpy.run_path(HERE + '/tool/vn_spanish_index.py')['rows']()}
       if os.path.exists(HERE + '/tool/vn_spanish_revision.json') else {}),
    'vetera-commentaries-a': lambda: runpy.run_path(HERE + '/tool/vetera_commentaries_index.py')['rows']('vetera-commentaries-a'),
    'vetera-commentaries-b': lambda: runpy.run_path(HERE + '/tool/vetera_commentaries_index.py')['rows']('vetera-commentaries-b'),
    'dcgas': lambda: runpy.run_path(HERE + '/tool/dcgas_index.py')['rows'](),
    'humarec': lambda: runpy.run_path(HERE + '/tool/scholarly_tei_index.py')['rows']('humarec'),
    'ayn-nazar': lambda: runpy.run_path(HERE + '/tool/scholarly_tei_index.py')['rows']('ayn-nazar'),
    'hq-hebrew': lambda: hq_editions('hq-hebrew'),
    'otzar-etext-a': lambda: runpy.run_path(HERE + '/tool/otzar_index.py')['rows']('otzar-etext-a'),
    'otzar-etext-b': lambda: runpy.run_path(HERE + '/tool/otzar_index.py')['rows']('otzar-etext-b'),
    'otzar-dicta': lambda: runpy.run_path(HERE + '/tool/otzar_index.py')['rows']('otzar-dicta'),
    'judaica-etext-a': lambda: runpy.run_path(HERE + '/tool/torahcloud_index.py')['rows']('judaica-etext-a'),
    'judaica-etext-b': lambda: runpy.run_path(HERE + '/tool/torahcloud_index.py')['rows']('judaica-etext-b'),
    'classical-history': classical_history,
    'world-literature': world_literature,
    'aristotle': aristotle,
    'plato': plato,
    'philosophy-translations': philosophy_translations,
    'political-philosophy': political_philosophy,
    'early-modern-thought': early_modern_thought,
    'christian-commentaries': lambda: christian_gutenberg('christian-commentaries'),
    'christian-sermons': lambda: christian_gutenberg('christian-sermons'),
    'perseus-greek': lambda: cts('PerseusDL/canonical-greekLit/7d430e754771db61a4ae6dc3e79965bf937623e9'),
    'perseus-latin': lambda: cts('PerseusDL/canonical-latinLit/b90cd90b1721c76bbf692540a9d006a2373c1e8a'),
    'first1k': lambda: cts('OpenGreekAndLatin/First1KGreek/7d1ceb0a8849a07f79705836bd573917432bd173'),
    'glaux': glaux,
    'diorisis': diorisis,
    'patrologia-graeca': patrologia_graeca,
    'csel': lambda: cts('OpenGreekAndLatin/csel-dev/2813e3a52b4206df0324299e5110e5bd0d95cee4'),
    'patrologia-latina': lambda: cts(
        'OpenGreekAndLatin/patrologia_latina-dev/8c651f859f821f0868755596f1a513946ca25350', taken='csel-dev'),
    'migne-latin': lambda: migne('migne_works', 'migne-latin.augustinus-'),
    'migne-fathers': lambda: migne('migne_fathers', 'migne-fathers.'),
    'migne-carolingian': lambda: migne('migne_carolingian', 'migne-carolingian.'),
    'migne-popes': lambda: migne('migne_popes', 'migne-popes.'),
    'migne-councils': lambda: migne('migne_councils', 'migne-councils.'),
    'patrologia-latina-migne': patrologia_latina_migne,
    'patrologia-graeca-migne': patrologia_graeca_migne,
    'patrologia-graeca-works': patrologia_graeca_works,
    'medieval-ocr': medieval_ocr,
    'medieval-tei': lambda: medieval_priority('medieval-tei'),
    'medieval-tei-research': lambda: medieval_priority('medieval-tei-research'),
    **({'lta-annotated': lta_annotated} if os.path.exists(HERE + '/tool/medieval_lta_expansion_published.json') else {}),

    **({'author-expansion': author_expansion} if os.path.exists(HERE+'/tool/author_expansion_published.json') else {}),
    **({'ref-transcriptions': ref_transcriptions} if os.path.exists(HERE+'/tool/ref_transcriptions_published.json') else {}),
    **({'scholarly-etexts': scholarly_etexts} if os.path.exists(HERE+'/tool/scholarly_etext_published.json') else {}),
    **({'zwingli-oll': zwingli_oll} if os.path.exists(HERE+'/tool/zwingli_oll_published.json') else {}),
    'reichenau-ground-truth': reichenau_ground_truth,
    'historical-arabic-judaica': historical_arabic_judaica,
    'openmgh': lambda: medieval_etexts('openmgh'),
    'salamanca': lambda: medieval_etexts('salamanca'),
    'vetera-novis': vetera_novis_safe,
    'vetera-novis-sa': vetera_novis_sa,
    'idealism-edition': idealism_edition,
    'german-thought': german_thought,
    'french-thought': french_thought,
    'italian-thought': italian_thought,
    'spanish-thought': spanish_thought,
    'byzantine-nt': byztxt,
    'ben-yehuda': ben_yehuda,
    'ben-yehuda-pointed': ben_yehuda_pointed,
    'ben-yehuda-classics': ben_yehuda_classics,
    'greek-nt-editions': greek_nt_editions,
    'tosefta': lambda: sefaria_hebrew('tosefta'),
    'sefaria-classics': lambda: sefaria_hebrew('sefaria-classics'),
    'sefaria-vocalized': sefaria_vocalized,
    'midrash': lambda: sefaria_hebrew('midrash'),
    'minor-tractates': lambda: sefaria_hebrew('minor-tractates'),
    'targums': lambda: sefaria_files('targums'),
    'bible-commentaries': lambda: sefaria_files('bible-commentaries'),
    'sefaria-pointed': lambda: sefaria_files('sefaria-pointed'),
    'talmud-commentaries': lambda: sefaria_files('talmud-commentaries', 'sefaria_talmud_works'),
    'talmud-novellae': lambda: sefaria_files('talmud-novellae', 'sefaria_talmud_works'),
    'talmud-acharonim': lambda: sefaria_files('talmud-acharonim', 'sefaria_acharonim_works'),
    'mishneh-torah-commentaries': on_maimonides,
    'mishneh-torah': lambda: sefaria_files('mishneh-torah', 'sefaria_talmud_works'),
    **{collection: lambda collection=collection: sefaria_files(collection, 'sefaria_library_works') for collection in (
        'hebrew-law', 'hebrew-responsa', 'hebrew-thought', 'hebrew-mysticism', 'mishnah-commentaries')},
    'yerushalmi-commentaries': lambda: sefaria_files('yerushalmi-commentaries', 'sefaria_yerushalmi_works'),
    'hebrew-wikisource': hebrew_wikisource,
    'arabic-wikisource': arabic_wikisource,
    'persian-wikisource': persian_wikisource,
    'latin-wikisource': latin_wikisource,
    'greek-wikisource': greek_wikisource,
    'hadith': hadith,
    'editions': editions,
    'dfhg': dfhg,
    'lacus-curtius': lacus,
    'latin-library': latin_library,
    'papyri': papyri,
    'persian': persian,
    'ganjoor': ganjoor,
    'persian-translations': lambda: wikisource_translations('persian_translations_works.json'),
    'church-fathers': church_fathers,
    'early-writings': early_writings,
    'early-english-books': lambda: wikisource_translations('early_english_works.json'),
    'wikisource-translations': wikisource_translations,
    'wikisource-french': lambda: wikisource_translations('wikisource_french_works.json', 'fr'),
    'wikisource-german': lambda: wikisource_translations('wikisource_german_works.json', 'de'),
    'german-fathers': german_fathers,
    'german-fathers-scans': german_scans,
    'isicily': isicily,
    'edcs': edcs,
    'syriac': syriac,
    'coptic': coptic,
    'sefaria': sefaria,
    'bonaventure': bonaventure,
    'wroot-bonaventure': wroot_bonaventure,
    'public-domain': public_domain,
    'scta': scta,
}


def write(name, rows):
    """Splits the rows of a collection into files of a size that Git shows."""
    stem = name.replace('-', '_')
    for old in glob.glob(f'{OUT}{stem}*.g.dart'):
        # Not those of a collection whose name only begins the same.
        if re.fullmatch(rf'{stem}(_\d)?\.g\.dart', os.path.basename(old)):
            os.remove(old)
    files, size = [[]], 0
    for r in rows:
        line = '\t'.join(r).rstrip('\t')
        assert "'''" not in line and '\r' not in line, line
        size += len(line.encode()) + 1
        if size > MOST:
            files.append([])
            size = 0
        files[-1].append(line)
    for i, lines in enumerate(files):
        part = '' if len(files) == 1 else f'_{i + 1}'
        with open(f'{OUT}{name.replace("-", "_")}{part}.g.dart', 'w', encoding='utf-8') as f:
            f.write("// Made by tool/generate_works.py. Do not change by hand.\n\nconst rows = r'''\n")
            f.write('\n'.join(lines) + "\n''';\n")


# Collections whose rows another tool writes (tool/publish_speculative_wave3a.py and 3b); works.dart has them too.
ELSEWHERE = ('speculative-philosophy-a', 'speculative-philosophy-b')


def write_library():
    parts = collections.defaultdict(list)
    for name in [*COLLECTIONS, *ELSEWHERE]:
        stem = name.replace('-', '_')
        for f in sorted(glob.glob(f'{OUT}{stem}*.g.dart')):
            if re.fullmatch(rf'{stem}(_\d)?\.g\.dart', os.path.basename(f)):
                parts[name].append(os.path.basename(f))
    alias = lambda f: f[:-7]
    with open(OUT + 'works.dart', 'w') as f:
        f.write('// Made by tool/generate_works.py. Do not change by hand.\n\n')
        for file in sorted(p for ps in parts.values() for p in ps):
            f.write(f"import '{file}' deferred as {alias(file)};\n")
        for name in ('mtp-classics-a', 'mtp-sanskrit-a', 'mtp-sanskrit-b'):
            flag = ''.join(word.title() for word in name.split('-'))
            f.write(f"\nconst has{flag} = {str(bool(parts.get(name))).lower()};\n")
        f.write(f"\nconst hasLtaExpansion = {str(bool(parts.get('lta-annotated'))).lower()};\n")

        f.write(f"\nconst hasAuthorExpansion = {str(bool(parts.get('author-expansion'))).lower()};\n")
        f.write(f"\nconst hasVnIndependentReplacements = {str(bool(parts.get('vn-independent-replacements'))).lower()};\n")
        f.write(f"\nconst hasSpiritualTexts = {str(bool(parts.get('spiritual-texts'))).lower()};\n")
        f.write(f"\nconst hasVnSpanishWikisource = {str(bool(parts.get('vn-spanish-wikisource'))).lower()};\n")

        f.write(f"\nconst hasRefTranscriptions = {str(bool(parts.get('ref-transcriptions'))).lower()};\n")
        f.write(f"\nconst hasScholarlyEtexts = {str(bool(parts.get('scholarly-etexts'))).lower()};\n")
        f.write(f"\nconst hasZwingliOll = {str(bool(parts.get('zwingli-oll'))).lower()};\n")
        f.write(
            '\nString _joinRows(List<String> parts) {\n'
            '  final out = StringBuffer();\n'
            '  for (final part in parts) {\n'
            '    out.write(part);\n'
            '  }\n'
            '  return out.toString();\n'
            '}\n'
            '\n/// The index of a collection, a work on each line, loaded on demand.\n'
            'Future<String> rowsOf(String collection) async {\n'
            '  switch (collection) {\n'
        )
        for name, files in parts.items():
            f.write(f"    case '{name}':\n")
            for p in files:
                f.write(f'      await {alias(p)}.loadLibrary();\n')
            if len(files) == 1:
                f.write(f'      return {alias(files[0])}.rows;\n')
            else:
                # Avoid compile-time '+' constant-folding across deferred libraries.
                joined = ', '.join(alias(p) + '.rows' for p in files)
                f.write(f'      return _joinRows([{joined}]);\n')
        f.write("    default:\n      return '';\n  }\n}\n")


def main():
    os.makedirs(OUT, exist_ok=True)
    empty = set()
    if os.path.exists(HERE + '/tool/works_without_text.txt'):
        empty = {l.split()[0] for l in read(HERE + '/tool/works_without_text.txt').splitlines() if l and l[0] != '#'}
    seen = {}
    for name in sys.argv[2:] or COLLECTIONS:
        rows = []
        for r in COLLECTIONS[name]():
            if r[0] in empty:
                continue
            if seen.get(r[0]) == name:
                n = sum(1 for o in rows if re.sub(r'-\d+$', '', o[0]) == r[0]) + 1
                r[0] += f'-{n}'
            if r[0] in seen:
                sys.exit(f'{r[0]} is in {seen[r[0]]} and in {name}')
            if not re.fullmatch(r'[a-z0-9][a-z0-9._-]*', r[0]):
                sys.exit(f'{r[0]} cannot be the id of a text')
            if not r[4]:
                r[4] = r[0]
            seen[r[0]] = name
            rows.append(r)
        write(name, rows)
        print(f'{name}: {len(rows)} works, {sum(int(r[2]) for r in rows) / 1000:.0f} MB')
    write_library()


if __name__ == '__main__':
    main()
