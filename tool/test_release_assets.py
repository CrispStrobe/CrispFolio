"""Small archive fixtures for complete and interrupted platform builds."""

from io import BytesIO
from pathlib import Path
import tarfile
import tempfile
import unittest
from unittest.mock import patch
import zipfile

from release_assets import PAYLOADS, validate
import web_crispnlp


class ReleaseAssets(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.folder = Path(tmp.name)
        for group in PAYLOADS.values():
            for name, entries in group.items():
                if name.endswith(".tar.gz"):
                    with tarfile.open(self.folder / name, "w:gz") as archive:
                        for item in entries:
                            info = tarfile.TarInfo("./" + item)
                            info.size = 1
                            archive.addfile(info, BytesIO(b"x"))
                else:
                    with zipfile.ZipFile(self.folder / name, "w") as archive:
                        for item in entries:
                            archive.writestr(item, b"x")

    def test_all_platforms_and_source(self):
        validate(self.folder, "all")
        (self.folder / "crispfolio-source.tar.gz").unlink()
        with self.assertRaisesRegex(ValueError, "source.tar.gz"):
            validate(self.folder, "all")

    @patch("release_assets.subprocess.run")
    def test_keeps_completed_apple_assets_when_ios_fails(self, run):
        (self.folder / "crispfolio-ios-appstore-unsigned.ipa").write_bytes(b"partial")
        with self.assertRaisesRegex(ValueError, "unsigned.ipa"):
            validate(self.folder, "macos-x64", "v0.3.0")
        args = run.call_args.args[0]
        self.assertIn(self.folder / "crispfolio-cli-macos-x64.tar.gz", args)
        self.assertIn(self.folder / "crispfolio-macos-universal-appstore.zip", args)
        self.assertFalse(any(str(arg).endswith(".ipa") for arg in args))

    def test_apple_apps_survive_missing_arm_runner(self):
        (self.folder / "crispfolio-cli-macos-arm64.tar.gz").unlink()
        validate(self.folder, "macos-x64")
        with self.assertRaisesRegex(ValueError, "cli-macos-arm64"):
            validate(self.folder, "all")

    def test_linux_helper_required_in_cli_and_desktop(self):
        for name in PAYLOADS["linux-x64"]:
            self.assertIn("crisp-ar", PAYLOADS["linux-x64"][name])
            self.assertIn("crispnlp.LICENSE", PAYLOADS["linux-x64"][name])

    def test_missing_greek_helper_blocks_direct_app(self):
        name = "crispfolio-macos-universal.zip"
        with zipfile.ZipFile(self.folder / name, "w") as archive:
            for path in PAYLOADS["macos-x64"][name]:
                if not path.endswith("/crispasr-grc"):
                    archive.writestr(path, b"x")
        with self.assertRaisesRegex(ValueError, "crispasr-grc"):
            validate(self.folder, "macos-x64")

    def test_no_direct_helpers_in_store_build(self):
        name = "crispfolio-macos-universal-appstore.zip"
        with zipfile.ZipFile(self.folder / name, "a") as archive:
            archive.writestr("CrispFolio.app/Contents/Helpers/crispasr-grc", b"x")
        with self.assertRaisesRegex(ValueError, "direct speech"):
            validate(self.folder, "macos-x64")

    def test_linux_desktop_requires_voice_and_credit(self):
        names = PAYLOADS["linux-x64"]["crispfolio-linux-x64.tar.gz"]
        self.assertIn("crispasr-tools/crispasr-grc", names)
        self.assertIn("crispasr-tools/mms-grc.LICENSE", names)

    def test_stage_linux_helper_with_licence(self):
        data = BytesIO()
        with tarfile.open(fileobj=data, mode="w:gz") as archive:
            helper = tarfile.TarInfo("crisp-ar")
            helper.size = 3
            archive.addfile(helper, BytesIO(b"exe"))
        with patch.object(web_crispnlp, "fetch", return_value=data.getvalue()):
            web_crispnlp.stage_linux(self.folder)
        binary = self.folder / "crisp-ar"
        self.assertEqual(binary.read_bytes(), b"exe")
        self.assertTrue(binary.stat().st_mode & 0o111)
        self.assertIn("ggml", (self.folder / "crispnlp.LICENSE").read_text())

    def test_helper_digest_mismatch_stops_install(self):
        with patch.object(web_crispnlp.subprocess, "check_output", return_value=b"changed"):
            with self.assertRaisesRegex(ValueError, "digest"):
                web_crispnlp.fetch("fixture", "0" * 64)

    def test_wrong_or_empty_payload(self):
        with zipfile.ZipFile(self.folder / "crispfolio-windows-x64.zip", "w") as archive:
            archive.writestr("crispfolio.exe", b"")
            archive.writestr("flutter_windows.dll", b"x")
        with self.assertRaisesRegex(ValueError, "crispfolio.exe"):
            validate(self.folder, "windows-x64")
