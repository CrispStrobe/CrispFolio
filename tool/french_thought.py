#!/usr/bin/env python3
"""Makes TEI of whole printed volumes of French philosophy and theology that the volunteers of the French
Wikisource compared with the scans, page by page, with the printed numbers of the pages and the notes.

The input is a JSON file {title: wikitext} of the scanned pages from the dump of fr.wikisource.org; the volumes are
listed in french_thought_works.json. Left out are running heads, pictures, and the tables of contents.

    python3 tool/french_thought.py <pages.json> <folder for the TEI files> [id…]
"""
import html
import json
import os
import re
import sys
from collections import Counter
from multiprocessing import Pool

import wikisource_tei
from early_tei import HERE, escape
from wikisource_french import french
from wikisource_tei import arg, args

LINE, CELL, ROW = '\x06', '\x07', '\x08'
# Around notes, headings, verse, tables, formulas, words of a speaker and of another language.
NOTE, HEAD, VERSE, TABLE, MATH, SPEAKER, WORDS = (
    ('\ue002', '\ue003'), ('\x11', '\x12'), ('\x13', '\x14'), ('\x15', '\x16'), ('\ue004', '\ue005'), ('\x17', '\x18'), ('\ue006', '\ue007'))
# What is between the braces of a template that may hold others.
NESTED = r'(?:[^{}]|\{(?!\{)|\}(?!\})|\{\{(?:[^{}]|\{\{(?:[^{}]|\{\{[^{}]*\}\})*\}\})*\}\})*'
PAGE = '\ue000%s\ue001'
OF = '\ue008'
CONTENTS = {'table', 'table/css', 'tm', 'tdm', 'corpstdm', 'entête tableau charte', 'tmpoem', 'plm', 'plim'}
EMPTY = set('''cach|caché|fad|filet|filettriple|sep|séparateur|sdt|sdp|sdt2|sep3|sep4|séparateur4|séparateurdetexte|séparateur de texte|séparateur personnalisé
séparateur de points|séparateurfinchapitreetnotes|sepnotes|svague|—|-|--|---|----|*|**|***|…|...|pointsdesuite|astérisme|astérisme-plat|img float|overfloat image|image|illustpp|page link|iwpage
nulle|fait|autreversion|p début|p fin|p début de page|p fin de page|p de fin|p de début|ts|ligne grise|liéfin|option|entêtebilingue|références-bayle|references-bayle|refancre|ancre|clear|rotation
deuxcolonnes|citation début|citation fin|citation début 2|citation fin 2|citation début de page 2|citation fin de page 2|noexport|numérotation|nr|textquality|bloc centré/o|bloc centré/f|namespace|loop
«« début|«« fin|«« début de page|«« fin de page|«« fin de page|·····|······|page blanche'''.replace('\n', '|').split('|'))
CENTRED = {'c', 'center', 'centré', 'c2', 'c3', 'centre', 'title', 't1', 't2', 't3', 't4', 't5', 't6', 'tsp', 'petittitre', 'petit titre', 'ptitre', 'titreindexé', 'pagetitre2', 'an', 'chapitre benoit', 'astérisme2'}
BLOCKS = {'d', 'g', 'a', 'droite', 'gauche', 'flotteadroite', 'alinéa', 'alinéanégatif', 'citation', 'citation bloc', 'sansalinéa', 'paragraphe espacé', 'épigraphe', 'bloc centré', 'bloc', 'sa', 'signature', 'hdceralinea',
          'indentation', 'an2', 'p'}
# Abbreviations that stand before what they count: {{pg|12}} is "p. 12".
BEFORE = {'pg': 'p.', 'p.': 'p.', 'ppg': 'p.', 'pp.': 'pp.', 'pag.': 'pag.', 'n°': 'n°', '§': '§', 'numéros': 'nos', 'nos': 'nos', 'vol.': 'vol.', 't.': 't.', 'tom.': 'tom.', 'chap.': 'chap.',
          'ch.': 'ch.', 'cap.': 'cap.', 'liv.': 'liv.', 'lib.': 'lib.', 'l.': 'l.', 'art.': 'art.', 'fig.': 'fig.', 'pl.': 'pl.', 'v.': 'v.', 'n.': 'n.', 'col.': 'col.', 'part.': 'part.', 'fo': 'fo',
          'sq.': 'sq.', 'sqq.': 'sqq.', 'fr.': 'fr.', 'éd.': 'éd.', 'édit.': 'édit.', 'trad.': 'trad.', 'no': 'no', 'id.': 'id.', 'ibid.': 'ibid.', 'ms.': 'ms.', 'cf.': 'cf.', 's.': 's.'}
TITLES = {'m.': 'M.', 'mm.': 'MM.', 'mme': 'Mme', 'mmes': 'Mmes', 'mlle': 'Mlle', 'mlles': 'Mlles', 'mgr': 'Mgr', 'mr': 'Mr', 'dr': 'Dr', 'vve': 'Vve', 'cie': 'Cie', 'me': 'Me', 'st': 'St', 'ste': 'Ste'}
KINGS = {'roi', 'reine', 'pape', 'unité'}
SAID = {'in-8°': 'in-8°', 'in-4°': 'in-4°', 'in-12': 'in-12', 'in-f°': 'in-f°', 'in-fol.': 'in-fol.', 'in-8o': 'in-8o', 'in-4o': 'in-4o', 'et suiv.': 'et suiv.', 'loc. cit.': 'loc. cit.', 'in-18': 'in-18', 'in-12°': 'in-12°',
        'op. cit.': 'op. cit.', 'passim': 'passim', '·': '·', '!': '|', '=': '=', 'e': 'e', 'er': 'er', 're': 're', 'o': '°', 'es': 'es', 'os': '°', 'nd': 'nd', 'ère': 'ère', 'me': 'me', '^me': 'me', 'vo': 'vo', 'ro': 'ro'}
ORDINAL = re.compile(r'(\d+|[ivxlc]+)(e|er|re|o|°|me|ère|ème|nd|de)')
WHOLE = {'sc', 'esp', 'espacé', 't', 'taille', 'nobr', 'elzevir', 'initiale', 'lettrine', 'i', 'b', 'uc', 'lc', 'nec', 'vl', 'rom', 'rom-maj', 'rom-min', 'romain', 'nombre en romain', 'abr', 'abréviation',
         'abbr', 'refa', 'motancre', 'refamot', 'reflmot2', 'pc', 'rouge', 'gris', 'sfrac2', 'insécable', 'sct', 'arial', 'times', 'petites capitales', 'ordinal', 'lettrine2', 'lettrine3', 'lettrine4', 'lettrine/i',
         'elzesans', 'modern', 'typewriter', 'incise', 'numéro', 'formatnum', 'marge-poem', 'exp', 'ind', 'm', 'surl', 'souligné', 'barré', 'tcaps', 'smaller', 'lien interne', 'frpp', 'abri', 'fr2', 'ancre+', 'svp'}
VALUES = {'i': 1, 'v': 5, 'x': 10, 'l': 50, 'c': 100}
unknown = Counter()


def heading(s):
    return f'\n\n{HEAD[0]}{s.strip()}{HEAD[1]}\n\n' if s.strip() else '\n\n'


def spaced(*parts):
    return ' '.join(p.strip() for p in parts if p.strip())


def verse(s):
    """The lines between <poem> marks."""
    out = []
    for stanza in re.split(r'\n[ \t]*\n', s.strip('\n')):
        lines = [re.sub(r'^[\s:]+|(?<!\|..)(?<!\|...)\|$', '', x) for x in re.sub(r'<br\s*/?>\s*?\n?', '\n', stanza).split('\n')]
        if any(x.strip() for x in lines):
            # Words of another language that go on in the next line.
            open_ = ''
            for i, x in enumerate(lines):
                x = open_ + x
                open_ = (re.findall(f'{WORDS[0]}[a-z]+{OF}', x) or [''])[-1] if x.count(WORDS[0]) > x.count(WORDS[1]) else ''
                lines[i] = x + WORDS[1] if open_ else x
            out.append(VERSE[0] + LINE.join(x for x in lines if x.strip()) + VERSE[1])
    return '\n\n' + '\n\n'.join(out) + '\n\n'


def local(name, given):
    one, two, three = (given.get(k, '') for k in '123')
    if name == 'img float' and len(given.get('cap', '')) > 20:
        # What stands under a picture.
        return '\n\n' + given['cap'].strip() + '\n\n'
    if name in CONTENTS:
        return ''
    if name in ('tiret', 'tiret2'):
        # The whole word stands where it begins, before the next page.
        return one + two if name == 'tiret' else ''
    if name.startswith('formatnum:'):
        return re.sub(r'(?<=\d)(?=(\d{3})+(?!\d))', ' ', name[10:]).replace('.', ',')
    if name.startswith(('#lst', '#tag:ref', 'page:', 'droits', ':')):
        return ''
    if name in ('note latérale droite', 'note latérale gauche', 'note latérale', 'note marginale', 'ndm', 'manchette', 'nld', 'nlg'):
        words = re.sub(f'[{"".join(HEAD)}\\s]+', ' ', given.get('text', given.get('texte', one))).strip()
        return f'{WORDS[0]}m{OF}{words}{WORDS[1]}'
    if name == 'personnage':
        return SPEAKER[0] + one.strip() + SPEAKER[1]
    if name == 'personnaged':
        return SPEAKER[0] + one.strip() + SPEAKER[1] + (f" ''{three.strip()}''" if three.strip() else '')
    if name in ('lang', 'langue', 'polytonique', 'grec', 'hébreu', 'hébr', 'hebr', 'grc'):
        code = one.strip().lower() if name.startswith('lang') else {'polytonique': 'grc', 'grec': 'grc', 'grc': 'grc'}.get(name, 'he')
        words = (given.get('texte') or given.get('text') or two or three) if name.startswith('lang') else given.get('texte') or one
        if not re.fullmatch('[a-z]{2,3}', code) or code in ('fr', 'frm', 'fro'):
            return words
        # Each line and paragraph for itself.
        return ''.join(f'{WORDS[0]}{code}{OF}{x}{WORDS[1]}' if i % 2 == 0 and x.strip() else x
                       for i, x in enumerate(re.split(f'(\\s*\\n\\s*\\n[\\s:]*|\\s*\\n:+|<br\\s*/?>|[{LINE}{"".join(HEAD + VERSE)}])', words)))
    if name in ('lp', 'lia', 'lint', 'lien', 'lié à'):
        return {'lp': given.get('4', three), 'lia': three, 'lint': two or one}.get(name, one)
    if name == 'refl':
        n = given.get('num', '')
        return n if 'num' in given else f'({one})' if one.strip().isdigit() or one.strip() == '*' else ''
    if name == 'reflmot':
        return two or one
    if name == 'refa':
        return two or one
    if name in ('ancre', 'refancre'):
        return two if name == 'ancre' else one if len(one) < 5 and not re.search(r'\d', one) else ''
    if name in ('pli', 'plinoal', 'nvd', 'verset'):
        return one or given.get('verset', '')
    if name in EMPTY:
        return '\n\n' if name not in ('cach', 'caché', 'liéfin', 'refancre', 'ancre', 'iwpage', 'fait', '…', '...', 'nospace', 'img float', '—', 'rotation') else ''
    if name in ('chapitre benoit',):
        return heading(one + LINE + two)
    if re.fullmatch(r't\d|c3', name) or name in ('titreindexé', 'petittitre', 'petit titre'):
        # What stands above the title comes second.
        return heading(two + LINE + one if two.strip() and not re.fullmatch(r'\s*(sm|sc|[\d.]+(em|px|%)?)\s*', two) else one)
    if name in CENTRED:
        return heading(one)
    if name in ('pagetitre', 'tcp'):
        return heading(LINE.join(v for k, v in sorted(((int(k), v) for k, v in given.items() if k.isdigit())) if not re.fullmatch(r'[\s\d.]*', v)))
    if name in BLOCKS:
        return '\n\n' + one + ('\n\n' + two if name in ('épigraphe', 'citation bloc') and two and not re.fullmatch(r'[\s\d.a-z%-]*', two) else '') + '\n\n'
    if name in ('ep',):
        return '\n\n' + one + '\n\n' + two + '\n\n'
    if name in ('sa/o', 'sansalinéa/o'):
        return '\n\n' + one
    if name in ('sa/f', 'sansalinéa/f'):
        return one + '\n\n'
    if name in ('poem', '#tag:poem', 'pom', 'mpom', 'ppoem', 'marge-poem', 'poem2', 'vers'):
        return one if VERSE[0] in one else verse(re.sub(r'</?poem[^>]*>', '', one))
    if name in ('«««', '««', '«'):
        return one
    if name in ('sp', 'sp2', 'coloré', 'couleur', 'style', 'police'):
        return two if two.strip() or name == 'sp' and one.strip().endswith('em') else one
    if name == 'pm':
        return one + two
    if name == 'corr' or name == 'erratum':
        return two if '2' in given else one
    if name == 'sic2' or name == 'sic':
        return one
    if name == 'pds':
        return f'{one} {two}'
    if name == 'ell':
        return one
    if name == 'sfrac':
        parts = [v.strip() for k, v in sorted(given.items()) if k.isdigit()]
        return f'{parts[0]} {parts[1]}/{parts[2]}'.strip() if len(parts) == 3 else '/'.join(p for p in parts if p)
    if name == 's':
        return f'{one.upper()}e siècle'
    if name in ('accolade(', 'accolade)'):
        return spaced(one, re.sub(r'<br\s*/?>', ', ', two)) if not one.isdigit() else ''
    if name in BEFORE:
        return spaced(BEFORE[name], *([one] if one.strip() not in ('maj', 'cap', 'min') else []))
    if name in TITLES:
        return spaced(TITLES[name], one)
    if name in KINGS:
        return spaced(one, two)
    if name in SAID:
        return SAID[name] + (' ' + one if one.strip() and name not in ('e', 'o') else '')
    if re.fullmatch('[ivxlc]{2,}', name) and re.fullmatch(r'[\d.]*(?:em|px|ex)?', one.strip()):
        # {{iv|1em}} is a space, {{IV}} the number.
        return ' ' if one else name.upper()
    if m := ORDINAL.fullmatch(name):
        n = m[1] if m[1].isdigit() else m[1].upper()
        return n + ('°' if m[2] in 'o°' else m[2]) + (f' {one}' if one.strip() and one.strip() not in ('sc', 'maj') else '')
    if name == 'lié' and one.strip():
        return one
    if name in ('em', 'espace', 'espaces', 'tab', 'lié', 'intervalle', 'espace insécable'):
        return ' '
    if name in ('interligne', 'il', 'brn', 'saut de ligne', 'nop', 'sautdepage'):
        return '\n\n'
    if name in ('br0', 'br'):
        return '<br/>'
    if two.strip() and re.fullmatch(r'\s*-?[\d.,]+\s*(?:em|px|%)\s*', one):
        # How far apart the letters of the second stand.
        return two
    if name in WHOLE:
        return re.sub(r'(?:^|(?<=>))[^<]*', lambda m: m[0].upper(), one) if name == 'uc' else one
    if (s := french(name, given)) is not None:
        return s
    if name.endswith('.') and not one:
        return name
    unknown[name] += 1
    return None


def tables(s):
    """{| … |} with its rows and cells between marks."""
    def table(m):
        rows = []
        for r in re.split(r'(?m)^[ :]*\|-.*$', re.sub(r'\A[ :]*\{\|.*', '', m[0]).rsplit('|}', 1)[0]):
            cells = []
            for c in re.split(r'(?m)\s*\|\||\s*!!|^\s*(?:\|\+|\||!)', r)[1:]:
                k = re.match(r'(?:\s*[\w-]+\s*=\s*(?:"[^"]*"|\'[^\']*\'|[^\s|"]+)\s*)+\|(?!\|)|\s*\|(?!\|)', c)
                cells.append(re.sub(r'\s*\n+\s*', ' ', c[k.end():] if k else c).strip())
            if any(re.search(r'[^\W_]', c) for c in cells):
                rows.append(CELL.join(re.sub(f'[{"".join(HEAD + VERSE)}]', '', c).replace(LINE, ' ') for c in cells))
        return f'\n\n{TABLE[0]}{ROW.join(rows)}{TABLE[1]}\n\n' if rows else '\n\n'

    while (t := re.sub(r'(?ms)^[ :]*\{\|(?:(?!^[ :]*\{\|).)*?^[ :]*\|\}', table, s)) != s:
        s = t
    return s


def marked(s):
    """Wikitext with our marks for what it says about the text."""
    s = re.sub(r'<!--.*?-->', '', s, flags=re.S)
    s = re.sub(r'<(noinclude|includeonly)>.*?</\1>', '', s, flags=re.S)
    s = re.sub(r'<section\b[^>]*/?>|</section>', '', s)
    maths = []

    def formula(m):
        maths.append(re.sub(r'\s+', ' ', m[1]).strip())
        return f'{MATH[0]}{len(maths) - 1}{MATH[1]}'
    s = re.sub(r'<math\b[^>]*>(.*?)</math>', formula, s, flags=re.S)
    s = re.sub(r'<nowiki>(.*?)</nowiki>', r'\1', s, flags=re.S)
    s = re.sub(r'(?i)<nowiki\s*/>', '', s)
    s = re.sub(r'\[\[(?:File|Image|Fichier|file|image)\s*:(?:[^\[\]]|\[\[[^\[\]]*\]\]|\[[^\[\]]*\])*\]\]', '', s)
    s = re.sub(r'<(score|gallery)\b.*?</\1>', '', s, flags=re.S)
    s = re.sub(r'\[\[(?:Category|Catégorie)\s*:[^\]]*\]\]', '', s)
    s = re.sub(r'(?i)<poem\b[^>]*>(.*?)</poem>', lambda m: verse(m[1]), s, flags=re.S)
    while (t := re.sub(r'\{\{((?:[^{}]|\{(?!\{)|\}(?!\}))*)\}\}', wikisource_tei.template, s)) != s:
        s = t
    s = re.sub(r'\[\[(?:[^\]|]*\|)?([^\]|]*)\]\]', r'\1', s)
    s = re.sub(r'\[(?:https?:)?//\S+\s*([^\]]*)\]', r'\1', s)
    s = tables(s)
    s = re.sub(r'(?m)^[ :]*(=+)[ \t]*([^=\n]+?)[ \t]*\1[ \t]*$', lambda m: heading(m[2]), s)
    s = re.sub(r'(?is)<(center|div|p)\b([^>]*)>((?:(?!</?\1\b).){0,300}?)</\1>', lambda m: heading(m[3]) if m[1].lower() == 'center' or 'center' in m[2] else f'\n\n{m[3]}\n\n', s)
    s = re.sub(r'(?i)</?(?:p|div|li|ul|ol|blockquote|center|table|tr)\b[^>]*>', '\n\n', s)
    s = re.sub(r'(?m)^(?:[*#:;]+|----+)[ \t]*(?=[^*#])', '\n\n', s)
    s = re.sub(r"'''''|'''", '', s)
    s = re.sub(r"''((?:(?!\n\s*\n).)*?)''", '\x02\\1\x03', s, flags=re.S).replace("''", '')
    s = re.sub(r'\s*<\s*/?\s*br\b[^<>\w]{0,4}0?>\s*', LINE, s, flags=re.I)
    s = re.sub(r'</?(?:span|small|big|sup|sub|u|i|b|em|strong|references|a|font|s|del|td|th|hr|tt|cite|ref|poem|noinclude|includeonly|onlyinclude|nowiki)\b[^>]*>', '', s, flags=re.I)
    # Braces that are nowhere closed.
    s = re.sub(r'\{\{(?:[^{}|<>\n]{0,20}\|)?|\}\}', '', s)
    s = html.unescape(html.unescape(s)).replace('\xad', '').replace('\u200b', '')
    return re.sub(f'{MATH[0]}(\\d+){MATH[1]}', lambda m: MATH[0] + maths[int(m[1])] + MATH[1], s)


def label(pagelist, n):
    """The printed number of the n-th picture, by the list of pages of the scan."""
    kinds, start, name = {}, (1, 1), None
    for a, b, v in re.findall(r'(\d+)(?:\s*to\s*(\d+))?\s*=\s*("[^"]*"|\'[^\']*\'|[^\s/]+)', pagelist):
        a, b, v = int(a), int(b or a), v.strip('"\'')
        if re.fullmatch(r'\d+', v) and a == b:
            if start[0] <= a <= n:
                start = (a, int(v))
        elif a <= n <= b and v.lower() in ('roman', 'highroman', 'normal'):
            kinds[n] = v.lower()
        elif a <= n <= b and v.lower() != 'empty':
            name = v
    if name is not None:
        return ''
    x = n - start[0] + start[1]
    return lower(x) if 'roman' in kinds.get(n, '') else str(x)


def lower(x):
    """6 → vi"""
    out = ''
    for v, r in zip((100, 90, 50, 40, 10, 9, 5, 4, 1), 'c xc l xl x ix v iv i'.split()):
        while x >= v:
            out, x = out + r, x - v
    return out


def value(roman):
    """vi → 6; None if it is not written so."""
    n = sum(-v if i + 1 < len(roman) and v < VALUES[roman[i + 1]] else v for i, v in enumerate(VALUES[c] for c in roman))
    return n if lower(n) == roman else None


def parts(s):
    """What the bars divide that are not within a template or a link."""
    out, depth = [''], 0
    for x in re.split(r'(\{\{|\}\}|\[\[|\]\]|\|)', s):
        depth += (x in ('{{', '[[')) - (x in ('}}', ']]'))
        if x == '|' and depth <= 0:
            out.append('')
        else:
            out[-1] += x
    return out


def printed(source):
    """The number in the running head: whether it is Roman, and how much."""
    m = re.search(r'\{\{\s*(?:nr|numérotation)\s*\|((?:[^{}]|\{\{(?:[^{}]|\{\{[^{}]*\}\})*\}\})*)\}\}', source, re.I)
    s = m[1] if m else ''
    while (t := re.sub(r'\{\{([^{}|]*)\|?([^{}|]*)[^{}]*\}\}', r'\2', s)) != s:
        s = t
    for p in args(s):
        p = re.sub(r"''+", '', p).strip(' \n\t.()[]—–-').lower()
        if re.fullmatch(r'\d{1,4}', p):
            return False, int(p)
        if re.fullmatch('[ivxlc]+', p) and value(p):
            return True, value(p)
    return None


def numbered(pagelist, scans):
    """The printed numbers of all pictures {n: number}: as the running heads have them, and where there are none, as the
    list of pages says. A number that no other running head nearby agrees with is a misprint."""
    heads = {n: p for n, s in scans.items() if (p := printed(s))}
    heads = {n: (p[0], n - p[1]) for n, p in heads.items()}
    heads = {n: p for n, p in heads.items() if any(heads.get(n + d) == p for d in range(-8, 9) if d)}
    # Several misprints in a row, such as 335, 337, 339 among 434, 436, 438: the others stand before them and after them.
    near = {n: ([heads[i] for i in range(n - 16, n) if i in heads], [heads[i] for i in range(n + 1, n + 17) if i in heads]) for n in heads}
    heads = {n: p for n, p in heads.items()
             if not any(q != p and (a + b).count(q) > (a + b).count(p) + 1 for a, b in [near[n]] for q in set(a) & set(b))}
    out, last = {}, None
    order = sorted(scans)
    after, near = {}, None
    for n in reversed(order):
        near = heads.get(n, near)
        after[n] = near
    for n in order:
        last = heads.get(n, last)
        own = label(pagelist, n)
        ways = [lower(n - p[1]) if p[0] else str(n - p[1]) for p in (last, after[n]) if p and n - p[1] > 0]
        out[n] = own if not ways or own in ways or own == '' and n not in heads else ways[0] if last or len(ways) == 1 else ways[-1]
    return out


def rows(s, table):
    """A page with the ends of a table that goes on from page to page: they are only where the volunteers see them."""
    out, depth = [], 0
    for line in s.split('\n'):
        x = line.lstrip(' :')
        if x.startswith('{|'):
            depth += 1
        elif x.startswith('|}') and not x.startswith('|}}'):
            if not depth:
                line = line.replace('|}', '', 1)
            depth = max(depth - 1, 0)
        elif not depth and (x.startswith('|-') or table and re.match(r'\|[^}|]|!', x)):
            out.append('{|')
            depth = 1
        out.append(line)
    return '\n'.join(out + ['|}'] * depth)


def part(source, name):
    """A named section of another page."""
    m = re.search(rf'<section\s+begin\s*=\s*"?{re.escape(name)}"?\s*/>(.*?)<section\s+end\s*=\s*"?{re.escape(name)}"?\s*/>', source, re.S)
    return re.sub(r'</?(?:noinclude|references)[^>]*>', '', m[1]) if m else ''


def volume(work, scans):
    """The text of a volume with marks, and what was left out."""
    left, notes, out, named = Counter(), [], '', {}
    prefix, skip = f"Page:{work['index']}/", set()
    for a, b in work.get('skip', []):
        skip |= set(range(a, b + 1))
    numbers = sorted(int(t[len(prefix):]) for t in scans if t[len(prefix):].isdigit())
    given = numbered(work['pagelist'], {n: scans[f'{prefix}{n}'] for n in numbers})
    agree = Counter()
    for n in numbers:
        s = scans[f'{prefix}{n}']
        level = (re.search(r'level="(\d)"', s) or [0, '1'])[1]
        body = re.sub(r'<noinclude>.*?</noinclude>', '', s, flags=re.S)
        body = rows(re.sub(r'<includeonly>.*?</includeonly>', '', body, flags=re.S), '{|' in s)
        if level == '0' and n not in work.get('keep', []):
            # What the scanner read of covers and of the bookseller's lists.
            left['blank'] += 1
            continue
        if n in skip or work.get('only') and language(body) != work['only']:
            left['skipped' if n in skip else 'other language'] += 1
            continue
        if len(re.findall(r'(?i)\{\{\s*(?:table|tm|corpstdm|tdm|pointsdesuite)\b', body)) and len(re.sub(r'\{\{(?:[^{}]|\{\{(?:[^{}]|\{\{(?:[^{}]|\{\{[^{}]*\}\})*\}\})*\}\})*\}\}|\W', '', re.sub(r'<ref.*?</ref>', '', body, flags=re.S))) < 250:
            left['contents'] += 1
            continue
        if len(re.findall(r'(?m)^\*+\s*\[\[', body)) > 5 and not re.search(r'(?m)^[^*\s<{].{80}', body):
            # A list that the volunteers made.
            left['contents'] += 1
            continue
        for old, new in work.get('replace', {}).get(str(n), []):
            assert old in body, (work['id'], n, old)
            body = body.replace(old, new)
        if level in '12':
            left['unproofread'] += 1
            left.setdefault('_raw', []).append((n, len(body)))
        # Names of notes that are defined under the page.
        below = dict(re.findall(r'<ref\s+name\s*=\s*"?([^">/]+?)"?\s*>(.*?)</ref>', ''.join(re.findall(r'<noinclude>(.*?)</noinclude>', s, re.S)), re.S))
        body = re.sub(r'\{\{#lst:([^{}|]*)\|([^{}|]*)\}\}', lambda m: part(scans.get(m[1].strip(), ''), m[2].strip()), body)
        body = re.sub(r'(?i)\{\{note\|((?:[^{}]|\{\{(?:[^{}]|\{\{[^{}]*\}\})*\}\})*)\}\}', r'<ref>\1</ref>', body)

        def note(m):
            a, words = m[1], m[2] or ''
            follow, name = (re.search(rf'\b{k}\s*=\s*(?:"([^"]*)"|\'([^\']*)\'|([^\s/>]+))', a) for k in ('follow', 'name'))
            follow, name = (next(g for g in k.groups() if g is not None).strip() if k else None for k in (follow, name))
            if follow is not None:
                if follow in named:
                    notes[named[follow]] += (' ' if not re.match(r'\s*\{\{tiret2', words, re.I) else ' ') + words
                    return ''
                left['notes that go on from nowhere'] += 1
            elif not words.strip():
                if name in below:
                    words = below[name]
                else:
                    left['second signs of a note'] += 1
                    return ''
            notes.append(words)
            if name:
                named[name] = len(notes) - 1
            return f'{NOTE[0]}{len(notes) - 1}{NOTE[1]}'
        # The notes that are written as a template may have others within them.
        body = re.sub(r'(?is)<ref\b([^>]*?)(?:/>|>(.*?)</ref\s*>)', note, body)
        body = re.sub(rf'\{{\{{#tag:ref\s*\|({NESTED})\}}\}}', lambda m: note((None, ' '.join(parts(m[1])[1:]), parts(m[1])[0])), body)
        fresh = re.match(r'\s*<nowiki\s*/>\s*\n|\s*\n[ \t]*\n', body, re.I) is not None
        body = marked(body)
        if not re.search(r'[^\W_]', re.sub(f'{NOTE[0]}\\d+{NOTE[1]}', '', body)) and NOTE[0] not in body:
            left['blank'] += 1
            continue
        number = work.get('numbers', {}).get(str(n), given[n])
        head = printed(s)
        if head:
            head = lower(head[1]) if head[0] else str(head[1])
            agree['same' if head == number else 'other'] += 1
            if head != number:
                left.setdefault('_heads', []).append((n, number, head))
        ended = re.search(r'\n[ \t]*\n\s*$', body[-200:]) is not None
        body = body.strip(' \n\t')
        opens = body[:1] in (HEAD[0], VERSE[0], TABLE[0]) or fresh
        closed = out[-1:] in (HEAD[1], VERSE[1], TABLE[1], '\n', '')
        mark = PAGE % number
        if opens or closed:
            out += '\n\n' + mark + '\n\n' + body
        elif re.search(r'\w[-¬]$', out[-3:]) and re.match(r'[a-zà-ÿ]', body):
            out = out[:-1] + mark + body
        else:
            out += ' ' + mark + body
        if ended:
            out += '\n\n'
    return out, [marked(x) for x in notes], left, agree


def language(s):
    s = re.sub(r'\{\{[^{}]*\}\}|<[^>]*>', ' ', s).lower()
    la, fr = (len(re.findall(rf"\b(?:{w})\b", s)) for w in ('et|est|quod|quae|in|ad|non|ut|sed|per|cum|quam|vel|esse|ex', 'le|la|les|des|que|qui|une|un|dans|pour|du|il|ce|pas'))
    return 'la' if la > fr else 'fr'


def inline(s, notes, depth=0):
    """Our marks within a paragraph as TEI."""
    s = re.sub(f'[{"".join(HEAD + TABLE)}]', '', s)
    s = re.sub(r'[ \t\n]+', ' ', s.replace(VERSE[0], ' ' + LINE).replace(VERSE[1], LINE + ' '))
    s = re.sub(f'^[ {LINE}]+|[ {LINE}]+$', '', s) if depth != 2 else s
    s = re.sub(f'(?: *{LINE} *)+', LINE, s).replace(CELL, ' ').replace(ROW, LINE)
    s = escape(s)
    s = s.replace(LINE, '<lb/>').replace(SPEAKER[0], '').replace(SPEAKER[1], '')
    s = re.sub(f'{MATH[0]}([^{MATH[1]}]*){MATH[1]}', lambda m: f'<formula notation="TeX">{m[1]}</formula>', s)
    s = re.sub(PAGE % '([^\ue001]*)', lambda m: f'<pb n="{m[1]}"/>' if m[1] else '<pb/>', s)
    while (t := re.sub(f'{WORDS[0]}([a-z]+){OF}([^{WORDS[0]}{WORDS[1]}]*){WORDS[1]}', lambda m: f'<note place="margin">{balanced(m[2])}</note>' if m[1] == 'm' else f'<foreign xml:lang="{m[1]}">{balanced(m[2])}</foreign>', s)) != s:
        s = t
    s = re.sub(f'{NOTE[0]}(\\d+){NOTE[1]}', lambda m: f'<note place="foot">{inline(notes[int(m[1])], notes, 1)}</note>' if depth == 0 else f' ({inline(notes[int(m[1])], notes, 1)})', s)
    return balanced(s) if depth != 1 else balanced(s)


def balanced(s):
    """Italics that are opened and closed within the same element."""
    out, stack = [], []
    for x in re.split(r'(\x02|\x03|<[^>]*>)', s):
        if x == '\x02':
            if 'hi' not in stack:
                stack.append('hi')
                out.append('<hi rend="italic">')
        elif x == '\x03':
            if stack and stack[-1] == 'hi':
                stack.pop()
                out.append('</hi>')
        elif x.startswith('</'):
            name = x[2:-1]
            while stack and stack[-1] != name:
                out.append(f'</{stack.pop()}>')
            if stack:
                stack.pop()
                out.append(x)
        elif x.startswith('<') and not x.endswith('/>'):
            stack.append(re.match(r'<([\w:]+)', x)[1])
            out.append(x)
        else:
            out.append(x)
    while stack:
        out.append(f'</{stack.pop()}>')
    return re.sub(r'<hi rend="italic">(\s*)</hi>', r'\1', ''.join(out))


def tei(work, text, notes):
    """The paragraphs, headings, verse and tables in the divisions that the headings begin."""
    out, open_, after = [], False, False
    whole = re.compile(f'({HEAD[0]}[^{HEAD[1]}]*{HEAD[1]}|{VERSE[0]}[^{VERSE[1]}]*{VERSE[1]}|{TABLE[0]}[^{TABLE[1]}]*{TABLE[1]})', re.S)
    # An unclosed mark would swallow what follows.
    pieces = []
    for part in whole.split(text):
        if part[:1] in (HEAD[0], VERSE[0], TABLE[0]):
            pieces.append(part)
        else:
            pieces += [p for p in re.split(r'\n[ \t]*\n', part) if p.strip(f' \n\t{LINE}')]
    verses = []

    def end():
        if verses:
            out.append('<lg>\n' + ''.join(f'<l>{v}</l>\n' for v in verses) + '</lg>')
            verses.clear()
    page_pattern = PAGE % '[^\ue001]*'
    for p in pieces:
        kind, bare = p[:1], re.sub(f'{NOTE[0]}\\d+{NOTE[1]}|{page_pattern}|[^\\w{MATH[0]}]', '', p)
        if kind == VERSE[0]:
            verses += [v for x in p[1:-1].split(LINE) if (v := inline(x, notes))]
            end()
            after = False
            continue
        page = re.fullmatch(r'\s*' + PAGE % '([^\ue001]*)' + r'\s*', p)
        if page:
            out.append(f'<pb n="{page[1]}"/>' if page[1] else '<pb/>')
            continue
        if not bare and NOTE[0] not in p:
            # Stars or lines between parts.
            out += [f'<pb n="{x}"/>' for x in re.findall(PAGE % '([^\ue001]*)', p)]
            continue
        if kind == HEAD[0]:
            words = re.sub(f'{NOTE[0]}\\d+{NOTE[1]}', '', p[1:-1])
            if bare and len(words) <= 400 and MATH[0] not in words and re.search(r'[^\W_]', re.sub(page_pattern, '', words)):
                if not after:
                    out.append('</div>\n<div>' if open_ else '<div>')
                    open_ = after = True
                out.append(f'<head>{inline(p[1:-1], notes)}</head>')
                continue
        after = False
        if not open_:
            out.append('<div>')
            open_ = True
        if kind == TABLE[0]:
            out.append('<table>\n' + ''.join('<row>' + ''.join(f'<cell>{inline(c, notes)}</cell>' for c in r.split(CELL)) + '</row>\n' for r in p[1:-1].split(ROW)) + '</table>')
        elif re.fullmatch(f'\\s*(?:{page_pattern}\\s*)*{SPEAKER[0]}[^{SPEAKER[1]}]*{SPEAKER[1]}[\\s.]*', p):
            out.append(f'<speaker>{inline(p, notes)}</speaker>')
        else:
            out.append(f'<p>{inline(p, notes)}</p>')
    if open_:
        out.append('</div>')
    return '\n'.join(out)


def header(work):
    lang = {'fr': 'fra', 'la': 'lat'}[work.get('language', 'fr')]
    people = ''.join(f'<editor role="translator">{escape(p)}</editor>' for p in work.get('translators', []))
    people += ''.join(f'<editor>{escape(p)}</editor>' for p in work.get('editors', []))
    return f'''<?xml version="1.0" encoding="UTF-8"?>
<TEI xmlns="http://www.tei-c.org/ns/1.0">
<teiHeader><fileDesc>
<titleStmt><title>{escape(work['title'])}</title><author>{escape(work['author'])}</author>{people}</titleStmt>
<publicationStmt><availability><licence target="https://creativecommons.org/publicdomain/mark/1.0/">Public domain</licence></availability></publicationStmt>
<sourceDesc><bibl>{escape(work['edition'])}</bibl><bibl>Transcribed and proofread by the volunteers of French Wikisource: https://fr.wikisource.org/wiki/Livre:{escape(work['index'].replace(' ', '_'))}</bibl></sourceDesc>
</fileDesc>
<encodingDesc><p>Made by tool/french_thought.py of CrispFolio from the dump of fr.wikisource.org of 1 December 2026.
Running heads, pictures and tables of contents are left out.</p></encodingDesc>
</teiHeader>
<text xml:lang="{lang}"><body>
'''


def make(job):
    work, scans, path = job
    wikisource_tei.LOCAL = local
    unknown.clear()
    text, notes, left, agree = volume(work, scans)
    s = header(work) + tei(work, text, notes) + '\n</body></text>\n</TEI>\n'
    rest = re.findall(r'\[\[.{0,40}|<ref.{0,30}|&lt;/?[a-z].{0,20}|[\ue000-\ue007\x02-\x08\x0b-\x1f].{0,20}', s)
    s = re.sub(r'[\ue000-\ue007\x02-\x08\x0b\x0c\x0e-\x1f]', '', s)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    open(path, 'w', encoding='utf8').write(s)
    return work['id'], len(s.encode()), dict(left), dict(agree), dict(unknown), rest


def main():
    source, out, only = sys.argv[1], sys.argv[2], sys.argv[3:]
    works = json.load(open(f'{HERE}/french_thought_works.json', encoding='utf8'))['works']
    scans = {}
    for t, s in json.load(open(source, encoding='utf8')).items():
        scans.setdefault(t[5:].rsplit('/', 1)[0], {})[t] = s
    jobs = [(w, scans[w['index']], f"{out}/{w['file']}") for w in works if not only or w['id'] in only]
    with Pool(4) as pool:
        for done in pool.imap(make, jobs):
            print(json.dumps(done, ensure_ascii=False))


if __name__ == '__main__':
    main()
