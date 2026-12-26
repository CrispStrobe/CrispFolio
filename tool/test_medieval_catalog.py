import json
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

from build_hf_catalog import Catalog, add_medieval_editions
from mirror_medieval_etexts import REGISTRY


class MedievalCatalogTests(unittest.TestCase):
    def test_rebuild_keeps_every_verified_source_and_reading_volume(self):
        editions = json.loads(REGISTRY.read_bytes())["editions"]
        pins = {v["path"]: (v["bytes"], v["sha256"]) for e in editions for v in e["variants"]}
        with TemporaryDirectory() as out:
            c = Catalog(out)
            with patch.object(c, "file_info", side_effect=pins.__getitem__):
                self.assertEqual(add_medieval_editions(c), len(pins))
                self.assertEqual({v["path"] for v in c.variants.values()}, set(pins))
                pins[next(iter(pins))] = (0, "bad")
                with self.assertRaisesRegex(ValueError, "checksum mismatch"):
                    add_medieval_editions(c)
