import gzip
import hashlib
import json
from pathlib import Path
import tempfile
import unittest

from reader_quality import audit


class ReaderQualityTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.site = Path(tmp.name)
        self.folder = self.site / "dataset-index"
        self.folder.mkdir()
        (self.site / "assets").mkdir()
        rid = "dataset-etext." + hashlib.sha256(b"path").hexdigest()
        self.rows = ("crispfolio-reader-index-v2\tc\tr\n"
                     f"dataset-etext\t{rid}\tla\t1\tA\tB\t\tpath|r|" + "d"*64 + "\n")
        self.index = self.site / "assets/reader-index.tsv.gz"
        self.index.write_bytes(gzip.compress(self.rows.encode()))
        self.write("summary", dict(revision="r", readerCommit="c", works=2, worksWithReader=1,
                                   worksWithoutReader=1, workGapCounts={"no-variants": 1}))
        self.write("work-gaps", dict(revision="r", readerCommit="c", works=[dict(id="b", status="no-variants")]))
        variant = ["v", "path", "la", "", "", 1, [rid], "s", "reader-mapped"]
        self.catalog = dict(revision="r", works=[["a", "", "", "", [variant]], ["b", "", "", "", []]])
        self.write("catalog", self.catalog)

    def write(self, name, data):
        file = self.folder / (name + ".json")
        file.write_text(json.dumps(data))
        return file

    def test_loss_of_one_translation_is_reported(self):
        self.assertEqual(audit(self.site), [])
        self.catalog["works"][0][4][0][2] = "fr"
        self.assertEqual(audit(self.site, self.write("old", self.catalog)), [dict(work="a", language="fr")])

    def test_bad_path_or_pin_fails(self):
        for bad in [self.rows.replace("path|", "other|"), self.rows.replace("|r|", "|x|")]:
            self.index.write_bytes(gzip.compress(bad.encode()))
            with self.assertRaisesRegex(ValueError, "ticket"):
                audit(self.site)

    def test_wrong_work_hold_fails(self):
        self.write("work-gaps", dict(revision="r", readerCommit="c", works=[dict(id="a", status="no-variants")]))
        with self.assertRaisesRegex(ValueError, "coverage"):
            audit(self.site)
