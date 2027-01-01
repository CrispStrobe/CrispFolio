import hashlib
import json
from pathlib import Path
import tempfile
import unittest

from study14_historical_scale import sentence, select, verify_blob


VERB = "1\tdixit\tdico\tVERB\t_\tTense=Past\t0\troot\t_\t_"
NOUN = "2\tres\tres\tNOUN\t_\tCase=Nom\t1\tobj\t_\t_"


class HistoricalScaleTest(unittest.TestCase):
    def test_feature_value_membership_not_substring(self):
        for morph, count in (("Tense=Past", 1), ("Tense=Past,Pres", 1), ("Tense=PastPerfect", 0)):
            _, tokens, hits = sentence([VERB.replace("Tense=Past", morph), NOUN], "s")
            self.assertEqual((tokens, hits), (2, count))

    def test_mwt_and_empty_nodes_are_not_basic_tokens(self):
        row = lambda ident: VERB.replace("1\t", ident + "\t", 1)
        _, tokens, hits = sentence([row("1-2"), VERB, row("1.1"), NOUN], "s")
        self.assertEqual((tokens, hits), (2, 1))

    def test_verified_blob_not_raw_sha1(self):
        with tempfile.TemporaryDirectory() as tmp:
            file = Path(tmp) / "data"
            file.write_bytes(b"abc")
            verify_blob(file, hashlib.sha1(b"blob 3\0abc").hexdigest())
            with self.assertRaises(ValueError):
                verify_blob(file, hashlib.sha1(b"abc").hexdigest())

    def test_nested_complete_sentences_and_expected_count(self):
        with tempfile.TemporaryDirectory() as tmp:
            out = Path(tmp)
            records = []
            for name in ("a", "b"):
                filename = name + ".conllu"
                (out / filename).write_text((VERB + "\n" + NOUN + "\n\n") * 3)
                records.append({"id": name, "treebank": name, "file": filename})
            select(records, out, out / "tiers", (3, 7))
            small, large = (json.loads((out / "tiers" / str(k) / "inputs.json").read_text())
                            for k in (3, 7))
            self.assertEqual((small["actual_tokens"], large["actual_tokens"]), (4, 8))
            self.assertEqual((small["expected_hits"], large["expected_hits"]), (2, 4))
            for p in small["packs"]:
                name = p["sample_file"]
                self.assertTrue((out / "tiers/7" / name).read_text().startswith(
                    (out / "tiers/3" / name).read_text()))
