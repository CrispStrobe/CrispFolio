"""Synthetic XML only. No live fetch or copyrighted witness content."""
import copy
import hashlib
import json
import unittest
from unittest.mock import patch
import xml.etree.ElementTree as ET

import chabadtext_export as export


DATA = json.loads(export.REQUEST.read_bytes())
TITLE = DATA["groups"][1]["pages"][0]["title"]
BODY = "דוגמה & test"


def fixture(pins):
    root = ET.Element("mediawiki", {
        "xmlns": "http://www.mediawiki.org/xml/export-0.11/",
        "version": "0.11", "xml:lang": "he",
    })
    site = ET.SubElement(root, "siteinfo")
    ET.SubElement(site, "sitename").text = 'חב"דטקסט'
    ET.SubElement(site, "base").text = export.SITE + "?title=Main_Page"
    for number, (title, oldid) in enumerate(pins.items(), 1):
        page = ET.SubElement(root, "page")
        ET.SubElement(page, "title").text = title
        ET.SubElement(page, "ns").text = "4" if number == 1 else "0"
        ET.SubElement(page, "id").text = str(number)
        rev = ET.SubElement(page, "revision")
        ET.SubElement(rev, "id").text = str(oldid)
        ET.SubElement(ET.SubElement(rev, "contributor"), "username").text = "Private Author"
        ET.SubElement(rev, "model").text = "wikitext"
        ET.SubElement(rev, "format").text = "text/x-wiki"
        ET.SubElement(rev, "text", bytes=str(len(BODY.encode()))).text = BODY
    return root


def serialize(root):
    return ET.tostring(root, encoding="utf-8")


class ChabadTextTests(unittest.TestCase):
    def setUp(self):
        self.pins = export.select(DATA, pages=[TITLE])
        self.xml = fixture(self.pins)

    def test_selection_keeps_policy_and_indexes(self):
        self.assertEqual(len(export.select(DATA)), 85)
        self.assertEqual([len(export.select(DATA, works=[g["id"]]))
                          for g in DATA["groups"]], [12, 9, 66])
        self.assertEqual(len(export.select(DATA, ["torat-chaim", "shaarei-orah"])), 20)
        self.assertEqual(list(self.pins.values()), [211393, 294628, 22784])
        with self.assertRaises(ValueError):
            export.select(DATA, pages=["unknown"])
        for key in ["title", "oldid"]:
            bad = copy.deepcopy(DATA)
            pages = bad["groups"][0]["pages"]
            pages[0][key] = pages[1][key]
            with self.assertRaises(ValueError):
                export.select(bad)

    def test_full_and_subset_receipts_exclude_private_data(self):
        for pages in [[], [TITLE]]:
            raw = serialize(fixture(export.select(DATA, pages=pages)))
            result = export.verify(raw, pages=pages)
            self.assertEqual(result["full_request"], not pages)
            self.assertFalse(result["publishable"])
            self.assertEqual(result["xml_sha256"], hashlib.sha256(raw).hexdigest())
            self.assertEqual(result["pages"][-1]["text_sha256"], hashlib.sha256(BODY.encode()).hexdigest())
            for secret in [BODY, "Private Author"]:
                self.assertNotIn(secret, json.dumps(result, ensure_ascii=False))
        with self.assertRaisesRegex(ValueError, "missing pages"):
            export.verify(serialize(self.xml))

    def test_history_drift_and_duplicate_revisions(self):
        page = self.xml.findall("page")[-1]
        earlier = copy.deepcopy(page.find("revision"))
        page.append(earlier)
        earlier.find("id").text = "100"
        export.verify(serialize(self.xml), pages=[TITLE])
        for revision in ["22784", "22785", "211393", "-1"]:
            earlier.find("id").text = revision
            with self.assertRaises(ValueError):
                export.verify(serialize(self.xml), pages=[TITLE])

    def test_wrong_origin_and_malformed_pages(self):
        for mutate in [
            lambda r: r.append(r.find("page")),
            lambda r: r.remove(r.find("page")),
            lambda r: ET.SubElement(r.find("page"), "redirect"),
            lambda r: r.find("page/revision/text").set("deleted", "deleted"),
            lambda r: r.find("page/revision/text").set("bytes", "0"),
        ]:
            root = copy.deepcopy(self.xml)
            mutate(root)
            with self.assertRaises(ValueError):
                export.verify(serialize(root), pages=[TITLE])
        for path, replacement in [
            ("siteinfo/base", export.SITE.replace(".com", ".com.evil")),
            ("siteinfo/sitename", "Other"),
            ("page/ns", "0"),
            ("page/title", TITLE),
            ("page/revision/id", "42"),
            ("page/revision/text", " "),
            ("page/revision/model", "javascript"),
        ]:
            root = copy.deepcopy(self.xml)
            root.find(path).text = replacement
            with self.assertRaises(ValueError):
                export.verify(serialize(root), pages=[TITLE])

    def test_xml_resource_and_entity_limits(self):
        raw = serialize(self.xml)
        invalid = '<!DOCTYPE mediawiki [<!ENTITY x "x">]>' + raw.decode()
        for encoding in ["utf-8", "utf-16"]:
            with self.assertRaisesRegex(ValueError, "DTD"):
                export.verify(invalid.encode(encoding), pages=[TITLE])
        with patch.object(export, "MAX_BYTES", len(raw) - 1), self.assertRaises(ValueError):
            export.verify(raw, pages=[TITLE])
        with self.assertRaisesRegex(ValueError, "structure"):
            export.verify(b"<n>" * 40 + b"</n>" * 40)


if __name__ == "__main__":
    unittest.main()
