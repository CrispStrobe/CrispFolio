"""Count the words of the proofread pages of German Wikisource: `wikisource_words.py DUMP.xml.bz2 OUT.json`.

The dump is `dewikisource-latest-pages-articles.xml.bz2` of dumps.wikimedia.org. OUT holds, for every word of two pages or more, how often it occurs and on
how many pages. Old spellings (`Thal`, `Eßlust`) that no dictionary of today knows are there; so a word that is in neither is nearly always misread.
"""

import collections
import html
import json
import re
import subprocess
import sys

WORD = re.compile(r'[A-Za-zÄÖÜäöüß]+')


def words(wikitext):
    """The words of a page of level 3 or 4 (proofread, validated); None for any other page."""
    if not re.search(r'<pagequality level="[34]"', wikitext):
        return None
    t = wikitext.replace('ſ', 's').replace('{{SperrSchrift|', '').replace("'''", '').replace("''", '')
    t = re.sub(r'<noinclude>.*?</noinclude>|<[^>]+>', ' ', t, flags=re.S)
    return WORD.findall(t)


def main(dump, out):
    count, pages, buf = collections.Counter(), collections.Counter(), None
    for line in subprocess.Popen(['bzcat', dump], stdout=subprocess.PIPE, text=True, encoding='utf8', errors='replace').stdout:
        if '<text' in line:
            buf = []
        if buf is not None:
            buf.append(line)
            if '</text>' in line:
                found = words(html.unescape(''.join(buf)))
                buf = None
                if found:
                    count.update(found)
                    pages.update(set(found))
    json.dump({w: (count[w], pages[w]) for w in count if pages[w] > 1 and len(w) > 2}, open(out, 'w'), ensure_ascii=False)


if __name__ == '__main__':
    main(*sys.argv[1:3])
