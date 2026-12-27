"""What French Wikisource writes otherwise than the English one, for wikisource_tei.py."""
import re

from early_tei import roman

MARK, BREAK = '\x0e%s\x0f', '<br/>'
HEADING = '\n\n\x11%s\x12\n\n'
# Templates that only move or space, that lead to notes or other pages, or that hold what is not of the text.
NOTHING = set('''textquality table chapitrenav nav navigationbilingue titre voir homonymes voir traductions voir éditions références export interwiki-info
modernisation option interprojet titremodifié autreversion œuvre éditions traductions validé ancre ancre+ refa refancre refl refn nlg iwpage lienpline
points caché elzevir sdt séparateur séparateur4 séparateurdetexte séparateur de points sep sep4 — - -- --- ---- * astérisque p début p fin
p début de page p fin de page p de fin p de début marge note marginale numérotation accolade note de bas de page catégorie basepagename subpagename pagename
fairetoc filet toc table des matières d droite personnages acteurs séquence interligne* sautdepage page blanche pages éditeur image fad'''.replace('\n', ' ').split(' '))
NOTHING |= {'voir homonymes', 'voir traductions', 'voir éditions', 'p début', 'p fin', 'p début de page', 'p fin de page', 'séparateur de points', 'note marginale', 'table des matières'}
HEADINGS = {'c', 'centré', 't2', 't3', 't4', 'tsp', 'titreindexé', 'petittitre', 'g', 'ptitre'}
PARAGRAPH = {'interligne', 'il', 'brn', 'saut de ligne', 'nop', 'alinéa'}
ORDINAL = re.compile(r'(\d+|[IVXLC]+)(e|er|re|o)')


def spaced(*parts):
    return ' '.join(p for p in parts if p)


def french(name, given):
    one, two = given.get('1', ''), given.get('2', '')
    if name in ('personnage', 'personnaged'):
        # What the speaker does stands behind the name.
        return HEADING % ('\x10' + one.strip()) + (f"''{given['3'].strip()}''\n\n" if name.endswith('d') and given.get('3', '').strip() else '')
    if name in ('p', 'estienne'):
        n = (one + (two if name == 'estienne' else '')).replace(' ', '').lower()
        return MARK % n if re.fullmatch(r'\d+[a-e]?', n) else ''
    if name == 'verset':
        return '\n\n' + MARK % given.get('verset', given.get('verse', '')).strip()
    if name in ('pli', 'plinoal'):
        return MARK % one if one.isdigit() else ''
    if name == 'nvd':
        return MARK % one if one.isdigit() else ''
    if name == 'ancrecuf':
        return MARK % f'{roman(one)}.{two}' if two.isdigit() else ''
    if name in ('ancre+', 'motancre'):
        return one
    if name == 'ancre':
        return two
    if name in NOTHING or name.startswith((':', '#lst', 'chercher', 'page:')):
        return ''
    if name in ('tiret', 'tiret2'):
        return one + two if name == 'tiret' else ''
    if name in ('acte', 'scène'):
        return HEADING % f'{name.upper()} {one}'
    if name in HEADINGS:
        return HEADING % one
    if name in PARAGRAPH:
        return '\n\n' + (one if name == 'alinéa' else '')
    if name in ('br0', 'br'):
        return BREAK
    if name in ('lié', 'em', 'espace', 'e'):
        return 'e' if name == 'e' else ' '
    if name in ('er', 're', 'o', 'es', 'os', 'nd'):
        return {'o': '°', 'os': '°'}.get(name, name)
    if m := ORDINAL.fullmatch(name.upper()[:-1] + name[-1:] if name[-1:] in 'eo' else name.upper()[:-2] + name[-2:]):
        return m[1] + ('°' if m[2] == 'o' else m[2])
    if name in ('corr', 'sic2', 'erratum'):
        return two or one if name != 'sic2' else one
    if name == 's':
        return one.upper() + 'e siècle'
    if name == 'pg':
        return spaced('p.', one)
    if name in ('n°', '§'):
        return spaced(name, one)
    if name in ('an', 'didascalie', 'di', 'alinéanégatif', 'sa', 'citation', 'note', 'épigraphe', 'bloc centré', 'a'):
        # A line in the middle of the page says what the actors do, or which part of a song it is.
        return f"\n\n''{one}''\n\n" if name in ('didascalie', 'di') and "''" not in one else f'\n\n{one}\n\n'
    if name == 'sa/o':
        return '\n\n' + one
    if name in ('poem', 'pom'):
        return '\n\n' + (one if '<poem' in one else '<poem>' + re.sub(r'<br\s*/?>\n?', '\n', one) + '</poem>') + '\n\n'
    if name == 'accolade(':
        return spaced(one, re.sub(r'<br\s*/?>', ' ', two))
    if name in ('roi', 'm.', 'mme', 'mm.', 'mlle', 'unité'):
        return spaced(*([one, two] if name in ('roi', 'unité') else [name[0].upper() + name[1:].replace('m.', 'M.').replace('mM', 'MM'), one]))
    if name == 'sp':
        return two
    if name in ('lang', 'polytonique', 'grec'):
        return given.get('texte') or given.get('3') or two or one
    if name in ('coloré', 'couleur'):
        return two
    if name in ('nec', 'vl', 'uc', 'lc', 'rom', 'rom-maj', 'rom-min', 'romain', 'nombre en romain', 'taille', 't', 'sc', 'esp', 'sct', 'abréviation', 'abr', 'abbr', 'sa/f', 'initiale',
                'lettrine', 'petites capitales', 'nobr', 'tab', 'hanzi150', 'ordinal', 'marge-poem', 'exp', 'm', 'i', 'b'):
        return re.sub(r'(?:^|(?<=>))[^<]*', lambda m: m[0].upper(), one) if name == 'uc' else one
    if name.endswith('.') and not one:
        # An abbreviation, such as {{av. J.-C.}}.
        return name.replace('j.-c.', 'J.-C.')
    if name in ('j.-c.', 'av. j.-c.', 'ap. j.-c.'):
        return name.replace('j.-c.', 'J.-C.')
    return None
