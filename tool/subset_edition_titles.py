"""Generate the small offline face for Chinese Bible titles with fonttools.

Pass the unmodified NotoSansSC[wght].ttf from google/fonts at
a85815a42757630ce188fdad368c2dfc444d4773, directory ofl/notosanssc.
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


def main(source):
    if sha256(source.read_bytes()).hexdigest() != 'a3041811a78c361b1de50f953c805e0244951c21c5bd412f7232ef0d899af0da':
        raise ValueError('Wrong Noto Sans SC revision')
    chars = set(re.findall(r'[\u3400-\u9fff]', CATALOGUE.read_text(encoding='utf8')))
    if not chars:
        raise ValueError('No Chinese edition titles found')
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
        value = {1: 'Edition Titles', 2: 'Regular', 3: 'Edition Titles Regular',
                 4: 'Edition Titles Regular', 6: 'EditionTitles-Regular',
                 16: 'Edition Titles', 17: 'Regular'}.get(record.nameID)
        if value:
            record.string = value.encode(record.getEncoding())
    if set(face.getBestCmap()) != set(map(ord, chars)):
        raise ValueError('Missing title glyphs')
    face.save(OUTPUT)


if __name__ == '__main__':
    main(Path(sys.argv[1]))
