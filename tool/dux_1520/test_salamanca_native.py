import argparse
import hashlib
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

from salamanca_infer import validate_panel
from salamanca_native import (
    engine,
    expansion_payloads,
    infer_native,
    parse_boundaries,
    stream_expansions,
)


class NativeSalamancaTest(unittest.TestCase):
    def test_batch_uses_nfc_and_excludes_the_printed_boundary_mark(self):
        panel = {
            "abbreviations": [{"id": "window", "text": "ai\u0304am"}],
            "boundaries": [{"id": "line", "left": "num er\u0303¬", "right": "um"}],
        }
        args = argparse.Namespace(
            byt5_binary="byt5",
            byt5_model="by.gguf",
            byt5_jsonl=False,
            canine_binary="canine",
            canine_model="ca.gguf",
            canine_batch_size=2,
            canine_fixed_padding=False,
        )

        def invoke(command, role, payload=None):
            if role == "CANINE":
                assert command[0:2] == ["canine", "ca.gguf"]
                assert command[3:] == ["--batch-size", "2", "--compact-padding"]
                assert command[2].read_bytes() == "line\tnum er\u0303\tum\n".encode()
                return "line\t4\t0.98201379\t1\n"
            assert role == "ByT5 for window"
            assert command == ["byt5", "by.gguf"]
            assert payload == "aīam".encode()
            return "animam"

        with (
            patch(
                "salamanca_native.engine",
                side_effect=lambda role, exe, model: ([exe, model], {"role": role}),
            ),
            patch("salamanca_native.invoke", side_effect=invoke),
        ):
            expansions, boundaries, receipt = infer_native(panel, args)
        self.assertEqual(expansions, [{"id": "window", "prediction": "animam"}])
        self.assertEqual(
            boundaries,
            [{"id": "line", "logit": 4.0, "score": 0.98201379, "join": True}],
        )
        self.assertEqual(receipt["canine"], {"batch_size": 2, "padding": "compact"})
        self.assertTrue(panel["boundaries"][0]["left"].endswith("¬"))

    def test_uses_the_native_join_decision_and_rejects_bad_rows(self):
        rows = [{"id": "a\u2028b"}]
        parsed = parse_boundaries("a\u2028b\t-6.407\t0.00164706155\t1\r\n", rows)
        self.assertTrue(parsed[0]["join"])
        for bad in (
            "",
            "b\t1\t1\t1\n",
            "a\u2028b\tnan\t0.8\t1\n",
            "a\u2028b\t1\tinf\t1\n",
        ):
            with self.subTest(output=bad), self.assertRaises(ValueError):
                parse_boundaries(bad, rows)

    def test_expander_checks_utf8_bytes_after_normalizing(self):
        valid = "é" * 255 + "a"
        invalid = "é" * 256
        self.assertEqual(
            list(expansion_payloads([{"id": "fine", "text": valid}])),
            [("fine", valid.encode())],
        )
        with self.assertRaisesRegex(ValueError, "overlong"):
            list(expansion_payloads([{"id": "overlong", "text": invalid}]))

    def test_stream_preserves_unicode_and_checks_order_and_completion(self):
        request = [("window", "aīam\nx".encode()), ("next", b"u")]
        good = '{"id":"window","text":"animam\\nx"}\n{"id":"next","text":"u"}\n'
        with patch("salamanca_native.invoke", return_value=good) as invoke:
            predictions = stream_expansions(["byt5", "weights"], request)
        self.assertEqual(predictions[0], {"id": "window", "prediction": "animam\nx"})
        self.assertEqual(invoke.call_args.args[0], ["byt5", "weights", "--jsonl"])
        for invalid in (good.rstrip("\n"), good.replace('"window"', '"late"'), "\n"):
            with (
                patch("salamanca_native.invoke", return_value=invalid),
                self.assertRaises(ValueError),
            ):
                stream_expansions(["byt5", "weights"], request)

    def test_model_digest_must_match_the_release(self):
        with tempfile.TemporaryDirectory() as directory:
            fake = Path(directory) / "model.gguf"
            fake.write_bytes(b"fixture")
            with self.assertRaisesRegex(ValueError, "pinned"):
                engine("boundary", fake, fake)
            sha = hashlib.sha256(fake.read_bytes()).hexdigest()
            with patch(
                "salamanca_native.PINS",
                {
                    "boundary": {
                        "repo": "test/model",
                        "revision": "fixture",
                        "variants": {sha: "Q8_0"},
                    }
                },
            ):
                command, receipt = engine("boundary", fake, fake)
            self.assertEqual(command, [fake.resolve(), fake.resolve()])
            self.assertEqual(receipt["sha256"], sha)
            self.assertEqual(receipt["precision"], "Q8_0")

    def test_duplicate_ids_rejected_within_each_stage(self):
        with self.assertRaisesRegex(ValueError, "duplicates|duplicate"):
            validate_panel(
                {"abbreviations": [], "boundaries": [{"id": "l"}, {"id": "l"}]}
            )


if __name__ == "__main__":
    unittest.main()
