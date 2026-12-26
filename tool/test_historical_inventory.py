"""Cross-check the pinned historical edition registries and their reader indexes offline."""
import hashlib
import json
import re
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[1]
IMPORT = ROOT / "packages/folio_import/lib/src"


def read(path):
    return (ROOT / path).read_text(encoding="utf-8")


def rows(name):
    lines = read(IMPORT / "works" / (name + ".g.dart")).splitlines()
    return [line.split("\t") for line in lines if "\t" in line]


class HistoricalInventory(unittest.TestCase):
    def test_inventory(self):
        pointed = json.loads(read("tool/sefaria_vocalized_works.json"))["works"]
        historical = json.loads(read("tool/historical_islamic_works.json"))
        arabic = json.loads(read("tool/arabic_vocalized_works.json"))["works"]
        ocr, pdf = historical["texts"], historical["documents"]
        self.assertEqual(list(map(len, (arabic, pointed, ocr, pdf))), [68, 37, 35, 7])
        all_rows = arabic + pointed + ocr + pdf
        self.assertEqual(len({r.get("file") or r.get("path") for r in all_rows}), 147)
        for r in all_rows:
            self.assertRegex(r["sha256"], r"^[a-f0-9]{64}$")
            self.assertGreater(r["bytes"], 0)
        for r in ocr + pdf:
            self.assertEqual(r["rights_uri"], "https://creativecommons.org/publicdomain/mark/1.0")
            self.assertTrue(r["rights_evidence"].startswith("https://"))
        self.assertEqual(json.loads(read("app/assets/historical_arabic_judaica_facsimiles.json")), pdf)
        for name, prefix, records, key, path in [
            ("sefaria_vocalized", "sefaria-vocalized.", pointed, "work_id", "file"),
            ("historical_arabic_judaica", "historical-arabic-judaica.", ocr, "source", "path"),
        ]:
            index = rows(name)
            self.assertEqual(len(index), len(records))
            self.assertEqual(len({line[0] for line in index}), len(index))
            for line, r in zip(index, records):
                self.assertEqual(line[0], prefix + r[key])
                self.assertEqual(line[6].split("|")[:2], [r[path], r["sha256"]])
                self.assertEqual(line[7], r.get("licence", "LicenseRef-Public-Domain"))
        # The evolving Arabic reader index is separate from the 68 source variants.
        active = json.loads(read("tool/arabic_vocalized_index.json"))
        self.assertEqual([line[6].split("|")[:2] for line in rows("arabic_vocalized")],
                         [[r["path"], r["sha256"]] for r in active])

    def test_reader_and_docs(self):
        pilot = json.loads(read("tool/steinschneider_entries.json"))
        rev = pilot["revision"]
        self.assertRegex(rev, r"^[0-9a-f]{40}$")
        self.assertIn(f"const _historicalCorpusCommit = '{rev}'", read(IMPORT / "collections.dart"))
        page = read("app/lib/pages/medieval_sources_page.dart")
        self.assertIn("crispfolio-sources/resolve/'\n    '" + rev + "'", page)
        row, = [s for s in read("docs/SOURCES.md").splitlines() if s.startswith("| `sefaria-vocalized`")]
        self.assertIn("/tree/" + rev, row)
        self.assertIn("| 37 works | 31 CC0 and six public-domain editions", row)
        source, = [r for r in json.loads(read("tool/historical_islamic_works.json"))["texts"]
                   if r["path"] == pilot["source"]]
        self.assertEqual(pilot["sha256"], source["sha256"])
        anchors = [r["byte_offset"] for r in pilot["entries"]]
        self.assertEqual(anchors, sorted(set(anchors)))
        self.assertTrue(all(0 <= n < source["bytes"] for n in anchors))

    def test_transmission(self):
        raw = (ROOT / "docs/transmission-archive.json").read_bytes()
        audit = json.loads(raw)
        docs = read("docs/TRANSMISSION.md")
        self.assertIn("audit/sefaria-transmission-" + hashlib.sha256(raw).hexdigest() + ".json", docs)
        code = read(IMPORT / "catalogue/transmission.dart")
        self.assertIn(audit["archive"], code)
        rev = re.search(r"_transmissionRevision = '([a-f0-9]{40})'", code).group(1)
        self.assertIn("/tree/" + rev, docs)
        records = {r["reader_id"]: r for r in audit["records"]}
        self.assertEqual(len(records), 7)
        entries = code.split("  _transmissionText(\n")[1:]
        self.assertEqual(len(entries), len(records))
        for entry in entries:
            fields = dict(re.findall(r"^    (\w+): '([^']*)',", entry, re.MULTILINE))
            row = records.pop(fields["id"])
            self.assertEqual(fields["digest"], row["sha256"])
            self.assertEqual(fields["licence"], row["licence"])
            self.assertEqual(fields["rights"], row["rights"]["label"])
            self.assertEqual(int(re.search(r"size: (\d+)", entry).group(1)), row["bytes"])
            path = f"authors/{fields['work']}/sefaria-archive-{fields['digest'][:12]}/{fields['language']}-json.json"
            self.assertEqual(path, row["path"])
