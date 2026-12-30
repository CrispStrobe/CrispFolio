"""Offline regression for the independently replayed Hallberg and wave-3 packs.

The checked-in replay records evidence from actual Dart reader packs. This test
does not rerun or claim to independently verify the HF payloads; it ensures that
later catalogue changes cannot silently detach the evidence from its source pins.
"""
import json
from pathlib import Path
import re
import unittest

ROOT = Path(__file__).resolve().parent.parent


def load(path):
    return json.loads((ROOT / path).read_text(encoding="utf-8"))


def expected_pins(hallberg, scholarly):
    pins = {}

    def add(ident, revision, row):
        if ident in pins:
            raise ValueError(f"duplicate publication ID: {ident}")
        if (not re.fullmatch(r"[0-9a-f]{40}", revision)
                or not re.fullmatch(r"[0-9a-f]{64}", row["sha256"])):
            raise ValueError(f"invalid publication pin: {ident}")
        pins[ident] = (revision, row["sha256"], row["licence"])

    for record in hallberg["records"]:
        variant = record["variants"]
        work = variant["work"]
        if not re.fullmatch(r"hindawi-[0-9]+", work):
            raise ValueError(f"invalid Hallberg work: {work}")
        add("hq-arabic." + work.removeprefix("hindawi-"),
            hallberg["revision"], variant)
    for row in scholarly["files"]:
        add(row["id"], scholarly["revision"], row)
    return pins


def check_replay(rows, pins):
    seen = set()
    for row in rows:
        ident = row["id"]
        if ident in seen:
            raise ValueError(f"duplicate replay ID: {ident}")
        seen.add(ident)
        actual = (row["revision"], row["sha256"], row["licence"])
        if pins.get(ident) != actual:
            raise ValueError(f"replay pin mismatch: {ident}")
        for key in ("passages", "tokens"):
            if type(row[key]) is not int or row[key] <= 0:
                raise ValueError(f"invalid {key}: {ident}")
        if type(row["warnings"]) is not int or row["warnings"] != 0:
            raise ValueError(f"unexpected warnings: {ident}")
    if seen != set(pins):
        raise ValueError("incomplete replay")


class AdditionalEtextReplayTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.hallberg = load("tool/hallberg_mixed_reader.json")
        cls.scholarly = load("tool/scholarly_etext_wave3_published.json")
        cls.rows = load("docs/benchmarks/additional-etext-reader-replay.json")
        cls.pins = expected_pins(cls.hallberg, cls.scholarly)

    def test_exact_frozen_replay(self):
        self.assertEqual(len(self.hallberg["records"]), 4)
        self.assertEqual(len(self.scholarly["files"]), 27)
        self.assertEqual(len(self.pins), 31)
        check_replay(self.rows, self.pins)
        self.assertEqual(sum(r["passages"] for r in self.rows), 111831)
        self.assertEqual(sum(r["tokens"] for r in self.rows), 1450108)

    def test_reject_changed_metadata_and_invalid_counts(self):
        for key, wrong in (
            ("revision", "0" * 40), ("sha256", "0" * 64),
            ("licence", "CC-BY-4.0"), ("passages", 0), ("tokens", True),
            ("warnings", 1),
        ):
            with self.subTest(key=key):
                row = self.rows[1]
                self.assertNotEqual(row[key], wrong)
                with self.assertRaises(ValueError):
                    check_replay([self.rows[0], dict(row, **{key: wrong}),
                                  *self.rows[2:]], self.pins)

    def test_reject_incomplete_duplicate_and_unknown_replays(self):
        for rows in (self.rows[:-1], [*self.rows, self.rows[0]],
                     [dict(self.rows[0], id="unknown"), *self.rows[1:]]):
            with self.assertRaises(ValueError):
                check_replay(rows, self.pins)

    def test_reject_duplicate_source_pins(self):
        duplicate = dict(self.scholarly,
                         files=[*self.scholarly["files"], self.scholarly["files"][0]])
        with self.assertRaises(ValueError):
            expected_pins(self.hallberg, duplicate)


if __name__ == "__main__":
    unittest.main()
