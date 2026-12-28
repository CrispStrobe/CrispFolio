"""Counts the words of all volumes together, and those of proofread texts: lex.py FOLDER of XML files …. Makes words.json."""

import re, glob, collections, json, html, sys
from hocr import WORK


def words(s):
    return re.findall('[A-Za-zÄÖÜäöüß]+', s)


def main():
    read, good = collections.Counter(), collections.Counter()
    # ocr_txt/ holds volumes that were read without the places of their letters; they only count words
    pages = {
        f.split('ocr_txt/')[-1].split('ocr/')[-1]: f
        for d in ('ocr_txt', 'ocr')
        for f in glob.glob(f'{WORK}/{d}/*/*.txt')
        if not f.endswith('.part.txt')
    }
    for f in pages.values():
        s = open(f, encoding='utf8').read().replace('ſ', 's')
        read.update(words(re.sub(r'[⸗¬=\-—]\s*\n(?=[a-zäöüß])', '', s)))
    for d in sys.argv[1:]:
        for f in glob.glob(d + '/*.xml'):
            good.update(words(re.sub('<[^>]+>', ' ', html.unescape(open(f, encoding='utf8').read()))))
    if not good:
        sys.exit('lex.py needs the folder of the proofread texts: without them right words are taken for misread ones')
    json.dump([read, good], open(WORK + '/words.json', 'w'), ensure_ascii=False)
    print(sum(read.values()), len(read), sum(good.values()), len(good))


if __name__ == '__main__':
    main()
