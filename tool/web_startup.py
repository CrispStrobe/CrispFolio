"""Prepare startup resource hints and the offline shell for Flutter web releases."""

import base64
import hashlib
import json
import sys
from html import escape
from pathlib import Path
from urllib.parse import quote

MARKER = "<!-- Flutter startup resources -->"
TAFSIR_ITALIC = "assets/fonts/GentiumPlus-Italic.ttf"
# Keep in sync with the fallback faces in app/lib/theme.dart.
SCRIPT_FACES = {
    "Noto Sans Syriac": "assets/fonts/NotoSansSyriac.ttf",
    "Noto Sans Thai": "assets/fonts/NotoSansThai.ttf",
    "Noto Sans Coptic": "assets/fonts/NotoSansCoptic-Regular.ttf",
}
SW_VERSION_TOKEN = "__CRISPFOLIO_CACHE_VERSION__"
SW_INTEGRITY = "/*__CRISPFOLIO_INTEGRITY__*/ {}"
SW_PRECACHE_MARKER = "/*__CRISPFOLIO_PRECACHE_URLS__*/"

# Directories with large optional corpora or on-demand codecs are cached at
# runtime on first fetch rather than eagerly precached on install.
_SKIP_PRECACHE_DIRS = {"sources", "readings", "packs", "models", "meaning", "scan-codecs", "ocr-codecs", "crispnlp", "crispasr", "dataset-index"}
# Neither opt-in Flutter renderer is enabled in app/web/flutter_bootstrap.js.
# Keep both files on the server for runtime fallback, outside the offline shell.
_OPTIONAL_RENDERERS = {
    "canvaskit/wimp.js", "canvaskit/wimp.wasm",
    "canvaskit/webparagraph/canvaskit.js", "canvaskit/webparagraph/canvaskit.wasm",
}
_SKIP_PRECACHE_FILES = {
    # These manifests are written after the worker, so stale copies can exist.
    "sw.js", "flutter_service_worker.js", "model-inventory.json", "reader-release.json",
    # Precache the small Arabic metre font and Latin-input word list. The
    # large vowel font, licence dump, and speech model catalogue load on demand.
    "TashkeelKitab.ttf", "reader-index.tsv.gz", "NOTICES", "crispasr.json",
}


def optimize(site: Path) -> None:
    html = site / "index.html"
    source = html.read_text(encoding="utf-8")
    if source.count(MARKER) != 1:
        raise ValueError("Missing or repeated startup marker")
    manifest = "assets/FontManifest.json"
    fonts = json.loads((site / manifest).read_text(encoding="utf-8"))
    # Flutter fetches every face in this manifest at engine startup. Only
    # tafsir notes request italic. Keep its file in the installed offline shell.
    deferred = False
    for family in fonts.copy():
        asset = SCRIPT_FACES.get(family.get("family"))
        if asset:
            if family["fonts"] != [{"asset": asset}] or not (site / "assets" / asset).is_file():
                raise ValueError(f"Unexpected or missing script font {asset}")
            fonts.remove(family)
            deferred = True
            continue
        if family.get("family") != "Gentium Plus":
            continue
        faces = family["fonts"]
        keep = [f for f in faces if f.get("style") != "italic" or f["asset"] != TAFSIR_ITALIC]
        if len(keep) != len(faces):
            if not keep or not (site / "assets" / TAFSIR_ITALIC).is_file():
                raise ValueError("Incomplete Gentium Plus font assets")
            family["fonts"] = keep
            deferred = True
    paths = dict.fromkeys("assets/" + font["asset"] for family in fonts for font in family["fonts"])
    # Flutter loads these with fetch(), not CSS. Use matching request mode and
    # credentials so the renderer consumes each preload exactly once.
    hints = []
    # Flutter awaits this small module before fetching the Wasm application.
    # Let the browser parse it alongside flutter_bootstrap.js. Leave the large
    # entry point and renderer choice to Flutter, including the JS fallback.
    if (site / "main.dart.mjs").is_file() and (site / "main.dart.wasm").is_file():
        hints.append('<link rel="modulepreload" href="main.dart.mjs" crossorigin>')
    for path in [manifest, *paths]:
        if not (site / path).is_file() or ".." in Path(path).parts:
            raise ValueError(f"Missing or invalid web asset {path!r}")
        url = escape(quote(path))
        hints.append(f'<link rel="preload" href="{url}" as="fetch" crossorigin fetchpriority="low">')
    if deferred:
        (site / manifest).write_text(json.dumps(fonts, separators=(",", ":")), encoding="utf-8")
    html.write_text(source.replace(MARKER, "\n  ".join(hints)), encoding="utf-8")


def write_service_worker(site: Path, version: str) -> list[str]:
    """Stamps the build cache version and precache asset list into sw.js."""
    sw = site / "sw.js"
    if not sw.is_file():
        raise ValueError(f"Missing service worker template {sw}")
    template = sw.read_text(encoding="utf-8")
    if any(token not in template for token in (SW_VERSION_TOKEN, SW_PRECACHE_MARKER, SW_INTEGRITY)):
        raise ValueError("Service worker template is missing required placeholders")

    html = site / "index.html"
    source = html.read_text(encoding="utf-8")
    if "__CRISPFOLIO_SHELL__" in source:
        metadata = json.loads((site / "version.json").read_bytes())
        identity = "|".join(metadata[key] for key in ("commit", "datasetRevision", "buildUtc"))
        html.write_text(source.replace("__CRISPFOLIO_SHELL__", escape(identity)), encoding="utf-8")

    urls = ["./"]
    for path in sorted(site.rglob("*")):
        if not path.is_file():
            continue
        rel = path.relative_to(site)
        if (rel.parts[0] in _SKIP_PRECACHE_DIRS or rel.name in _SKIP_PRECACHE_FILES
                or rel.as_posix() in _OPTIONAL_RENDERERS):
            continue
        # Pages can omit hidden directories even when Git tracks their contents.
        if any(part.startswith(".") for part in rel.parts) or rel.suffix in {".symbols", ".map"}:
            continue
        # Keep deferred wasm parts out of initial install precache; they are cached on demand.
        if ".part." in rel.name or rel.name.startswith(("main.dart_module", "worker_module")):
            continue
        urls.append("./" + "/".join(quote(part) for part in rel.parts))

    # The worker must reject a stale executable even if the CDN serves a
    # matching version.json. Deferred parts remain outside the install path.
    integrity = {}
    for name in ("index.html", "version.json", "flutter_bootstrap.js", "main.dart.mjs",
                 "main.dart.js", "main.dart.wasm", "worker_bootstrap.js", "worker.js",
                 "worker.wasm", "worker.mjs", "worker.support.js", "assets/ui-de.json", "assets/ui-fr.json"):
        if "./" + name in urls:
            digest = hashlib.sha256((site / name).read_bytes()).digest()
            integrity["./" + name] = "sha256-" + base64.b64encode(digest).decode("ascii")
    integrity["./"] = integrity["./index.html"]
    template = template.replace(SW_INTEGRITY, json.dumps(integrity))
    prefix, rest = template.split(SW_PRECACHE_MARKER, 1)
    end_bracket = rest.find("];")
    if end_bracket < 0:
        raise ValueError("Malformed precache list placeholder in sw.js")
    precache_json = json.dumps(urls, indent=2)
    rendered = (
        prefix.replace(SW_VERSION_TOKEN, version)
        + precache_json
        + ";"
        + rest[end_bracket + 2 :]
    )
    sw.write_text(rendered, encoding="utf-8")
    return urls


if __name__ == "__main__":
    site = Path("app/build/web")
    if len(sys.argv) >= 3 and sys.argv[1] == "--sw":
        write_service_worker(site, sys.argv[2])
    else:
        optimize(site)
