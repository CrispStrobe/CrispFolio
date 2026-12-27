"""What German Wikisource writes otherwise than the English one, for wikisource_tei.py."""

import re

MARK, HEADING = '\x0e%s\x0f', '\n\n\x11%s\x12\n\n'
# Templates that lead to notes or other pages, or that hold what is not of the text.
NOTHING = (
    set(
        '''textdaten kapitel seite anker cref blocksatzstart blocksatzend references linie line tristar gbs ia mdz leereseite pagedefeinzv przu fstart fend idt idt2 0
personendaten inhaltsverzeichnis prettytable ohne scan zitierempfehlung seitenstatus2 anno'''.replace(
            '\n', ' '
        ).split(
            ' '
        )
    )
    | {'ohne scan'}
)
# Erster, zweites, dreizehnte, einundzwanzigster …
UNITS = 'ein zwei drei vier fünf sechs sieben acht neun'.split()
WORDS = 'erste zweite dritte vierte fünfte sechste siebente achte neunte zehnte elfte zwölfte dreizehnte vierzehnte fünfzehnte sechzehnte siebzehnte achtzehnte neunzehnte'.split()
WORDS += [u + t for t in ('zwanzigste', 'dreißigste') for u in [''] + [x + 'und' for x in UNITS]]
ORDINALS = {w + e: n for n, w in enumerate(WORDS, 1) for e in ('', 'r', 's')} | {
    w + e: n for w, n in (('eilfte', 11), ('sechszehnte', 16), ('siebenzehnte', 17)) for e in ('', 'r', 's')
}
PAGE = re.compile(r'\{\{\s*(SeitePR1?|PoemPR|SeiteLST)\s*\|[^|{}]*\|([^|{}]+?)\s*(?:\|([^|{}]*))?\}\}\s*')


def german(name, given):
    one = given.get('1', '')
    if name in NOTHING or name.startswith(('sortierung', 'defaultsort')):
        return ''
    if name == 'zeile':
        return MARK % one.strip() if one.strip().isdigit() else ''
    if name in ('center', 'linecentersize', 'headline'):
        text = one if name == 'center' else next((given[k] for k in ('3', '4') if given.get(k, '').strip()), '')
        return HEADING % text if text.strip() else ''
    if name in ('polytonisch', 'sperrschrift', 'kapitaelchen', 'right', 'left'):
        return one
    return None


def joined(before, after):
    """Two pages of a print: the text goes on, unless a sentence has ended and a number, a speaker or a heading follows."""
    if not before:
        return after
    end = re.search(
        r'''(?:[.?!:“"»)]|-|–|</poem>|\}\})\s*(?:'')?$''', re.sub(r'<ref\b.*?</ref>|<ref[^>]*/>|\{\{PRZU\}\}', '', before, flags=re.S).rstrip()
    )
    new = re.match(r"\s*(?:\d+\. |'''|<poem|\{\{(?:LineCenterSize|Center|center|Zeile)|<div)", after) or after.startswith('\n')
    if re.search(r'</poem>\s*(?:\{\{PRZU\}\})?\s*$', before) and re.match(r'\s*<poem', after):
        return before.rstrip() + '\n' + after.lstrip()
    if re.search(r'\w-$', before) and re.match(r'[a-zäöü]', after):
        return before[:-1] + after
    return before + ('\n\n' if end and new else ' ') + after.lstrip()


def page_list(title):
    """`Seite:Name %03d.gif:95-158` stands for these pages, which no page of its own puts together."""
    m = re.fullmatch(r'Seite:(.*%0?\d*d.*):(\d+)-(\d+)', title)
    return m and '\n'.join('{{SeitePR|%d|%s}}' % (n, m[1] % n) for n in range(int(m[2]), int(m[3]) + 1))


def text(wiki, title):
    """The wikitext of a page, or of `one + another`, with the pages of the print in it."""
    return '\n\n'.join(clean(whole(wiki, page_list(t) or wiki.main[t])) for t in title.split(' + '))


def whole(wiki, s):
    out, at = '', 0
    if (m := PAGE.search(s)) and 'Editionsrichtlinien' in s[: m.start()]:
        # What the volunteers say about the work.
        at = m.start()
    for m in PAGE.finditer(s):
        if s[at : m.start()].strip():
            out += '\n\n' + s[at : m.start()].strip() + '\n\n'
        page = wiki.scans.get('Seite:' + m[2].replace('_', ' '))
        at = m.end()
        if page is None:
            wiki.missing.append(m[2])
            continue
        page = re.sub(r'<noinclude>.*?</noinclude>', '', page, flags=re.S)
        if m[3]:
            found = re.search(
                r'<section\s+begin\s*=\s*"?%s"?\s*/>(.*?)(?:<section\s+end\s*=\s*"?%s"?\s*/>|\Z)' % ((re.escape(m[3]),) * 2), page, re.S
            )
            page = found[1] if found else page
        elif sections := re.findall(r'<section\s+begin\s*=\s*"?text"?\s*/>(.*?)<section\s+end\s*=\s*"?text"?\s*/>', page, re.S):
            page = '\n'.join(sections)
        page = re.sub(r'<section [^>]*/>', '', page)
        out = joined(out, page.rstrip()) if m[1] != 'SeiteLST' else out
    return out + s[at:]


# What stands in the middle of a line.
CENTRE = re.compile(r'<div[^>]*(?:align="?center|text-align:\s*center)[^>]*>((?:(?!</?div).|<div(?:(?!</?div).)*</div>)*)</div>', re.S)


def clean(s):
    """The frame of a page away, and what stands in the middle of a line as a heading."""

    def heading(m):
        words = re.sub(r'<ref\b.*?</ref>|<ref[^>]*/>', '', m[1], flags=re.S)
        if len(re.sub("<[^>]*>|'''?", '', words)) > 450 or '{{' in words or not re.search(r'\w', words):
            return m[1] if '{{' in words else m[0]
        line = re.sub(r'\s+', ' ', re.sub("</?div[^>]*>|<br ?/?>|'''|</?big>|</?tt>", ' ', words)).strip()
        inside = s.rfind('<poem', 0, m.start()) > s.rfind('</poem', 0, m.start())
        return ('</poem>' if inside else '') + '\n\n{{Center|1=%s}}\n\n' % line + ('<poem>' if inside else '')

    s = re.sub(r'(?m)^(?:\{\|.*|\|\}|\|-.*|\|\s*(?:width|valign|style)=[^|]*\|)\s*$', '', s)
    s = re.sub(r'\[\[(?:Kategorie|Bild|Datei|Image|File):(?:[^\[\]]|\[\[[^\]]*\]\])*\]\]|\[\[[a-z]{2,3}:[^\]]*\]\]', '', s)
    # The numbers of the pages.
    s = re.sub(r"<span[^>]*>\s*\['*\d+'*\]\s*</span>\s*", '', s)
    # A note between a word and its comma; the old hyphen.
    s = re.sub(r'\s+(?=(?:<ref\b[^>]*/>|<ref\b[^>]*>(?:(?!</ref>).)*</ref>)\s*[,.;:?!])', '', s, flags=re.S)
    s = re.sub(r'(?<=\w)= (?=(?:und|oder)\b)', '- ', s)
    s = re.split(r'(?m)^==\s*(?:Anmerkungen|Einzelnachweise|Editionsrichtlinien)', s)[0]
    return re.sub(r'<poem>\s*</poem>', '', CENTRE.sub(heading, s))
