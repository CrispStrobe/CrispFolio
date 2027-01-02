"""Convert the public-domain Project Gutenberg French Döderlein text (#73700)
to a Latin→French synonymes TEI dictionary.

Source: Louis Döderlein, Manuel de synonymie latine, édition française par
Th. Leclaire (1865), Project Gutenberg eBook #73700. Public domain in the USA.

Usage: python3 tool/doederlein_fr.py 73700.txt output.xml
"""

from __future__ import annotations

import argparse
import hashlib
import re
from pathlib import Path
from xml.sax.saxutils import escape

SOURCE_SHA256 = "480b3fbd9e571877803318594afc024b0f7175b305a5e1ae708fec126c671247"
HEADER = (
    "Louis Döderlein, Manuel de synonymie latine, édition française publiée par "
    "Th. Leclaire (Paris, 1865). Project Gutenberg eBook #73700; public domain in the USA. "
    "CrispFolio extracted synonym-headed entries and stripped asterisk emphasis; "
    "Greek text and French definitions retain OCR/transcription forms."
)
HEAD_RE = re.compile(r"^((?:[A-ZÉÈÀÂÎÔÛÇ][A-Za-zÀ-ÿ'’\-]+\.(?:\s*))+)(.*)$")
REDIR = re.compile(r"^—\s*([A-ZÉÈÀÂÎÔÛÇ][A-Za-zÀ-ÿ'’\-]+)")


def parse(text: str) -> list[dict]:
    lines = text.splitlines()
    start = next(i for i, l in enumerate(lines) if l.strip() == "SYNONYMIE LATINE" and i > 200)
    end = next(i for i, l in enumerate(lines) if l.strip() == "INDEX DES SYNONYMES GRECS")
    blocks = [b.strip() for b in re.split(r"\n\s*\n", "\n".join(lines[start + 1 : end])) if b.strip()]
    entries: list[dict] = []
    current: list[dict] = []
    for block in blocks:
        bl = block.splitlines()
        first = bl[0].strip()
        if first.startswith("—") and REDIR.match(first):
            current = []
            for line in bl:
                s = line.strip()
                m = REDIR.match(s)
                if m:
                    e = {"head": m.group(1), "body": s.replace("*", "")}
                    entries.append(e)
                    current.append(e)
                elif current:
                    current[-1]["body"] += " " + s.replace("*", "")
            continue
        m = HEAD_RE.match(first)
        if m and m.group(1).strip():
            heads = [h.strip().rstrip(".") for h in m.group(1).split(".") if h.strip()]
            rest = m.group(2).strip()
            body_parts = ([rest] if rest else []) + [l.strip() for l in bl[1:]]
            body = " ".join(x for x in body_parts if x).replace("*", "")
            current = []
            for head in heads:
                e = {"head": head, "body": body}
                entries.append(e)
                current.append(e)
        elif current:
            txt = " ".join(x.strip() for x in bl).replace("*", "")
            for e in current:
                e["body"] += " " + txt
    return entries


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("input", type=Path)
    ap.add_argument("output", type=Path)
    args = ap.parse_args()
    raw = args.input.read_bytes()
    if hashlib.sha256(raw).hexdigest() != SOURCE_SHA256:
        raise SystemExit("Unexpected Döderlein French text SHA-256")
    rows = parse(raw.decode("utf-8"))
    with args.output.open("w", encoding="utf-8") as out:
        out.write('<?xml version="1.0" encoding="UTF-8"?>\n')
        out.write('<TEI xmlns="http://www.tei-c.org/ns/1.0">\n')
        out.write("<teiHeader><fileDesc><titleStmt>")
        out.write("<title>Manuel de synonymie latine (1865)</title>")
        out.write("</titleStmt><sourceDesc><p>")
        out.write(escape(HEADER))
        out.write("</p></sourceDesc></fileDesc></teiHeader>\n<text><body>\n")
        for n, e in enumerate(rows, 1):
            out.write(
                f'<entry xml:id="dodfr-{n:05d}" n="dodfr-{n:05d}">'
                f'<form><orth xml:lang="la">{escape(e["head"])}</orth></form>'
                f'<sense><def>{escape(e["body"])}</def></sense></entry>\n'
            )
        out.write("</body></text></TEI>\n")
    print(f"{len(rows)} entries")


if __name__ == "__main__":
    main()
