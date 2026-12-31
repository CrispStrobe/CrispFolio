"""Synthetic DictUnifier records only. No dictionary or network required."""

from pathlib import Path
import struct
import tempfile
import unittest
from xml.etree import ElementTree as ET
import zlib

from import_apple_dictionary import convert


def record(title, body):
    data = (f'<d:entry d:title="{title}"><h1>{title}</h1>'
            f'<pre>{body}</pre></d:entry>\n').encode()
    return struct.pack("<I", len(data)) + data


def dictionary(*blocks):
    payload = bytearray()
    for block in blocks:
        data = zlib.compress(block)
        payload += struct.pack("<III", len(data) + 8, len(data) + 4, len(block)) + data
    header = bytearray(96)
    struct.pack_into("<I", header, 64, len(payload) + 32)
    struct.pack_into("<I", header, 76, 32)
    struct.pack_into("<I", header, 84, len(blocks))
    return header + payload + bytes(32)


class AppleDictionaryTest(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.bundle = Path(tmp.name) / "sample.dictionary"
        self.source = self.bundle / "Contents" / "Body.data"
        self.source.parent.mkdir(parents=True)
        self.out = Path(tmp.name) / "local.xml"

    def test_multiple_blocks_and_homographs(self):
        self.source.write_bytes(dictionary(
            record("a(1)", '<d:index d:value="unused"/><b>α</b>&amp;β<br>γ')
            + record("a(2)", '<script>ignored</script><i>second</i>'),
            record("λόγος", 'Wörter &lt;test&gt; <style>ignored</style>'),
        ))
        self.assertEqual(convert(self.bundle, self.out, "grc", True), 3)
        text = self.out.read_text(encoding="utf-8")
        self.assertIn('<orth xml:lang="grc">a</orth>', text)
        entries = ET.fromstring(text).findall(".//{*}entry")
        self.assertEqual([e.get("n") for e in entries], ["a(1)", "a(2)", "λόγος"])
        self.assertEqual([e.findtext("{*}form/{*}orth") for e in entries], ["a", "a", "λόγος"])
        self.assertEqual([e.text for e in ET.fromstring(text).findall(".//{*}def")],
                         ["α&β", "γ", "second", "Wörter <test>"])

    def test_preserve_titles_by_default_and_prevent_overwrite(self):
        self.source.write_bytes(dictionary(record("ex(4)", "Definition")))
        self.assertEqual(convert(self.source, self.out, "la"), 1)
        self.assertEqual(ET.parse(self.out).findtext(".//{*}orth"), "ex(4)")
        with self.assertRaises(FileExistsError):
            convert(self.source, self.out, "la")

    def test_resources_subdirectory_and_language(self):
        nested = self.source.parent / "Resources"
        nested.mkdir()
        (nested / "Body.data").write_bytes(dictionary(record("ex", "definition")))
        with self.assertRaises(ValueError):
            convert(self.bundle, self.out, "")
        self.assertFalse(self.out.exists())
        self.assertEqual(convert(self.bundle, self.out, "la-x-medieval"), 1)

    def test_invalid_input_never_leaves_partial_output(self):
        valid = record("ex", "definition")
        bad_size = dictionary(valid)
        struct.pack_into("<I", bad_size, 104, 1)
        corrupt = dictionary(valid)
        corrupt[108] ^= 0xFF
        for data in [corrupt, b"unknown", dictionary(valid)[:100], bad_size, dictionary(valid, b"x"),
                     dictionary(valid, valid[:-3]), dictionary(record("ex", "")),
                     dictionary(valid, record("", "body")), dictionary(record("a", "b\0c"))]:
            with self.subTest(data=data[:8]):
                self.source.write_bytes(data)
                with self.assertRaises((ValueError, zlib.error)):
                    convert(self.source, self.out, "la")
                self.assertFalse(self.out.exists())


if __name__ == "__main__":
    unittest.main()
