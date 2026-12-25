import copy
import hashlib
import unittest
import json
from pathlib import Path
import mirror_medieval_texts as m

class Tests(unittest.TestCase):
    def setUp(self):
        self.registry = json.loads(m.REGISTRY.read_text())
        self.row = self.registry["texts"][0]
    def test_paths(self):
        for row in self.registry["texts"]+self.registry["images"]:
            m.validate_path(row)
        row = dict(self.row,path="../secret.txt")
        with self.assertRaises(ValueError):
            m.validate_path(row)
    def test_unknown_rights(self):
        with self.assertRaises(ValueError):
            m.validate_path(dict(self.row,rights_uri="https://creativecommons.org/licenses/by-nc/4.0/"))
    def test_checksum(self):
        data = b"x"*1024
        row = dict(self.row,bytes=len(data),sha256=hashlib.sha256(data).hexdigest(),sha1=hashlib.sha1(data).hexdigest())
        m.verify_bytes(row,data)
        with self.assertRaises(ValueError):
            m.verify_bytes(row,b"y"*1024)
    def test_catalog_additive_and_idempotent(self):
        tables = {t:{} for t in m.TABLES}
        manifest={"unrelated":{"id":"unrelated"}}
        tables["authors"]["other"]={"id":"other"}
        m.merge_catalog(tables,manifest,self.registry["texts"])
        previous=copy.deepcopy((tables,manifest))
        m.merge_catalog(tables,manifest,self.registry["texts"])
        self.assertEqual(previous,(tables,manifest))
        self.assertEqual(tables["authors"]["other"],{"id":"other"})
        with self.assertRaises(ValueError):
            m.merge_catalog(tables,manifest,[dict(self.row,sha256="0"*64)])
    def test_jsonl_duplicate(self):
        with self.assertRaises(ValueError):
            m.load_jsonl(b'{"id":"x"}\n{"id":"x"}\n')
