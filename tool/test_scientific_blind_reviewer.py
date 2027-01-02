import unittest
from scientific_blind_reviewer import prepare, render, PROTOCOL


class ReviewerTest(unittest.TestCase):
    def setUp(self):
        self.packet = {"protocol": PROTOCOL, "panel_id": "panel", "pairs": [
            {"pair_id": "a", "query_id": "q", "source_id": "s",
             "query_text": "</script><script>alert('x')</script>", "source_text": "text"},
            {"pair_id": "b", "query_id": "r", "source_id": "s"}
        ]}

    def test_blind_render_escapes_text(self):
        page = render(prepare(self.packet))
        self.assertNotIn("</script><script>alert", page)
        self.assertIn(r"\u003c/script\u003e", page)
        self.assertIn("Content-Security-Policy", page)

    def test_rejects_nonblind_pair(self):
        self.packet["pairs"][0]["rank"] = 1
        with self.assertRaises(ValueError):
            prepare(self.packet)

    def test_adjudicator_subset(self):
        t = {"panel_id": "panel", "protocol": PROTOCOL,
             "judgments": [{"pair_id": "b", "label": None, "reason": ""}]}
        self.assertEqual([x["pair_id"] for x in prepare(self.packet, t)["pairs"]], ["b"])
        t["panel_id"] = "other"
        with self.assertRaises(ValueError):
            prepare(self.packet, t)

    def test_duplicate_identity_rejected(self):
        self.packet["pairs"][1]["pair_id"] = "a"
        with self.assertRaises(ValueError):
            prepare(self.packet)
