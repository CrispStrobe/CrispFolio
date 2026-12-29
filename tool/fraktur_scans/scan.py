"""Clean text of a volume: paragraphs with their kind, from the hOCR of its pages."""

import re, statistics as st, sys, os

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from hocr import corrections, even, page, place, data

FIX, KNOWN, BAD, SEEN = data('fix', {}), data('known', {}), set(data('bad', [])), set(data('seen', []))
OFTEN = data('words', [{}])[0]
SMALL = set(
    'der die das den dem des ein eine einen einer eines einem und oder aber nicht zu so ist in im von vom mit auf aus an am als wie es er sie wir ihr ich du sich nur auch noch schon für vor bei bis um zum zur durch über unter nach daß wenn wird werden hat haben sind sein seine seinen seiner ihre ihren ihnen ihm ihn wer was man kann kein keine keinen dieser diese dieses denn doch ja ganz sehr da wo'.split()
)
CITE = re.compile(
    r"(?:\W|\d|[öJY½ı_]){0,7}(?:[IVJ1l]{1,3}\. ?)?(?:Vgl\. ?|Vergl\. ?|S\. ?)?(?:Matth?|Mtth|Lu[ck]|Mar[ck]|Joh|Apostelg|Apg|Röm|Rom|[KC]or|Gal|Eph|Ephes|Phil|Philipp|[KC]ol|[KC]oloss|Thess|Tim|Tit|Hebr|Petr|Jak|Jac|Jud|Offenb|Apok|Mos|Gen|Exod|Exodus|Levit|Num|Deut|Pf?s|Ps|Pf|Is|Isai|Jes|Jer|Jerem|Ezech|Dan|Os|Joel|Amos|Mich|Zach|Mal|Sprüch|Sprichw|Spr|Weish|Sir|Eccl|Ekkli|Pred|Hohel|Job|Hiob|Kön|Sam|Reg|Ebend|Ebendas|Ebd)[a-z]{0,2}[.,]? ?(?:\d|[IVXLC]+[.,]|c\.)"
)
SIGN = re.compile(
    r".{0,60}(?:Schriften|Reden|Bd|Band|Werke|[vV]äter)\b.{0,14}[\d⁰¹²³⁴-⁹]{1,3}\W*$|.{4,28}\b\w{3,6}\. ?Schriften\b.{0,14}$|[\W\d]{1,8}$"
)
NOTES = re.compile(r'\d.{0,3}[—-] ?[2-9]\W{0,2} ?(?:[IVX]+\. ?)?[A-ZÖ][a-zäöü]{0,8}[.,]')
# `286 Chrysostomus 286`, `Ueber den Gottesstaat XVII. c. 18. 475`, `28. Brief d. P. an Flavianus v. J. 449. 201`
TITLE = re.compile(
    r'\W*(\d{1,3})\W.{3,70}\W1?\1\W*$|.{5,60}\W[cC4]\. ?\d+[.,]? ?\d+[⁰¹²³⁴-⁹]?\W*$'
    r'|(?=.*(?:\b[du]\. |rief|and\. )).{15,80}\bv\W{1,2}[JIZ3]\. ?\W?\d{3}.{0,22}$'
    # `XXXVII. Damasus I. (366—384); echte Schreiben.`
    r'|.{0,14}\b\w{4,14}(?: [IVXl]+\.)? ?\(\d{3} ?\W{1,3} ?\d{2,3}\)\W{1,3}(?:un)?echte S.{0,20}$'
)
GREEK = re.compile('[\u0370-\u03ff\u1f00-\u1fff]')


def sensible(t):
    """The short last line of a paragraph, `entgegen.“)`, whose mark of a note made the program doubt all of it."""
    m = re.fullmatch(r'([a-zäöüß]{4,} )?([A-Za-zÄÖÜäöüß][a-zäöüß]{3,})[.!?¬]\W*Y?', norm(t))
    return bool(m) and m[2] in KNOWN and (not m[1] or m[1].strip() in KNOWN)


def trim(L, size):
    W, H = size
    L = [l for l in L if len(re.findall(r'\w', l['t'])) > 1 and (l['conf'] > 25 or sensible(l['t'])) and l['bot'] > H * 0.02 and l['top'] < H * 0.985]
    # a stroke or a stain read as a line of tiny letters
    w = st.median([l['w'] for l in L if len(l['t']) > 20] or [0])
    L = [
        l for l in L if l['w'] > 0.4 * w or re.search('[a-zäöüſ]{4}', l['t']) or re.fullmatch(r'(?:[A-Za-zÄÖÜäöüſß]?[a-zäöüſß]+\W{0,3}){1,3}', l['t'])
    ]
    L.sort(key=lambda l: l['top'])
    out = []
    for l in L:
        # two halves of one printed line
        if out and abs(out[-1]['top'] - l['top']) < 22 and (l['left'] > out[-1]['right'] - 10 or l['right'] < out[-1]['left'] + 10):
            a, b = (out[-1], l) if out[-1]['left'] < l['left'] else (l, out[-1])
            out[-1] = dict(a, t=a['t'] + ' ' + b['t'], right=b['right'], top=min(a['top'], b['top']))
            continue
        out.append(l)
    return out


def split(L, size, norms=None, sect=False):
    """(head line, body, notes); `sect`: the text itself has numbers like those of notes, 2) 3)."""
    h, b, n = _split(L, size, norms, sect)
    if norms and (i := run_on(b, size, norms)):
        b, n = b[:i], b[i:] + n
    if b and SIGN.match(norm(b[-1]['t'])) and b[-1]['top'] > 0.8 * size[1]:
        b = b[:-1]
    # `1) Baller. I. p. 859`, `2) Coustant p. 1019`: where the original is printed
    if i := next(
        (
            i
            for i, l in enumerate(b)
            if i and re.match(r'\W{0,3}\w{0,2}\W{0,4}(?:Baller|Coust(?:ant)?|Mansi|Thiel|Cacciari|Hinschius)\b[^a-z]{1,8}(?:p|S)\. ?\d', norm(l['t']))
        ),
        0,
    ):
        return h, b[:i], b[i:] + n
    # a line of places far below the text
    for i in range(max(1, len(b) - 3), len(b)):
        if b[i]['top'] - b[i - 1]['top'] > 2.2 * (norms[1] if norms else 69) and CITE.match(norm(b[i]['t'])):
            return h, b[:i], b[i:] + n
    # the first line of the notes, `Kol. 1, 12. — 2) Is. 9, 2. — 3) Is. 55, 15.`, when only the second begins with a mark, `4) Röm. 4, 20.`
    if n and len(b) > 6:
        for i in range(len(b) - 2, len(b)):
            t = norm(b[i]['t'])
            far = b[i]['top'] - b[i - 1]['top'] > 1.5 * (norms[1] if norms else 69)
            if (NOTES.search(t) or far and CITE.match(t) and re.match(r'\W?[½JY*\dı]', t)) and (
                i == len(b) - 1 or not re.search(r'[a-zäöüß]{4}', b[i + 1]['t'])
            ):
                return h, b[:i], b[i:] + n
    if not n and len(b) > 6:
        for i in range(len(b) * 3 // 5, len(b)):
            t = norm(b[i]['t'])
            cut = re.search(r'¬$', norm(b[i - 1]['t'])) and not re.match('[a-zäöü]', t)
            if re.search(r'[—-] ?\d\)? ?[A-ZÖ]', t) and re.search(r'\d, ?\d', t):
                return h, b[:i], b[i:]
            if CITE.match(t) and (re.match(r'\W?\d?\W?\)|_? ?[½JY*\dı]', t) or cut) or cut and re.match(r'[\d*½]{1,2}\)? ', t):
                return h, b[:i], b[i:]
    return h, b, n


def run_on(b, size, norms):
    """Where a note begins that runs on from the page before, without a mark of its own: below a wide gap, at the left margin, set closer than the text or in smaller type."""
    W, P = norms[:2]
    for i in range(max(2, len(b) // 3), len(b)):
        l, R = b[i], b[i:]
        gap = (l['top'] - b[i - 1]['top']) / P
        within = re.match('(?!ö )[a-zäöüſ]', l['t'])
        if gap < (2.15 if within else 2.35) or l['top'] < 0.45 * size[1] or len(R) > 14 or len(R) < 2:
            continue
        if l['left'] - min(x['left'] for x in R) > 60 or l['w'] > 1.2 * W:
            continue
        w = st.median([x['w'] for x in R if x['right'] - x['left'] > 0.6 * size[0]] or [W]) / W
        p = st.median(y['top'] - x['top'] for x, y in zip(R, R[1:])) / P
        if min(w, p) < 0.95 and w + p < 1.97 or within and (w + p < 2.02 or w < 1 and gap > 2.7):
            return i


MARK = re.compile(r"\W{0,2}(?:[\dIlJſi*½]{1,2}|\*{1,3})\s?[)“”\"?](?!\w\.)|[\W\d]{0,2}\)")


def _split(L, size, norms=None, sect=False):
    """The notes are set closer (their lines follow each other faster) and in smaller type: the line is sought after which both change."""
    head = None
    for i in (1, 0):
        if len(L) > i + 2 and L[i]['top'] < size[1] * 0.11 and TITLE.match(norm(L[i]['t'])):
            head, L = L[i], L[i + 1 :]
    # dirt above the head line
    if (
        not head
        and len(L) > 2
        and L[0]['conf'] < 55
        and L[1]['top'] < size[1] * 0.09
        and re.match(r'\W{0,3}\d{1,3}\b.{0,20}$|.{0,45}\D\d{1,3}\W?$', norm(L[1]['t']))
    ):
        L = L[1:]
    if (
        L
        and not head
        # on a page that lies low in its picture it is told by its small type
        and L[0]['top'] < size[1] * (0.11 if L[0]['w'] < 0.85 * st.median(l['w'] for l in L) else 0.09)
        and len(L) > 1
        and (re.search(r'\d|[⁰-⁹]| [cCe]\. ?[IVXL]', L[0]['t']) or L[1]['top'] - L[0]['top'] > 95)
        # a section that begins with the page
        and not (L[1]['top'] - L[0]['top'] <= 105 and re.match(r'\d{1,3}[.)] [A-ZÄÖÜ„]\S* \S+ \S+ .*[^\W\d]\W?$', norm(L[0]['t'])))
        # `14. Brief d. P. an alle Bischöfe in Lucanien, Bruttium u. Sicilien v. J. 494. 145`
        and len(L[0]['t']) < (95 if L[0]['w'] < 0.8 * st.median(l['w'] for l in L) else 75)
    ):
        head, L = L[0], L[1:]
    if len(L) < 2:
        return head, L, []
    pitch = [b['top'] - a['top'] for a, b in zip(L, L[1:])]
    P = norms[1] if norms else st.median(pitch)
    wide = 0.6 * size[0]
    W = norms[0] if norms else st.median([l['w'] for l in L if l['right'] - l['left'] > wide] or [L[0]['w']])
    Wn, Pn = norms[2:] if norms and len(norms) > 2 else (0.91 * W, 0.89 * P)
    pace = lambda p: 0 if p > 1.4 * P or p < 0.7 * P else max(-1, min(1, (p - (P + Pn) / 2) / max((P - Pn) / 2, 1)))
    # above 0: like the text, below 0: like a note
    like = [0]
    for p, l in zip(pitch, L[1:]):
        like.append(pace(p))
    for i, l in enumerate(L):
        if l['right'] - l['left'] > wide:
            like[i] += 0.45 * max(-1, min(1, (l['w'] - (W + Wn) / 2) / max((W - Wn) / 2, 0.5)))
    best = None
    # a number or `Inhalt` alone in its line stands above text, also above a summary in small type
    alone = lambda i: (L[i]['w'] > 1.2 * W and pitch[i : i + 1] > [1.2 * P] and re.match(r'\W*(?:[IJ]n ?h ?alt|[IVXLC]{2,9})\W*$', norm(L[i]['t'])))
    top = max(filter(alone, range(len(L))), default=-1)
    for i in range(top + 2, len(L)):
        gap = pitch[i - 1] / P
        t = L[i]['t']
        m = MARK.match(t)
        if gap < (0.93 if m else 1.05) or re.match(r'\W?[\dIVXL]+\. ', t) and not m:
            continue
        # the short last line of a paragraph
        if not m and gap < 1.7 and re.fullmatch(r'[a-zäöüſß]{2,}\W{1,3}', t):
            continue
        pp = like[i] - pace(pitch[i - 1])
        s = -2 * (pp + sum(like[i + 1 :])) + (4 if m else 2.5) * max(0, min(gap - 1, 2))
        if m:
            s += 2.2 if not sect or re.match(r'\W{0,2}[1IlJſi*]{1,2}\W', t) else -0.6
        else:
            s -= 2.5
        if L[i - 1]['w'] > 1.14 * W:
            s -= 2.5
        if not sect:
            s -= 1.5 * sum(bool(re.match(r'\W{0,2}\d\) ?\S', l['t'])) for l in L[1:i])
        if sect and len(L) - i < 2:
            s -= 1
        if s > 1.2 and (not best or s > best[0]):
            best = (s, i)
    return (head, L[: best[1]], L[best[1] :]) if best else (head, L, [])


def norms(v, a, b):
    """Usual width of a letter and height of a line in the text of these pages."""
    w = []
    h = []
    for n in range(a, b + 1):
        f = place(v, n)
        if not os.path.exists(f):
            continue
        size, L, _ = even(v, n)
        L = trim(L, size)[1:]
        k = len(L) // 2 + 1
        full = [l for l in L[:k] if l['right'] - l['left'] > 0.6 * size[0]]
        w += [l['w'] for l in full]
        h += [y['top'] - x['top'] for x, y in zip(L[:k], L[1:k])]
    if not (w and h):
        return None
    W, P = st.median(w), st.median(h)
    # the notes: from the first line with a mark after a gap in the lower half
    below = []
    for n in range(a, b + 1):
        f = place(v, n)
        if not os.path.exists(f):
            continue
        size, L, _ = even(v, n)
        L = trim(L, size)
        i = next((i for i in range(len(L) // 2, len(L)) if L[i]['top'] - L[i - 1]['top'] > 1.6 * P and re.match(r'\W?[1Il]\)', L[i]['t'])), None)
        if i:
            below.append(
                ([l['w'] for l in L[i:] if l['right'] - l['left'] > 0.6 * size[0]], [y['top'] - x['top'] for x, y in zip(L[i:], L[i + 1 :])])
            )
    if below and st.median(sum((h for _, h in below), []) or [0]) > 0.95 * P:
        # `1)` also begins sections of the text, below their headings
        below = [(w, h) for w, h in below if h and st.median(h) < 0.95 * P]
    w, h = (sum(x, []) for x in zip(*below)) if below else ([], [])
    return (W, P, st.median(w), st.median(h)) if len(h) > 30 else (W, P)


def norm(t):
    t = (
        re.sub('([aouAOU])[\u0364\u0308]', lambda m: dict(zip('aouAOU', 'äöüÄÖÜ'))[m[1]], t)
        .replace('ͤ', '')
        .replace('ſ', 's')
        .replace('⸗', '¬')
        .replace('—-', '—')
        .replace('- —', '—')
        .replace("''", '“')
    )
    # a broken Ü is read as two or three letters
    t = re.sub(r'U?ÜU(?=[a-z])|UÜ(?=[a-z])', 'Ü', t)
    # `Binde⸗ und Löſegewalt` within a line
    t = re.sub(r'(?<=\w)¬ (?=(?:und|oder|bis|noch|wie|nicht)\b)', '- ', t)
    # a stain after the hyphen at the end of a line
    t = re.sub(r'(?<=\w)(?=—*[¬-])[¬—-]{2,}\s*$', '¬', t)
    return re.sub(r'\s+', ' ', t).strip()


# `ausdauert` and `Nichtseienden` are words; `ausder` is two
BEFORE = set('aus auf ein mit nach über unter vor durch nicht bei bis wider hin her ab an um zu hinweg'.split())


WHOLE = {'fürder', 'Prunkes', 'Bereitsein', 'sühnendes', 'Vernunftgründen'}


def part(w, spaced):
    """Joined words, parted: `undoft` -> `und oft`. In spaced type any two or three known words, else only beside a small word."""
    if w in KNOWN or w not in BAD or len(w) < 5 or w in WHOLE or w.startswith('nichtswürdig'):
        return w
    # what the volumes have often is a word: `Martyrer` is not `Martyr er`; but `ander` is `an der`
    if OFTEN.get(w, 0) >= 20 and not any({w[:i], w[i:]} <= SMALL for i in range(2, len(w) - 1)):
        return w
    best = None
    for i in range(2, len(w) - 1):
        a, b = w[:i], w[i:]
        lim = 10 if spaced else 30
        # `anhangenden`, `Wirthe`
        if b == 'the' or b == 'den' and a.endswith('en'):
            continue
        if spaced and KNOWN.get(a, 0) >= 30 and len(a) > 1 and a.lower() in SMALL and b not in KNOWN and (p := part(b, True)) != b and not best:
            best = (0, a + ' ' + p)
            continue
        if b in ('est', 'sten') or KNOWN.get(a, 0) < lim or KNOWN.get(b, 0) < lim or b[0].isupper() and not (a in SMALL or spaced):
            continue
        if not (
            a.lower() in SMALL and len(a) > 2 or b in SMALL and len(b) > 2 or spaced and min(len(a), len(b)) > 2 or spaced and {a.lower(), b} & SMALL
        ):
            continue
        # `feist` is not `fe ist`
        if (
            a.lower() in BEFORE
            and b.lower() not in SMALL
            and not spaced
            or a.lower() == 'er'
            and b not in SMALL
            or len(a) < 3
            and a.lower() not in SMALL
        ):
            continue
        s = min(KNOWN[a], KNOWN[b]) * min(len(a), len(b))
        if not best or s > best[0]:
            best = (s, a + ' ' + b)
    return best[1] if best else w


BRACKET = re.compile(r'(?<![\w\[(„])([lsIJ\[])([A-Za-zÄÖÜäöüß]+)((?: [A-Za-zÄÖÜäöüßàé]+,?){0,6})[!l]?[!\]](?=[ ,;:.“]|$)')


def opens(m):
    """Whether the first letter is a bracket: in `lund Vater!`, but not in `lebe Vater!`."""
    w = m[1] + m[2]
    if m[1] == '[' or m[1] == 'l' and m[2] in KNOWN and w not in KNOWN and w in BAD and m[2] not in ('aß', 'ehret'):
        return True
    # what follows shows that no sentence ends here
    sure = m[0][-1] == ']' or re.match(r' [a-zäöü]|[,;]', m.string[m.end() :])
    inside = re.search(r'[(\[][^()\[\]]*$', m.string[max(0, m.start() - 80) : m.start()])
    return sure and not inside and (w in BAD and (m[2] in KNOWN or m[0][-1] == ']' and m[1] == 'l') or w == 'lauf')


def brackets(t):
    at = 0
    while m := BRACKET.search(t, at):
        # the bracket may open at a later word
        at = m.start() + 1
        if opens(m):
            t = f'{t[: m.start()]}[{m[2]}{m[3]}]{t[m.end() :]}'
            at = m.end() - 1
    return t


def mark(m):
    """Nothing in place of the mark of a note, but `5)` closes `(Offenb. 20, 5)`."""
    before = m.string[max(0, m.start() - 160) : m.start()]
    # a bracket that was opened, if no other mark closes it soon; a quotation mark before it only if it closes a quotation in the brackets
    after = re.match(r'[^()]{0,100}\)', m.string[m.end() :]) and before[-1:] != '.'
    if re.fullmatch(r'\s?“?\)', m[0]) and not after and re.search(r'\([^()]*„[^()“]*$' if '“' in m[0] else r'\([^()]*$', before):
        return m[0].strip()
    before = before[-60:]
    place = re.search(r'\([^()]*(?:\d[,.] ?|[A-Za-z]\. ?)$' if re.search(r'\d', m[0]) else r'\([^()]*\d[.,]?$', before)
    # `(V. 4.)` numbers a verse
    return m[0] if place and not re.match(r'\(V\. ?\d*\W*$', place[0]) else ''


def mend(t, spaced=False, sect=False):
    # a number after the end of a sentence may begin a section
    if sect:
        t = re.sub(r'(?<=[.!?“”’)—]) (\d{1,2})\s?\)\s?(?=[„(\[]?[A-ZÄÖÜ])', r' ⟦\1⟧ ', t)
    # brackets that were read as letters and signs, `lund Vater!` for `[und Vater]`
    t = brackets(t)
    # and `ld. i. der Kirche! zurückgeführt`
    t = re.sub(r'(?<![\w\[(„])l(?=(?:d\. ?[ih]|z\. ?B)\.)', '[', t)
    t = re.sub(r'(\[d\. ?[ih]\.[^()\[\]!]{2,240})!\]?(?= [a-zäöü]|[,;])(?![^()\[\]]{0,80}\])', r'\1]', t)
    t = re.sub(r"[A-Za-zÄÖÜäöüß]+", lambda m: FIX.get(m[0], m[0]), t)
    # `([Leo! beschwört`, and `[der Stadt! waren`
    t = re.sub(r'[(\[]{2}([^()\[\]!]{2,60})(?:!\]?|\])(?=[ ,;:.“])(?!\))', r'[\1]', t)
    t = re.sub(r'\[([^()\[\]!]{2,80})!(?= [a-zäöü„]|[,;])(?![^()\[\]]{0,80}\])', r'[\1]', t)
    # `(somit! verpflichtet` is `[somit] verpflichtet`: an opened bracket that never closes
    t = re.sub(r'\(([^()\[\]]{2,60}?)!?\]', r'[\1]', t)
    t = re.sub(r'\(([^()\[\]!]{2,60})!(?= [a-zäöü„]|[,;])(?![^()\[\]]{0,200}[)\]])', r'[\1]', t)
    t = re.sub(r'\(0(?=[A-Z])', '(', t)
    # `ꝰ` is a question mark, or after the end of a sentence the mark of a note, and `.?` before that a quotation mark
    t = re.sub(r'\.\?ꝰ[?)]*', '.“', t)
    t = re.sub(r'(?<=[.,;:!?“”])ꝰ[?)]*|ꝰ\?*\)', '', t).replace('ꝰ', '?')
    # marks of the notes: 1) ) ?) “) 2)
    t = re.sub(r"(?<=[A-Za-zäöüß.,;:!?“])\s?[\d*¹²³⁴⁵⁶⁷⁸⁹]{1,2}\s?\)(?=\W|$)", mark, t)
    t = re.sub(r"(?<=[.,;:!“])\s?[?*“”\"']?\)(?=\s|$|[.,;:])", mark, t)
    t = re.sub(r'(?<=“)(?: ?[YNLtsnle½⁵]|[1l])\)*(?=[.,;:?!]?(?: |$))', '', t)
    t = re.sub(r'(?<=[“.,;:!?)]) ?(?:Y|\d ?)?½[\d⁰-⁹]?[./]?(?= |$)|(?<=[a-zäöüß]) (?:\d ?)?½(?= [A-ZÄÖÜ„]|$)', '', t)
    t = re.sub(r'\bPf\. ?(?=\d)', 'Ps. ', t)
    t = re.sub(r'\bbl\. ?(?=[A-Za-zÄÖÜäöü])', 'hl. ', t)
    t = re.sub(r'\bff(?=[a-zäöü]{2})', 'f', t)
    t = re.sub(r'^ö (?=\w)', '', t)
    # a note of a line that stands in the text
    t = re.sub(
        r'(?<=[a-zäöüß,] )(?:\d{1,2}\W{0,2} ?|[½Y*]\W? ?)?(?:[IVJ]{1,3}\. ?)?(?:Matth|Luk|Luc|Mark|Joh|Apostelg|Röm|Kor|Gal|Eph|Phil|Kol|Coloss|Thess|Tim|Hebr|Petr|Offenb|Mos|Ps|Is|Jes|Jerem|Ezech|Sprüch)\. ?\d+, ?\d+(?: ?ff?)?\. (?=[a-zäöüß])',
        '',
        t,
    )
    t = re.sub(r"[‚,]*‚[‚,]*(?=[\s“;:.]|$)", lambda m: ',' if ',' in m[0] else '', t)
    # the mark of a note read as a letter, `gegeben hat,s wenn`, or as a quotation mark, `der Herr sagt:“ „Wer`
    t = re.sub(r'(?<=[a-zäöüß]{3})([,.;:!]“?)(?:(?:[a-zJYV«‘]\)?|[/½]\)?)(?=\s|$)|(?<=:)“(?= „))', r'\1', t)
    t = re.sub(r'(?<=[a-zäöüß]{2}:)[a-zé]\)?(?= „)', '', t)
    # what stands alone and is no word
    t = re.sub(r"(?<=\s)(?:[ö*%^|_~=+<>»«]|[?“”]?\)+[,.]?|[b-np-zäöü](?!\.))(?=\s|$)(?! ?\.)", "", t)
    if spaced:

        def join(m):
            whole, odd = m[1] + m[2], m[1] not in KNOWN or m[2] not in KNOWN
            # `begnadigt er` is two words, though `begnadigter` is one; `Eigen es` is not
            both = m[1] in SEEN and m[2] in SMALL and m[2] != 'es'
            return whole if whole in KNOWN and (odd or len(m[2]) == 1) or whole in SEEN and odd and not both else m[0]

        t = re.sub(r"\b([A-Za-zÄÖÜäöüß]+) ([a-zäöüß]{1,8})\b(?!\.)", join, t)

    def shift(m):
        a, b = m[1], m[2]
        whole = FIX.get(a + b, a + b)
        if a not in KNOWN and a in BAD and (whole in KNOWN or whole in SEEN):
            return whole
        if b in KNOWN or b not in BAD:
            return m[0]
        if whole in KNOWN or whole in SEEN:
            return whole
        if a[:-1] in KNOWN and a[-1] + b in KNOWN:
            return a[:-1] + ' ' + a[-1] + b
        return m[0]

    t = re.sub(r"\b([A-Za-zÄÖÜäöüß]{2,}) ([a-zäöüß]{2,})\b", shift, t)
    t = re.sub(r"[A-Za-zÄÖÜäöüß]+", lambda m: part(m[0], spaced), t)
    # what was put together or parted may be misread too
    t = re.sub(r"[A-Za-zÄÖÜäöüß]+", lambda m: FIX.get(m[0], m[0]), t)
    return re.sub(r'\s+', ' ', re.sub(r'\s+([.,;:!?])', r'\1', t)).strip()


def stream(v, a, b, sect=False, begin=None, plain=False, near=0):
    """[(page, kind, text)]: kind `head` is centred or spaced, `p` a paragraph. `begin`: {page: (top, bottom)} of pages of which only a part is wanted. `plain`: the text has no headings, only first lines in spaced type. `near`: how many pages before and after tell the usual type, if these are few."""
    out = []
    heads = []
    N = norms(v, max(0, a - near), b + near)
    for n in range(a, b + 1):
        f = place(v, n)
        if not os.path.exists(f):
            continue
        size, L, k = even(v, n)
        part = tuple(x * k for x in begin[n]) if begin and n in begin else None
        L = trim(L, size)
        if not L:
            heads.append(None)
            continue
        # the width of the page's lines, where they are nearly as many as on a page of text; its margins may be wide
        long = [l['right'] - l['left'] for l in L if len(l['t']) > 25]
        least = min(size[0] * 0.68, 0.9 * st.median(long)) if len(long) > 9 else size[0] * 0.68
        # what stands above the beginning, a summary in smaller type, would make the text a note
        if part and part[0] > 0.4 * size[1]:
            L = L[:1] + [l for l in L[1:] if l['top'] >= part[0]]
        head, body, notes = split(L, size, N, sect)
        if part and not any(l['top'] >= part[0] for l in body) and part[0] > 0.7 * size[1] and len(L) > 1 and not re.match(NOTE, L[1]['t']):
            # two or three lines at the foot of a page
            head, body = L[0], [l for l in L[1:] if not SIGN.match(norm(l['t']))]
        heads.append(head and head['t'])
        if part:
            body = [l for l in body if part[0] <= l['top'] < part[1]]
        # a note whose first mark is misread, `9 Ps. 142, 10. — 2) Ps. 50, 11.`
        body = [l for l in body if not re.match(r'\W?\w{1,2}\W{0,2} ?[A-Z]\S{0,9} \S*\d.*[—–] ?[2-9]\)', norm(l['t']))]
        if not body:
            continue
        full = [l for l in body if l['right'] - l['left'] > least]
        if not full:
            out.append([n, 'title', ' '.join(norm(l['t']) for l in body), False])
            continue
        left = st.median(l['left'] for l in full)
        right = st.median(l['right'] for l in full)
        wide = N[0] if N else st.median(l['w'] for l in full)
        for i, l in enumerate(body):
            t = re.sub(r'^ö (?=\w)', '', norm(l['t']))
            # a stain within a word, `Ehrerbietig¬ RV keit`
            if out and out[-1][2].endswith('¬') and re.fullmatch(r'[A-Z]{1,2}( [A-Z]{1,2})?\W?', t):
                continue
            ind = l['left'] - left
            # a stain before the number of a chapter
            if m := re.match(r'[ö„‚·] (?=\d{1,3}\. [A-ZÄÖÜ„])', t):
                t, ind = t[m.end() :], max(ind, 60)
            short = right - l['right']
            spaced = l['w'] > 1.14 * wide
            centred = ind > 60 and short > 60 and abs(ind - short) < 0.35 * (ind + short)
            # `2) Eine Note`, but `2). Ueberschrift`
            kind = 'head' if not re.match(r'\W?\d+\)(?!\.)', t) and (spaced and (len(t) > 12 or centred)) or (centred and short > 90) else 'p'
            # the speakers of Gregory's Dialogues begin the text after a heading
            if plain or re.match(r'(Gregor|Petrus)\. ?[A-ZÄÖÜ]', t):
                kind = 'p'
            prev = out[-1] if out else None
            if i and prev and prev[1] == 'head' and not plain:
                far = l['top'] - body[i - 1]['top'] > 1.5 * (N[1] if N else 70)
                # the end of a heading, with a stain beside it
                if (
                    kind == 'p'
                    and not far
                    and (
                        prev[2].endswith('¬')
                        and (ind > 200 or short > 300)
                        # a line of a numbered heading that is set less wide, or its short last one
                        or re.match(r'\d+\.', prev[2])
                        and body[i - 1]['w'] > 1.2 * wide
                        and (re.match('[a-zäöü]', t) or len(t) < 14 and re.search('[a-zäöü]{3}', t))
                        and not re.search(r'[.!?]\W{0,2}$', prev[2])
                        and (l['w'] > 1.1 * wide or len(t) < 30 and (ind > 150 or short > 200))
                    )
                ):
                    kind = 'head'
                # the first line below a heading, set wide; or in spaced type, but begun as a paragraph, below the short last line of the heading
                elif (
                    kind == 'head'
                    and (short < 40 or t.endswith(':'))
                    and len(prev[2]) > 12
                    and re.search(r'[.!?)“]$', prev[2])
                    and not re.match(r'\W?\d|[IVXLC]+\.', t)
                    and (far and l['w'] < 1.22 * wide or 80 < ind < 260 and (far or body[i - 1]['left'] - left > 200) and l['w'] < 1.5 * wide)
                ):
                    kind = 'p'
            new = (
                not prev
                or prev[1] != kind
                or (kind == 'p' and 45 < ind < 260 and (prev[3] or True))
                or (kind == 'p' and (ind > 20 or prev[3]) and re.match(r'\d{1,3}\. [A-ZÄÖÜ„]', t) and re.search(r'[.!?]\W{0,3}$', prev[2]))
                # a number at the top of a page, after the end of a sentence
                or (kind == 'p' and i == 0 and re.match(r'\d{1,2}\)?\. [A-ZÄÖÜ„]', t) and re.search(r'[a-zäöüß]{5}[.!?]\W{0,3}$', prev[2]))
                or (kind == 'head' and re.match(r'\d+\)?\.|[IVXLC]+\.|\W?[CE]a[pv]\.', t))
            )
            if kind == 'head' and prev and prev[1] == 'head' and not re.match(r'\d+\)?\.|[IVXLC]+\.|\W?[CE]a[pv]\.', t):
                new = False
            if new:
                out.append([n, kind, t, False])
            else:
                p = prev[2]
                prev[2] = (
                    p[:-1] + '- ' + t
                    if re.search(r'\w[¬-]$', p) and re.match(r'(und|oder|noch|bis|wie)\b', t) and p[:-1].split()[-1] + t.split()[0] not in KNOWN
                    else (
                        p[:-1] + t
                        if re.search(r'\w[¬—-]$', p) and (re.match('[a-zäöüß]', t))
                        else (p[:-1] + '-' + t if p.endswith('¬') else p + ' ' + t)
                    )
                )
            out[-1][3] = short > 60
    # a wide line in the middle of a paragraph is no heading
    res = []
    for n, k, t, _ in out:
        broken = res and res[-1][1] == 'p' and not re.search(r'[.!?:;)“”"]$', res[-1][2])
        if re.match(r'\W?[CE]a[pv]\. ?\S{1,8}\W*$', t):
            res.append([n, 'head', t])
            continue
        if k == 'head' and not re.match(r'\W?[\dIVXLCA]+\d*[.,]', t) and (broken or re.match('[a-zäöü]', t)):
            k = 'p'
        if k == 'p' and res and res[-1][1] == 'p' and not re.match(r'\W?\d{1,3}\W{1,2} ?[„(]?[A-ZÄÖÜ]', t) and (broken or re.match('[a-zäöü]', t)):
            p = res[-1][2]
            res[-1][2] = p[:-1] + t if re.search(r'\w[¬—-]$', p) and re.match('[a-zäöüß]', t) else p + ' ' + t
            continue
        if (
            k == 'p'
            and res
            and res[-1][1] == 'head'
            and not re.match(r'\W?[\dIVXLCA]+\d*[.,]|\W?[CE]a[pv]\.', res[-1][2])
            and re.search(r'[a-zäöüß,¬—-]$', res[-1][2])
            and re.match('[a-zäöüß]', t)
            and len(t) > 60
        ):
            p = res[-1][2]
            res[-1][1:] = ['p', p[:-1] + t if re.search(r'\w[¬-]$', p) else p + ' ' + t]
            continue
        res.append([n, k, t])
    for i, (n, k, t) in enumerate(res):
        if re.match(r'Dru\w{2}fehler|Berichtigung', t):
            res = res[:i]
            break
    rows = []
    names = [(re.compile(rf'(?<![^\W\d_])(?:{read})(?![^\W\d_])'), right) for read, right in corrections('names').get(v, {}).items()]
    for i, (n, k, t) in enumerate(res):
        # the second half of a word, `Ge¬` and `beine`, is not a word to be put right
        half = re.match(r'[a-zäöüß]+', t) if i and res[i - 1][2].endswith('¬') else None
        x = mend(t[half.end() if half else 0 :].replace('¬ ', '').replace('¬', '-'), k == 'head', sect)
        x = (half[0] if half else '') + (' ' if half and x[:1].isalnum() else '') + x
        for read, right in names:
            x = read.sub(right, x)
        if re.search(r'\w\w', x):
            rows.append((n, k, x))
    return rows, heads


NOTE = r'\W{0,2}[\dIl]?\W{0,2}\)\W{0,2} ?[^\W\d]'


def foot(L, size, N):
    """Where the notes of a page begin: a block at its foot whose lines stand closer. Short answers there are no notes."""
    found = split(L, size, N)[2]
    if found and re.match(NOTE, found[0]['t']):
        L = L[: L.index(found[0])]
    for i in range(1, len(L)):
        R = L[i:]
        gaps = [y['top'] - x['top'] for x, y in zip(R, R[1:])]
        marked = re.match(NOTE, R[0]['t'])
        above, small = L[i]['top'] - L[i - 1]['top'], st.median(x['w'] for x in R) < 0.97 * N[0]
        near = not gaps or st.median(gaps) < 0.95 * N[1]
        if (
            marked
            and small
            and near
            or gaps
            and above > 1.15 * N[1]
            and small
            and max(gaps[0], st.median(gaps)) < 0.92 * N[1]
            and max(gaps) < 1.3 * N[1]
        ):
            return i
    return len(L)


def closed(P):
    """The closing marks “ without an opening one before them are the marks of notes, read wrong."""
    n, out = 0, []
    for t in P:
        line = ''
        for c in t:
            if c == '“' and not n:
                continue
            n += (c == '„') - (c == '“')
            line += c
        out.append(line)
    return out


def rites(v, a, b, begin, last=0):
    """The orders of service: like `stream`, but whatever has space above it, a rubric, an answer or a prayer, is a paragraph of its own; only the lines `1. Weihrauchgebet.` to `last` in the middle of the page are headings."""
    out = []
    N = norms(v, a - 6, b + 6)
    was = None
    for n in range(a, b + 1):
        size, L = page(place(v, n))
        L = trim(L, size)
        if not L:
            continue
        # without the head of the page
        L = [l for i, l in enumerate(L) if i or l['w'] > 0.85 * N[0] and not re.search(r'(?<!Psalm )(?<!\d)\d', norm(l['t']))]
        body = [l for l in L[: foot(L, size, N)] if l['w'] > 0.76 * N[0] and not re.fullmatch(r'\d+\W', l['t'])]
        full = [l for l in body if l['right'] - l['left'] > size[0] * 0.4 and len(l['t']) > 40]
        left = st.median(l['left'] for l in full) if full else 0
        right = st.median(l['right'] for l in full) if full else size[0]
        top = None
        for l in body:
            if n in begin and not begin[n][0] <= l['top'] < begin[n][1]:
                continue
            t = re.sub(r'^\W?ö (?=\w)|(?<=\W) [ö0]\W*$', '', norm(l['t']))
            # the sign of the response, a crossed R
            t = re.sub(r'(?:^|(?<=[.!?:;“)] ))[BHZ][.] ?(?=[A-ZÄÖÜ][a-zäöü])', 'R. ', t)
            # a stain or an ornament
            if not re.search(r'[A-Za-zäöüß]{2}|u\. s\. w', t):
                continue
            ind, short = l['left'] - left, right - l['right']
            spaced = l['w'] > 1.1 * N[0]
            centred = ind > 90 and short > 90
            far = top is not None and l['top'] - top > 1.28 * N[1]
            top = l['top']
            k = sum(x[1] == 'head' for x in out) + 1
            ended = not was or re.search(r'[.!?:;)“*]\W*$', was['t'])
            if (centred or spaced) and k <= last and re.match(rf'{k}\. ', t):
                out.append([n, 'head', t])
            elif (
                out
                and not re.fullmatch(r'Psalm \d+\.', t)
                and (not ended or was['short'] < 60 and not far and not 45 < ind < 260 and spaced == was['spaced'])
            ):
                p = out[-1][2]
                out[-1][2] = p[:-1] + t if re.search(r'¬$|[a-zäöüß]{2}—$', p) and re.match('[a-zäöüß]', t) else p + ' ' + t
            else:
                out.append([n, 'spaced' if spaced or centred else 'p', t])
            was = {'t': t, 'short': short, 'spaced': spaced}
    text = closed([mend(t.replace('¬ ', '').replace('¬', '-'), k != 'p') for _, k, t in out])
    return [(n, 'head' if k == 'head' else 'p', t) for (n, k, _), t in zip(out, text)]


if __name__ == '__main__':
    P, H = stream(sys.argv[1], int(sys.argv[2]), int(sys.argv[3]))
    for x in P:
        print(x[0], x[1].upper(), x[2][: int(sys.argv[4]) if len(sys.argv) > 4 else 160])
