"""Read only. Reconcile bibliographic leads with reader and HF indices. No text imports."""
import argparse
from collections import Counter, defaultdict
from dataclasses import dataclass
from hashlib import sha256
from html import unescape
import json
from pathlib import Path
import re
import unicodedata

BASE = "https://moderntranslationproject.com/"
SECTION = re.compile(r'<details class="fold src-au"><summary>(.*?) <span class="n">\((\d+)\)</span></summary><ul>(.*?)</ul></details>', re.S)
ITEM = re.compile(r'<li><b><a href="([^"]*)">([^<]*)</a></b><a href="([^"]*)">([^<]*)</a> \(([^<]*)\)<br><span>(.*?)</span></li>', re.S)
CTS = re.compile(r'github\.com/(?:PerseusDL|OpenGreekAndLatin)/[^"]*?/data/((?:tlg|phi)\d+)/((?:tlg|phi)\d+)/(?:([\w.-]+)\.xml)?')
ALIASES = {'definitiones':'definitions', 'cicero marcus tullius':'cicero',
           'lucian of samosata':'lucian', 'caesar':'julius caesar',
           'plautus titus maccius':'plautus', 'tacitus cornelius':'tacitus',
           'apollonius rhodius':'apollonius of rhodes', 'appianus of alexandria':'appian',
           'ad se ipsum':'meditations', 'thoughts of marcus aurelius meditations':'meditations',
           'yogasutra with bhasya':'yoga sutras'}


def norm(s):
    s = ''.join(c for c in unicodedata.normalize("NFKD", s.lower()) if not unicodedata.combining(c))
    s = ' '.join(re.findall('[a-z0-9]+', s)).removeprefix('the ')
    return ALIASES.get(s, s)


@dataclass(frozen=True)
class Lead:
    author: str
    title: str
    slug: str
    person: str
    date: str
    urls: tuple

    @property
    def work(self):
        return self.slug.rsplit('/', 1)[0]

    @property
    def kind(self):
        return self.slug.split('/')[-1]

    @property
    def language(self):
        return {'greek':'grc', 'latin':'la', 'sanskrit':'sa'}.get(self.kind, 'en')

    @property
    def held(self):
        return self.kind == 'modern' or 'modern translation project' in norm(self.person)

    @property
    def ids(self):
        return [(a+'.'+b, ed) for url in self.urls for a,b,ed in CTS.findall(url)]


def parse(s):
    total = int(re.search(r'Where each of the ([\d,]+) texts', s)[1].replace(',', ''))
    rows = []
    for author, count, block in SECTION.findall(s):
        items = ITEM.findall(block)
        if len(items) != int(count) or len(items) != block.count('<li>'):
            raise ValueError('incomplete section ' + author)
        for work,title,url,person,date,links in items:
            if not (url.startswith(work) and re.fullmatch(r'\.\./[\w-]+/[\w-]+/[\w-]+/', url)):
                raise ValueError('unrecognised edition path ' + url)
            refs = tuple(map(unescape, re.findall(r'href="(https?://[^"]+)"', links)))
            rows.append(Lead(unescape(author),unescape(title),url[3:-1],unescape(person),date,refs))
    if len(rows) != total or len({x.slug for x in rows}) != total:
        raise ValueError('incomplete or duplicate edition list')
    return rows


@dataclass(frozen=True)
class Record:
    index: str
    id: str
    lang: str
    author: str
    title: str
    edition: str
    licence: str = ''
    quality: str = ''


def inventory(reader, data):
    for path in sorted(reader.glob('*.g.dart')):
        for line in path.read_text().split('\n'):
            if '\t' not in line:
                continue
            key, lang, n, author, title, *tail = line.split('\t')
            if not n.isdigit():
                raise ValueError(path)
            yield Record('reader',key,lang,author,title,tail[0] if tail else '')
    for name in ['translations','variants']:
        for row in map(json.loads,(data/(name+'.jsonl')).read_text().splitlines()):
            edition = ' '.join(row.get(k) or '' for k in ('translator','edition'))
            if not edition.strip() and row.get('source','').startswith('sarit-'):
                edition = row.get('credit','')
            yield Record(name,row['id'],row['language'],row['author'],row['work'],
                         edition,row.get('licence',''),row.get('quality',''))


def byline(x):
    first, _, rev = x.person.partition(', revised by ')
    return dict(editor_or_author=first if x.language!='en' else None,
                translator=first if x.language=='en' else None, reviser=rev or None)


def evaluate(leads, records):
    titles, cts, related = defaultdict(set), defaultdict(set), defaultdict(set)
    for r in records:
        titles[norm(r.author),norm(r.title)].add(r)
        if re.match(r'^(?:phi|tlg)\d+\.(?:phi|tlg)\d+\.',r.id):
            cts[r.id.rsplit('.',1)[0]].add(r)
    for x in leads:
        # A modern work's citation can point to a single chapter of a collection.
        if not x.held and x.work!='plutarch/lives':
            for work, _ in x.ids:
                related[x.work].update(cts[work])
    for x in leads:
        direct = {ed for work, ed in x.ids if ed}
        candidates = set(titles[norm(x.author),norm(x.title)])
        for r in related[x.work]:
            candidates.update(titles[norm(r.author),norm(r.title)])
            candidates.add(r)
        same = {r for r in candidates if r.lang == x.language}
        exact = {r for r in same if r.id in direct}
        role = byline(x)
        names = [norm(re.sub(r'\([^)]*\)', '', v)).split() for v in role.values() if v]
        names = [w[-1] for w in names if w and len(w[-1]) >= 3]
        if x.work == 'patanjali/yoga-sutras' and names == ['agashe']:
            names = ['agase']  # Āgāśe, as transliterated by SARIT
        credit = {r for r in same if names and all(n in norm(r.edition).split() for n in names)}
        year = {r for r in credit if x.date.isdigit() and x.date in norm(r.edition).split()}
        if x.held:
            status, matches = 'held',set()
        elif direct and direct == {r.id for r in exact}:
            status, matches = 'identifier',exact
        elif direct:
            status, matches = 'identifier_review',exact
        elif year:
            status, matches = 'credit_year_candidate',year
        elif credit:
            status, matches = 'credit_candidate',credit
        elif same:
            status, matches = 'other_witness',set()
        else:
            status, matches = 'unresolved',set()
        yield x, status, matches, same


def report(leads, records, hashes, focus):
    status = Counter()
    types = Counter()
    indices = Counter()
    distinct = set()
    by_author = defaultdict(Counter)
    held, review, examples = [], [], []
    for x, state, matches, same in evaluate(leads, records):
        status[state] += 1
        types['protected' if x.held else x.language] += 1
        by_author[x.work.split('/')[0]][state] += 1
        distinct.update((r.id,r.lang) for r in matches)
        indices.update({r.index for r in matches})
        if x.held:
            held.append(BASE+x.slug+'/')
        if state=='identifier_review':
            missing = {ed for _,ed in x.ids if ed}-{r.id for r in matches}
            alternatives = {r.id for r in same if r.id.split('.')[:2] in [ed.split('.')[:2] for ed in missing]}
            review.append(dict(link=BASE+x.slug+'/',missing=sorted(missing),compare=sorted(alternatives)))
        if x.slug in focus:
            examples.append(dict(link=BASE+x.slug+'/',language=x.language,date=x.date,
                                 source_licence=None,territory=None,volume=None,**byline(x),status=state,
                                 independent_lead=x.urls[0] if x.urls and not x.held else None,
                                 matches=[dict(index=r.index,id=r.id,licence=r.licence or None,
                                               quality=r.quality or None) for r in sorted(matches,key=lambda r:(r.index,r.id,r.edition))],
                                 other_ids=[] if x.held else sorted({r.id for r in same-matches})))
    if len(examples)!=len(focus):
        raise ValueError('focus list changed')
    return dict(inputs=hashes, records=Counter(r.index for r in records),
                distinct_matched_id_language_pairs=len(distinct),
                works=len({x.work for x in leads}),sections=len(by_author),editions=len(leads),
                kind=types,outcomes=status,matching_index_nonexclusive=indices,
                aggregate_by_section=dict(sorted(by_author.items())),
                protected_links_only=sorted(held), identifier_review=review, sample=examples)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('inputs',type=Path,help='directory with sources.html, translations.jsonl and variants.jsonl')
    parser.add_argument('--edition', help='show one edition by author/work/edition slug')
    parser.add_argument('--reader',type=Path,default=Path('packages/folio_import/lib/src/works'))
    args = parser.parse_args()
    files = sorted(args.reader.glob('*.g.dart'))
    if not {'perseus_greek.g.dart','perseus_latin.g.dart','plato.g.dart','early_english_books.g.dart'} <= {p.name for p in files}:
        raise ValueError('missing reader indexes')
    digest = lambda p: sha256(p.read_bytes()).hexdigest()
    hashes = {k:digest(args.inputs/k) for k in ['sources.html','translations.jsonl','variants.jsonl']}
    hashes['reader_sha256'] = sha256(''.join(f'{p.name} {digest(p)}\n' for p in files).encode()).hexdigest()
    hashes['reader_files'] = len(files)
    leads = parse((args.inputs/'sources.html').read_text())
    records = list(inventory(args.reader,args.inputs))
    focus = {'lysias/funeral-oration/lamb','lysias/funeral-oration/greek',
             'lysias/funeral-oration/gillies','herodotus/histories/godley',
             'herodotus/histories/macaulay','plato/eryxias/burges','plato/eryxias/greek',
             'plato/euthyphro/jowett','plato/euthyphro/fowler','patanjali/yoga-sutras/sanskrit',
             'upanishads/isha/max-muller','marcus-aurelius/meditations/long'}
    result = report(leads, records, hashes, {args.edition} if args.edition else focus)
    print(json.dumps(result['sample'][0] if args.edition else result, indent=2, sort_keys=True, ensure_ascii=False))


if __name__ == '__main__':
    main()
