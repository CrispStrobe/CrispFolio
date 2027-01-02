"""Generate the synthetic FDB used by the pure Dart import tests."""

import random
import sqlite3
import string
import struct
import tempfile
import zlib
from pathlib import Path


def build(path):
    rng = random.Random(42)
    noise = "".join(rng.choices(string.ascii_letters, k=2000))
    db = sqlite3.connect(path)
    db.executescript("""
        PRAGMA page_size=512;
        CREATE TABLE base_properties(id INTEGER PRIMARY KEY, key TEXT, value TEXT);
        CREATE TABLE language_directions(id INTEGER PRIMARY KEY, from_locale TEXT, to_locale TEXT);
        CREATE TABLE words(word_id INTEGER PRIMARY KEY, word TEXT);
        CREATE TABLE article_blocks(article_block_id INTEGER PRIMARY KEY, article_block BLOB);
        INSERT INTO language_directions VALUES (0,'la','de');
    """)
    props = {'format.name': 'FDB', 'format.version': '3', 'base.type': 'DICTIONARY',
             'words.number': '100', 'articles.number': '100', 'base.name.short': 'Georges'}
    db.executemany("INSERT INTO base_properties(key,value) VALUES (?,?)", props.items())
    for i in range(100):
        key = ['test,¹', 'test,²'][i] if i < 2 else f'word{i},'
        db.execute("INSERT INTO words VALUES (?,?)", (i, key))
    for start in range(0, 100, 50):
        texts = [f'<b>Wörter</b> &amp; {i}<script>omit</script>'.encode()
                 for i in range(start, start+50)]
        texts[-1] += noise.encode()
        raw = struct.pack(">51I", len(texts), *map(len, texts)) + b"".join(texts) + bytes(4)
        db.execute("INSERT INTO article_blocks VALUES (?,?)", (start, zlib.compress(raw)))
    db.commit()
    db.close()


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as tmp:
        target = Path(tmp) / 'sample.fdb'
        build(target)
        root = Path(__file__).resolve().parents[1]
        (root / "packages/folio_tools/test/data/synthetic.fdb").write_bytes(target.read_bytes())
