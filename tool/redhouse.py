"""Extract heuristic candidate entries from the two public-domain Internet
Archive OCR parts of Sir James W. Redhouse's A Turkish and English Lexicon
(Constantinople, 1890).

The OCR is public domain, but the heuristic segmentation is only a candidate
extraction: the Arabic-script headword is commonly garbled, running heads and
page breaks remain, and article boundaries need review. Every candidate keeps
its source part and OCR line; the untouched OCR files are mirrored alongside
the generated JSONL and TEI.

Usage: python3 tool/redhouse.py PART1 PART2 OUTDIR
"""

from __future__ import annotations

import argparse
import hashlib
import json
import re
from pathlib import Path
from xml.sax.saxutils import escape

PART1_SHA256 = "b08c25afc23ad576da9871d0817021e76732f46d21896dd0b10fb11bfd047666"
PART1_BYTES = 3822127
PART2_SHA256 = "1da077dec627e91f97053b9da88ca34ddeb10337f0eb371b737f4dcac7c74ba6"
PART2_BYTES = 4603020
HEADER = (
    "Sir James W. Redhouse, A Turkish and English Lexicon, shewing in English "
    "the significations of the Turkish terms (Constantinople: A. H. Boyajian for "
    "the American Mission; London: Henry Frowde, 1890). Public domain. OCR from "
    "Internet Archive item redhouse-a-turkish-and-english-lexicon-1890; "
    "heuristic candidate extraction by CrispFolio, marked needs_review."
)
MARKER = re.compile(r"^(?:A|P|T)[A-Za-z]?[.;]\s+")
TOKEN = re.compile(r"[A-Za-zÀ-ÖØ-öø-ÿĀ-ž][A-Za-zÀ-ÖØ-öø-ÿĀ-ž'’ʿʾ\-]*")
PAGE = re.compile(r"^\(\s*(\d{1,4})\s*\)$")
SKIP_LINES = (
    "Digitized by Google",
    "TURKISH AND ENGLISH",
    "REDHOUSE",
)


def clean(s: str) -> str:
    s = s.replace("\x0c", " ").replace("\r", " ")
    s = "".join(ch if ch == "\n" or ch == "\t" or ord(ch) >= 32 else " " for ch in s)
    return re.sub(r"[ \t]+", " ", s).strip()


def find_start(lines: list[str], part: int) -> int:
    if part == 1:
        for i, line in enumerate(lines):
            if i > 700 and "TURKISH AND ENGLISH." in line:
                return i + 1
    else:
        for i, line in enumerate(lines):
            m = PAGE.fullmatch(clean(line))
            if m and int(m.group(1)) >= 1000:
                return i + 1
    raise ValueError(f"Could not find body start in Redhouse part {part}")


def parse_part(text: str, part: int) -> list[dict]:
    lines = text.splitlines()
    start = find_start(lines, part)
    entries: list[dict] = []
    current: dict | None = None
    page: int | None = None

    def flush() -> None:
        if current is not None:
            entries.append(current)

    for idx in range(start, len(lines)):
        raw = clean(lines[idx])
        if not raw:
            if current is not None:
                current["lines"].append("")
            continue
        m = PAGE.fullmatch(raw)
        if m:
            page = int(m.group(1))
            if current is not None:
                current["lines"].append("")
            continue
        if any(raw == s or raw.startswith(s + " ") for s in SKIP_LINES):
            continue
        if MARKER.match(raw):
            flush()
            current = {
                "part": part,
                "line": idx + 1,
                "page": page,
                "marker": raw[:4].strip(),
                "lines": [raw],
            }
        elif current is not None:
            current["lines"].append(raw)
    flush()

    rows: list[dict] = []
    for e in entries:
        lines_text = " ".join(x for x in e["lines"] if x).strip()
        if not lines_text:
            continue
        first = e["lines"][0]
        marker_match = MARKER.match(first)
        if not marker_match:
            continue
        rest = first[marker_match.end():].strip()
        # The headword normally precedes the first comma on the entry's first line.
        comma = rest.find(",")
        if comma < 0:
            # Some OCR lines wrap before the comma; look at the next non-empty line.
            nxt = next((x for x in e["lines"][1:4] if x), "")
            combined = rest + " " + nxt
            comma = combined.find(",")
            pre = combined[:comma] if comma >= 0 else combined[:100]
            first_line_rest = combined
        else:
            pre = rest[:comma]
            first_line_rest = rest
        tokens = [t for t in TOKEN.findall(pre) if len(t) >= 2]
        if not tokens:
            continue
        headword = tokens[-1].strip("-'’ʿʾ")
        if len(headword) < 2 or len(headword) > 64:
            continue
        if comma >= 0:
            body = (first_line_rest[comma + 1:] + " " + " ".join(e["lines"][1:])).strip()
        else:
            body = " ".join(e["lines"][1:]).strip()
        body = re.sub(r"\s+", " ", body).strip()
        if len(body) < 12 or len(re.findall(r"[A-Za-z]", body)) < 6:
            continue
        eid = f"redhouse-p{e['part']}-{e['line']}"
        rows.append({
            "id": eid,
            "part": e["part"],
            "line": e["line"],
            "page": e["page"],
            "marker": e["marker"],
            "headword": headword,
            "body": body,
            "ocr": lines_text,
        })
    return rows


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("part1", type=Path)
    ap.add_argument("part2", type=Path)
    ap.add_argument("outdir", type=Path)
    args = ap.parse_args()
    p1 = args.part1.read_bytes()
    p2 = args.part2.read_bytes()
    if len(p1) != PART1_BYTES or hashlib.sha256(p1).hexdigest() != PART1_SHA256:
        raise SystemExit("Unexpected Redhouse part 1 bytes/hash")
    if len(p2) != PART2_BYTES or hashlib.sha256(p2).hexdigest() != PART2_SHA256:
        raise SystemExit("Unexpected Redhouse part 2 bytes/hash")
    rows = parse_part(p1.decode("utf-8"), 1) + parse_part(p2.decode("utf-8"), 2)
    args.outdir.mkdir(parents=True, exist_ok=True)
    jsonl = args.outdir / "redhouse-ocr-candidates.jsonl"
    with jsonl.open("w", encoding="utf-8") as out:
        for r in rows:
            out.write(json.dumps({
                "id": r["id"],
                "source_part": r["part"],
                "ocr_line": r["line"],
                "ocr_page": r["page"],
                "language_marker": r["marker"],
                "headword": r["headword"],
                "definition": r["body"],
                "review_status": "needs_review",
                "ocr": r["ocr"],
            }, ensure_ascii=False) + "\n")
    xml = args.outdir / "redhouse-ota-en.xml"
    with xml.open("w", encoding="utf-8") as out:
        out.write('<?xml version="1.0" encoding="UTF-8"?>\n')
        out.write('<TEI xmlns="http://www.tei-c.org/ns/1.0">\n')
        out.write("<teiHeader><fileDesc><titleStmt>")
        out.write("<title>A Turkish and English Lexicon (Redhouse, 1890)</title>")
        out.write("</titleStmt><sourceDesc><p>")
        out.write(escape(HEADER))
        out.write("</p></sourceDesc></fileDesc></teiHeader>\n<text><body>\n")
        for r in rows:
            page = f"page {r['page']}; " if r["page"] is not None else ""
            out.write(
                f'<entry xml:id="{r["id"]}" n="{r["id"]}">'
                f'<form><orth xml:lang="ota">{escape(r["headword"])}</orth></form>'
                f'<sense><def>{escape(r["body"])}</def></sense>'
                f'<note>Redhouse 1890, part {r["part"]}, OCR line {r["line"]}; '
                f'{page}language marker {escape(r["marker"])}; needs_review</note>'
                f"</entry>\n"
            )
        out.write("</body></text></TEI>\n")
    print(f"{len(rows)} entries; jsonl={hashlib.sha256(jsonl.read_bytes()).hexdigest()}; xml={hashlib.sha256(xml.read_bytes()).hexdigest()}")


if __name__ == "__main__":
    main()
