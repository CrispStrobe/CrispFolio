"""Check the first-party grant independently of corpus and dependency policy."""
from hashlib import sha256
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[1]
# WordUniverse 1a22b8effbd65f4093481159ee28d970c6f4527c, including Section 7.
LICENCE = "e966958503ce09ff05eae1cf2f4ebdec831c5855d4e65f00139512112c6b9f6d"


def read(path):
    return (ROOT / path).read_text(encoding="utf-8")


class ProjectLicence(unittest.TestCase):
    def test_notice(self):
        licence = read("LICENSE")
        self.assertEqual(sha256(licence.encode()).hexdigest(), LICENCE)
        self.assertIn("Copyright (c) 2026 CrispFolio contributors", read("NOTICE"))
        self.assertEqual(read("app/assets/crispfolio.txt"), licence + "\n" + read("NOTICE"))
        for path in ("app/pubspec.yaml", "app/lib/main.dart"):
            self.assertIn("assets/crispfolio.txt", read(path))

    def test_about(self):
        page = read("app/lib/pages/about_page.dart")
        self.assertIn("$_source/tree/$_revision", page)
        key = page.split("'CrispFolio is free software under ", 1)[1].split("',", 1)[0]
        key = "CrispFolio is free software under " + "".join(
            line.strip().strip("'") for line in key.splitlines()
        )
        self.assertIn("GNU AGPLv3", key)
        for lang in ("german", "french"):
            self.assertIn("'" + key + "':", read("app/lib/words/" + lang + ".dart"))

    def test_release(self):
        release = read(".github/workflows/release.yml")
        self.assertEqual(release.count("flutter build "), release.count("GIT_HASH_FULL="))
        self.assertIn("dist/crispfolio-source.tar.gz HEAD", release)
        self.assertLess(release.index("git archive"), release.index("sha256sum crispfolio-"))


if __name__ == "__main__":
    unittest.main()
