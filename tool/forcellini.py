"""Extract heuristic candidate entries from the two public-domain Internet
Archive OCR volumes of Aegidius Forcellini's Totius Latinitatis Lexicon, the
1828 London/English edition of Facciolati and Forcellini (James Bailey).

The OCR is public domain, but the heuristic segmentation is only a candidate
extraction: running heads, OCR substitutions, page/column fragments and
continuation text remain. Every candidate keeps its volume and OCR line; the
untouched OCR files are mirrored alongside the generated JSONL and TEI.

Usage: python3 tool/forcellini.py VOL1 VOL2 OUTDIR
"""

from __future__ import annotations

import argparse
import gzip
import hashlib
import json
import re
from pathlib import Path
from xml.sax.saxutils import escape

VOL1_SHA256 = "864e189ff0557826c17a1d38a9b2ff036700476e9ca70d0ab5d977e368fa88c0"
VOL2_SHA256 = "66fb6a78d7a2d21ef2f33409d9121d28d6584200c5862f7fee8e9e958aff1491"
HEADER = (
    "Aegidius Forcellini and Jacobus Facciolati, Totius Latinitatis Lexicon: "
    "The Universal Latin Lexicon of Facciolatus and Forcellinus, new edition "
    "by James Bailey (London, 1828), 2 vols. Public domain. OCR from Internet "
    "Archive items totiuslatinitati01forc and totiuslatinitati02forc; heuristic "
    "candidate extraction by CrispFolio, marked needs_review."
)
HEAD = re.compile(
    r"^([A-Za-zÆŒ][A-Za-zÆŒ0-9.\-]{1,40}(?:\s+[A-Za-zÆŒ][A-Za-zÆŒ0-9.\-]+){0,2})\s*(?:,|\.)"
)


def is_entry_head(head: str) -> bool:
    letters = [c for c in head if c.isalpha()]
    if len(letters) < 2:
        return False
    if sum(c.isupper() for c in letters) / len(letters) < 0.6:
        return False
    return not re.fullmatch(r"[IVXLCDMivxlcdm]+", head)


def paragraphs(lines: list[str], start: int, end: int) -> list[tuple[int, list[str]]]:
    out: list[tuple[int, list[str]]] = []
    cur: list[str] = []
    start_line = 0
    for i in range(start, end):
        clean = re.sub(r"\s+", " ", lines[i]).strip()
        if not clean:
            if cur:
                out.append((start_line, cur))
                cur = []
            continue
        if not cur:
            start_line = i + 1
        cur.append(clean)
    if cur:
        out.append((start_line, cur))
    return out


def parse_volume(text: str, volume: int) -> list[dict]:
    lines = text.splitlines()
    if volume == 1:
        marker = next(
            i for i, line in enumerate(lines)
            if re.sub(r"\s+", " ", line).strip() == "LEXICON TOTIUS LATINITATIS."
        )
        start = marker + 1
        end = len(lines)
    else:
        start = next(
            i for i, line in enumerate(lines)
            if i > 100 and re.sub(r"\s+", "", line).lower().startswith("oar")
        )
        end = next(
            i for i, line in enumerate(lines)
            if i > start + 1000 and "SPARSA" in line and "LEXICIS" in line
        )
    rows: list[dict] = []
    for line_no, lines_block in paragraphs(lines, start, end):
        first = lines_block[0]
        m = HEAD.match(first)
        if not m:
            continue
        head = m.group(1).strip()
        if not is_entry_head(head):
            continue
        body = " ".join(lines_block)
        if len(body) < 50 or len(re.findall(r"[A-Za-z]", body)) < 20:
            continue
        if len(re.findall(r"\d", body)) > len(body) * 0.35:
            continue
        if not re.search(r"\b[A-Z][a-z]{2,}\.", body) and not re.search(r"\bV\.\s", body):
            continue
        rows.append({
            "id": f"forcellini-1828-p{volume}-{line_no}",
            "volume": volume,
            "line": line_no,
            "headword": head,
            "body": body,
        })
    return rows


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("vol1", type=Path)
    ap.add_argument("vol2", type=Path)
    ap.add_argument("outdir", type=Path)
    args = ap.parse_args()
    b1 = args.vol1.read_bytes()
    b2 = args.vol2.read_bytes()
    if hashlib.sha256(b1).hexdigest() != VOL1_SHA256:
        raise SystemExit("Unexpected Forcellini vol 1 hash")
    if hashlib.sha256(b2).hexdigest() != VOL2_SHA256:
        raise SystemExit("Unexpected Forcellini vol 2 hash")
    rows = parse_volume(b1.decode("utf-8"), 1) + parse_volume(b2.decode("utf-8"), 2)
    args.outdir.mkdir(parents=True, exist_ok=True)
    jsonl = args.outdir / "forcellini-1828-candidates.jsonl"
    with jsonl.open("w", encoding="utf-8") as out:
        for r in rows:
            out.write(json.dumps({
                "id": r["id"], "source_volume": r["volume"], "ocr_line": r["line"],
                "headword": r["headword"], "definition": r["body"],
                "review_status": "needs_review",
            }, ensure_ascii=False) + "\n")
    xml = args.outdir / "forcellini-1828.xml"
    with xml.open("w", encoding="utf-8") as out:
        out.write('<?xml version="1.0" encoding="UTF-8"?>\n')
        out.write('<TEI xmlns="http://www.tei-c.org/ns/1.0">\n')
        out.write("<teiHeader><fileDesc><titleStmt>")
        out.write("<title>Totius Latinitatis Lexicon (Forcellini; Bailey edition, 1828)</title>")
        out.write("</titleStmt><sourceDesc><p>")
        out.write(escape(HEADER))
        out.write("</p></sourceDesc></fileDesc></teiHeader>\n<text><body>\n")
        for r in rows:
            out.write(
                f'<entry xml:id="{r["id"]}" n="{r["id"]}">'
                f'<form><orth xml:lang="la">{escape(r["headword"])}</orth></form>'
                f'<sense><def>{escape(r["body"])}</def></sense>'
                f'<note>Forcellini 1828, vol. {r["volume"]}, OCR line {r["line"]}; needs_review</note>'
                f"</entry>\n"
            )
        out.write("</body></text></TEI>\n")
    print(
        f"{len(rows)} entries; jsonl={hashlib.sha256(jsonl.read_bytes()).hexdigest()}; "
        f"xml={hashlib.sha256(xml.read_bytes()).hexdigest()}"
    )


if __name__ == "__main__":
    main()
