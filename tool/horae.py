"""Extract candidate articles from the public-domain Internet Archive OCR of
Robert Ogilvie's Horae Latinae (1901), edited by Alexander Souter.

Headwords are English words/phrases with Latin synonym/syntax explanations;
OCR articles are marked needs_review and retain their OCR line numbers.

Usage: python3 tool/horae.py horae-ocr.txt output.xml
"""

from __future__ import annotations

import argparse
import hashlib
import re
from pathlib import Path
from xml.sax.saxutils import escape

SOURCE_SHA256 = "771e5575f0902d1a9634ed4a79daa44c952ad5a0ddb51e081424e0569d82e51a"
SOURCE_BYTES = 1044521
HEADER = (
    "Robert Ogilvie, Horae Latinae: Studies in Synonyms and Syntax, edited by "
    "Alexander Souter (London/New York: Longmans, Green, 1901), public domain. "
    "OCR text from Internet Archive item horaelatinaestud00ogilrich; heuristic "
    "English-headword article segmentation by CrispFolio, marked needs_review."
)
HEADING = re.compile(r"^[A-Z][A-Z' ,.-]+\.$")
SPECIAL = {"A or AN.", "A OR AN."}
RUNNING = re.compile(r"^(?:HORAE LATINAE\.? \d+|\d+ HORAE LATINAE\.?)$")


def clean_line(line: str) -> str:
    return re.sub(r"\s+", " ", line).strip()


def parse(text: str) -> list[dict]:
    lines = text.splitlines()
    start = next(
        i for i, line in enumerate(lines)
        if clean_line(line) == "STUDIES IN SYNONYMS AND SYNTAX."
    )
    end = next(
        i for i, line in enumerate(lines)
        if i > start and clean_line(line) == "INDEX" and i > start + 100
    )
    entries: list[dict] = []
    current: dict | None = None
    for i in range(start + 1, end):
        s = clean_line(lines[i])
        if not s or RUNNING.fullmatch(s) or re.fullmatch(r"\d+", s):
            continue
        is_heading = bool(HEADING.fullmatch(s) or s in SPECIAL)
        if is_heading and s not in {"HORAE LATINAE.", "INDEX OF LATIN WOKDS."}:
            if current:
                entries.append(current)
            current = {
                "headword": s.rstrip(".").strip(), "line": i + 1, "parts": []
            }
        elif current is not None:
            current["parts"].append(s)
    if current:
        entries.append(current)
    out = []
    for n, e in enumerate(entries, 1):
        out.append({
            "id": f"horae-{e['line']}",
            "ordinal": n,
            "headword": e["headword"],
            "line": e["line"],
            "body": " ".join(e["parts"]).strip(),
        })
    return out


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("input", type=Path)
    ap.add_argument("output", type=Path)
    args = ap.parse_args()
    raw = args.input.read_bytes()
    if len(raw) != SOURCE_BYTES or hashlib.sha256(raw).hexdigest() != SOURCE_SHA256:
        raise SystemExit("Unexpected Horae OCR bytes/hash")
    rows = parse(raw.decode("utf-8"))
    with args.output.open("w", encoding="utf-8") as out:
        out.write('<?xml version="1.0" encoding="UTF-8"?>\n')
        out.write('<TEI xmlns="http://www.tei-c.org/ns/1.0">\n')
        out.write("<teiHeader><fileDesc><titleStmt>")
        out.write("<title>Horae Latinae: Studies in Synonyms and Syntax (1901)</title>")
        out.write("</titleStmt><sourceDesc><p>")
        out.write(escape(HEADER))
        out.write("</p></sourceDesc></fileDesc></teiHeader>\n<text><body>\n")
        for e in rows:
            out.write(
                f'<entry xml:id="{e["id"]}" n="{e["id"]}">'
                f'<form><orth xml:lang="en">{escape(e["headword"])}</orth></form>'
                f'<sense><def>{escape(e["body"])}</def></sense>'
                f'<note>Horae Latinae 1901, OCR line {e["line"]}; needs_review</note>'
                f"</entry>\n"
            )
        out.write("</body></text></TEI>\n")
    print(f"{len(rows)} entries")


if __name__ == "__main__":
    main()
