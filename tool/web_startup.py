"""Start fetching Flutter's required fonts alongside the renderer in release builds."""

import json
from html import escape
from pathlib import Path
from urllib.parse import quote

MARKER = "<!-- Flutter startup resources -->"


def optimize(site: Path) -> None:
    html = site / "index.html"
    source = html.read_text(encoding="utf-8")
    if source.count(MARKER) != 1:
        raise ValueError("Missing or repeated startup marker")
    manifest = "assets/FontManifest.json"
    fonts = json.loads((site / manifest).read_text(encoding="utf-8"))
    paths = dict.fromkeys("assets/" + font["asset"] for family in fonts for font in family["fonts"])
    # Flutter loads these with fetch(), not CSS. Use matching request mode and
    # credentials so the renderer consumes each preload exactly once.
    hints = []
    for path in [manifest, *paths]:
        if not (site / path).is_file() or ".." in Path(path).parts:
            raise ValueError(f"Missing or invalid web asset {path!r}")
        url = escape(quote(path))
        hints.append(f'<link rel="preload" href="{url}" as="fetch" crossorigin fetchpriority="low">')
    html.write_text(source.replace(MARKER, "\n  ".join(hints)), encoding="utf-8")


if __name__ == "__main__":
    optimize(Path("app/build/web"))
