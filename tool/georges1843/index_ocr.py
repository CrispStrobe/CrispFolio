"""Build a local search index of uncorrected ETH ALTO lines and candidate entries.

Usage: python3 tool/georges1843/index_ocr.py INPUT_DIRECTORY OUTPUT.sqlite
The reviewed TEI is never modified. The SQLite database is a research aid.
"""

import argparse
from collections import Counter
import hashlib
import json
from pathlib import Path
import re
import sqlite3
import tempfile
import unicodedata
from xml.etree import ElementTree as ET

HERE = Path(__file__).resolve().parent
SAMPLE = HERE.parents[1] / "app/assets/georges-1843-sample.xml"
VOLUMES = ("28179890", "28180910")
HEAD = re.compile(r"^(?:[1-9] *[.] *)?([^ ,;:()]{1,35})(?= *,| od *[.]| s *[.]| *[(])")


def key(word):
    # £ frequently replaces a short e in the source OCR. Keep the raw token.
    word = unicodedata.normalize("NFD", word.casefold().replace("£", "e"))
    return "".join(c for c in word if "a" <= c <= "z")


def lines(page):
    width, height = (int(page.get(k)) for k in ("WIDTH", "HEIGHT"))
    for line in page.iterfind(".//{*}TextLine"):
        x, y, w, h = (int(line.get(k)) for k in ("HPOS", "VPOS", "WIDTH", "HEIGHT"))
        # Some ETH lines have negative height. Bound them by their words.
        if w <= 0 or h <= 0:
            boxes = [
                tuple(int(s.get(k)) for k in ("HPOS", "VPOS", "WIDTH", "HEIGHT"))
                for s in line.findall("{*}String")
            ]
            if boxes:
                x, y = min(b[0] for b in boxes), min(b[1] for b in boxes)
                w = max(b[0] + b[2] for b in boxes) - x
                h = max(b[1] + b[3] for b in boxes) - y
            w, h = max(0, w), max(0, h)
        text = " ".join(s.get("CONTENT", "") for s in line.findall("{*}String")).strip()
        if text:
            yield (
                int(x + min(w / 2, width / 5) > width / 2),
                y,
                x,
                w,
                h,
                line.get("ID"),
                text,
            )


def candidates(page):
    """Use column-local paragraph indents and a short lexical prefix."""
    items = sorted(lines(page))
    for side in (0, 1):
        col = [row for row in items if row[0] == side]
        if not col:
            continue
        # The left edge of an unindented line fluctuates with page skew.
        margin = Counter(round(row[2] / 10) * 10 for row in col).most_common(1)[0][0]
        current = None
        for _, y, x, w, h, ident, text in col:
            label = ""
            numbered = re.match(r"^•? *[1-9] *[.] +", text)
            if 12 <= x - margin <= 54 or numbered:
                match = HEAD.match(text.removeprefix("• ").replace(" £ ", "£"))
                if match and len(key(match[1])) >= 2:
                    label, current = match[1], ident
            yield ident, side, x, y, w, h, text, label, current


def build(folder, db):
    db.executescript("""
        CREATE TABLE sources(volume INTEGER PRIMARY KEY, source TEXT, sha256 TEXT, manifest_sha256 TEXT);
        CREATE TABLE pages(canvas TEXT PRIMARY KEY, volume INTEGER, label TEXT, width INTEGER, height INTEGER);
        CREATE TABLE lines(canvas TEXT, line TEXT, side INTEGER, x INTEGER, y INTEGER,
          width INTEGER, height INTEGER, raw TEXT, head TEXT, lookup TEXT, candidate TEXT,
          PRIMARY KEY(canvas,line)) WITHOUT ROWID;
        CREATE INDEX word_search ON lines(lookup) WHERE lookup<>'';
        CREATE INDEX by_candidate ON lines(canvas,candidate);
        PRAGMA user_version=1;
    """)
    for volume, source in enumerate(VOLUMES, 1):
        manifest = (folder / f"{source}.json").read_bytes()
        canvases = json.loads(manifest)["sequences"][0]["canvases"]
        pages = {c["@id"].split("/")[-1]: c for c in canvases}
        alto = folder / f"{source}.alto"
        with alto.open("rb") as f:
            digest = hashlib.file_digest(f, "sha256").hexdigest()
        db.execute(
            "INSERT INTO sources VALUES (?,?,?,?)",
            (volume, source, digest, hashlib.sha256(manifest).hexdigest()),
        )
        for _, page in ET.iterparse(alto):
            if not page.tag.endswith("}Page"):
                continue
            c = pages.pop(page.get("ID").removeprefix("p"))
            canvas, label = c["@id"], c["label"]
            db.execute(
                "INSERT INTO pages VALUES (?,?,?,?,?)",
                (
                    canvas,
                    volume,
                    label,
                    int(page.get("WIDTH")),
                    int(page.get("HEIGHT")),
                ),
            )
            if re.fullmatch(r"[0-9]+-[0-9]+", label):
                db.executemany(
                    "INSERT INTO lines VALUES (?,?,?,?,?,?,?,?,?,?,?)",
                    (
                        (canvas, ident, side, x, y, w, h, text, head, key(head), start)
                        for ident, side, x, y, w, h, text, head, start in candidates(
                            page
                        )
                    ),
                )
            page.clear()
        if pages:
            raise ValueError(f"{len(pages)} canvases without ALTO pages")
        db.commit()


def audit(db):
    """Match the exact source line so that homographs cannot trade places."""
    anchors = json.loads((HERE / "anchors.json").read_bytes())
    result = {}
    for entry in ET.parse(SAMPLE).iterfind(".//{*}entry"):
        canvas = entry.get("corresp")
        ident = entry.get("{http://www.w3.org/XML/1998/namespace}id")
        side = 1 - int(ident.split(".")[2]) % 2
        keys = [key(o.text) for o in entry.iterfind(".//{*}orth")]
        row = db.execute(
            "SELECT lookup FROM lines WHERE canvas=? AND line=? AND side=?",
            (canvas, anchors[ident], side),
        ).fetchone()
        if row is None:
            raise ValueError(f"Missing anchor {ident}")
        result[ident] = (
            "match" if row[0] in keys else "wrong key" if row[0] else "missed"
        )
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    if args.output.exists():
        parser.error("Choose a new output file")
    with tempfile.TemporaryDirectory(dir=args.output.parent) as tmp:
        target = Path(tmp) / "index.sqlite"
        db = sqlite3.connect(target)
        try:
            build(args.folder, db)
            print(
                "pages, lines, headword candidates",
                db.execute(
                    "SELECT (SELECT count(*) FROM pages),count(*),sum(head<>'') FROM lines"
                ).fetchone(),
            )
            print("source digests", list(db.execute("SELECT * FROM sources")))
            print("sample line results", Counter(audit(db).values()))
        finally:
            db.close()
        args.output.hardlink_to(target)


if __name__ == "__main__":
    main()
