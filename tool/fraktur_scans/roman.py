"""Books in roman type: MODEL=deu reads their words and italics well, but takes many full stops for commas and quotation marks in many ways.

roman.py VOLUME FIRST [THIRD]: corrects the marks of ocr/VOLUME in place. FIRST is the folder of an earlier reading with frak2021, which sees the full stops.
The reading as it was is kept in FIRST/VOLUME. THIRD, a reading with another model, outvotes it where it has the same stop as FIRST."""

import collections, difflib, glob, gzip, html, json, os, re, subprocess, sys

from hocr import WORK, WORD, parse

os.chdir(WORK)


def marks(w, closes=False):
    """`Gottes?).‘”` -> `Gottes.“`: the mark of a note is left out, and all closing quotation marks become one."""
    w = w.replace('{', '(').replace('}', ')')
    w = re.sub(r"(?<=[a-z])'(?=[a-z])", '’', w)
    if re.fullmatch(r"\W{0,2}ı\W{1,2}", w):
        return '1)'
    w = re.sub(r'^[.,_:;]+(?=\w)', '', w)
    w = re.sub(r':(?=[;,.]$)', '', w)
    w = re.sub(r'(?<=\w)ö6ö?|(?<=\w)6ö', 'ö', w)
    # stains, and marks of notes that look like signs
    w = re.sub(r"[®©&£#@\\+�»«]+", '', w)
    w = re.sub(r"^[‚'‘’]+(?=[„\w])", '', w)
    w = re.sub(r'(?<!\w)(\w)[.,]{2,}$', r'\1.', w)
    # one full stop with a speck beside it, or a row of them
    w = re.sub(r'(?<!\w)[.,]*[.,]{2}[.,]*(?=[\w“”]|$)|(?<=\w)[.,]*[.,]{2}[.,]*', lambda m: '...' if m[0].count('.') != 1 else '.', w)
    if not re.search(r'[\w.—–-]', w):
        return re.sub(r"[^„“(),.;:!?\[\]]", '', w)
    m = re.fullmatch(r"(.*[A-Za-zÄÖÜäöüß])([^A-Za-zÄÖÜäöüß]+)", w)
    w = re.sub(r'>$', '', w)
    if closes and m and ')' in m[2]:
        a, b = re.sub(r'\).*', ')', w), w[w.index(')') + 1 :]
        return a + re.sub(r"[‘’”\"“'°�*]+", '“', b)
    if not m or not re.search(r"[‘’”\"“'*°)�]", m[2]):
        return w
    a, b = m.groups()
    if '(' not in a:
        b = re.sub(r"[!?°*'’‘\"”“�]{0,2}\)", lambda x: x[0][0] if len(x[0]) == 3 and x[0][0] in '!?' else '', b, count=1)
    b = re.sub(r'^[?!°*]+(?=\.)', '', b)
    q = re.sub(r"[‘’”\"“'°�*]+", '“', b)
    q = re.sub('“+', '“', q)
    return a + re.sub(r'“([.,])(?=“)', r'\1', q)


def bracketed(W):
    """The words that close a bracket."""
    out = [False] * len(W)
    start = None
    for i, w in enumerate(W):
        if '(' in w:
            start = i
        if start is not None and ')' in w[w.rfind('(') + 1 if i == start else 0 :]:
            # `(wer?)` or a note within the brackets: then another one follows
            if re.search(r'[!?°*]\)', w) and any(')' in x for x in W[i + 1 : i + 25]) and not any('(' in x for x in W[i + 1 : i + 25]):
                continue
            out[i] = True
            start = None
        elif start is not None and i - start > 60:
            start = None
    return out


def commas(words, first):
    """Full stops that the first reading has at the same place, or before a word that is only written with a capital letter after a full stop."""
    grid = collections.defaultdict(list)
    for x0, y0, x1, y1, t in first:
        grid[(y0 + y1) // 80].append((x0, y0, x1, y1, t))
    small = {t.strip('„“.,;:!?') for *_, t in words if t[:1].islower()}
    out = []
    for i, (x0, y0, x1, y1, t) in enumerate(words):
        if re.search(r',“?$', t):
            nxt = next((w[4] for w in words[i + 1 : i + 3] if not re.fullmatch(r'\(\d+\)', w[4])), '').lstrip('„(—')
            y = (y0 + y1) / 2
            near = [f for k in (-1, 0, 1) for f in grid[(y0 + y1) // 80 + k] if f[1] < y < f[3] and min(x1, f[2]) - max(x0, f[0]) > 0.5 * (x1 - x0)]
            stop = any(re.search(r'\.\W{0,3}$', f[4]) for f in near)
            last = not nxt or i + 1 < len(words) and words[i + 1][0] < x0 and re.match(r'[\W\d]', nxt)  # of a stanza, before a number
            if (
                nxt[:1].isupper()
                and (stop or nxt.lower() in small or nxt in STARTS)
                or (last or nxt == '—')
                and stop
                or re.fullmatch(r'\d{1,2}\.', nxt)
                and words[i + 1][1] > y1
            ):
                t = re.sub(r',(“?)$', r'.\1', t)
        out.append(t)
    return out


STARTS = set(
    'Der Die Das Denn Wenn Wer Und Aber Er Sie Es Wir Ihr Ich So Doch Also Darum Deshalb Wie Was Warum Nicht Nun Hier Da Dann Auch Ein Eine Zu Durch Dieser Diese Dieses Dies Dein Deine Mein Meine Sein Seine Unser Unsere In Im An Am Auf Bei Von Vom Mit Als Daß Um Aus Nach Vor Über Unter Weil Wo Wohin Woher Welche Jeder Jene Jener Jenes'.split()
)


def letters(words, first, known, sure):
    """Words that no dictionary knows, where the first reading has a similar one that is known: `iremde` is `fremde`."""
    grid = collections.defaultdict(list)
    for x0, y0, x1, y1, t in first:
        grid[(y0 + y1) // 80].append((x0, y0, x1, y1, t.replace('ſ', 's')))
    out = []
    before = ''
    for x0, y0, x1, y1, t in words:
        rest, before = before.endswith('-'), t  # of a word that begins on the line above
        m = re.fullmatch(r'(\W*)([^\W\d_]{3,})(\W*)', t)
        if m and not rest and not known(m[2]) and '-' not in m[3]:
            y = (y0 + y1) / 2
            for f in (f for k in (-1, 0, 1) for f in grid[(y0 + y1) // 80 + k]):
                n = re.fullmatch(r'\W*([A-Za-zÄÖÜäöüß]{3,})\W*', f[4])
                if n and f[1] < y < f[3] and min(x1, f[2]) - max(x0, f[0]) > 0.8 * (x1 - x0) and not m[2].startswith(n[1]) and sure(n[1]):
                    if difflib.SequenceMatcher(None, n[1], m[2]).ratio() > 0.6:
                        CHANGED[m[2], n[1]] += 1
                        t = m[1] + n[1] + m[3]
        out.append((x0, y0, x1, y1, t))
    return divided(out, grid, known, sure)


def divided(words, grid, known, sure):
    """The same for a word that is divided between two lines."""
    out = list(words)
    for i, (a, b) in enumerate(zip(words, words[1:])):
        m, n = re.fullmatch(r'(\W*)(\w{2,})[-=]+', a[4]), re.fullmatch(r'(\W*)(\w+)(\W*)', b[4])
        if not m or not n or b[0] > a[0] or known(m[2] + n[2]) or known((m[2] + n[2]).lower()):
            continue
        two = []
        for x0, y0, x1, y1, _ in (a, b):
            y = (y0 + y1) / 2
            two.append(
                [f[4] for k in (-1, 0, 1) for f in grid[(y0 + y1) // 80 + k] if f[1] < y < f[3] and min(x1, f[2]) - max(x0, f[0]) > 0.7 * (x1 - x0)]
            )
        for f in two[0]:
            for g in two[1]:
                p, q = re.fullmatch(r'\W*([A-Za-zÄÖÜäöüß]{2,})[-=⸗¬]+', f), re.fullmatch(r'\W*([A-Za-zÄÖÜäöüß]+)\W*', g)
                if (
                    p
                    and q
                    and sure(p[1] + q[1])
                    and p[1] + q[1] != m[2] + n[2]
                    and difflib.SequenceMatcher(None, p[1] + q[1], m[2] + n[2]).ratio() > 0.6
                ):
                    CHANGED[f'{m[2]}-{n[2]}', f'{p[1]}-{q[1]}'] += 1
                    out[i] = (*a[:4], m[1] + p[1] + '-')
                    out[i + 1] = (*b[:4], n[1] + q[1] + n[3])
    return out


def specks(words, first):
    """Marks that are only stains: a full stop, colon or quotation mark before a small letter, where the first reading has the bare word."""
    grid = collections.defaultdict(list)
    for x0, y0, x1, y1, t in first:
        grid[(y0 + y1) // 80].append((x0, y0, x1, y1, t.replace('ſ', 's')))
    out, opened = [], []
    for i, (x0, y0, x1, y1, t) in enumerate(words):
        t = re.sub(r'^(\W?\w{2,})[.:’](?=[a-zäöü]{2,})', r'\1 ', t)
        nxt = next((w[4] for w in words[i + 1 :] if w[4]), '')
        y = (y0 + y1) / 2
        near = [f for k in (-1, 0, 1) for f in grid[(y0 + y1) // 80 + k] if f[1] < y < f[3] and min(x1, f[2]) - max(x0, f[0]) > 0.6 * (x1 - x0)]
        if re.match(r'1[äa][a-zß]{2,}', t):
            t = 'l' + t[1:]
        # a small f of a worn type read as a capital
        if near and re.match(r'F[a-zäöüß]', t) and re.match('f' + t[1], near[0][4]) and i and re.search(r'[\w,;)-]$', words[i - 1][4]):
            SPECKS['F'] += 1
            t = 'f' + t[1:]
        m = re.fullmatch(r"(„?)(\w*[a-zäöüß])([.:;“,]+)", t)
        ends = i + 1 < len(words) and words[i + 1][0] < x0  # of a line: there the first reading misses marks more often
        if (
            m
            and near
            and m[3] == ':'
            and not ends
            and re.search(r'\w$', near[0][4])
            or re.fullmatch(r'\w{3,}-[a-zäöü]{2,}', t)
            and near
            and not any('-' in f[4] for f in near)
        ):
            SPECKS[':-'] += 1
            t = t.rstrip(':').replace('-', ' ')
            m = None
        n = re.fullmatch(r'([^„]*[.,!?;])“', t)
        if n and near and not (opened and i - opened[-1] < 300) and not re.search(r"[“”\"‘’'*]", near[0][4]):
            SPECKS['.“'] += 1
            t = n[1]
        if m and near and nxt[:1].islower():
            bare = re.search(r'\w$', near[0][4])
            quote = re.search(r"[“”\"'‘’*]", near[0][4])
            if m[3] == '“' and not quote or (m[3] == '.' or m[3] == ':' and not ends or m[3] == ';' and m[2].lower() in SMALL) and bare:
                SPECKS[m[3]] += 1
                t = m[1] + m[2]
        m = re.fullmatch(r"„(\w.*)", t)
        if m and near and re.match(r'\w', near[0][4]) and near[0][0] > x0 + 8 and i and not re.search(r'[.:,?!“—)]$', words[i - 1][4]):
            SPECKS['„'] += 1
            t = m[1]
        t = re.sub(r'^(\w+-)_+$', r'\1', t)
        # a quotation mark before the mark of a note: `Schöpfung!‘?)`, `Sohn“);`
        if opened and '„' not in t and i - opened[-1] < 300:
            for x in (t, near[0][4] if near else ''):
                q = re.fullmatch(
                    r'[(\[]?(\w[\w’-]*?)([.!?,]?)[”"‘’““][^\w\s]*[\w½]{0,2}[^\w\s]*?[)\]]([.,;:]?)|[(\[]?(\w[\w’-]*)([.!?]?)[”“](\W?)', x
                )
                if q and '“' not in t[:-1]:
                    SPECKS['“ closing'] += t != x
                    w = re.match(r'[(\[]?\w[\w’-]*', t)
                    if w:
                        stop = q[2] or q[5] or ''.join(re.findall(r'[.!?,]$', t))
                        t = w[0] + stop + '“' + ('' if stop else q[3] or q[6] or '')
                    break
        t = re.sub(r'(?<=[a-zß])=$', '-', t)
        t = re.sub(r'(?<=[a-zß]{2})(?:[.;:]|;,|[‘’]+)(?=[A-ZÄÖÜa-zäöü][a-zäöüß]{2})', ' ', t)
        t = re.sub(r'(?<=[a-zß])[;:](?=[,.]$)', '', t)
        # the mark of a note read as a figure or a question mark: `kommt!“3`, `belehrt?2.`, `Bockes?,`
        t = re.sub(r'(?<=[a-zß][!?.,“])[“2-9]?\d(?=[.,;:]?$)|(?<=[a-zß])\?\d?(?=[.,;]$)|(?<=\w[.!?]“)[2-9]$', '', t)
        t = re.sub(r'(?<=[a-zß]):(?=\.$)', '', t)
        before = next((w[4] for w in reversed(out) if w[4]), '')
        opened += [i] * max(0, t.count('„') - t.count('“'))
        if re.search(r'“\W*$', t) and '„' not in t:
            if opened:
                opened.pop()
            elif len(t) > 1 and t.endswith('“') and near and not re.search(r"[“”\"‘’'*]", near[0][4]):
                SPECKS['“ closing nothing'] += 1
                t = t[:-1]
        if re.fullmatch(r'\w{2,}\.', t) and near and re.search(r'\w$', near[0][4]) and t[:-1].lower() in SMALL:
            SPECKS['. after a small word'] += 1
            t = t[:-1]
        if (
            re.fullmatch(r'\W*[^\W\d]+\W?[.!?;,“][;:.]', t)
            and not t.endswith('...')
            and not re.search(r'[.!?;,“][;:.]$', near[0][4] if near else '..')
        ):
            SPECKS['second mark'] += 1
            t = t[:-1]
        if re.fullmatch(r'[.,:;“„]', t) and (nxt[:1].islower() and not near or re.search(r'[.,:;!?“]$', before)):
            SPECKS['alone ' + t] += 1
            t = ''
        out.append((x0, y0, x1, y1, t))
    return out


SPECKS = collections.Counter()
SMALL = set(
    'der die das den dem des ein eine einen einem einer eines sein seine seinen seinem seiner seines ihr ihre ihren ihrem ihrer ihres mein meine meinen meinem meiner dein deine deinen deinem deiner unser unsere unserer unserem unseren euer eure und oder mit von zu zum zur im in an am auf bei aus durch für um nach vor daß als wie so nicht wenn weil denn dieser diese dieses diesem diesen jener jene jenes jenem jenen ich er sie es wir'.split()
)
CHANGED = collections.Counter()


def spaced(words, known):
    """Names printed with spaces between their letters, `M a rkion`: the first part gets the whole name, the others none."""
    out = [list(w) for w in words]
    i = 0
    while i < len(out):
        for n in (6, 5, 4, 3, 2):
            W = out[i : i + n]
            if (
                len(W) < n
                or W[-1][0] < W[0][0]
                or not W[0][4].lstrip('„(')[:1].isupper()
                or any(re.search(r'\W', w[4].lstrip('„(') if w is W[0] else '') for w in W[:-1])
            ):
                continue
            t = ''.join(w[4] for w in W)
            m = re.fullmatch(r'\W*([^\W\d_]+)\W*', t)
            alone = [re.sub(r'\W', '', w[4]) for w in W]
            if (
                m
                and '' not in alone
                and alone[0] != 'O'
                and re.fullmatch(r'\w[^\WA-ZÄÖÜ]+', m[1])
                and min(map(len, alone)) < 3
                and known(m[1])
                and not all(known(a) and len(a) > 1 for a in alone)
            ):
                CHANGED[' '.join(alone), m[1]] += 1
                W[0][4] = t
                for w in W[1:]:
                    w[4] = ''
                break
        i += 1
    return [tuple(w) for w in out]


def votes(words, first, third):
    """The stop after a word that two other readings have, in place of the one that only this reading has."""

    def beside(w, L):
        L = [x[4] for x in L if abs(x[0] - w[0]) < 14 and abs(x[1] - w[1]) < 30]
        # without the mark of a note
        return re.sub(r"[¹²³'\d]+\)?$", '', L[0]) if len(L) == 1 else ''

    end = lambda t: re.search(r'[^\w]*$', t)[0]
    out = []
    for *box, t in words:
        a, b = beside(box, first), beside(box, third)
        was = t
        own = re.search(r'(?<=[^\W\d_])[^\w]*$', t)
        if own and a and b and end(a) == end(b) != own[0] and set(end(a) + own[0]) <= set('.,;:!?') and len(end(a)) < 2:
            t = t[: own.start()] + end(a)
        # what the first reading takes for a comma is no semicolon
        if re.search(r'[a-zäöüß];$', t) and re.search(r'[a-zäöüß][,.]$', a):
            t = t[:-1] + a[-1]
        # specks before and after a word
        if re.match(r'["-]\W?\w', t) and not re.match(r'[-—–"]', a):
            t = t[1:]
        if re.search(r'\w-$', t) and re.search(r'\w$', a) and re.search(r'\w$', b):
            t = t[:-1]
        # a quotation mark that both others have, though one sees half of it, or one of them after the end of a sentence
        if re.match(r'\w', t) and a.startswith('„') and re.match(r'[.,‚„"]', b):
            t = '„' + t
        # `sagte: ‚Es`, which only this reading and the third see
        elif re.match(r'[A-ZÄÖÜ]', t) and re.match(r'[,‚][A-ZÄÖÜ]', b) and re.search(r':(\d\))?$', out[-1] if out else ''):
            t = '„' + t
        if re.search(r'[a-zäöüß]\)?[.!?]$', t) and (re.search(r'[a-zäöüß]\)?[.!?][“”"]$', a) or re.search(r'[a-zäöüß]\)?[.!?][“”"‘’]{1,2}$', b)):
            t += '“'
        # and one that neither has, within a sentence
        if re.search(r'[a-zäöüß],?“$', t) and all(re.search(r'\w,?$', x) for x in (a, b)):
            t = t[:-1]
        if t != was:
            CHANGED[was[-2:], t[-2:]] += 1
        out.append(t)
    return out


def words(s):
    W = []
    for m in WORD.finditer(s):
        W.append((int(m[1]), int(m[2]), int(m[3]), int(m[4]), html.unescape(re.sub('<[^>]+>', '', m[6])).strip()))
    return W


if __name__ == '__main__':
    vol, first, *third = sys.argv[1:]
    os.makedirs(f'{first}/{vol}', exist_ok=True)
    n = 0
    # a word is known to the dictionary, to the proofread pages of Wikisource, or as a name that the volume has often
    seen = collections.Counter()
    for f in glob.glob(f'{first}/*.hocr.gz') + glob.glob(f'ocr/{vol}/*.hocr.gz'):
        seen.update(re.findall(r'[^\W\d_]{2,}', ' '.join(w[4] for w in words(gzip.open(f, 'rt', encoding='utf8').read())).replace('ſ', 's')))
    much = json.load(open('dewords.json')) if os.path.exists('dewords.json') else {}
    wrong = set(
        subprocess.run(['hunspell', '-d', 'de_DE', '-i', 'utf-8', '-l'], input='\n'.join(seen), capture_output=True, text=True).stdout.split()
    )
    sure = lambda w: much.get(w, (0, 0))[1] > 2 or w in seen and w not in wrong
    known = lambda w: sure(w) or w[:1].isupper() and seen[w] > 15
    for f in sorted(glob.glob(f'ocr/{vol}/*.hocr.gz')):
        keep = f'{first}/{vol}/{os.path.basename(f)}'
        if not os.path.exists(keep):
            os.rename(f, keep)
        s = gzip.open(keep, 'rt', encoding='utf8').read()
        W = words(s)
        W = [(*w[:4], marks(w[4], x)) for w, x in zip(W, bracketed([w[4] for w in W]))]
        g = f'{first}/{os.path.basename(f)}'
        old = words(gzip.open(g, 'rt', encoding='utf8').read()) if os.path.exists(g) else []
        W = spaced(letters(W, old, known, sure), known)
        new = commas(specks(W, old), old)
        if third and os.path.exists(g := f'{third[0]}/{os.path.basename(f)}'):
            new = votes([(*w[:4], t) for w, t in zip(W, new)], old, words(gzip.open(g, 'rt', encoding='utf8').read()))
        n += sum(a[4] != b for a, b in zip(W, new))
        it = iter(new)
        s = WORD.sub(lambda m: m[0][: m.start(6) - m.start()] + html.escape(next(it), quote=False) + m[0][m.end(6) - m.start() :], s)
        with gzip.open(f, 'wt', encoding='utf8') as o:
            o.write(s)
        with open(f[:-8] + '.txt', 'w', encoding='utf8') as o:
            o.write('\n'.join(l['t'] for l in parse(f)[1]))
    if os.path.exists(f'pages/{vol}.json'):
        os.remove(f'pages/{vol}.json')
    print(vol, 'stains taken for marks:', dict(SPECKS))
    print(vol, n, 'commas are full stops;', ', '.join(f'{a}→{b} {n}' for (a, b), n in CHANGED.most_common()))
