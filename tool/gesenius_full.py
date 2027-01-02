"""Convert the yesudas/bible-dictionary-app Gesenius Hebrew dictionary JSON files
to a single TEI dictionary.

The underlying Gesenius–Tregelles 1857 lexicon is public domain. The JSON data
are distributed in the MIT-licensed yesudas/bible-dictionary-app repository at
commit da1cd42f36dc75affa0dae8ff8b43972b1c08c7e. HTML paragraphs/cross-reference
links are converted to plain Unicode text; the transcription has not been
independently collated against the printed edition.

Usage: python3 tool/gesenius_full.py GESENIUS_DATA_DIR output.xml
"""

from __future__ import annotations

import argparse
import hashlib
import html.parser
import json
import re
from pathlib import Path
from xml.sax.saxutils import escape

INDEX_SHA256 = "61221e81bf338503f64ef0357892048ab70a63eeef2219b55db29c030793ff12"
HEADER = (
    "Wilhelm Gesenius, A Hebrew and Chaldee Lexicon to the Old Testament Scriptures, "
    "translated by Samuel Prideaux Tregelles (1857), public domain. Transcription "
    "distributed in yesudas/bible-dictionary-app (commit da1cd42f36dc75affa0dae8ff8b43972b1c08c7e), "
    "MIT License; source wordofgod.in. CrispFolio converted the HTML paragraphs to "
    "plain Unicode text. Not independently collated against the printed edition; "
    "check printed scans before quoting."
)
WS = re.compile(r"[ \t\r\f\v]+")


class Text(html.parser.HTMLParser):
    def __init__(self) -> None:
        super().__init__(convert_charrefs=True)
        self.out: list[str] = []

    def handle_starttag(self, tag, attrs):
        if tag in ("p", "br", "div", "li", "tr"):
            self.out.append("\n")

    def handle_endtag(self, tag):
        if tag in ("p", "div", "li", "tr"):
            self.out.append("\n")

    def handle_data(self, data):
        self.out.append(data)


def plain(value: str) -> str:
    parser = Text()
    parser.feed(value or "")
    parser.close()
    text = "".join(parser.out)
    lines = [WS.sub(" ", line).strip() for line in text.splitlines()]
    return "\n".join(line for line in lines if line)


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("dir", type=Path)
    ap.add_argument("output", type=Path)
    args = ap.parse_args()
    index_path = args.dir / "Dictionary.json"
    raw = index_path.read_bytes()
    if hashlib.sha256(raw).hexdigest() != INDEX_SHA256:
        raise SystemExit("Unexpected yesudas Gesenius Dictionary.json SHA-256")
    words = json.loads(raw).get("words", [])
    rows = []
    empty = []
    for w in words:
        data = json.loads((args.dir / f"{w['slug']}.json").read_text(encoding="utf-8"))
        body = "\n".join(
            p for s in data.get("sections", []) if (p := plain(s.get("paragraph", "")))
        ).strip()
        if not body:
            empty.append(w["word"])
            continue
        rows.append((w["word"], body))
    with args.output.open("w", encoding="utf-8") as out:
        out.write('<?xml version="1.0" encoding="UTF-8"?>\n')
        out.write('<TEI xmlns="http://www.tei-c.org/ns/1.0">\n')
        out.write("<teiHeader><fileDesc><titleStmt>")
        out.write("<title>Gesenius–Tregelles Hebrew and Chaldee Lexicon (1857, full)</title>")
        out.write("</titleStmt><sourceDesc><p>")
        out.write(escape(HEADER))
        out.write("</p></sourceDesc></fileDesc></teiHeader>\n<text><body>\n")
        out.write("<!-- source words: %d; empty rows skipped: %d (%s) -->\n" % (len(words), len(empty), ", ".join(empty)))
        for n, (head, body) in enumerate(rows, 1):
            out.write(
                f'<entry xml:id="gesenius-{n:05d}" n="gesenius-{n:05d}">'
                f'<form><orth xml:lang="he">{escape(head)}</orth></form>'
                f'<sense><def>{escape(body)}</def></sense></entry>\n'
            )
        out.write("</body></text></TEI>\n")
    print(f"words={len(words)} entries={len(rows)} empty={empty}")


if __name__ == "__main__":
    main()
