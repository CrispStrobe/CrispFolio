"""Convert the CC BY-SA 4.0 Maani/Dehkhoda-Lexicon JSON to TEI.

Each row is a Persian headword with synonyms/antonyms and an AI-assisted English
translation supplied by the dataset. It is a lexical/thesaurus resource, not a
full English translation of Dehkhoda's definitions. The source JSON is pinned
by SHA-256 and never modified.

Usage: python3 tool/dehkhoda.py Dehkhoda_Lexicon.json output.xml
"""

from __future__ import annotations

import argparse
import hashlib
import html
import json
import re
from pathlib import Path
from xml.sax.saxutils import escape

SOURCE_SHA256 = "530fb457e4054b3d30abf8f627bade0153927155a0a44efba3127ddb224e4bdf"
HEADER = (
    "Dehkhoda-Lexicon, Maani/Dehkhoda-Lexicon (2025), CC BY-SA 4.0. "
    "Derived from the Dehkhoda Dictionary with AI-assisted English translations; "
    "each row lists a Persian headword with synonyms/antonyms and their English equivalents. "
    "This is not a complete translation of Dehkhoda's definitions; check the Persian and consult "
    "independent dictionaries before quoting."
)
CTRL = re.compile(r"[\x00-\x08\x0b\x0c\x0e-\x1f]")


def clean(value: str) -> str:
    return CTRL.sub("", html.unescape(value or "")).strip()


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("input", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    raw = args.input.read_bytes()
    digest = hashlib.sha256(raw).hexdigest()
    if digest != SOURCE_SHA256:
        raise SystemExit(f"Unexpected Dehkhoda JSON SHA-256: {digest}")
    rows = json.loads(raw)
    if not isinstance(rows, list) or len(rows) != 19895:
        raise SystemExit(f"Unexpected Dehkhoda rows: {len(rows) if isinstance(rows, list) else '?'}")
    with args.output.open("w", encoding="utf-8") as out:
        out.write('<?xml version="1.0" encoding="UTF-8"?>\n')
        out.write('<TEI xmlns="http://www.tei-c.org/ns/1.0">\n')
        out.write("<teiHeader><fileDesc><titleStmt>")
        out.write("<title>Dehkhoda Persian–English Lexicon (AI-assisted synonyms and glosses)</title>")
        out.write("</titleStmt><sourceDesc><p>")
        out.write(escape(HEADER))
        out.write("</p></sourceDesc></fileDesc></teiHeader>\n<text><body>\n")
        for n, row in enumerate(rows, 1):
            inp = clean(row.get("input", ""))
            output = clean(row.get("output", ""))
            if ":" not in inp:
                raise SystemExit(f"Row {n} lacks headword separator")
            head = inp.split(":", 1)[0].strip()
            if not head:
                raise SystemExit(f"Row {n} has empty headword")
            out.write(
                f'<entry xml:id="d{n:05d}" n="d{n:05d}">'
                f'<form><orth xml:lang="fa">{escape(head)}</orth></form>'
                f'<sense><def>Persian: {escape(inp)}</def>'
                f'<def>English (AI-assisted): {escape(output)}</def></sense></entry>\n'
            )
        out.write("</body></text></TEI>\n")
    print(f"{args.output}: {len(rows)} entries")


if __name__ == "__main__":
    main()
