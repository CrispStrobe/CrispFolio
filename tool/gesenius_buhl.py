"""Convert the CC BY 4.0 RBT Gesenius–Buhl 1915 JSONL to separate TEI dictionaries.

The German text is the historical dictionary transcription; the English text
is the RBT AI translation and must stay labelled as such.  Both outputs keep
the original entry id, page and Strong's links.  The source file is pinned by
SHA-256 and is never modified.

Usage: python3 tool/gesenius_buhl.py gesenius_buhl.jsonl.gz OUTDIR
"""

from __future__ import annotations

import argparse
import gzip
import hashlib
import html
import json
import re
from pathlib import Path
from xml.sax.saxutils import escape

SOURCE_SHA256 = "ba98505d38cb87295e8b94d602ff5c6d2a7aa6dfc78d07139661fde10d727723"
RAW_RELEASE_SHA256 = "fbe29e9fb2c8b4f90e823cd1ba5e5f6609b2361418d70cc66cf05bb52d4e274f"
HEADER = (
    "Gesenius, Wilhelm; Buhl, Frants (1915), Hebräisches und aramäisches "
    "Handwörterbuch über das Alte Testament, 17th ed. "
    "Digitization and English translation: Real Bible Translation Project, "
    "https://www.realbible.tech, CC BY 4.0. "
    "The German text is an AI-assisted transcription; check the page scans."
)
TAG = re.compile(r"<[^>]+>")
BR = re.compile(r"<br\s*/?>", re.I)
CTRL = re.compile(r"[\x00-\x08\x0b\x0c\x0e-\x1f]")


def plain(value: str) -> str:
    value = BR.sub("\n", value or "")
    value = TAG.sub("", value)
    value = html.unescape(value)
    value = CTRL.sub("", value)
    return value.strip()


def load(path: Path) -> list[dict]:
    digest = hashlib.sha256(path.read_bytes()).hexdigest()
    if digest != SOURCE_SHA256:
        raise SystemExit(f"Unexpected Gesenius–Buhl JSONL SHA-256: {digest}")
    rows = []
    with gzip.open(path, "rt", encoding="utf-8") as stream:
        for line in stream:
            row = json.loads(line)
            if row.get("section") not in ("hebrew", "aramaic"):
                continue
            if row.get("headword") == "Wörterbuch" and row.get("section") == "aramaic":
                continue
            headword = (row.get("headword") or "").strip()
            if not headword:
                continue
            rows.append(row)
    return rows


def entry(row: dict, field: str) -> str:
    lang = "arc" if row.get("lang_code") == "arc" else "he"
    headword = escape(row["headword"].strip())
    body = escape(plain(row.get(field) or ""))
    note_parts = []
    if row.get("page"):
        note_parts.append(f"p. {row['page']}")
    if row.get("strongs"):
        note_parts.append(f"Strong {row['strongs']}")
    if row.get("scan"):
        note_parts.append(row["scan"])
    note = escape(" · ".join(note_parts))
    return (
        f'<entry xml:id="{row["id"]}" n="{row["id"]}" '
        f'type="{row.get("lang_code", "heb")}">'
        f'<form><orth xml:lang="{lang}">{headword}</orth></form>'
        f'<sense><def>{body}</def></sense>'
        f'<note>{note}</note></entry>'
    )


def write_xml(rows: list[dict], path: Path, field: str, title: str) -> None:
    with path.open("w", encoding="utf-8") as out:
        out.write('<?xml version="1.0" encoding="UTF-8"?>\n')
        out.write('<TEI xmlns="http://www.tei-c.org/ns/1.0">\n')
        out.write("<teiHeader><fileDesc><titleStmt>")
        out.write(f"<title>{escape(title)}</title></titleStmt>")
        out.write("<sourceDesc><p>")
        out.write(escape(HEADER))
        out.write("</p></sourceDesc></fileDesc></teiHeader>\n")
        out.write("<text><body>\n")
        for row in rows:
            out.write(entry(row, field))
            out.write("\n")
        out.write("</body></text></TEI>\n")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("input", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    rows = load(args.input)
    args.output.mkdir(parents=True, exist_ok=True)
    targets = [
        ("entry_de", "gesenius-buhl-de.xml", "Gesenius–Buhl 1915 · German"),
        ("entry_en", "gesenius-buhl-en.xml", "Gesenius–Buhl 1915 · English AI translation"),
    ]
    for field, filename, title in targets:
        write_xml(rows, args.output / filename, field, title)
        print(f"{filename}: {len(rows)} entries")


if __name__ == "__main__":
    main()
