#!/usr/bin/env python3
"""Unit tests for tool/iiif_manuscript_fetch.py (EC-04)."""
from __future__ import annotations

import json
import tempfile
import unittest
from pathlib import Path

from tool.iiif_manuscript_fetch import (
    REGISTRY_PATH,
    RightsViolationError,
    enforce_image_publish_policy,
    find_manuscript,
    iiif_sized_url,
    load_registry,
    parse_iiif_canvases,
    prepare_transcription_stub,
    select_canvases,
)


class IiifManuscriptFetchTest(unittest.TestCase):
    def setUp(self) -> None:
        self.registry = load_registry(REGISTRY_PATH)

    def test_registry_contains_key_eckhart_and_cusa_witnesses(self) -> None:
        ids = {m["id"] for m in self.registry["manuscripts"]}
        for required in (
            "erfurt-ca-2-181",
            "basel-ubb-b-vi-16",
            "oxford-bodleian-laud-misc-222",
            "paris-bnf-allemand-222",
            "bav-vat-lat-1086",
            "bav-vat-lat-3899",
            "bav-vat-lat-1244",
            "bav-vat-lat-1245",
        ):
            self.assertIn(required, ids)
        self.assertGreaterEqual(len(ids), 16)
        gap_ids = {g["id"] for g in self.registry["offline_gaps"]}
        self.assertIn("avignon-bm-1071", gap_ids)
        self.assertIn("kues-hospital-library", gap_ids)

    def test_rights_policy_blocks_bav_and_nc_image_redistribution(self) -> None:
        # Tier A open images allowed
        for open_id in ("erfurt-ca-2-181", "basel-ubb-b-vi-16"):
            enforce_image_publish_policy(self.registry, find_manuscript(self.registry, open_id))

        # Tier B NC & BAV study-only MUST be blocked
        for blocked_id in (
            "oxford-bodleian-laud-misc-222",
            "paris-bnf-allemand-222",
            "stgallen-cod-sang-966",
            "bav-vat-lat-1086",
            "bav-vat-lat-1244",
            "bav-vat-lat-1245",
        ):
            with self.assertRaises(RightsViolationError):
                enforce_image_publish_policy(self.registry, find_manuscript(self.registry, blocked_id))

    def test_parse_iiif_v2_and_v3_and_select_canvases(self) -> None:
        v2 = {
            "sequences": [
                {
                    "canvases": [
                        {
                            "@id": "https://example.org/c1",
                            "label": "116v",
                            "images": [
                                {
                                    "resource": {
                                        "@id": "https://example.org/img1.jpg",
                                        "service": {"@id": "https://example.org/iiif/116v"},
                                    }
                                }
                            ],
                        },
                        {
                            "@id": "https://example.org/c2",
                            "label": "117r",
                            "images": [
                                {
                                    "resource": {
                                        "@id": "https://example.org/img2.jpg",
                                        "service": {"@id": "https://example.org/iiif/117r"},
                                    }
                                }
                            ],
                        },
                    ]
                }
            ]
        }
        c2 = parse_iiif_canvases(v2)
        self.assertEqual(len(c2), 2)
        self.assertEqual(iiif_sized_url(c2[0], 1200), "https://example.org/iiif/116v/full/1200,/0/default.jpg")
        filtered = select_canvases(c2, label_regex=r"^117r$")
        self.assertEqual([c["index"] for c in filtered], [2])

        v3 = {
            "items": [
                {
                    "id": "https://example.org/v3/c1",
                    "label": {"en": ["fol. 1r"]},
                    "items": [
                        {
                            "items": [
                                {
                                    "body": {
                                        "id": "https://example.org/v3/1r.jpg",
                                        "service": [{"id": "https://example.org/v3/iiif/1r"}],
                                    }
                                }
                            ]
                        }
                    ],
                }
            ]
        }
        c3 = parse_iiif_canvases(v3)
        self.assertEqual(len(c3), 1)
        self.assertEqual(c3[0]["label"], "fol. 1r")
        self.assertEqual(iiif_sized_url(c3[0], 1600), "https://example.org/v3/iiif/1r/full/1600,/0/default.jpg")

    def test_prepare_transcription_stub_is_tier_a_without_images(self) -> None:
        ms = find_manuscript(self.registry, "bav-vat-lat-1086")
        with tempfile.TemporaryDirectory() as tmp:
            meta_path = prepare_transcription_stub(
                self.registry,
                ms,
                Path(tmp),
                folios=["fol. 116v", "fol. 117r"],
            )
            meta = json.loads(meta_path.read_text(encoding="utf-8"))
            self.assertFalse(meta["images_bundled"])
            self.assertEqual(meta["transcription_publish_tier"], "tier_a")
            self.assertEqual(meta["transcription_licence"], "CC0-1.0")
            self.assertEqual(meta["manuscript_id"], "bav-vat-lat-1086")
            md_path = Path(tmp) / "bav-vat-lat-1086.transcription.md"
            self.assertTrue(md_path.exists())
            self.assertIn("fol. 116v", md_path.read_text(encoding="utf-8"))


if __name__ == "__main__":
    unittest.main()
