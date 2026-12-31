"""Small synthetic fixtures for the Dictan FDB reader."""

from pathlib import Path
import sqlite3
import struct
import tempfile
import unittest
from xml.etree import ElementTree as ET
import zlib

from import_dictan import convert


def block(*articles):
    data = [a.encode() for a in articles]
    header = struct.pack(f">{len(data)+1}I", len(data), *map(len, data))
    return zlib.compress(header + b"".join(data) + bytes(4))


class DictanTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.source = Path(tmp.name) / "local #1.fdb"
        self.output = Path(tmp.name) / "dictionary.xml"
        self.db = sqlite3.connect(self.source)
        self.addCleanup(self.db.close)
        self.db.executescript("""
            CREATE TABLE base_properties(base_property_key, base_property);
            INSERT INTO base_properties VALUES ('format.name','FDB'),('format.version','3'),
                ('base.type','DICTIONARY'),('words.number','3'),('articles.number','3');
            CREATE TABLE words(word_id INTEGER PRIMARY KEY, word TEXT);
            INSERT INTO words VALUES (0,'test,¹'),(1,'test,²'),(2,'β,');
            CREATE TABLE article_blocks(article_block_id INTEGER PRIMARY KEY, article_block BLOB);
        """)
        self.db.executemany("INSERT INTO article_blocks VALUES (?, ?)", [
            (0, block("<i>eins</i> &amp; zwei<p>neu", "ä<script>omit</script>")),
            (2, block("λόγος"))
        ])
        self.db.commit()

    def test_multiblock(self):
        self.assertEqual(convert(self.source, self.output, "la", True), 3)
        tree = ET.parse(self.output)
        self.assertEqual([x.text for x in tree.findall(".//{*}orth")], ["test", "test", "β"])
        self.assertEqual([x.get("n") for x in tree.findall(".//{*}entry")], ["test,¹", "test,²", "β,"])
        self.assertEqual([x.text for x in tree.findall(".//{*}def")], ["eins & zwei", "neu", "ä", "λόγος"])
        with self.assertRaises(FileExistsError):
            convert(self.source, self.output, "la")

    def test_original_keys_by_default(self):
        convert(self.source, self.output, "la")
        self.assertEqual(ET.parse(self.output).find(".//{*}orth").text, "test,¹")

    def test_refuse_partial(self):
        for sql in [
            "UPDATE words SET word_id=3 WHERE word_id=2",
            "UPDATE article_blocks SET article_block_id=4 WHERE article_block_id=2",
            "DELETE FROM article_blocks WHERE article_block_id=2",
            "INSERT INTO base_properties VALUES ('media.resources.number','1')",
            "UPDATE article_blocks SET article_block=substr(article_block,1,6) WHERE article_block_id=2"
        ]:
            with self.subTest(sql=sql):
                self.db.execute(sql)
                self.db.commit()
                with self.assertRaises(ValueError):
                    convert(self.source, self.output, "la")
                self.assertFalse(self.output.exists())
                self.db.execute("DELETE FROM base_properties WHERE base_property_key='media.resources.number'")
                self.db.execute("UPDATE words SET word_id=2 WHERE word_id=3")
                self.db.execute("DELETE FROM article_blocks WHERE article_block_id<>0")
                self.db.execute("INSERT INTO article_blocks VALUES (2,?)", (block("ok"),))
                self.db.commit()
