import unittest

from export_lineage_alignment import build_alignment


MANIFEST = {
    "relationship": "orthography",
    "source": {"editionId": "source", "language": "grc", "revision": "r1", "sha256": "a" * 64},
    "target": {"editionId": "target", "language": "grc", "revision": "r2", "sha256": "b" * 64},
}


class LineageAlignmentTest(unittest.TestCase):
    def test_native_references_and_explicit_gaps(self):
        source = [("a", "980a.1"), ("b", "980a.2"), ("omit", "980a.3")]
        target = [("b", "A.2"), ("addition", "A.3"), ("a", "A.1")]
        document = build_alignment(source, target, MANIFEST)
        self.assertEqual(document["provenance"]["sourceRevision"], "r1")
        self.assertEqual(document["provenance"]["targetSha256"], "b" * 64)
        self.assertEqual(
            [(unit["source"], unit["target"]) for unit in document["units"]],
            [
                ([{"ref": "980a.1"}], [{"ref": "A.1"}]),
                ([{"ref": "980a.2"}], [{"ref": "A.2"}]),
                ([{"ref": "980a.3"}], []),
                ([], [{"ref": "A.3"}]),
            ],
        )
        with self.assertRaisesRegex(ValueError, "1 source-only, 1 target-only"):
            build_alignment(source, target, MANIFEST, require_complete=True)

    def test_ambiguous_or_unrelated_anchors_fail(self):
        source = [("a", "980a.1")]
        for target in (
            [("a", "A.1"), ("a", "A.2")],
            [("a", "A.1"), ("b", "A.1")],
            [("other", "A.1")],
        ):
            with self.subTest(target=target), self.assertRaises(ValueError):
                build_alignment(source, target, MANIFEST)


if __name__ == "__main__":
    unittest.main()
