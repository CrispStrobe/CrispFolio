"""Look up a headword in the research index, including separate TEI corrections."""

import argparse
from contextlib import closing
from pathlib import Path
import json
import sqlite3
from xml.etree import ElementTree as ET

from index_ocr import HERE, SAMPLE, key


def lookup(db, word):
    needle = key(word)
    if not needle:
        raise ValueError("Enter a Latin headword")
    anchors = json.loads((HERE / "anchors.json").read_bytes())
    # A reviewed key supersedes an OCR candidate at this exact position only.
    reviewed = {}
    locations = set(
        db.execute(
            "SELECT canvas,line FROM lines WHERE lookup<>'' AND lookup=?", (needle,)
        )
    )
    for entry in ET.parse(SAMPLE).iterfind(".//{*}entry"):
        ident = entry.get("{http://www.w3.org/XML/1998/namespace}id")
        point = entry.get("corresp"), anchors[ident]
        locations.discard(point)
        if any(key(o.text) == needle for o in entry.iterfind(".//{*}orth")):
            locations.add(point)
            reviewed[point] = entry
    for canvas, line in sorted(
        locations, key=lambda p: (p[0], int(p[1].split("-")[-1]))
    ):
        row = db.execute(
            "SELECT p.volume,p.label,l.side,l.x,l.y,l.width,l.height,l.raw,l.head "
            "FROM lines l JOIN pages p USING(canvas) WHERE l.canvas=? AND l.line=?",
            (canvas, line),
        ).fetchone()
        if not row:
            raise ValueError(f"Missing source line {line} on {canvas}")
        volume, label, side, x, y, w, h, raw, head = row
        record = dict(
            volume=volume,
            column=label.split("-")[side],
            canvas=canvas,
            line=line,
            xywh=[x, y, w, h],
            ocr=raw,
            ocr_head=head,
        )
        entry = reviewed.get((canvas, line))
        if entry is not None:
            record.update(
                printed=entry.get("n"),
                facs=entry.get("facs"),
                excerpts=[e.text for e in entry.iterfind(".//{*}def")],
            )
        yield record


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("database", type=Path)
    parser.add_argument("word")
    args = parser.parse_args()
    with closing(
        sqlite3.connect(args.database.resolve().as_uri() + "?mode=ro", uri=True)
    ) as db:
        db.execute("PRAGMA trusted_schema=OFF")
        for record in lookup(db, args.word):
            print(json.dumps(record, ensure_ascii=False))
