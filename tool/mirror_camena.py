#!/usr/bin/env python3
"""Audit the CAMENA Neo-Latin XML archive and write the collection snapshot.

    python3 tool/mirror_camena.py [--archive /path/to/camena.zip]

The upstream archive is pinned by commit and SHA-256. All TEI P4 XML files are
parsed and checked against the repository's CC BY-SA 4.0 licence. The snapshot
records one row for each substantive text used by the app; front/back/index
fragments and very short files are excluded and counted.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import re
import sys
import tempfile
import urllib.request
import zipfile
from pathlib import Path
from xml.etree import ElementTree as ET

ROOT = Path(__file__).resolve().parent.parent
COMMIT = "771bb7f96826dfacdd920e48b8dfb2c33c52efe7"
ARCHIVE_URL = f"https://codeload.github.com/nevenjovanovic/camena-neolatinlit/zip/{COMMIT}"
ARCHIVE_SHA256 = "615af855fe4a19867417b2eebe1b8e8a432a33f27702d466fbd603dc32723b85"
LICENCE = "CC-BY-SA-4.0"
SOURCE = "https://github.com/nevenjovanovic/camena-neolatinlit"
SECTIONS = {
    "poemata": "Poemata",
    "historicapolitica": "Historica & Politica",
    "thesaurus": "Thesaurus Eruditionis",
    "cera": "CERA",
}
SHORT_LIMIT = 240
STAGE = ROOT / "build" / "hf-crispfolio-sources"
CREDIT = (
    "CAMENA – Corpus Automatum Multiplex Electorum Neolatinitatis Auctorum, "
    "Heidelberg University and University of Mannheim; XML archive by Neven Jovanović; "
    "CC BY-SA 4.0"
)


def collapsed(text: str) -> str:
    return re.sub(r"\s+", " ", text or "").strip()


def shorten(text: str, limit: int = SHORT_LIMIT) -> str:
    if len(text) <= limit:
        return text
    return text[:limit].rsplit(" ", 1)[0].rstrip(" ,;:.") + "…"


def slug(text: str) -> str:
    return re.sub(r"[^a-z0-9]+", "-", text.lower()).strip("-")


def download(url: str, dest: Path) -> None:
    request = urllib.request.Request(
        url, headers={"User-Agent": "CrispFolio-mirror/1.0 (CAMENA audit)"}
    )
    with urllib.request.urlopen(request, timeout=300) as response, dest.open("wb") as out:
        while chunk := response.read(1 << 20):
            out.write(chunk)


def parse_work(path: Path, rel: str, archive_root: str) -> dict | None:
    raw = path.read_bytes()
    name = path.name
    if re.search(r"_(?:front|back|index)(?:_|\.xml$)", name):
        return None
    root = ET.fromstring(raw)
    if root.tag != "TEI.2":
        raise ValueError(f"{rel}: unexpected root {root.tag!r}")
    text = root.find(".//text")
    words = len(" ".join(text.itertext()).split()) if text is not None else 0
    if words < 300:
        return None

    title_stmt = root.find(".//titleStmt")
    authors: list[str] = []
    title = ""
    short_title = ""
    if title_stmt is not None:
        for element in title_stmt.iter():
            tag = element.tag.split("}")[-1]
            if tag == "author":
                author = collapsed("".join(element.itertext()))
                if author and author not in authors:
                    authors.append(author)
            elif tag == "title":
                value = collapsed("".join(element.itertext()))
                if not value:
                    continue
                kind = (element.get("type") or "").lower()
                if not title and kind not in {"short", "sub"}:
                    title = value
                elif kind == "short" and not short_title:
                    short_title = value
    if not title:
        title = short_title or Path(rel).stem.replace("_", " ")
    source = root.find(".//sourceDesc")
    edition = collapsed("".join(source.itertext())) if source is not None else ""
    if not edition:
        edition = SECTIONS.get(rel.split("/")[0], "") + " · CAMENA"
    else:
        edition = shorten(edition, 220)
    digest = hashlib.sha256(raw).hexdigest()
    return {
        "id": "",
        "path": rel,
        "section": SECTIONS.get(rel.split("/")[0], rel.split("/")[0]),
        "language": "la",
        "author": "; ".join(authors) or "Anonymous",
        "title": shorten(title),
        "edition": edition,
        "bytes": len(raw),
        "sha256": digest,
        "words": words,
        "licence": LICENCE,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--archive", type=Path, help="already downloaded codeload ZIP")
    parser.add_argument(
        "--snapshot", type=Path, default=ROOT / "tool" / "camena_works.json"
    )
    parser.add_argument(
        "--output", type=Path, default=STAGE,
        help="mirror output directory (default: build/hf-crispfolio-sources)",
    )
    args = parser.parse_args()

    with tempfile.TemporaryDirectory(prefix="camena-") as temp_name:
        temp = Path(temp_name)
        archive = args.archive or temp / "camena.zip"
        if args.archive:
            if not args.archive.exists():
                parser.error(f"archive not found: {args.archive}")
        else:
            download(ARCHIVE_URL, archive)
        raw = archive.read_bytes()
        digest = hashlib.sha256(raw).hexdigest()
        if digest != ARCHIVE_SHA256:
            raise SystemExit(f"archive SHA-256 mismatch: {digest}")
        root_prefix = f"camena-neolatinlit-{COMMIT}/"
        extracted = temp / "tree"
        extracted.mkdir()
        with zipfile.ZipFile(archive) as bundle:
            for info in bundle.infolist():
                if not info.filename.startswith(root_prefix) or not info.filename.endswith(
                    ".xml"
                ):
                    continue
                rel = info.filename.removeprefix(root_prefix)
                if not re.fullmatch(r"[^/]+/[^/]+\.xml", rel):
                    continue
                destination = extracted / rel
                destination.parent.mkdir(parents=True, exist_ok=True)
                destination.write_bytes(bundle.read(info))

        # Validate the repository licence text in the pinned archive.
        with zipfile.ZipFile(archive) as zf:
            license_text = zf.read(root_prefix + "LICENSE.md").decode("utf-8", "replace")
        if "Attribution-ShareAlike 4.0" not in license_text:
            raise SystemExit("repository licence is not CC BY-SA 4.0")

        files = sorted(extracted.glob("*/*.xml"))
        if len(files) != 1751:
            raise SystemExit(f"expected 1751 XML files, found {len(files)}")
        works = []
        excluded = {"frontbackindex": 0, "short": 0}
        for path in files:
            rel = path.relative_to(extracted).as_posix()
            name = path.name
            if re.search(r"_(?:front|back|index)(?:_|\.xml$)", name):
                excluded["frontbackindex"] += 1
                continue
            work = parse_work(path, rel, root_prefix)
            if work is None:
                excluded["short"] += 1
                continue
            works.append(work)

        seen: dict[str, int] = {}
        for work in works:
            base = slug(work["path"].removesuffix(".xml"))
            count = seen.get(base, 0) + 1
            seen[base] = count
            work["id"] = base if count == 1 else f"{base}-{count}"

        # Stable catalog identifiers and local mirror paths. All 1,508
        # substantive XML files are copied verbatim into the HF mirror tree.
        author_ids: dict[str, str] = {}
        used_aids: set[str] = set()
        for work in works:
            author = work["author"]
            if author not in author_ids:
                base = "camena-" + (slug(author)[:48] or "anonymous")
                candidate = base
                suffix = 2
                while candidate in used_aids:
                    candidate = f"{base}-{suffix}"
                    suffix += 1
                used_aids.add(candidate)
                author_ids[author] = candidate
            aid = author_ids[author]
            wid = work["id"]
            work["author_id"] = aid
            work["work_id"] = wid
            work["source_id"] = "camena-neolatinlit"
            work["variant_id"] = "la-xml"
            work["mirror_path"] = f"camena/{work['path']}"
            work["source_title"] = "CAMENA Neo-Latin archive (TEI P4 XML)"
            work["edition_title"] = work["edition"]
            work["source_kind"] = "camena"
            work["publisher"] = "CAMENA (Heidelberg University / University of Mannheim)"
            work["source_page"] = f"{SOURCE}/blob/{COMMIT}/{work['path']}"
            work["source_url"] = (
                f"https://raw.githubusercontent.com/nevenjovanovic/camena-neolatinlit/"
                f"{COMMIT}/{work['path']}"
            )
            work["credit"] = CREDIT
            work["rights_basis"] = (
                "CAMENA repository and LICENSE.md declare CC BY-SA 4.0; the pinned "
                f"archive {COMMIT} was verified by SHA-256 {ARCHIVE_SHA256}; each TEI XML "
                "file keeps its original header and attribution."
            )
            work["notes"] = (
                "CAMENA Neo-Latin TEI P4 XML, kept verbatim from the pinned upstream commit; "
                "original spelling and transcription errors remain."
            )
            work["quality"] = "TEI P4 XML; original spelling and transcription errors remain"

        args.output.mkdir(parents=True, exist_ok=True)
        for work in works:
            raw_file = (extracted / work["path"]).read_bytes()
            if len(raw_file) != work["bytes"] or hashlib.sha256(raw_file).hexdigest() != work["sha256"]:
                raise SystemExit(f"staged CAMENA file changed: {work['path']}")
            dest = args.output / work["mirror_path"]
            dest.parent.mkdir(parents=True, exist_ok=True)
            if not dest.exists() or dest.read_bytes() != raw_file:
                dest.write_bytes(raw_file)
        with zipfile.ZipFile(archive) as zf:
            for upstream_name in ("LICENSE.md", "README.md"):
                try:
                    asset_bytes = zf.read(root_prefix + upstream_name)
                except KeyError:
                    if upstream_name == "LICENSE.md":
                        raise
                    continue
                asset_dest = args.output / "camena" / upstream_name
                asset_dest.parent.mkdir(parents=True, exist_ok=True)
                asset_dest.write_bytes(asset_bytes)

        snapshot = {
            "source": SOURCE,
            "commit": COMMIT,
            "archive_url": ARCHIVE_URL,
            "archive_sha256": ARCHIVE_SHA256,
            "licence": LICENCE,
            "checked": "2026-12-31",
            "collection_id": "camena",
            "collection_title": "CAMENA Neo-Latin texts",
            "collection_description": (
                "1,508 Latin works from the CAMENA project (Heidelberg / Mannheim): poetry, "
                "history, politics, letters, dictionaries and handbooks of the 15th–18th centuries."
            ),
            "readme_bullet": (
                "- **CAMENA Neo-Latin texts:** 1,508 Latin works from the CAMENA project "
                "(Heidelberg / Mannheim), mirrored verbatim from the pinned GitHub archive; "
                "CC BY-SA 4.0 (Tier B). Snapshot: `audit/camena_works.json`.\n\n"
            ),
            "note": (
                "CAMENA Neo-Latin TEI P4 archive. Front/back/index fragments and files "
                f"under 300 words are excluded. {len(works)} substantive works kept of "
                f"{len(files)} XML files; all kept XML files are mirrored in the HF dataset."
            ),
            "total_xml_files": len(files),
            "excluded": excluded,
            "works": works,
        }
        args.snapshot.write_text(
            json.dumps(snapshot, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
        )
        words = sum(w["words"] for w in works)
        size = sum(w["bytes"] for w in works)
        print(
            f"wrote {len(works)} works ({words:,} words, {size / 1e6:.1f} MB XML), "
            f"excluded {excluded}, archive {digest}"
        )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
