"""Counts the words of all volumes together, and those of proofread texts: lex.py [FOLDER of XML files …]. Makes words.json."""

import re, glob, collections, json, html, sys
from hocr import WORK


def words(s):
    return re.findall('[A-Za-zÄÖÜäöüß]+', s)


def main():
    read, good = collections.Counter(), collections.Counter()
    for f in glob.glob(WORK + '/ocr/*/*.txt'):
        s = open(f, encoding='utf8').read().replace('ſ', 's')
        read.update(words(re.sub(r'[⸗¬=\-—]\s*\n(?=[a-zäöüß])', '', s)))
    for d in sys.argv[1:]:
        for f in glob.glob(d + '/*.xml'):
            good.update(words(re.sub('<[^>]+>', ' ', html.unescape(open(f, encoding='utf8').read()))))
    json.dump([read, good], open(WORK + '/words.json', 'w'), ensure_ascii=False)
    print(sum(read.values()), len(read), sum(good.values()), len(good))


if __name__ == '__main__':
    main()
