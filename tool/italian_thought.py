#!/usr/bin/env python3
"""Makes TEI of whole printed volumes of Italian philosophy and theology, and of old Italian translations, that the
volunteers of the Italian Wikisource compared with the scans, page by page, with the printed numbers and the notes.

The input is a JSON file {title: wikitext} of the scanned pages from the dump of it.wikisource.org; the volumes are
listed in italian_thought_works.json. Each page is first written with the templates that french_thought.py knows; it
makes the TEI. Left out are running heads, pictures, tables of contents, and what editors of our time added.

    python3 tool/italian_thought.py <pages.json> <folder for the TEI files> [id…]
"""
import json
import os
import re
import sys
from collections import Counter
from multiprocessing import Pool

import french_thought
import wikisource_tei
from early_tei import HERE, escape
from french_thought import HEAD, NESTED, NOTE, OF, SPEAKER, VERSE, WORDS, heading, spaced, verse

CONTENTS = {'vi', 'vi2', 'vi3', 'vi/1', 'vi/2', 'voceindice', 'rigaindice', 'rigaindice2', 'tesoro1', 'rigaindice/cinquepiaghe', 'rigaindice/discorsi-2', 'riga indice'}
# What only moves, draws a line, or is there for the volunteers.
EMPTY = set('''r|o|np|ms|cs|fi|freedimg|immagine|immagine da inserire|capolettera immagine|ldc2|linkpagineindice|allineatore|inizio pagina|iniziopagina|hidden|graffa|sezione note|note|tablestyle|ts
interprogetto|conteggio pagine|zbpagina commento|pagina|iwpagesection|iwpage/sandbox|dotted|dotted2|template:laterza e figli|laterza e figli|pr1|pr3|block|1|tf'''.replace('\n', '|').split('|'))
PARAGRAPH = set('''rule|ruleleft|hr|nop|vs|no rientro|noindent|ni|nessunaindentatura|indentinverso|fine paragrafo|fine blocco|colonna|altracolonna|finecolonna|colonna/1di2|colonna/2di2|colonna/fine
blocco centrato/inizio|blocco centrato/fine|asterism|asterismo|asterischi|rp|rigapunteggiata|riga punteggiata|puntini|ct/inizio|ct/fine|interruzione'''.replace('\n', '|').split('|'))
CENTRED = {'ct', 'centrato', 'center', 'c', 'centra'}
BLOCKS = {'a destra', 'right', 'left', 'blocco centrato', 'blocco a destra', 'blocco a sinistra', 'smaller block', 'sb', 'type block', 'x-larger block', 'larger block'}
SPACE = {'spazi', 's', 'gap', 'nbsp', 'z', 'tab', 'ti', 'teatroinizio', 'loop', 'zbpensiero'}
# What stands between the braces is the text, in one size or another.
WHOLE = set('''sc|larger|x-larger|xx-larger|xxx-larger|smaller|x-smaller|xx-smaller|type|spaziato|#spaziato|capolettera|capoletteravar|nowrap|pg|rnp1|alt|calt|??|sans-serif|rosso|blu|datagiorno|annotesto
sp|cancellato|zbpagina|link pagina|flr|span|gr1|greek|greco'''.replace('\n', '|').split('|'))
# A link, and the words that are printed.
LINKS = {'autorecitato', 'ac', 'testocitato', 'tc', 'wl', 'wi', 'w', 'testoassente', '§', '§§', 'rnp', 'ldc', 'lc'}
unknown = Counter()


def local(name, given):
    name = name.strip('{} ')
    one, two, three = (given.get(k, '') for k in '123')
    if name in ('pt', 'ec'):
        # The whole word stands where it begins, before the next page; a misprint as the volunteers corrected it.
        return two
    if name == '#tag:ref':
        # A note to a note.
        return f' ({one.strip()})'
    if name in CONTENTS or name in EMPTY or name.startswith(('pagina:', '#section', '#tag:references', ':', 'template:')):
        return ''
    if name in PARAGRAPH or name == 'outdent':
        return '\n\n' + (one if re.search(r'[^\W\d_]{3}', one) else '')
    if name in CENTRED:
        return heading(one)
    if name == 'indentatura':
        return '\n\n' + (given.get('testo') or two) + ('\n\n' if given.get('testo') or two else '')
    if name == 'indent':
        return '\n\n' + two + '\n\n'
    if name in BLOCKS:
        return '\n\n' + one + ('\n\n' if one.strip() else '')
    if name in ('annotazione a lato', 'annotazione a lato sin', 'annotazioni a lato', 'nl'):
        words = re.sub(f'[{"".join(HEAD)}\\s]+', ' ', one).strip()
        return f'{WORDS[0]}m{OF}{words}{WORDS[1]}' if words else ''
    if name in ('poem', 'poemf', 'mlb', 'multiline block', '#tag:poem'):
        return one if VERSE[0] in one else verse(re.sub(r'</?poem[^>]*>', '', one))
    if name == 'greco da controllare' or name == 'testo greco':
        # The volunteers say so where nobody has typed the Greek, or nobody compared it.
        return f'{WORDS[0]}grc{OF}{one}{WORDS[1]}' if re.search('[α-ω]', one) else '[testo greco]'
    if name in ('greek', 'greco', 'gr1'):
        return f'{WORDS[0]}grc{OF}{one}{WORDS[1]}' if one.strip() else ''
    if name == 'lang':
        return f'{WORDS[0]}{one.strip()}{OF}{two}{WORDS[1]}' if re.fullmatch('[a-z]{2,3}', one.strip()) and one.strip() != 'it' else two
    if name in ('nota separata', 'ns'):
        # The sign of a note that stands at the end of the volume.
        sign = (given.get('n') or two if name == 'nota separata' else one).strip('() ')
        return f' ({sign})' if sign else ''
    if name in ('nota', 'nota/l', 'nota separata/sandbox'):
        return two if name != 'nota separata/sandbox' else ''
    if name == 'v':
        return (three or two).strip() + ' '
    if name == 'clink':
        return three
    if name == 'zblink':
        return given.get('visualizza') or (f'{one}, {two}' if two.strip() else one)
    if name == 'zbpagina':
        # The page of Leopardi's manuscript, by which everybody cites the work.
        return one if two.strip() == 'no' else f' ({one}) '
    if name in LINKS:
        return two if two.strip() else one if name not in ('§', 'wl', 'wi') else ''
    if name == 'sd':
        return spaced(one, two)
    if name == 'var':
        return three or two or one
    if name in ('sole', 'luna', 's lunga', '»', '!'):
        return {'sole': '☉', 'luna': '☽', 's lunga': 's', '»': '»', '!': '|'}[name]
    if name == 'fiaschi.djvu/link':
        return max(given.values(), key=len, default='')
    if name in SPACE:
        return ' '
    if name in ('autoreignoto', 'blocco'):
        return one
    if name == 'personaggio':
        return SPEAKER[0] + one.strip() + SPEAKER[1]
    if name in WHOLE:
        return one
    unknown[name] += 1
    return None


def titled(s):
    """A page whose templates have the names that french_thought.py looks for, before it reads any."""
    s = re.sub(r'(?i)\{\{\s*RigaIntestazione\s*\|', '{{nr|', s)
    s = re.sub(r'(?i)\{\{\s*(?:VoceIndice|Vi2|Vi3|Vi/1|Vi/2|Vi|RigaIndice2?|Tesoro1|RigaIndice/\w[\w-]*)\s*(?=[|\n])', '{{tm', s)
    # Words of Favaro below the page that the volunteers show there only.
    s = re.sub(r'(?i)\{\{\s*Vp\s*\|', '{{note|', s)
    s = re.sub(r'(?i)\{\{\s*ref\s*\|', '{{note|', s)
    s = re.sub(rf'(?is)\{{\{{\s*(?:FI|FreedImg)\s*\|({NESTED})\}}\}}', lambda m: caption(m[1]), s)
    s = re.sub(r'(?i)\[\[Immagine:', '[[File:', s)
    s = s.replace('{{#[tag:ref|', '{{#tag:ref|').replace('\ufeff', '')
    # The apostrophe before words in italics: dell'''Iliade''.
    s = re.sub(r"(?i)\b([dl]|un|\w*ll|\w*gl|quest)'''(?=[^'\n]{2,60}''(?!'))", r"\1’''", s)
    s = re.sub(r'\{\{\s*(?:rl|[Rr]oman)\s*\|\s*(\d+)\s*\}\}', lambda m: french_thought.lower(int(m[1])), s)
    s = re.sub(r'(?i)</?(?:dl|dd|dt|up)>|</section [^>]*>', ' ', s)
    s = re.sub(r'(?i)<br\s[^<>]*>', '<br />', s)
    # A template that begins at the end of a line of verse.
    s = re.sub(r'(?is)<poem\b[^>]*>.*?</poem>', lambda m: re.sub(r'\|[ \t]*\n', '|', m[0]), s)
    # Two line breaks or more stand between paragraphs.
    return re.sub(r'(?i)(?:<br\s*/?>[ \t]*\n?[ \t]*){2,}', '\n\n', s)


def caption(s):
    m = re.search(r'(?s)\bcaption\s*=\s*(.*?)\s*(?=\|\s*[\w -]+=|\Z)', s)
    return f'\n\n{m[1]}\n\n' if m and len(re.sub(r'\{\{[^{}|]*|\W', '', m[1])) > 40 else ''


def section(scans):
    """{{nsb|…|page|name}}: a note that stands at the end of the volume and that the volunteers put below the page."""
    prefix = next(iter(scans)).rsplit('/', 1)[0]

    def found(m):
        page, name = (x.strip() for x in m[1].split('|')[1:3])
        return french_thought.part(scans.get(f'{prefix}/{page}', ''), name) or french_thought.part(scans.get(f'{prefix}/{page}', ''), f's{name}')
    return {t: re.sub(r'(?i)\{\{\s*nsb((?:\|[^{}|]*){3,})\}\}', found, s) for t, s in scans.items()}


def older(text, notes):
    """The text without the headings and notes that a modern editor put between brackets."""
    for n, note in enumerate(notes):
        if re.fullmatch(r'\s*\[[^\]]*\]\W*|.*\[(?:Ed|N\. d\. E)\.\]\W*', note, re.S):
            text = text.replace(f'{NOTE[0]}{n}{NOTE[1]}', '')
    return re.sub(f'{HEAD[0]}\\s*\\[[^\\]{HEAD[1]}]*\\]\\s*{HEAD[1]}', '', text), notes


def header(work):
    lang = {'it': 'ita', 'la': 'lat'}[work.get('language', 'it')]
    people = ''.join(f'<editor role="translator">{escape(p)}</editor>' for p in work.get('translators', []))
    people += ''.join(f'<editor>{escape(p)}</editor>' for p in work.get('editors', []))
    return f'''<?xml version="1.0" encoding="UTF-8"?>
<TEI xmlns="http://www.tei-c.org/ns/1.0">
<teiHeader><fileDesc>
<titleStmt><title>{escape(work['title'])}</title><author>{escape(work['author'])}</author>{people}</titleStmt>
<publicationStmt><availability><licence target="https://creativecommons.org/publicdomain/mark/1.0/">Public domain</licence></availability></publicationStmt>
<sourceDesc><bibl>{escape(work['edition'])}</bibl><bibl>Transcribed and proofread by the volunteers of Italian Wikisource: https://it.wikisource.org/wiki/Indice:{escape(work['index'].replace(' ', '_'))}</bibl></sourceDesc>
</fileDesc>
<encodingDesc><p>Made by tool/italian_thought.py of CrispFolio from the dump of it.wikisource.org of 1 December 2026.
Running heads, pictures and tables of contents are left out{', and so are the preface and the notes of the modern editor' if work.get('modern') else ''}.{' [pagina mancante] stands for a printed page whose words the transcription does not have.' if work.get('missing') else ''}</p></encodingDesc>
</teiHeader>
<text xml:lang="{lang}"><body>
'''


def make(job):
    work, scans, path = job
    wikisource_tei.LOCAL = local
    unknown.clear()
    scans = {t.replace('Pagina:', 'Page:', 1): titled(s) for t, s in section(scans).items()}
    for n in work.get('missing', []):
        # The volunteers saved the text of another page here.
        scans[f"Page:{work['index']}/{n}"] = re.sub(r'(?s)(</noinclude>).*', r'\1[pagina mancante]', scans[f"Page:{work['index']}/{n}"], count=1)
    text, notes, left, agree = french_thought.volume(work, scans)
    if work.get('modern'):
        text, notes = older(text, notes)
    s = header(work) + french_thought.tei(work, text, notes) + '\n</body></text>\n</TEI>\n'
    rest = re.findall(r'\[\[.{0,40}|<ref.{0,30}|&lt;/?[a-z].{0,20}|[\ue000-\ue008\x02-\x08\x0b-\x1f].{0,20}', s)
    s = re.sub(r'[\ue000-\ue008\x02-\x08\x0b\x0c\x0e-\x1f]', '', s)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    open(path, 'w', encoding='utf8').write(s)
    return work['id'], len(s.encode()), dict(left), dict(agree), dict(unknown), rest


def main():
    source, out, only = sys.argv[1], sys.argv[2], sys.argv[3:]
    works = json.load(open(f'{HERE}/italian_thought_works.json', encoding='utf8'))['works']
    scans = {}
    for t, s in json.load(open(source, encoding='utf8')).items():
        scans.setdefault(t[7:].rsplit('/', 1)[0], {})[t] = s
    jobs = [(w, scans[w['index']], f"{out}/{w['file']}") for w in works if not only or w['id'] in only]
    with Pool(4) as pool:
        for done in pool.imap(make, jobs):
            print(json.dumps(done, ensure_ascii=False))


if __name__ == '__main__':
    main()
