from pathlib import Path
import tempfile
import unittest

from browser_tests import suite


class BrowserTests(unittest.TestCase):
    def test_fixture_override_stays_in_browser_group(self):
        with tempfile.TemporaryDirectory() as folder:
            file = Path(folder) / "provider_test.dart"
            file.write_text("void main() {}\nclass Provider {\n  @override\n  String toString() => 'test';\n}")
            source, separate = suite([file])
            self.assertEqual(separate, [])
            self.assertIn("provider_test.dart", source)

    def test_isolate_metadata_and_async_registration(self):
        with tempfile.TemporaryDirectory() as folder:
            files = [Path(folder) / f"case{i}_test.dart" for i in range(4)]
            for file, text in zip(files, ["void main() {}", "@TestOn('vm')\nvoid main() {}",
                                          "Future<void> main() async {}", "void main() {}"]):
                file.write_text(text, encoding="utf-8")
            source, separate = suite(files)
            self.assertEqual(separate, files[1:3])
            self.assertEqual(source.count("group("), 2)
            self.assertIn("t0.main", source)
            self.assertIn("t3.main", source)
            self.assertNotIn("case1", source)
