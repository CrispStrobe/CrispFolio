import unittest

from ci_web import docs_only, web_builds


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

    def test_offline_tools_do_not_require_release_builds(self):
        for tool in ["mirror_hq_etext", "historical_ocr", "test_ci_web"]:
            self.assertEqual(web_builds([f"tool/{tool}.py"], b""), "none")
        self.assertEqual(web_builds(["tool/web_startup.py"], b""), "both")

    def test_only_documentation(self):
        self.assertTrue(docs_only(["README.md", "docs/PLAN.md"]))
        for name in ["docs/tool.py", "app/assets/x.md", "tool/README.md", "app/lib/a.dart"]:
            self.assertFalse(docs_only(["docs/PLAN.md", name]))
        self.assertFalse(docs_only([]))
