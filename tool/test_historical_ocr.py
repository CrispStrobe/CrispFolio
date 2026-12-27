import json
import tempfile
import unittest
import xml.etree.ElementTree as ET
from pathlib import Path
from unittest.mock import patch

import historical_ocr as ho


SAMPLE = {
    "schema_version": 1,
    "page": {
        "printed_page": "121",
        "running_header": None,
        "blocks": [
            {"type": "paragraph", "lines": ["und die Formen, auf der an⸗", "dern Seite ſo ſcharf."]},
            {
                "type": "footnote",
                "marker": "*",
                "lines": ["In der Erſcheinung trennen ſich beyde,", "aber an ſich ſind ſie untrennbar."],
            },
        ],
    },
}


class HistoricalOcrTests(unittest.TestCase):
    def test_continuous_reading(self):
        def page(n, lines, kind="paragraph"):
            return {"page": {"printed_page": str(n), "blocks": [{"type": kind, "lines": lines}]}}
        a = page(1, ["Vor-", "und Nachteil. -", "Particular=", "Concilien. Ge⸗"])
        self.assertEqual(ho.continuous_reading([a, page(2, ["ſchichte"])]),
                         "Vor- und Nachteil. - Particular-Concilien. Geschichte")
        self.assertTrue(ho.continuous_reading([a, page(3, ["ſchichte"])]).endswith("Ge⸗\n\nschichte"))
        self.assertTrue(ho.continuous_reading([a, page(2, ["text"], "footnote")]).endswith("Ge⸗\n\ntext"))
        self.assertTrue(ho.diplomatic_page_text(a).endswith("Concilien. Ge⸗"))

    def test_extract_json_object_from_fenced_response(self):
        raw = "Here is the result:\n```json\n{\"page\": {\"blocks\": []}}\n```\nDone."
        self.assertEqual({"page": {"blocks": []}}, ho.extract_json_object(raw))

    def test_extract_json_object_rejects_truncated_outer_object(self):
        raw = '{"schema_version":1,"page":{"blocks":[{"type":"paragraph","lines":["x"]}]},"review":{"changes":[{"before":"x"'
        with self.assertRaises(ValueError):
            ho.extract_json_object(raw)

    def test_signature_is_not_duplicated(self):
        block = {"type": "other", "lines": ["13*"], "marker": "13*"}
        self.assertEqual("13*", ho.reading_blocks({"page": {"blocks": [block]}})[0]["text"])

    def test_fraktur_guard_is_explicit(self):
        page = {"schema_version": 1, "page": {"printed_page": "1", "blocks": [
            {"type": "paragraph", "lines": ["dieses Beispiel " * 50]}]}}
        self.assertFalse(ho.validate_page(page)[0])
        self.assertIn("long ſ", ho.validate_page(page, fraktur=True)[0][0])

    def test_map_and_partial_long_s_loss(self):
        with tempfile.TemporaryDirectory() as tmp:
            manifest = Path(tmp) / "pages.json"
            row = dict(image="pages.json", printed_page=14, leaf="n1", witness="Bern", sha256="a"*64)
            manifest.write_text(json.dumps([row]))
            self.assertEqual(ho.collect_sources([], manifest)[0].witness, "Bern")
            manifest.write_text(json.dumps([dict(row, image_sha256="b"*64)]))
            with self.assertRaisesRegex(SystemExit, "checksum"):
                ho.collect_sources([], manifest)
        page = {"schema_version": 1, "page": {"printed_page":"14", "blocks":[
            {"type":"paragraph", "lines":["ſein " + "es ist " * 90]}]}}
        errors, warnings = ho.validate_page(page, expected_printed="14", fraktur=True)
        self.assertFalse(errors)
        self.assertTrue(any("few long" in w for w in warnings))

    def test_manifest_rejects_output_traversal(self):
        with tempfile.TemporaryDirectory() as tmp:
            manifest = Path(tmp) / "pages.json"
            manifest.write_text(json.dumps([{"id": "../escape", "image": "pages.json"}]))
            with self.assertRaisesRegex(SystemExit, "unsafe page id"):
                ho.collect_sources([], manifest)

    def test_nested_review(self):
        raw = {"page": {"review": {"confidence": "high", "changes": [], "notes": []}}}
        self.assertEqual("high", ho.normalise_review(raw)["confidence"])
        for bad in (None, {}, {"confidence": "maybe"}):
            self.assertTrue(ho.validate_review(ho.normalise_review({**raw, "review": bad})))

    def test_validate_review_requires_known_confidence(self):
        self.assertEqual(["review object missing or confidence invalid"], ho.validate_review({"confidence": "unknown"}))
        self.assertEqual([], ho.validate_review({"confidence": "high"}))

    def test_env_file_parsing(self):
        with tempfile.TemporaryDirectory() as tmp:
            env = Path(tmp) / ".env"
            env.write_text("export OPENROUTER_API_KEY4='key-four'\nOTHER=value\n", encoding="utf-8")
            values = ho.read_env_files([env])
            self.assertEqual("key-four", values["OPENROUTER_API_KEY4"])
            self.assertEqual("value", values["OTHER"])

    def test_normalise_page_extracts_footnote_marker_and_reading_layer(self):
        page = ho.normalise_page(SAMPLE)
        footnote = page["page"]["blocks"][1]
        self.assertEqual("*", footnote["marker"])
        self.assertEqual("In der Erſcheinung trennen ſich beyde,", footnote["lines"][0])
        reading = ho.reading_blocks(page)
        self.assertEqual("und die Formen, auf der andern Seite so scharf.", reading[0]["text"])
        self.assertIn("In der Erscheinung trennen sich beyde, aber an sich sind sie untrennbar.", reading[1]["text"])
        self.assertEqual("*", reading[1]["marker"])

    def test_validate_page_checks_expected_page_and_blocks(self):
        page = ho.normalise_page(SAMPLE)
        errors, warnings = ho.validate_page(page, page_id="drey_p121", expected_printed="121")
        self.assertEqual([], errors)
        self.assertEqual([], warnings)

        bad = json.loads(json.dumps(page))
        bad["page"]["printed_page"] = "122"
        bad["page"]["blocks"][0]["lines"] = [""]
        errors, _ = ho.validate_page(bad, page_id="drey_p121", expected_printed="121")
        self.assertTrue(any("does not match expected" in e for e in errors))
        self.assertTrue(any("empty or non-string line" in e for e in errors))

    def test_tei_and_alto_build(self):
        page = ho.normalise_page(SAMPLE)
        record = {
            "schema_version": 1,
            "id": "drey_p121",
            "source": {"image": "/tmp/drey_p121.jpg", "image_name": "drey_p121.jpg", "printed_page": "121"},
            "page": page["page"],
            "reading": {"blocks": ho.reading_blocks(page)},
            "review": {"confidence": "high", "changes": [], "notes": []},
            "diff": {"changed": False},
            "validation": {"ok": True, "errors": [], "warnings": []},
            "metrics": ho.page_metrics(page),
            "provenance": {"passes_used": 2},
        }
        opts = ho.Options(
            out=Path("/tmp"),
            book_id="drey",
            title="Kurze Einleitung",
            author="Drey",
            language="de",
            licence="LicenseRef-Public-Domain",
            source="IA",
            ocr_model=ho.DEFAULT_OCR_MODEL,
            review_model=ho.DEFAULT_REVIEW_MODEL,
            api_key="unused",
            endpoint=ho.DEFAULT_ENDPOINT,
            workers=1,
            timeout=1,
            max_tokens=100,
            force=False,
            response_format=True,
        )
        tei = ho.build_tei([record], opts)
        root = ET.fromstring(tei)
        self.assertEqual("{http://www.tei-c.org/ns/1.0}TEI", root.tag)
        self.assertIn('subtype="diplomatic"', tei)
        self.assertIn('subtype="normalized"', tei)
        self.assertIn("an⸗", tei)
        self.assertIn("und die Formen, auf der andern Seite so scharf.", tei)

        alto = ho.build_alto([record], opts)
        alto_root = ET.fromstring(alto)
        self.assertTrue(alto_root.tag.endswith("alto"))
        self.assertIn('TAGREFS="tag_footnote scan_1"', alto)
        self.assertIn('TYPE="CrispFolioImage"', alto)
        self.assertIn('<MeasurementUnit>pixel</MeasurementUnit>', alto)
        self.assertNotIn('<fileName>', alto)
        self.assertIn('PRINTED_IMG_NR="121"', alto)

    def test_review_call_sends_reasoning_effort_none_and_image(self):
        captured = {}

        class FakeResponse:
            def __enter__(self):
                return self

            def __exit__(self, *args):
                return False

            def read(self):
                return json.dumps(
                    {"choices": [{"message": {"content": "{\"page\": {}}"}, "finish_reason": "stop"}], "usage": {}}
                ).encode()

        def fake_urlopen(req, timeout):
            captured["url"] = req.full_url
            captured["payload"] = json.loads(req.data.decode())
            return FakeResponse()

        with patch("urllib.request.urlopen", fake_urlopen):
            text, meta = ho.chat_completion(
                ho.DEFAULT_REVIEW_MODEL,
                [{"type": "text", "text": "review"}],
                "test-key",
                reasoning_effort="none",
                response_format=True,
                timeout=5,
            )
        self.assertEqual("none", captured["payload"]["reasoning_effort"])
        self.assertEqual({"type": "json_object"}, captured["payload"]["response_format"])
        self.assertIn("page", text)
        self.assertEqual("stop", meta["finish_reason"])

    def test_process_page_end_to_end_with_fake_models(self):
        def fake_call(**kwargs):
            if kwargs["pass_name"] == "pass1_ocr":
                return ho.extract_json_object(json.dumps(SAMPLE)), {"model": kwargs["model"]}, json.dumps(SAMPLE)
            reviewed = json.loads(json.dumps(SAMPLE))
            reviewed["review"] = {
                "confidence": "high",
                "changes": [{"kind": "orthography", "before": "x", "after": "y", "reason": "test"}],
                "notes": [],
            }
            text = json.dumps(reviewed)
            return ho.extract_json_object(text), {"model": kwargs["model"]}, text

        with tempfile.TemporaryDirectory() as tmp:
            image = Path(tmp) / "drey_p121.jpg"
            image.write_bytes(b"\xff\xd8fakejpeg")
            opts = ho.Options(
                out=Path(tmp) / "out",
                book_id="drey",
                title="Kurze Einleitung",
                author="Drey",
                language="de",
                licence="LicenseRef-Public-Domain",
                source="IA",
                ocr_model=ho.DEFAULT_OCR_MODEL,
                review_model=ho.DEFAULT_REVIEW_MODEL,
                api_key="unused",
                endpoint=ho.DEFAULT_ENDPOINT,
                workers=1,
                timeout=1,
                max_tokens=100,
                force=True,
                response_format=True,
            )
            with patch.object(ho, "_call_json", side_effect=fake_call):
                record = ho.process_page(ho.PageSource("drey_p121", image), opts)
            self.assertTrue(record["validation"]["ok"])
            self.assertTrue((Path(tmp) / "out/pages/drey_p121.json").exists())
            self.assertTrue((Path(tmp) / "out/pages/drey_p121.reading.txt").exists())
            self.assertEqual("121", record["page"]["printed_page"])
            opts.force = False
            source = ho.PageSource("drey_p121", image, leaf="n130")
            self.assertEqual("n130", ho.process_page(source, opts)["source"]["leaf"])
            cache = opts.out / "pages/drey_p121.json"
            saved = json.loads(cache.read_text())
            saved["reading"] = {"blocks": []}
            cache.write_text(json.dumps(saved))
            opts.offline = True
            self.assertEqual(ho.reading_blocks(saved), ho.process_page(source, opts)["reading"]["blocks"])
            self.assertEqual([], json.loads(cache.read_text())["reading"]["blocks"])
            with self.assertRaisesRegex(ValueError, "no cached page"):
                ho.process_page(ho.PageSource("missing", image), opts)
            with self.assertRaisesRegex(ValueError, "checksum"):
                ho.process_page(ho.PageSource("drey_p121", image, sha256="0" * 64), opts)
            image.write_bytes(b"replacement")
            with self.assertRaisesRegex(ValueError, "cached scan"):
                ho.process_page(source, opts)


if __name__ == "__main__":
    unittest.main()
