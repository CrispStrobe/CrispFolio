"""Generate the small offline faces for East Asian Bible titles with fonttools.

Pass the unmodified NotoSansSC[wght].ttf from google/fonts at
a85815a42757630ce188fdad368c2dfc444d4773, directory ofl/notosanssc, followed by
NotoSansKR[wght].ttf from ofl/notosanskr at
b38c5c93af322c45f633e17ac440ec1e6c94d489.
"""
from hashlib import sha256
from pathlib import Path
import re
import sys

from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

ROOT = Path(__file__).resolve().parents[1]
CATALOGUE = ROOT / 'packages/folio_import/lib/src/catalogue/critical.dart'
OUTPUT = ROOT / 'app/assets/fonts/EditionTitles.ttf'


def build(source, name, chars, digest):
    if sha256(source.read_bytes()).hexdigest() != digest:
        raise ValueError(f'Wrong font revision for {name}')
    if not chars:
        raise ValueError('No matching edition titles found')
    face = TTFont(source, recalcTimestamp=False)
    options = subset.Options()
    options.layout_features = []
    options.hinting = False
    options.name_IDs = ['*']
    selector = subset.Subsetter(options)
    selector.populate(text=''.join(sorted(chars)))
    selector.subset(face)
    instantiateVariableFont(face, {'wght': 400}, inplace=True)
    for record in face['name'].names:
        value = {1: name, 2: 'Regular', 3: f'{name} Regular',
                 4: f'{name} Regular', 6: name.replace(' ', '') + '-Regular',
                 16: name, 17: 'Regular'}.get(record.nameID)
        if value:
            record.string = value.encode(record.getEncoding())
    if set(face.getBestCmap()) != set(map(ord, chars)):
        raise ValueError('Missing title glyphs')
    face.save(OUTPUT.with_name(name.replace(' ', '') + '.ttf'))


if __name__ == '__main__':
    titles = CATALOGUE.read_text(encoding='utf8')
    build(Path(sys.argv[1]), 'Edition Titles', set(re.findall(r'[\u3400-\u9fff]', titles)),
          'a3041811a78c361b1de50f953c805e0244951c21c5bd412f7232ef0d899af0da')
    build(Path(sys.argv[2]), 'Edition Kana Hangul',
          set(re.findall(r'[\u3040-\u30ff\uac00-\ud7af]', titles)),
          '194018e6b2b293a7964f037b25c0249ce1418bc9ab3c971060a03aa57861e252')
