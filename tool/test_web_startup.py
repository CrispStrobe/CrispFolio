import base64
import hashlib
import json
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

from compare_cold import BOOTSTRAP, MODULE, with_hint
from web_startup import MARKER, SW_INTEGRITY, SW_PRECACHE_MARKER, SW_VERSION_TOKEN, optimize, write_service_worker


class StartupTest(unittest.TestCase):
    def setUp(self):
        root = tempfile.TemporaryDirectory()
        self.addCleanup(root.cleanup)
        self.site = Path(root.name)
        self.html = self.site / "index.html"
        self.html.write_text(MARKER)
        (self.site / "assets").mkdir()
        (self.site / "assets/FontManifest.json").write_text(json.dumps([
            {"fonts": [{"asset": "face A.ttf"}, {"asset": "face A.ttf"}]},
        ]))

    def test_alternating_cold_profiles_change_only_the_module_hint(self):
        for live in (BOOTSTRAP, BOOTSTRAP + MODULE):
            control = with_hint(live, False)
            early = with_hint(live, True)
            self.assertNotIn(MODULE, control)
            self.assertEqual(early.count(MODULE), 1)
            self.assertEqual(early.replace('\n  ' + MODULE, ''), control)
        with self.assertRaises(ValueError):
            with_hint(BOOTSTRAP + MODULE * 2, False)

    def test_preloads_each_required_asset_once_without_a_renderer_assumption(self):
        (self.site / "assets/face A.ttf").touch()
        optimize(self.site)
        text = self.html.read_text()
        self.assertEqual(text.count('as="fetch" crossorigin'), 2)
        self.assertEqual(text.count('href="assets/face%20A.ttf"'), 1)
        self.assertIn('href="assets/FontManifest.json"', text)
        self.assertNotIn(".wasm", text)

    def test_tafsir_italic_is_off_the_startup_path_but_installed_offline(self):
        manifest = self.site / "assets/FontManifest.json"
        regular = {"asset": "assets/fonts/GentiumPlus-Regular.ttf"}
        italic = {"asset": "assets/fonts/GentiumPlus-Italic.ttf", "style": "italic"}
        arabic = {"asset": "assets/fonts/ScheherazadeNew-Regular.ttf"}
        faces = [{"family": "Gentium Plus", "fonts": [regular, italic]},
                 {"family": "Scheherazade New", "fonts": [arabic]}]
        manifest.write_text(json.dumps(faces))
        for face in [regular, arabic]:
            path = self.site / "assets" / face["asset"]
            path.parent.mkdir(parents=True, exist_ok=True)
            path.touch()
        with self.assertRaisesRegex(ValueError, "Incomplete Gentium"):
            optimize(self.site)
        self.assertEqual(json.loads(manifest.read_text()), faces)
        (self.site / "assets" / italic["asset"]).touch()
        optimize(self.site)
        faces[0]["fonts"] = [regular]
        self.assertEqual(json.loads(manifest.read_text()), faces)
        self.assertNotIn(italic["asset"], self.html.read_text())
        for face in [regular, arabic]:
            self.assertIn(face["asset"], self.html.read_text())
        template = Path(__file__).resolve().parents[1] / "app/web/sw.js"
        (self.site / "sw.js").write_bytes(template.read_bytes())
        self.assertIn("./assets/" + italic["asset"], write_service_worker(self.site, "test"))

    def test_script_fallbacks_are_installed_offline_outside_the_startup_manifest(self):
        from web_startup import SCRIPT_FACES
        root = Path(__file__).resolve().parents[1]
        loader = (root / "app/lib/theme.dart").read_text()
        manifest = self.site / "assets/FontManifest.json"
        faces = json.loads(manifest.read_text())
        (self.site / "assets/face A.ttf").touch()
        scripts = [{"family": family, "fonts": [{"asset": path}]}
                   for family, path in SCRIPT_FACES.items()]
        manifest.write_text(json.dumps(faces + scripts))
        with self.assertRaisesRegex(ValueError, "missing script font"):
            optimize(self.site)
        for family, asset in SCRIPT_FACES.items():
            self.assertIn(f"'{family}': '{asset}'", loader)
            path = self.site / "assets" / asset
            path.parent.mkdir(parents=True, exist_ok=True)
            path.touch()
        optimize(self.site)
        self.assertEqual(json.loads(manifest.read_text()), faces)
        (self.site / "sw.js").write_bytes((root / "app/web/sw.js").read_bytes())
        urls = write_service_worker(self.site, "scripts")
        for asset in SCRIPT_FACES.values():
            self.assertNotIn(asset, self.html.read_text())
            self.assertIn("./assets/" + asset, urls)

    def test_only_complete_wasm_builds_hint_the_support_module(self):
        (self.site / "assets/face A.ttf").touch()
        (self.site / "main.dart.js").touch()
        for module, wasm in [(False, False), (False, True), (True, False), (True, True)]:
            with self.subTest(module=module, wasm=wasm):
                self.html.write_text(MARKER)
                for name, present in [("main.dart.mjs", module), ("main.dart.wasm", wasm)]:
                    path = self.site / name
                    if present:
                        path.touch()
                    else:
                        path.unlink(missing_ok=True)
                optimize(self.site)
                html = self.html.read_text()
                hint = '<link rel="modulepreload" href="main.dart.mjs" crossorigin>'
                self.assertEqual(html.count(hint), int(module and wasm))
                if module and wasm:
                    self.assertLess(html.index(hint), html.index("FontManifest.json"))
                self.assertNotIn(".wasm", html)
                self.assertNotIn("main.dart.js", html)

    def test_missing_font_does_not_leave_partial_html(self):
        with self.assertRaises(ValueError):
            optimize(self.site)
        self.assertEqual(self.html.read_text(), MARKER)

    def test_offline_renderers_cover_normal_and_fallback_engines(self):
        template = Path(__file__).resolve().parents[1] / "app" / "web"
        bootstrap = (template / "flutter_bootstrap.js").read_text()
        self.assertNotIn("enableWimp", bootstrap)
        self.assertNotIn("preferWebParagraph", bootstrap)
        (self.site / "sw.js").write_bytes((template / "sw.js").read_bytes())
        required = ("skwasm", "skwasm_heavy", "canvaskit", "chromium/canvaskit")
        optional = ("wimp", "webparagraph/canvaskit")
        for stem in required + optional:
            for ext in ("js", "wasm"):
                path = self.site / "canvaskit" / f"{stem}.{ext}"
                path.parent.mkdir(exist_ok=True, parents=True)
                path.touch()
        urls = write_service_worker(self.site, "test")
        self.assertCountEqual([u for u in urls if u.startswith("./canvaskit/")],
                              [f"./canvaskit/{stem}.{ext}" for stem in required
                               for ext in ("js", "wasm")])

    def test_arabic_input_metre_and_document_loaders_work_on_first_offline_visit(self):
        template = Path(__file__).resolve().parents[1] / "app" / "web"
        (self.site / "sw.js").write_bytes((template / "sw.js").read_bytes())
        installed = (
            "assets/assets/fonts/PoetryKitab.ttf",
            "assets/packages/folio_tools/arabic_words.xz",
            "scan_document.mjs", "ocr_browser.mjs",
        )
        optional = (
            "assets/assets/fonts/TashkeelKitab.ttf",
            "scan-codecs/pdf/pdf.min.mjs", "ocr-codecs/tesseract.esm.min.js",
        )
        for name in installed + optional:
            path = self.site / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.touch()
        urls = write_service_worker(self.site, "0.3.0-abc123")
        for name in installed:
            self.assertIn("./" + name, urls)
        for name in optional:
            self.assertNotIn("./" + name, urls)

    def test_stamps_runtime_identity_before_computing_shell_hash(self):
        template = Path(__file__).resolve().parents[1] / "app" / "web"
        for name in ("index.html", "sw.js"):
            (self.site / name).write_bytes((template / name).read_bytes())
        version = dict(commit="123", datasetRevision="abc", buildUtc="2026-01-01T12:00:00Z")
        (self.site / "version.json").write_text(json.dumps(version))
        write_service_worker(self.site, "build")
        self.assertIn('data-reader-shell="123|abc|2026-01-01T12:00:00Z"', self.html.read_text())
        expected = "sha256-" + base64.b64encode(hashlib.sha256(self.html.read_bytes()).digest()).decode()
        self.assertIn(expected, (self.site / "sw.js").read_text())

    def test_service_worker_stamps_version_and_skips_optional_corpora(self):
        sw = self.site / "sw.js"
        sw.write_text(
            f"const CACHE_VERSION = '{SW_VERSION_TOKEN}';\n"
            f"const INTEGRITY = {SW_INTEGRITY};\n"
            f"const PRECACHE_URLS = {SW_PRECACHE_MARKER} ['./'];\n",
            encoding="utf-8",
        )
        (self.site / "manifest.json").write_text("{}")
        (self.site / ".github/workflows").mkdir(parents=True)
        (self.site / ".github/workflows/pages.yml").touch()
        (self.site / "assets/.previous").mkdir()
        (self.site / "assets/.previous/font.ttf").touch()
        (self.site / "reader-release.json").touch()
        (self.site / "model-inventory.json").touch()
        executables = ("main.dart.wasm", "main.dart.js", "worker_bootstrap.js", "worker.js",
                       "worker.mjs", "worker.support.js", "worker.wasm")
        for name in executables:
            (self.site / name).write_bytes(name.encode())
        (self.site / "main.dart.part.1.wasm").write_bytes(b"deferred")
        (self.site / "sources").mkdir()
        (self.site / "sources/big.txt").write_text("x")
        (self.site / "ocr-codecs").mkdir()
        (self.site / "ocr-codecs/model.wasm").write_bytes(b"ocr")

        (self.site / "main.dart_module4.wasm").touch()
        (self.site / "worker_module1.wasm").touch()
        (self.site / "main.dart.js_1.part.js").touch()
        (self.site / "assets/NOTICES").write_text("licences")
        (self.site / "assets/assets").mkdir(parents=True, exist_ok=True)
        (self.site / "assets/assets/crispasr.json").write_text("{}")
        urls = write_service_worker(self.site, "0.2.0-abc123")
        rendered = sw.read_text(encoding="utf-8")
        hashes = json.loads(rendered.split("const INTEGRITY = ")[1].split(";")[0])
        expected = "sha256-" + base64.b64encode(hashlib.sha256(self.html.read_bytes()).digest()).decode()
        self.assertEqual(hashes["./"], expected)
        self.assertEqual(hashes["./index.html"], expected)
        for name in executables:
            expected = "sha256-" + base64.b64encode(hashlib.sha256(name.encode()).digest()).decode()
            self.assertEqual(hashes["./" + name], expected)
        self.assertIn("0.2.0-abc123", rendered)
        self.assertNotIn(SW_VERSION_TOKEN, rendered)
        self.assertIn("./manifest.json", urls)
        self.assertNotIn("./.github/workflows/pages.yml", urls)
        self.assertNotIn("./assets/.previous/font.ttf", urls)
        self.assertNotIn("./reader-release.json", urls)
        self.assertNotIn("./model-inventory.json", urls)
        self.assertIn("./main.dart.wasm", urls)
        self.assertNotIn("./sw.js", urls)
        self.assertNotIn("./main.dart_module4.wasm", urls)
        self.assertNotIn("./worker_module1.wasm", urls)
        self.assertNotIn("./main.dart.js_1.part.js", urls)
        self.assertNotIn("./main.dart.part.1.wasm", urls)
        self.assertNotIn("./assets/NOTICES", urls)
        self.assertNotIn("./assets/assets/crispasr.json", urls)
        self.assertFalse(any(u.startswith("./sources/") for u in urls))
        self.assertFalse(any(u.startswith("./ocr-codecs/") for u in urls))

    def test_service_worker_precaches_only_the_active_browser_runtime(self):
        template = Path(__file__).resolve().parents[1] / "app/web/sw.js"
        source = template.read_text(encoding="utf-8")
        self.assertIn("selectPrecacheUrls", source)
        self.assertIn("supportsWasmGc", source)
        self.assertIn("preferredUiLanguage", source)
        node = shutil.which("node")
        if not node:
            self.skipTest("node not installed")
        urls = [
            "./",
            "./index.html",
            "./main.dart.wasm",
            "./main.dart.mjs",
            "./main.dart.js",
            "./worker_bootstrap.js",
            "./worker.wasm",
            "./worker.mjs",
            "./worker.support.js",
            "./worker.js",
            "./canvaskit/skwasm.js",
            "./canvaskit/skwasm.wasm",
            "./canvaskit/skwasm_heavy.js",
            "./canvaskit/skwasm_heavy.wasm",
            "./canvaskit/canvaskit.js",
            "./canvaskit/canvaskit.wasm",
            "./canvaskit/chromium/canvaskit.js",
            "./canvaskit/chromium/canvaskit.wasm",
            "./assets/ui-de.json",
            "./assets/ui-fr.json",
        ]
        # Extract helper functions from sw.js and evaluate them directly.
        start = source.index("function preferredUiLanguage(")
        end = source.index("\nlet cachePromise;", start)
        script = (
            source[start:end]
            + f"\nconst urls = {json.dumps(urls)};\n"
            + "console.log(JSON.stringify({\n"
            + "  wasmBlinkEn: selectPrecacheUrls(urls, true, 'skwasm', 'en'),\n"
            + "  wasmGeckoDe: selectPrecacheUrls(urls, true, 'skwasm_heavy', 'de'),\n"
            + "  jsBlinkFr: selectPrecacheUrls(urls, false, 'chromium/canvaskit', 'fr'),\n"
            + "  jsSafariEn: selectPrecacheUrls(urls, false, 'canvaskit', 'en'),\n"
            + "  fallback: selectPrecacheUrls(urls, true, 'canvaskit', 'en'),\n"
            + "  unknown: selectPrecacheUrls(urls, true, null, 'en'),\n"
            + "  jsOnlySite: selectPrecacheUrls(['./', './main.dart.js', './worker.js'], true, true, 'en'),\n"
            + "}));\n"
        )
        out = subprocess.check_output([node, "-e", script], text=True)
        result = json.loads(out)

        # Blink + WasmGC + English: keeps only skwasm + wasm executables, skips all 3 other renderers & ui-de/fr
        for expected in ("./main.dart.wasm", "./main.dart.mjs", "./worker.wasm", "./worker.mjs",
                         "./canvaskit/skwasm.js", "./canvaskit/skwasm.wasm"):
            self.assertIn(expected, result["wasmBlinkEn"])
        for skipped in ("./main.dart.js", "./worker.js", "./canvaskit/skwasm_heavy.wasm",
                        "./canvaskit/canvaskit.wasm", "./canvaskit/chromium/canvaskit.wasm",
                        "./assets/ui-de.json", "./assets/ui-fr.json"):
            self.assertNotIn(skipped, result["wasmBlinkEn"])

        # Non-Blink + WasmGC + German: keeps skwasm_heavy + ui-de.json, skips skwasm + canvaskit + ui-fr.json
        for expected in ("./main.dart.wasm", "./canvaskit/skwasm_heavy.wasm", "./assets/ui-de.json"):
            self.assertIn(expected, result["wasmGeckoDe"])
        for skipped in ("./main.dart.js", "./canvaskit/skwasm.wasm", "./canvaskit/canvaskit.wasm",
                        "./canvaskit/chromium/canvaskit.wasm", "./assets/ui-fr.json"):
            self.assertNotIn(skipped, result["wasmGeckoDe"])

        # Blink + JS-only + French: keeps chromium/canvaskit + ui-fr.json, skips wasm + skwasm + plain canvaskit
        for expected in ("./main.dart.js", "./worker.js", "./canvaskit/chromium/canvaskit.wasm",
                         "./assets/ui-fr.json"):
            self.assertIn(expected, result["jsBlinkFr"])
        for skipped in ("./main.dart.wasm", "./worker.wasm", "./canvaskit/skwasm.wasm",
                        "./canvaskit/skwasm_heavy.wasm", "./canvaskit/canvaskit.wasm",
                        "./assets/ui-de.json"):
            self.assertNotIn(skipped, result["jsBlinkFr"])

        # Non-Blink + JS-only + English: keeps plain canvaskit, skips chromium/canvaskit & all wasm/skwasm
        self.assertIn("./canvaskit/canvaskit.wasm", result["jsSafariEn"])
        for skipped in ("./main.dart.wasm", "./canvaskit/chromium/canvaskit.wasm",
                        "./canvaskit/skwasm.wasm", "./canvaskit/skwasm_heavy.wasm"):
            self.assertNotIn(skipped, result["jsSafariEn"])

        # WasmGC alone cannot guarantee that Flutter chose Skwasm.
        self.assertIn("./main.dart.js", result["fallback"])
        self.assertIn("./canvaskit/canvaskit.wasm", result["fallback"])
        self.assertIn("./worker.wasm", result["fallback"])
        self.assertNotIn("./main.dart.wasm", result["fallback"])
        for path in urls:
            if path.startswith(("./main.dart.", "./canvaskit/")):
                self.assertIn(path, result["unknown"])

        self.assertEqual(result["jsOnlySite"], ["./", "./main.dart.js", "./worker.js"])
