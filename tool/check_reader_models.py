"""Small annotated reading checks for the pinned Linux CrispNLP runtime.

Usage: python3 tool/check_reader_models.py DIR > reader_models.json
DIR contains crisp-ar and the model files from the CrispFolio catalogue.
Check token boundaries separately from part of speech and dependency coverage.
"""
import json
import os
from pathlib import Path
import subprocess
import sys

# Focus words are individually labelled, not scores on the entire sentence.
CASES = [
    ('munqidh 1.5', 'ar', 'nlp-ar-v3-continued', 'ولم أزل في عنفوان شبابي', {'في': 'ADP', 'أزل': 'VERB'}),
    ('munqidh 1.7', 'ar', 'nlp-ar-v3-continued', 'جبلتي لا باختياري وحيلتي، وحتى انحلت عني', {'وحيلتي': 'NOUN', 'انحلت': 'VERB'}),
    ('vulgata GEN.1.1', 'la', 'nlp-la-v3-distilled', 'In principio creavit Deus cælum et terram.', {'In':'ADP', 'creavit':'VERB', 'et':'CCONJ', 'terram':'NOUN'}),
    ('vulgata MAT.1.2', 'la', 'nlp-la-v3-distilled', 'Isaac autem genuit Jacob.', {'genuit':'VERB'}),
    ('LUK.24.32', 'grc', 'nlp-grc-v3-expanded', 'καὶ εἶπαν πρὸς ἀλλήλους· οὐχὶ ἡ καρδία ἡμῶν καιομένη ἦν', {'εἶπαν':'VERB', 'πρὸς':'ADP', 'καρδία':'NOUN'}),
    ('GEN.1.1', 'he', 'nlp-he-v3-biblical', 'בְּרֵאשִׁית בָּרָא אֱלֹהִים אֵת הַשָּׁמַיִם וְאֵת הָאָרֶץ׃', {'בָּרָא':'VERB'}),
    ('Saadi, Gulistan, preface', 'fa','nlp-fa-v3-distilled', 'هر نفسی که فرو می‌رود ممد حیات است', {'حیات':'NOUN'}),
]


def evaluate(folder):
    for ref, lang, model, text, gold in CASES:
        run = subprocess.run([str(folder / 'crisp-ar'), '--language', lang, '--model',
                              str(folder / (model + '.gguf')), '--threads', '1'],
                             input=text.encode(), capture_output=True, check=True, timeout=60,
                             env={**os.environ, 'CRISPEMBED_ARABIC_NLP':'1'})
        doc = json.loads(run.stdout)
        tokens = doc['tokens']
        assert doc['text'] == text and tokens, ref
        for t in tokens:
            assert text.encode()[t['start']:t['end']].decode() == t['text'], (ref,t)
            assert 0 <= t['head'] < len(tokens) and t['dep'] and t['pos'], (ref,t)
        tags = {t['text']: t['pos'] for t in tokens}
        yield dict(reference=ref, model=model, tokens=len(tokens),
                   focus=[dict(word=w, expected=p, observed=tags.get(w)) for w,p in gold.items()])


if __name__ == '__main__':
    print(json.dumps(list(evaluate(Path(sys.argv[1]).resolve())), ensure_ascii=False, indent=2))
