"""Extract heuristic candidate entries from the public-domain Internet Archive
OCR of Ramdhun Sen's A Dictionary in Persian and English (Calcutta, 1841).

The OCR is public domain, but the heuristic segmentation is only a candidate
extraction: Persian-script glyphs are often garbled, entries are keyed by the
Roman-character headword candidate, and OCR continuation fragments remain.
Every candidate keeps its OCR line; untouched OCR is mirrored alongside the
generated JSONL and TEI.

Usage: python3 tool/sen.py SEN_OCR.txt OUTDIR
"""

from __future__ import annotations

import argparse
import hashlib
import json
import re
from pathlib import Path
from xml.sax.saxutils import escape

SOURCE_SHA256 = "0df559caff7aa8e7579734ed200458b66d622dcae78c3b53f4bac9ac17f2269c"
SOURCE_BYTES = 711724
HEADER = (
    "Ramdhun Sen, A Dictionary in Persian and English, with the Pronunciation "
    "of Persian Words in the Roman Character (Calcutta: Baptist Mission Press, "
    "1841; second edition completed by Madhub Chunder Sen). Public domain. OCR "
    "from Internet Archive item dictionaryinper00ramduoft; heuristic candidate "
    "extraction by CrispFolio, marked needs_review."
)
TOKEN = re.compile(r"[A-Za-zÀ-ž][A-Za-zÀ-ž'’ʻʿʾ\-]*")
VOWEL = re.compile(r"[aeiouyäöüàáâãåæèéêëìíîïòóôõøùúû]")
STOP = {
    "a", "an", "the", "to", "of", "or", "and", "in", "on", "for", "by", "as",
    "is", "it", "be", "with", "from", "that", "this", "which", "one", "who",
    "no", "not", "so", "if", "at", "but", "all", "more", "most", "any",
}


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("input", type=Path)
    ap.add_argument("outdir", type=Path)
    args = ap.parse_args()
    raw = args.input.read_bytes()
    if len(raw) != SOURCE_BYTES or hashlib.sha256(raw).hexdigest() != SOURCE_SHA256:
        raise SystemExit("Unexpected Sen OCR bytes/hash")
    lines = raw.decode("utf-8").splitlines()
    start = next(
        i for i, line in enumerate(lines)
        if "come" in line and "thou" in line
    )
    paras: list[tuple[int, list[str]]] = []
    cur: list[str] = []
    start_line = 0
    for i in range(start, len(lines)):
        clean = re.sub(r"\s+", " ", lines[i]).strip()
        if not clean:
            if cur:
                paras.append((start_line, cur))
                cur = []
            continue
        if "FINIS" in clean:
            break
        if not cur:
            start_line = i + 1
        cur.append(clean)
    if cur:
        paras.append((start_line, cur))

    rows: list[dict] = []
    for line_no, para in paras:
        first = para[0]
        comma = first.find(",")
        if comma < 0 or comma > 70:
            continue
        pre = first[:comma]
        matches = list(TOKEN.finditer(pre))
        if not matches:
            continue
        match = matches[-1]
        head = match.group(0)
        if len(head) < 2 or len(head) > 40 or not VOWEL.search(head):
            continue
        if head.lower() in STOP:
            continue
        prefix = pre[:match.start()].strip()
        has_glyph = bool(re.search(r"[^A-Za-z\s]", prefix))
        odd_short = bool(re.fullmatch(r"[A-Za-z]{1,4}", prefix)) and (
            re.search(r"[A-Z]", prefix[1:]) is not None
            or prefix.endswith(("j", "l"))
        )
        if not (has_glyph or odd_short):
            continue
        body = re.sub(r"\s+", " ", (first[comma + 1:] + " " + " ".join(para[1:])).strip())
        if len(body) < 12 or len(re.findall(r"[A-Za-z]", body)) < 6:
            continue
        if len(re.findall(r"\d", body)) > len(body) * 0.35:
            continue
        rows.append({
            "id": f"sen-{line_no}",
            "line": line_no,
            "headword": head,
            "body": body,
            "ocr": " ".join(para),
        })

    args.outdir.mkdir(parents=True, exist_ok=True)
    jsonl = args.outdir / "sen-ocr-candidates.jsonl"
    with jsonl.open("w", encoding="utf-8") as out:
        for r in rows:
            out.write(json.dumps({
                "id": r["id"], "ocr_line": r["line"], "headword": r["headword"],
                "definition": r["body"], "review_status": "needs_review",
                "ocr": r["ocr"],
            }, ensure_ascii=False) + "\n")
    xml = args.outdir / "sen-fa-en.xml"
    with xml.open("w", encoding="utf-8") as out:
        out.write('<?xml version="1.0" encoding="UTF-8"?>\n')
        out.write('<TEI xmlns="http://www.tei-c.org/ns/1.0">\n')
        out.write("<teiHeader><fileDesc><titleStmt>")
        out.write("<title>A Dictionary in Persian and English (Sen, 1841)</title>")
        out.write("</titleStmt><sourceDesc><p>")
        out.write(escape(HEADER))
        out.write("</p></sourceDesc></fileDesc></teiHeader>\n<text><body>\n")
        for r in rows:
            out.write(
                f'<entry xml:id="{r["id"]}" n="{r["id"]}">'
                f'<form><orth xml:lang="fa-Latn">{escape(r["headword"])}</orth></form>'
                f'<sense><def>{escape(r["body"])}</def></sense>'
                f'<note>Sen 1841, OCR line {r["line"]}; needs_review</note>'
                f"</entry>\n"
            )
        out.write("</body></text></TEI>\n")
    print(
        f"{len(rows)} entries; jsonl={hashlib.sha256(jsonl.read_bytes()).hexdigest()}; "
        f"xml={hashlib.sha256(xml.read_bytes()).hexdigest()}"
    )


if __name__ == "__main__":
    main()
