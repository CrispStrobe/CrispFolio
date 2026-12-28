"""List the words of a finished work that neither the German dictionary nor Wikisource knows: `unknown.py VOLUME TEI WORDS.json`.

WORDS.json comes from `wikisource_words.py`. Every line gives page, top of the line in the scan, word and its neighbours, to be looked over one by one;
corrections go into `by_hand/lines.json` (one line) or `by_hand/words.json` (everywhere).
"""

import bisect
import json
import re
import subprocess
import sys

from hocr import volume


def plain(s):
    """Without blanks and hyphens, so that a word divided at the end of a line is found."""
    return re.sub(r'[\s⸗¬—\-]', '', s.replace('ſ', 's'))


def unknown(text, known):
    """(word, place in text) of the words that are unknown, and of single letters that are no words."""
    found = [(m[0], m.start()) for m in re.finditer(r'[^\W\d_]+', text)]
    spell = subprocess.run(['hunspell', '-d', 'de_DE', '-i', 'utf-8', '-l'], input='\n'.join({w for w, _ in found}), capture_output=True, text=True)
    odd = set(spell.stdout.split())
    return [
        (w, i)
        for w, i in found
        if (w in odd and known.get(w, (0, 0))[1] < 2 and not re.search('[\u0370-\u1fff]', w)) or (len(w) == 1 and w not in 'OoVIXAB')
    ]


def main(name, tei, words):
    text = re.sub(r'<teiHeader.*?</teiHeader>|<foreign.*?</foreign>', ' ', open(tei).read(), flags=re.S)
    text = re.sub(r'\s+', ' ', re.sub(r'<[^>]+>', '', text))
    lines = [(page, line) for page, (_, found) in sorted(volume('ocr/' + name).items()) for line in found]
    starts, whole = [], ''
    for _, line in lines:
        starts.append(len(whole))
        whole += plain(line['t'])
    for w, i in unknown(text, json.load(open(words))):
        before, after = plain(text[max(0, i - 12) : i])[-9:], plain(text[i + len(w) : i + len(w) + 12])[:9]
        at = next((k for q in (before + w, w + after, before, after) if q and (k := whole.find(q)) >= 0), -1)
        page, line = lines[bisect.bisect_right(starts, at) - 1] if at >= 0 else ('????', {'top': 0})
        print(f"{page}:{line['top']} {w} | {text[max(0, i - 22) : i + len(w) + 18]}")


if __name__ == '__main__':
    main(*sys.argv[1:4])
