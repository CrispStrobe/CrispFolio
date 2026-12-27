#!/usr/bin/env python3
"""Makes TEI of English translations that Wikisource has proofread against the printed pages.

The input is a folder with main.json and pages.json, {title: wikitext} of the main pages and of the scanned pages
from the dump of en.wikisource.org; the works are listed in wikisource_works.json. The notes, introductions and
running heads of the editors are left out.

    python3 tool/wikisource_tei.py <folder of the texts> <folder for the TEI files> [id…]
"""
import html
import json
import os
import re
import sys

from early_tei import HERE, Chapter, divided, escape, roman, sections, squeeze

LINE, MARK, HEAD = '\x06', '\x0e%s\x0f', '\x04%s\x05'
# Templates that only move or space what they do not hold, or that hold what is not of the text.
NOTHING = set('''anchor anchors anon authority control|auto parents|auxtoc|auxiliary table of contents|bar|brace|brace2|brace2-png|cr|cr/s
center block/e|center block/s|block center/s|block center/e|c/s|c/e|center/s|center/e|custom rule|default layout|dent/s|dent/e|dhr|div end
engine|ext scan link|fine block/s|fine block/e|fs90/s|fs90/e|greek block/s|greek block/e|header|header2|incomplete|iwpage|larger block/s
larger block/e|left margin|left margin/e|left sidenote|ls|multicol|multicol-break|multicol-end|no scan|other translations|outdent/s|outdent/e
padded page break|page break|pd-old|pd-us|pd/us|pd/1923|phantom|ppb|reflist|rh|right sidenote text|rl sidenote|rule|runningheader
running header|rvh|sidenotes begin|sidenotes end|small scan link|smaller block/s|smaller block/e|smallrefs|text-indent|textquality|translation license
ts|x-larger block/s|x-larger block/e|cb/s|cb/e|note|ref|listen|peh|plainlist|section|dtpl|dotted toc page listing|dotted toc line|similar
other versions|pagename|namespace|nopt|***|*|separator|float right|toc row 1-dot-1|toc row 2-1|toc row 1-1-1|templatestyles|versions|portal
wikipediaref|sisterlinks|disambiguation|see also|image missing|missing image|illustration|raw image|img float|freedimg|float left|missing table
overfloat image|left|pn|page number|loop|small ref|errata list|sidenote|float'''.replace('\n', '|').split('|')) | {'anchor'}
PARAGRAPH = {'nop', 'parabr', 'pbr', 'paragraph break', 'dhr', 'pb', 'ppb', 'rule', 'page break', 'padded page break', 'custom rule', '***'}
SPACE = {'gap', 'em', 'wsp', 'fqm', 'nbsp', 'spaces', '3sp', 'phantom'}
SAID = {"'": '’', '!': '|', "' \"": '’”', '" \'': '“‘', "\" '": '“‘', '...': '…', 'longdash': '—', 'long dash': '—', 'bar': '—', '--': '—', '---': '—', 'long s': 's',
        'ls': 's', 'peh': 'p', 'mdash': '—', 'em dash': '—', 'ae': 'æ', 'dagger': '', 'asterism': ''}
SECOND = {'anchor+', 'sic', 'errata', 'hwe', 'hyphenated word end', 'w', 'wg', 'lang', 'normal', 'rubric', 'lsp', 'letter-spacing', 'letter-spacing2', 'color', 'fs', 'font-size', 'wikt', 'al', 'authorlink', 'popup note 2'}


def args(s):
    """The parts of a template between the bars that are not in links or other braces."""
    out, depth, at = [], 0, 0
    for m in re.finditer(r'\[\[|\]\]|\|', s):
        if m[0] == '[[':
            depth += 1
        elif m[0] == ']]':
            depth -= 1
        elif depth <= 0:
            out.append(s[at:m.start()])
            at = m.end()
    out.append(s[at:])
    return out


def template(m):
    parts = args(m[1])
    name = re.sub(r'\s+', ' ', re.sub(r'<!--.*?-->', '', parts[0]).replace('_', ' ')).strip().lower()
    given = {}
    count = 0
    for p in parts[1:]:
        if k := re.match(r'\s*([\w -]+?)\s*=(?!")', p):
            given[k[1]] = p[k.end():]
        else:
            count += 1
            given[str(count)] = p
    one = given.get('1', '')
    if name == 'ls':
        return 's'
    if name in ('pline', 'right sidenote', 'verse', 'versell', 'stref', 'linenum'):
        n = given.get('verse') or (given.get('2', one) if name == 'verse' else one)
        n = re.sub(r'\D+$', '', squeeze(n))
        return MARK % n if n.isdigit() else ''
    if name in ('hws', 'hyphenated word start'):
        return given.get('2', one)
    if name in ('hwe', 'hyphenated word end'):
        return ''
    if name in PARAGRAPH:
        return '\n\n'
    if name in SPACE:
        return ' '
    if name in SAID:
        return SAID[name]
    if name == 'ppoem':
        s = given.get('1') or '|'.join(p for p in parts[1:] if not re.match(r'\s*(start|end|style|class)\s*=', p))
        s = re.sub(r'(?m)^[:<> ]+|>>>.*$', '', s)
        tight = '' if 'follow' in given.get('start', '') else '\n\n'
        return tight + '<poem>' + s + '</poem>' + ('' if 'follow' in given.get('end', '') else '\n\n')
    if name in ('overfloat left', 'outdent'):
        return one + ' '
    if name in ('chapter', 'heading', 'pseudoheading'):
        return '\n\n' + one + '\n\n'
    if name in ('c', 'center', 'cc', 'csc', 'fine block', 'larger block', 'x-larger block', 'xx-larger block', 'smaller block', 'block center', 'center block', 'bc', 'cb', 'right', 'quote', 'block quote', 'c2'):
        return ('\n\n\x11' + one + '\x12\n\n') if name in ('c', 'center', 'cc', 'csc', 'c2') else '\n\n' + one + '\n\n'
    if name in NOTHING or name.startswith(('#', 'pd-', 'pd/', 'toc ', 'default')):
        if name == '#tag:poem' or name.startswith('#tag:poem'):
            return '<poem>' + one + '</poem>'
        return ''
    if name in SECOND and '2' in given:
        return given['2'] if name != 'lang' else given['2']
    if name == 'sfrac':
        return '/'.join(v for k, v in given.items() if k.isdigit())
    return one


def arg(a, k):
    m = re.search(rf'\b{k}\s*=\s*(?:"([^"]*)"|\'([^\']*)\'|([^\s/>]+))', a)
    return next((x for x in m.groups() if x is not None), None) if m else None


class Wiki:
    def __init__(self, folder):
        self.main, self.scans = (json.load(open(f'{folder}/{f}.json', encoding='utf8')) for f in ('main', 'pages'))
        self.missing = []

    def scan(self, index, n, begin, end, only):
        s = self.scans.get(f'Page:{index}/{n}')
        if s is None:
            self.missing.append((index, n))
            return ''
        s = re.sub(r'<noinclude>.*?</noinclude>', '', s, flags=re.S)
        s = re.sub(r'<includeonly>(.*?)</includeonly>', r'\1', s, flags=re.S)
        name = r'\s*=\s*"?{}"?\s*/>'
        if only or begin or end:
            b, e = only or begin, only or end
            if b:
                found = [(m.end(), re.search(r'<section\s+end' + name.format(re.escape(b)), s[m.end():])) for m in re.finditer(r'<section\s+begin' + name.format(re.escape(b)), s)]
                if found and (only or b == e):
                    return ''.join(s[a:a + x.start()] if x else s[a:] for a, x in found)
                if found:
                    s = s[found[0][0]:]
                elif only:
                    return ''
            if e and (m := re.search(r'<section\s+end' + name.format(re.escape(e)), s)):
                s = s[:m.start()]
        return s

    def text(self, title):
        """The wikitext of a page with the scanned pages in it, page by page."""
        def pages(m):
            a = m[1]
            index, f, t = (arg(a, 'index') or '').replace('_', ' '), arg(a, 'from'), arg(a, 'to')
            left = {int(x) for x in re.findall(r'\d+', arg(a, 'exclude') or '')}
            ns = list(range(int(f), int(t or f) + 1, int(arg(a, 'step') or 1))) if f and f.isdigit() else []
            for x in re.findall(r'(\d+)(?:-(\d+))?', arg(a, 'include') or ''):
                ns += range(int(x[0]), int(x[1] or x[0]) + 1)
            ns = [n for n in ns if n not in left]
            out = ''
            for i, n in enumerate(ns):
                s = self.scan(index, n, arg(a, 'fromsection') if i == 0 else None, arg(a, 'tosection') if i == len(ns) - 1 else None, arg(a, 'onlysection'))
                s = re.sub(r'<section [^>]*/>', '', s).rstrip()
                if re.match(r'\s*<br ?/?>', out[-8:]) or re.search(r'<br\s*/?>$', out):
                    out += '\n' + s
                else:
                    out += ('' if out.endswith('-') and re.match(r'[a-z]', s) else ' ' if out and not s.startswith('\n') else '\n\n' if out else '') + s
            return out
        s = re.sub(r'<pages\b([^>]*?)/?>', pages, self.main[title])
        return re.sub(r'<noinclude>.*?</noinclude>', '', s, flags=re.S)


def plain(s):
    """Wikitext as text: \\n\\n between paragraphs, LINE between verses, MARK for the numbers of lines."""
    s = re.sub(r'<!--.*?-->', '', s, flags=re.S)
    s = s.replace('{{ls}ame', 'same').replace('{{sc|At]}', 'At').replace('</br>', '<br/>').replace('{{pline|490|r}<br', '{{pline|490|r}}<br').replace("{{sic||'lt", "'lt")
    s = re.sub(r'(?i)<ref\b[^>]*/>', '', s)
    s = re.sub(r'(?i)<ref\b[^>]*>.*?</ref>', '', s, flags=re.S)
    s = re.sub(r'\[\[(?:File|Image):(?:[^\[\]]|\[[^\[\]]*\])*\]\]', '', s)
    s = re.sub(r'<(math|score|gallery|table)\b.*?</\1>', '', s, flags=re.S)
    while True:
        t = re.sub(r'\{\{((?:[^{}]|\{(?!\{)|\}(?!\}))*)\}\}', template, s)
        if t == s:
            break
        s = t
    s = re.sub(r'<ref\b[^>]*>.*?</ref>', '', s, flags=re.S)
    s = re.sub(r'(?ms)^\{\|.*?^\|\}', '', s)
    s = re.sub(r'\{\|[| \n]*|\|\}', '', s)
    s = re.sub(r'\[\[(?:Category|File|Image|[a-z]{2,3}):[^\]]*\]\]', '', s)
    s = re.sub(r'\[\[(?:[^\]|]*\|)?([^\]|]*)\]\]', r'\1', s)
    s = re.sub(r'\[(?:https?:)?//\S+\s*([^\]]*)\]', r'\1', s)
    s = re.sub(r'<p\b[^>]*>', '\n\n', s)
    s = re.sub(r"'''''|'''", '', s)
    s = re.sub(r"''((?:(?!\n\s*\n).)*?)''", '\x02\\1\x03', s, flags=re.S).replace("''", '')
    s = re.sub(r'</poem>\s*<poem>', '\n', s)
    s = re.sub(r'<poem[^>]*>(.*?)</poem>', lambda m: '\n\n' + re.sub(r'\n[ \t:]*', LINE, re.sub(r'\n\s*\n', '\n\n', m[1].strip('\n'))).replace(LINE + LINE, '\n\n') + '\n\n', s, flags=re.S)
    s = re.sub(r'<br\s*/?>[ \t]*\n?', LINE, s)
    s = re.sub(rf'{LINE}\s*{LINE}[\s{LINE}]*', '\n\n', s)
    s = re.sub(r'(?m)^[ :]*(=+)[ \t]*([^=\n]+?)[ \t]*\1[ \t]*', r'\n\n\1\2\1\n\n', s)
    s = re.sub(r'</?(?:div|span|small|big|center|sup|sub|u|i|b|em|strong|nowiki|section|references|blockquote|p|li|ul|ol|noinclude|includeonly|onlyinclude|poem|td|tr|table|h|font|s|del)\b[^>]*>', '', s)
    for a, b in (('ﬁ', 'fi'), ('ﬂ', 'fl'), ('ﬀ', 'ff'), ('ﬃ', 'ffi'), ('ﬄ', 'ffl')):
        s = s.replace(a, b)
    s = re.sub(r'\|\d+ ', '', s)
    s = html.unescape(s).replace('\xa0', ' ').replace('\u200b', '').replace('\xad', '')
    return re.sub(r'__[A-Z]+__|\[\[|\]\]', '', s)


def blocks(s):
    out = []
    for p in re.split(r'\n\s*\n|\n(?==)|(?<==)\n|\n(?=[:*#;])', plain(s)):
        p = p.strip(' \n')
        if m := re.fullmatch(r'(=+)\s*(.*?)\s*\1', p, re.S):
            out.append(('h4', squeeze(re.sub('[\x02\x03\x11\x12\x06]', ' ', m[2]))))
            continue
        # A line in the middle of the page is a heading, a whole paragraph there is text.
        if (m := re.fullmatch('\x11([^\x11]*)\x12', p)) and len(m[1]) < 400 and re.search(r'\w', m[1]):
            out.append(('h4', squeeze(re.sub('[\x02\x03\x06]', ' ', re.sub('\x0e\\d+\x0f', '', m[1])))))
            continue
        p = re.sub(f'^[{LINE} :*#;]+|[{LINE} ]+$', '', re.sub('[\x11\x12]', '', p))
        p = re.sub(r'\s*\n\s*', ' ', p)
        if re.search(r'\w', re.sub('\x0e\\d+\x0f', '', p)):
            out.append(('p', p))
    return out


TITLE = re.compile(r'(?:book|chapter|chap\.?|caput|section|tale|satire)\s+(?:[ivxlc]+|the \w+|\d+)\W*', re.I)
LAST = re.compile(r'\W*(?:FINIS|THE END|Errata|\d+em)\W*|.{0,40}\b1[89]\d\d\W*|(?:here )?(?:the )?end of .{0,40}|.*\bthe end of the \w+ book\W*', re.I)


def titled(found):
    """The blocks with those as headings that are titles in the print, too, and without the last lines of a book."""
    out, begun = [], False
    found = [b for b in found if not re.fullmatch(r'\W*(?:\d+em|Corrigenda|Errata)\W*', b[1])]
    for i, (kind, s) in enumerate(found):
        said = re.sub('[\x02\x03]', '', s)
        words = len(re.findall(r'\w+', said))
        if kind == 'p' and LINE not in s.strip(LINE) and not re.search('\x0e', s) and i + 1 < len(found) and not re.fullmatch(r'\W*(?:\d+|[IVXLC]+)\W*', said) and (
                TITLE.fullmatch(said) or words < 40 and not re.search(r'[a-z]', said) and re.search(r'[A-Z]{2}', said) or not begun and words <= 10):
            kind, s = 'h4', squeeze(said)
        elif kind == 'p' and words > 10:
            begun = True
        out.append((kind, s))
    while out and (out[-1][0] == 'h4' or LAST.fullmatch(re.sub('[\x02\x03]', '', out[-1][1])) and len(out) > 1):
        out.pop()
    return out


def shorter(s):
    """A paragraph of over 700 words, or 60 verses, divided at the end of a sentence."""
    out = []
    for p in s.split('\n'):
        verse = LINE in p
        parts, size = [''], 0
        for x in p.split(LINE) if verse else re.split(r'(?<=[.?!;:]) ', p):
            if size >= (40 if verse else 400) and (not verse or re.search(r'[.?!;:]\W*$', parts[-1])):
                parts.append('')
                size = 0
            parts[-1] += (LINE if verse else ' ') * bool(parts[-1]) + x
            size += 1 if verse else len(x.split())
        out += parts if len(parts) > 1 and (p.count(LINE) > 60 if verse else len(p.split()) > 700) else [p]
    return '\n'.join(out)


def gathered(s, words):
    """Paragraphs that follow each other, as the speeches of a play, together until they have so many words. A heading begins anew."""
    out = []
    for p in s.split('\n'):
        if out and len(re.findall(r'\w+', out[-1])) < words and not p.startswith('\x04'):
            out[-1] += '\x0b' + p
        else:
            out.append(p)
    return out


def spoken(texts):
    """The paragraphs of a play, each speech with the name of its speaker above it, as other prints have it."""
    out, begun = [], False
    for t in texts:
        heads, t = re.findall('\x04([^\x05]*)\x05', t), re.sub('\x04[^\x05]*\x05', '', t).strip('\n')
        if not begun:
            # The title stands on several pages of the print.
            title = [h for h in heads if not re.search('[a-z]', h)]
            heads, begun = [h for h in heads if h not in title], True
            if title:
                out.append(HEAD % title[-1])
        for i, h in enumerate(heads):
            if i + 1 < len(heads) or len(h.split()) > 6:
                out.append(f'\x02{h}\x03')
            else:
                t = f'\x02{h}\x03{LINE}{t}'
        out.append(t)
    if len(out) > 1 and out[0].startswith('\x04'):
        out[:2] = [out[0] + '\n' + out[1]]
    return out


def marked(s, step):
    """The text divided where the edition prints the numbers of the lines of the original."""
    out, last, at = [], 0, 0
    for m in re.finditer('\x0e(\\d+)\x0f', s):
        n = int(m[1])
        if n % step or not last < n <= last + 150:
            continue
        # The number stands beside the line; the passage begins with it.
        begin = max(s.rfind(LINE, at, m.start()), s.rfind('\n', at, m.start())) + 1 if LINE in s[at:m.start()] else m.start()
        if begin <= at:
            continue
        # What stands before a printed 1 is the preface.
        out.append((last or ('pr' if n == 1 else 1), s[at:begin]))
        at, last = begin, n
    out.append((last or 1, s[at:]))
    return [(str(n), t) for n, t in out if re.search(r'\w', re.sub('\x0e\\d+\x0f', '', t))]


def passages(work, title, found):
    """The passages of a page of Wikisource: (reference below that of the page, text)."""
    pattern = {k: re.compile(work[k]) for k in ('without', 'skip', 'leave', 'level', 'from', 'to') if k in work}
    found = titled(found)
    if 'from' in pattern and (at := next((i for i, (_, s) in enumerate(found) if pattern['from'].search(s)), None)) is not None:
        found = found[at:]
    if 'to' in pattern and (at := next((i for i, (_, s) in enumerate(found) if i and pattern['to'].search(s)), None)) is not None:
        found = found[:at]
    units, held, skipping = [(None, [])], '', False
    for kind, s in found:
        if kind == 'h4':
            skipping = 'skip' in pattern and bool(pattern['skip'].search(s))
            if not skipping and 'level' in pattern and (m := pattern['level'].search(s)):
                n, last = roman(m[1]), int(units[-1][0] or 0)
                # A misprinted number is the one after the last.
                units.append((str(n if last < n <= last + 5 or not last else last + 1), []))
                held += HEAD % s[m.end():].strip(' .—') if re.search(r'\w', s[m.end():]) else ''
            elif not skipping and not ('without' in pattern and pattern['without'].search(s)):
                held += HEAD % s
        elif not skipping and not ('leave' in pattern and pattern['leave'].search(s)):
            if 'italics' in work and (work['italics'] == 'out' or LINE not in s) and sum(map(len, re.findall('\x02[^\x03]*\x03', s))) > .6 * len(s):
                continue
            units[-1][1].append((held + '\n' if held else '') + s)
            held = ''
    if len(units) > 1:
        # What stands before the first number belongs to it.
        first = units.pop(0)[1]
        units[0][1][:0] = first
    out, way = [], work.get('numbers')
    for unit, texts in units:
        if not texts:
            continue
        s = shorter('\n'.join(spoken(texts) if work.get('speakers') else texts))
        if way == 'marks':
            got = marked(s, work.get('step', 1))
        else:
            s = re.sub('\x0e\\d+\x0f', '', s)
            if way == 'whole':
                got = [('', s)]
            else:
                if 'gather' in work:
                    s = '\n'.join(gathered(s.replace('\x05\n', '\x05'), work['gather']))
                c = Chapter()
                c.blocks = [('p', s if way else s.replace('\x05\n', '\x05'))]
                got = [(n, t.replace('\x0b', '\n')) for n, t in sections(work, c)]
                if way and got[0][0] == '0' and len(got) > 1 and not re.search(r'\w', re.sub('\x04[^\x05]*\x05', '', got[0][1])):
                    got[:2] = [(got[1][0], got[0][1].strip() + got[1][1])]
                if way and got[0][0] == '0':
                    if work.get('before') == 'out' and len(got) > 1:
                        got.pop(0)
                    elif not any(n == '1' for n, _ in got):
                        got[0] = ('1', got[0][1])
        # A number alone on its line is that of the passage; a heading at the end belongs to the next one.
        got = [[n, '\n'.join(p for p in re.sub('\x0e\\d+\x0f', '', t).split('\n') if re.search(r'[^\W\d]|\d[^.\d]', p))] for n, t in got]
        for here, there in zip(got, got[1:]):
            if m := re.search('(?:\x04[^\x05]*\x05\\s*)+$', here[1]):
                here[1], there[1] = here[1][:m.start()].rstrip(), m[0].strip() + '\n' + there[1]
        got = divided([(n, t.replace('\x05\n', '\x05')) for n, t in got if t])
        if 'prefix' in work:
            got = [(n if n.startswith('pr') else work['prefix'] + n, t) for n, t in got]
        out += [('.'.join(x for x in (unit, n) if x) if unit and n and not n[0].isalpha() or not unit or n.startswith('p') else unit + n, t) for n, t in got]
    return out


def prose(s):
    out = ''
    heads = [squeeze(h) for h in re.findall('\x04(.*?)\x05', s, re.S)]
    if re.match('\\s*\x04', s) and heads:
        out += ''.join(f'<head>{escape(h)}</head>\n' for h in re.findall('\x04(.*?)\x05', re.match('\\s*(?:\x04[^\x05]*\x05\\s*)+', s)[0], re.S))
        s = s[re.match('\\s*(?:\x04[^\x05]*\x05\\s*)+', s).end():]
    for p in re.sub('\x04(.*?)\x05', '\n\x02\\1\x03\n', s, flags=re.S).split('\n'):
        p = escape(squeeze(p).strip(LINE + ' '))
        if not re.search(r'\w', p):
            continue
        p = re.sub(f' *{LINE} *', '<lb/>', re.sub(r'[{}]|&lt;(?! )', '', p))
        p = p.replace('\x02', '<hi rend="italic">').replace('\x03', '</hi>')
        if re.search(r'</hi>', re.sub(r'<hi rend="italic">[^<]*(?:<lb/>[^<]*)*</hi>', '', p)) or p.count('<hi') != p.count('</hi>'):
            p = re.sub(r'</?hi[^>]*>', '', p)
        out += f'<p>{p}</p>\n'
    return out


def convert(work, wiki):
    """The TEI of a work, and how many passages it has."""
    tree, seen = {}, []
    for ref, title in work['pages']:
        for n, s in passages(work, title, blocks(re.sub(work['remove'], '', wiki.text(title), flags=re.S) if 'remove' in work else wiki.text(title))):
            whole = f'{ref}.{n}' if ref and n and (n[0].isdigit() or re.match(r'[pc]\d', n)) else ref + n
            assert whole not in seen, (work['id'], whole)
            seen.append(whole)
            at = tree
            for part in whole.split('.')[:-1]:
                at = at.setdefault(part, {})
            at[whole.split('.')[-1]] = s

    def write(at, depth):
        out = ''
        for n, x in at.items():
            if isinstance(x, dict):
                out += f'<div type="textpart" subtype="{"book" if depth == 0 else "chapter"}" n="{n}">\n{write(x, depth + 1)}</div>\n'
            else:
                out += f'<div type="textpart" subtype="section" n="{n}">\n{prose(x)}</div>\n'
        return out

    return header(work) + write(tree, 0) + '</div>\n</body></text>\n</TEI>\n', len(seen)


def header(work):
    people = ''.join(f'<editor role="translator">{escape(p)}</editor>' for p in work.get('translators', []))
    return f'''<?xml version="1.0" encoding="UTF-8"?>
<TEI xmlns="http://www.tei-c.org/ns/1.0">
<teiHeader><fileDesc>
<titleStmt><title>{escape(work['title'])}</title><author>{escape(work['author'])}</author>{people}</titleStmt>
<publicationStmt><availability><licence target="https://creativecommons.org/publicdomain/mark/1.0/">Public domain</licence></availability></publicationStmt>
<sourceDesc><bibl>{escape(work['source'])}</bibl><bibl>Transcribed and proofread by the volunteers of Wikisource: {escape(work['wikisource'])}</bibl></sourceDesc>
</fileDesc>
<encodingDesc><p>Made by tool/wikisource_tei.py of CrispFolio from the dump of en.wikisource.org of 1 December 2026.
Introductions and notes are left out. Divisions p1, p2 are paragraphs, counted by the program;
c1, c2 are the chapters of the translation, where the original is cited by other numbers;
38b, 38c are the parts of a long passage 38.</p></encodingDesc>
</teiHeader>
<text xml:lang="eng"><body>
<div type="translation" xml:lang="eng">
'''


def main():
    source, out, only = sys.argv[1], sys.argv[2], sys.argv[3:]
    works = json.load(open(f'{HERE}/wikisource_works.json', encoding='utf8'))['works']
    wiki = Wiki(source)
    for work in works:
        if only and not any(o in work['id'] for o in only):
            continue
        wiki.missing = []
        tei, count = convert(work, wiki)
        path = f"{out}/{work['file']}"
        os.makedirs(os.path.dirname(path), exist_ok=True)
        open(path, 'w', encoding='utf8').write(tei)
        print(work['id'], count, 'passages', f'{len(wiki.missing)} pages missing' if wiki.missing else '')


if __name__ == '__main__':
    main()
