import unittest

from ci_web import web_builds


class WebBuildSelection(unittest.TestCase):
    def test_nonshipping_changes(self):
        self.assertEqual(web_builds(["docs/x.md", "packages/core/test/file.dart"], b""), "none")

    def test_ordinary_app_and_package_sources(self):
        self.assertEqual(web_builds(["app/lib/view.dart", "packages/core/lib/x.dart"], b""), "standard")

    def test_store_edits_and_unknown_changes(self):
        for name in ["app/web/index.html", "packages/core/pubspec.yaml", "new/input"]:
            self.assertEqual(web_builds([name], b""), "both")
        for flag in [b"storeBuild", b"forStore", b"FOLIO_STORE_BUILD"]:
            self.assertEqual(web_builds(["app/lib/new.dart"], b"- " + flag), "both")
