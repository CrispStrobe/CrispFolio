"""Extract heuristic candidate entries from the public-domain Internet Archive
OCR of William Smith and Theophilus D. Hall, A Copious and Critical
English-Latin Dictionary (1871).

The OCR is public domain, but the heuristic segmentation is only a candidate
extraction: OCR prose lines from the two columns interleave, continuation
fragments are attached to entries, and spelling/OCR errors remain. Every
candidate keeps its OCR line; untouched OCR is mirrored alongside the generated
JSONL and TEI.

Usage: python3 tool/smith_hall.py SMITH_HALL_OCR.txt OUTDIR
"""

from __future__ import annotations

import argparse
import hashlib
import json
import re
from pathlib import Path
from xml.sax.saxutils import escape

SOURCE_SHA256 = "fa734c32f65b8195b5c1b7edc71c697f87277a4a126f15057f082fb41a0c7e94"
SOURCE_BYTES = 11080167
HEADER = (
    "William Smith and Theophilus D. Hall, A Copious and Critical English-Latin "
    "Dictionary (New York, Cincinnati, Chicago: American Book Company, 1871). "
    "Public domain. OCR from Internet Archive item eng-lat-smith-hall; heuristic "
    "entry segmentation by CrispFolio, marked needs_review."
)
HEAD = re.compile(r"^([A-Za-z][A-Za-z0-9'’\- ]{0,48}?)\s*:\s*(.*)$")


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("input", type=Path)
    ap.add_argument("outdir", type=Path)
    args = ap.parse_args()
    raw = args.input.read_bytes()
    if len(raw) != SOURCE_BYTES or hashlib.sha256(raw).hexdigest() != SOURCE_SHA256:
        raise SystemExit("Unexpected Smith & Hall OCR bytes/hash")

    lines = raw.decode("utf-8").splitlines()
    paras: list[tuple[int, list[str]]] = []
    cur: list[str] = []
    start_line = 0
    for i, line in enumerate(lines):
        clean = re.sub(r"\s+", " ", line).strip()
        if not clean:
            if cur:
                paras.append((start_line, cur))
                cur = []
            continue
        if not cur:
            start_line = i + 1
        cur.append(clean)
    if cur:
        paras.append((start_line, cur))

    start = next(
        i for i, (_, para) in enumerate(paras)
        if any(x.lower().startswith("abandon") and ":" in x for x in para[:2])
    )
    rows: list[dict] = []
    for line_no, para in paras[start:]:
        m = HEAD.match(para[0])
        if not m:
            continue
        head = m.group(1).strip()
        if not re.search("[a-z]", head) or head.isupper():
            continue
        if any(ch.isdigit() for ch in head) and not re.search(r"[a-z]{2}", head):
            continue
        body = re.sub(r"\s+", " ", (m.group(2) + " " + " ".join(para[1:])).strip())
        if len(body) < 15 or len(re.findall(r"[A-Za-zÀ-ž]", body)) < 8:
            continue
        if len(re.findall(r"\d", body)) > len(body) * 0.35:
            continue
        eid = f"smith-hall-{line_no}"
        rows.append({
            "id": eid, "line": line_no, "headword": head, "body": body,
            "ocr": " ".join(para),
        })

    args.outdir.mkdir(parents=True, exist_ok=True)
    jsonl = args.outdir / "smith-hall-ocr-candidates.jsonl"
    with jsonl.open("w", encoding="utf-8") as out:
        for r in rows:
            out.write(json.dumps({
                "id": r["id"], "ocr_line": r["line"], "headword": r["headword"],
                "definition": r["body"], "review_status": "needs_review",
                "ocr": r["ocr"],
            }, ensure_ascii=False) + "\n")
    xml = args.outdir / "smith-hall-en-la.xml"
    with xml.open("w", encoding="utf-8") as out:
        out.write('<?xml version="1.0" encoding="UTF-8"?>\n')
        out.write('<TEI xmlns="http://www.tei-c.org/ns/1.0">\n')
        out.write("<teiHeader><fileDesc><titleStmt>")
        out.write("<title>A Copious and Critical English-Latin Dictionary (Smith and Hall, 1871)</title>")
        out.write("</titleStmt><sourceDesc><p>")
        out.write(escape(HEADER))
        out.write("</p></sourceDesc></fileDesc></teiHeader>\n<text><body>\n")
        for r in rows:
            out.write(
                f'<entry xml:id="{r["id"]}" n="{r["id"]}">'
                f'<form><orth xml:lang="en">{escape(r["headword"])}</orth></form>'
                f'<sense><def>{escape(r["body"])}</def></sense>'
                f'<note>Smith &amp; Hall 1871, OCR line {r["line"]}; needs_review</note>'
                f"</entry>\n"
            )
        out.write("</body></text></TEI>\n")
    print(
        f"{len(rows)} entries; jsonl={hashlib.sha256(jsonl.read_bytes()).hexdigest()}; "
        f"xml={hashlib.sha256(xml.read_bytes()).hexdigest()}"
    )


if __name__ == "__main__":
    main()
