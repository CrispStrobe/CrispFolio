"""Stage the six credited Arabic downloads for tool/deploy_web.sh."""

import gzip
import hashlib
import json
from pathlib import Path

EDITIONS = {
    "munqidh": "CC-BY-NC-SA-4.0",
    "arabic-chainbank": "CC-BY-4.0",
    "arabic-wordnet": "CC-BY-SA-3.0",
    "arabic-verb-tables": "CC-BY-4.0",
    "lane-ar": "CC-BY-SA-3.0-US",
    "lisan-ar": "CC-BY-NC-SA-4.0",
}


def stage(directory: Path) -> None:
    target = directory / "publish"
    target.mkdir(exist_ok=True)
    manifest = {}
    for key, licence in EDITIONS.items():
        data = (directory / f"{key}.folio").read_bytes()
        if data[:8] != b"FOLIO1\n\n":
            raise ValueError(f"{key} is not a Folio edition")
        size = int.from_bytes(data[8:12], "little")
        header = json.loads(data[12:12 + size])
        info = header["info"]
        if (info["id"] != key or info["licence"] != licence
                or not info.get("attribution", "").strip()):
            raise ValueError(f"Check the edition and credits for {key}")
        if key == "munqidh" and "camelCandidates.c" not in header["sections"]:
            raise ValueError("Prepare the analyzed edition of al-Munqidh first")
        name = f"{key}.folio.gz"
        path = target / name
        compressed = path.read_bytes() if path.exists() else b""
        if not compressed or gzip.decompress(compressed) != data:
            compressed = gzip.compress(data, compresslevel=6, mtime=0)
        if len(compressed) >= 100_000_000 or gzip.decompress(compressed) != data:
            raise ValueError(f"Check size and compression for {name}")
        path.write_bytes(compressed)
        manifest[name] = {
            "bytes": len(compressed),
            "sha256": hashlib.sha256(compressed).hexdigest(),
            "licence": licence,
            "attribution": info["attribution"],
            "notes": info.get("notes", []),
        }
    (target / "manifest.json").write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )


if __name__ == "__main__":
    stage(Path(__file__).resolve().parents[1] / "build" / "arabic")
