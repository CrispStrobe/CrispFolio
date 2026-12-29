"""Stream the LXI–LXVIII Lentulus narrative from D'Ooge, Latin for Beginners.

Run python3 tool/latin_prose_sample.py pg18251.txt with the UTF-8 text from
https://www.gutenberg.org/ebooks/18251 (June 2022 revision). Retain token
frequency and spelling, including editorial inconsistencies. A plain vowel
means the source did not print a macron, not that it certifies a short vowel.
"""
import argparse
import hashlib
import json
from pathlib import Path
import re
import sys

DIGEST = '4502c4abc390948867b32fbd1257e0f609fc8a9b1eda65bbdde824ee8a11bf12'
VOWELS = 'aeiouy'
PLAIN = str.maketrans('āēīōūȳ', VOWELS)


def observations(text):
    # The Roman numerals also occur in the grammar lessons. Select the reader.
    story = text.split('LXI. PUBLIUS IS BORN', 1)[1].split('LXIX. PUBLIUS JOINS', 1)[0]
    # The composition exercise after LXVI is a separate dialogue with
    # speaker labels. Keep just the continuous narrative and embedded letters.
    start, rest = story.split('SCENE IN SCHOOL', 1)
    story = start + rest.split('LXVII. PUBLIUS GOES', 1)[1]
    for paragraph in re.split(r'\n{2,}', story):
        if paragraph.startswith(' ') or paragraph.isupper():
            continue
        for word in re.findall('[a-zāēīōūȳ]+', paragraph.lower()):
            form = word.translate(PLAIN)
            for i, c in enumerate(form):
                if c in VOWELS:
                    yield dict(form=form, index=i, mark=word[i])


def sample(path):
    data = path.read_bytes()
    if hashlib.sha256(data).hexdigest() != DIGEST:
        raise ValueError('Expected the pinned Gutenberg 18251 text')
    yield from observations(data.decode('utf-8').replace('\r', ''))


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('text', type=Path)
    args = parser.parse_args()
    sys.stdout.reconfigure(encoding='utf-8')
    for record in sample(args.text):
        print(json.dumps(record, ensure_ascii=False))
