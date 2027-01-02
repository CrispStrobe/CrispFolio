from hashlib import sha256
import json
from pathlib import Path
import tempfile
import unittest

from PIL import Image

from htr_training_bundle import freeze_bundle, record_reviews


class TrainingBundleTest(unittest.TestCase):
    def setUp(self):
        workspace = tempfile.TemporaryDirectory()
        self.addCleanup(workspace.cleanup)
        self.root = Path(workspace.name)
        self.review = self.root / "review.json"
        self.output = self.root / "bundle"
        self.rows = []
        for index, split in enumerate(("train", "validation", "test", "transfer"), 1):
            scan = self.root / f"{index}.png"
            Image.new("L", (32, 24), index).save(scan)
            annotation = self.root / f"{index}.xml"
            annotation.write_text(f"""<PcGts xmlns="http://schema.primaresearch.org/PAGE/gts/pagecontent/2019-07-15">
  <Page imageFilename="{scan.name}" imageWidth="32" imageHeight="24">
    <TextRegion id="region">
      <TextLine id="line">
        <Coords points="1,1 30,1 30,22 1,22"/>
        <Baseline points="1,16 30,16"/>
        <TextEquiv><Unicode>λόγος</Unicode></TextEquiv>
      </TextLine>
    </TextRegion>
  </Page>
</PcGts>""", encoding="utf-8")
            self.rows.append({
                "id": f"page-{index}", "witness": "other" if split == "transfer" else "primary",
                "leaf": f"{index}r", "canvas": f"https://example.org/canvas/{index}",
                "image": scan.name, "sha256": sha256(scan.read_bytes()).hexdigest(),
                "page_xml": annotation.name, "page_sha256": sha256(annotation.read_bytes()).hexdigest(),
                "split": split, "status": "reviewed", "reviewed_by": ["fixture"],
            })

    def freeze(self, output_format="page"):
        self.review.write_text(json.dumps({"pages": self.rows}), encoding="utf-8")
        return freeze_bundle(self.review, self.output, output_format)

    def test_freezes_portable_manifests_with_separate_evaluation(self):
        self.assertEqual(self.freeze(), {"train": 1, "validation": 1, "test": 1, "transfer": 1})
        for row in self.rows:
            link = (self.output / f"{row['split']}.txt").read_text().strip()
            self.assertEqual(link, f"pages/{row['split']}/{row['id']}/page.xml")
            self.assertEqual((self.output / link).read_bytes(), (self.root / row["page_xml"]).read_bytes())
            self.assertTrue((self.output / link).with_name(row["image"]).is_file())

    def test_refuses_drafts_and_cross_split_leakage(self):
        self.rows[0]["status"] = "draft"
        with self.assertRaisesRegex(ValueError, "expected reviewed"):
            self.freeze()
        self.rows[0]["status"] = "reviewed"
        self.rows[2]["canvas"] = self.rows[0]["canvas"]
        with self.assertRaisesRegex(ValueError, "duplicate canvas"):
            self.freeze()
        self.rows[2]["canvas"] = "https://example.org/canvas/3"
        self.rows[3]["witness"] = "primary"
        with self.assertRaisesRegex(ValueError, "Transfer witnesses"):
            self.freeze()
        self.assertFalse(self.output.exists())

    def test_checks_hash_and_geometry_before_publishing(self):
        row = self.rows[2]
        annotation = self.root / row["page_xml"]
        annotation.write_text(annotation.read_text().replace('imageWidth="32"', 'imageWidth="33"'))
        with self.assertRaisesRegex(ValueError, "SHA-256 mismatch"):
            self.freeze()
        row["page_sha256"] = sha256(annotation.read_bytes()).hexdigest()
        with self.assertRaisesRegex(ValueError, "filename or dimensions"):
            self.freeze()
        self.assertFalse(self.output.exists())

    def test_records_reviewers_against_exact_annotation(self):
        row = self.rows[0]
        self.review.write_text(json.dumps({"pages": self.rows}), encoding="utf-8")
        record_reviews(self.review, "second", [row["id"]])
        self.assertEqual(json.loads(self.review.read_bytes())["pages"][0]["reviewed_by"], ["fixture", "second"])
        annotation = self.root / row["page_xml"]
        export_dir = self.root / "export"
        export_dir.mkdir()
        (export_dir / "mets.xml").write_text("<mets/>")
        edited = export_dir / "editor-generated-filename.xml"
        edited.write_text(annotation.read_text().replace("λόγος", "λόγον"))
        record_reviews(self.review, "adjudicator", [row["id"]], export_dir)
        updated = json.loads(self.review.read_bytes())["pages"][0]
        self.assertEqual(updated["reviewed_by"], ["adjudicator"])
        self.assertEqual(updated["page_sha256"], sha256(edited.read_bytes()).hexdigest())
        self.assertEqual(updated["page_xml"], "export/editor-generated-filename.xml")

    def test_polygon_only_page_can_supply_crops(self):
        row = self.rows[0]
        annotation = self.root / row["page_xml"]
        annotation.write_text(annotation.read_text().replace('<Baseline points="1,16 30,16"/>', ""))
        row["page_sha256"] = sha256(annotation.read_bytes()).hexdigest()
        with self.assertRaisesRegex(ValueError, "invalid Baseline"):
            self.freeze()
        self.assertEqual(self.freeze("path")["train"], 1)
        relative = (self.output / "train.txt").read_text().strip()
        self.assertEqual((self.output / relative).with_suffix(".gt.txt").read_text(), "λόγος\n")
        self.assertTrue((self.output / relative).is_file())
        panel = json.loads((self.output / "panel.json").read_bytes())
        self.assertEqual(panel["pages"][0]["line_crops"], [{"id": "line", "image": relative}])


if __name__ == "__main__":
    unittest.main()
