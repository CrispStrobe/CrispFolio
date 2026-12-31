#!/usr/bin/env python3
"""Check VN book coverage against local Douay and Clementina USFM archives."""
import argparse
import hashlib
import json
from pathlib import Path
import re
from zipfile import ZipFile

HERE = Path(__file__).resolve().parent
READER = HERE.parent / "packages/folio_import/lib/src/works/vetera_novis.g.dart"
PINS = {
    "engDRA": "5bfbb62fbc76e6dd1a40d1544ba710f5a565c2cfa4b2a17f96db14c9e3530ff9",
    "latVUC": "9be91c7f2adb3e3d82ded5aaf4d2b6f3f410645f743ea26610c71f531a476606",
}
MARKER = re.compile(r"\\(id|c|v)(?=\s|$)\s*([^\s\\]*)")


def book_map():
    inventory = json.loads((HERE / "vetera_library_inventory.json").read_bytes())
    english = [r for r in inventory["rows"]
               if r["author_id"] == "sacred-scripture" and r["language"] == "en"]
    codes = {}
    for line in READER.read_text(encoding="utf-8").splitlines():
        row = line.split("\t")
        if len(row) < 4 or row[3] != "Sacred Scripture":
            continue
        if row[1] != "la" or len(row) < 12 or row[9] != "bible" or row[11] != "vul":
            raise ValueError(f"Unexpected scripture reader metadata for {row[0]}")
        slug = row[0].removeprefix("vetera-novis.")
        if slug in codes or row[10] in codes.values():
            raise ValueError(f"Repeated scripture book {slug}")
        codes[slug] = row[10]
    if len(english) != len(codes) or {r["slug"] for r in english} != codes.keys():
        raise ValueError("VN English inventory and Latin reader book sets differ")
    return codes, sum(r["status"] == "candidate" and not r.get("inspection") for r in english)


def markers(text):
    """Count literal USFM addresses. Reject compound labels instead of guessing."""
    book = chapter = None
    verses = set()
    for kind, value in MARKER.findall(text):
        if kind == "id":
            if book is not None or not re.fullmatch(r"[A-Z0-9]{3}", value):
                raise ValueError("Expected one USFM book per file")
            book = value
        elif not book or not re.fullmatch(r"[0-9]+", value):
            raise ValueError(f"Unexpected {kind} marker {value!r} in {book}")
        elif kind == "c":
            chapter = value
        else:
            key = f"{book}.{chapter}.{value}"
            if not chapter or key in verses:
                raise ValueError(f"Missing chapter or duplicate verse at {key}")
            verses.add(key)
    if not verses:
        raise ValueError(f"No verses in {book}")
    return book, verses


def read_usfm(path, codes):
    books, verses = set(), set()
    with ZipFile(path) as archive:
        for member in archive.infolist():
            if not member.filename.lower().endswith(".usfm"):
                continue
            if member.file_size > 16_000_000:
                raise ValueError("Oversized USFM book")
            book, keys = markers(archive.read(member).decode("utf-8-sig"))
            if book in books or book not in codes:
                raise ValueError(f"Duplicate or unexpected book {book}")
            books.add(book)
            verses.update(keys)
    if books != codes:
        raise ValueError(f"Missing books {sorted(codes - books)}")
    return verses


def audit(english, latin, check=False):
    codes, candidates = book_map()
    digests = {name: hashlib.sha256(path.read_bytes()).hexdigest()
               for name, path in (("engDRA", english), ("latVUC", latin))}
    if check and digests != PINS:
        raise ValueError("Archive hashes differ from the 2026-12-29 review")
    en, la = (read_usfm(path, set(codes.values())) for path in (english, latin))
    different = {key.split(".")[0] for key in en ^ la}
    if check and (len(codes), len(en), len(la), len(en & la), len(different)) != (73, 35811, 35809, 35803, 9):
        raise ValueError("Verse coverage differs from the 2026-12-29 review")
    return {
        "sha256": digests, "matching_books": len(codes),
        "uninspected_vn_english_candidates": candidates,
        "english_keys": len(en), "latin_keys": len(la), "shared_keys": len(en & la),
        "english_only": sorted(en - la), "latin_only": sorted(la - en),
        "books_with_different_keys": {s: c for s, c in codes.items() if c in different},
    }


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("engDRA", type=Path)
    parser.add_argument("latVUC", type=Path)
    parser.add_argument("--check", action="store_true", help="Require the reviewed archives and coverage totals.")
    args = parser.parse_args()
    print(json.dumps(audit(args.engDRA, args.latVUC, args.check), indent=2))
