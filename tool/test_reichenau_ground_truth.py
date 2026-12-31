import copy
import io
import json
from pathlib import Path
import unittest
from xml.etree import ElementTree as ET
import zipfile

from mirror_reichenau_ground_truth import archive_texts, checked_metadata, page_data, rows_for, REGISTRY

PAGE = b'''<PcGts xmlns="http://schema.primaresearch.org/PAGE/gts/pagecontent/2019-07-15">
<Page imageFilename="Dg_12_0042.jpg"><TextRegion id="r1">
<TextLine id="l1"><TextEquiv index="2"><Unicode>secondary</Unicode></TextEquiv><TextEquiv index="1"><Unicode>Prima linea</Unicode></TextEquiv></TextLine>
<TextLine id="l2"><TextEquiv><Unicode>  Secunda linea  </Unicode></TextEquiv></TextLine>
</TextRegion></Page></PcGts>'''


def source_archive(members):
    data = io.BytesIO()
    with zipfile.ZipFile(data, "w") as archive:
        for name, value in members:
            archive.writestr(name, value)
    data.seek(0)
    return data


class GroundTruthTests(unittest.TestCase):
    def setUp(self):
        self.registry = json.loads(REGISTRY.read_text())
        self.spec = self.registry["archives"][0]

    def test_text_only_archive_and_reading_tei(self):
        src = source_archive([("collection/page/0001.xml", PAGE), ("collection/0001.jpg", b"unread image"),
                              ("metadata.xml", b"<metadata/>")])
        output, tei, index = archive_texts(src, self.spec, self.registry)
        self.assertEqual(index["lines"], 2)
        self.assertEqual(index["image_payloads"], 0)
        self.assertEqual(index["non_page_xml_not_included"], ["metadata.xml"])
        with zipfile.ZipFile(io.BytesIO(output)) as archive:
            self.assertEqual(set(archive.namelist()), {"page/collection/page/0001.xml", "manifest.json"})
            self.assertEqual(archive.read("page/collection/page/0001.xml"), PAGE)
        root = ET.fromstring(tei)
        self.assertEqual([e.text for e in root.findall(".//{*}l")], ["Prima linea", "  Secunda linea  "])
        self.assertEqual(root.find(".//{*}licence").get("target"), self.registry["rights_uri"])
        self.assertEqual(root.find(".//{*}pb").get("n"), "Dg_12_0042.jpg")
        first = archive_texts(source_archive([("p.xml", PAGE)]), self.spec, self.registry)
        second = archive_texts(source_archive([("p.xml", PAGE)]), self.spec, self.registry)
        self.assertEqual(first, second)

    def test_invalid_page_and_paths(self):
        with self.assertRaisesRegex(ValueError, "duplicate PAGE"):
            page_data(PAGE.replace(b'id="l2"', b'id="l1"'))
        with self.assertRaisesRegex(ValueError, "ambiguous primary"):
            page_data(PAGE.replace(b'index="2"', b'index="1"'))
        with self.assertRaisesRegex(ValueError, "unsafe"):
            archive_texts(source_archive([("../page.xml", PAGE)]), self.spec, self.registry)
        with self.assertRaisesRegex(ValueError, "no nonempty"):
            archive_texts(source_archive([("image.png", b"ignored")]), self.spec, self.registry)

    def test_metadata_requires_exact_grant_and_archive_identity(self):
        meta = {"id": 11046062, "doi": self.registry["doi"], "metadata": {"license": {"id": "cc-by-sa-4.0"}},
                "files": [{"key": s["name"], "size": 20, "checksum": "md5:" + s["md5"]}
                          for s in self.registry["archives"]]}
        self.assertEqual(len(checked_metadata(meta, self.registry)), 3)
        bad = copy.deepcopy(meta)
        bad["metadata"]["license"]["id"] = "cc-by-nd-4.0"
        with self.assertRaisesRegex(ValueError, "licence mismatch"):
            checked_metadata(bad, self.registry)
        meta["files"][0]["checksum"] = "md5:" + "0" * 32
        with self.assertRaisesRegex(ValueError, "archive identity"):
            checked_metadata(meta, self.registry)

    def test_catalogue_tier_and_no_images(self):
        rows, _ = rows_for(self.spec, self.registry, source_archive([("p.xml", PAGE)]))
        self.assertEqual(len(rows), 2)
        for common, variant, _ in rows:
            self.assertEqual(variant["licence"], "CC-BY-SA-4.0")
            self.assertEqual(variant["tier"], "B")
            self.assertEqual(variant["quality"], "ground-truth-excerpts")
            self.assertEqual(common[2]["rights"]["uri"], self.registry["rights_uri"])


if __name__ == "__main__":
    unittest.main()
