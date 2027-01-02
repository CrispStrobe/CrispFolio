"""Convert the German–Hebrew/Aramaic index section of RBT Gesenius–Buhl 1915.

The parent RBT JSONL is mirrored at lexicons/a/gesenius-buhl/. This derived
index extract has German headwords and Hebrew/Aramaic references; it is not a
new translation. Input SHA-256 is pinned.

Usage: python3 tool/gesenius_index.py gesenius_buhl.jsonl.gz output.xml
"""

from __future__ import annotations

import argparse
import gzip
import hashlib
import json
from pathlib import Path
from xml.sax.saxutils import escape

from gesenius_buhl import SOURCE_SHA256, plain

HEADER = (
    "Gesenius–Buhl, Hebräisches und aramäisches Handwörterbuch über das Alte Testament "
    "(17th ed., 1915), German–Hebrew/Aramaic index by Friedrich Oswald Kramer, "
    "reviewed by A. Walther. RBT Project transcription, CC BY 4.0, "
    "https://www.realbible.tech. CrispFolio derived this reverse index; German and "
    "Hebrew/Aramaic references need checking against the print."
)


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("input", type=Path)
    ap.add_argument("output", type=Path)
    args = ap.parse_args()
    raw = args.input.read_bytes()
    if hashlib.sha256(raw).hexdigest() != SOURCE_SHA256:
        raise SystemExit("Unexpected Gesenius–Buhl JSONL SHA-256")
    rows = []
    with gzip.open(args.input, "rt", encoding="utf-8") as stream:
        for line in stream:
            r = json.loads(line)
            if r.get("section") != "index":
                continue
            head = (r.get("headword") or "").strip()
            body = plain(r.get("entry_de") or "")
            if not head or not body or head == "DEUTSCH-HEBRÄISCHER UND -ARAMÄISCHER INDEX":
                continue
            rows.append((str(r["id"]), head, body, r.get("page") or "", r.get("scan") or ""))
    with args.output.open("w", encoding="utf-8") as out:
        out.write('<?xml version="1.0" encoding="UTF-8"?>\n')
        out.write('<TEI xmlns="http://www.tei-c.org/ns/1.0">\n')
        out.write("<teiHeader><fileDesc><titleStmt>")
        out.write("<title>Gesenius–Buhl 1915 German–Hebrew/Aramaic Index</title>")
        out.write("</titleStmt><sourceDesc><p>")
        out.write(escape(HEADER))
        out.write("</p></sourceDesc></fileDesc></teiHeader>\n<text><body>\n")
        for ident, head, body, page, scan in rows:
            note = f"p. {page} · {scan} · needs_review"
            out.write(
                f'<entry xml:id="gb-index-{ident}" n="gb-index-{ident}">'
                f'<form><orth xml:lang="de">{escape(head)}</orth></form>'
                f'<sense><def>{escape(body)}</def></sense>'
                f'<note>{escape(note)}</note></entry>\n'
            )
        out.write("</body></text></TEI>\n")
    print(f"{len(rows)} entries")


if __name__ == "__main__":
    main()
