"""Extract heuristic candidate entries from the two public-domain Internet
Archive OCR parts of Adolf Wahrmund's Handwörterbuch der neu-arabischen und
deutschen Sprache (Giessen, 1887; Arabic-German part, two Abtheilungen).

The OCR is public domain, but the heuristic segmentation is only a candidate
extraction: Arabic-script headwords are commonly garbled, entries are keyed by
a romanized transliteration candidate, and OCR prose/column fragments remain.
Every candidate keeps its source part and OCR line; untouched OCR files are
mirrored alongside the generated JSONL and TEI.

Usage: python3 tool/wahrmund.py PART1 PART2 OUTDIR
"""

from __future__ import annotations

import argparse
import hashlib
import json
import re
from pathlib import Path
from xml.sax.saxutils import escape

PART1_SHA256 = "d1f5d5bb1a6c8cdd8d3b5237518673283f91b25fe0f56b93879e45ddebf3d540"
PART2_SHA256 = "f3d59ffacd848aabaffeb98037ea1f61a1753c057dd659ad92bd68f248f88524"
HEADER = (
    "Adolf Wahrmund, Handwörterbuch der neu-arabischen und deutschen Sprache "
    "(Giessen: J. Rickersche Buchhandlung, 1887; II. Abtheilung). Public domain. "
    "Internet Archive OCR parts handwrterbuch01wahr and handwrterbuch02wahr; "
    "heuristic candidate extraction by CrispFolio, marked needs_review."
)
TOKEN = re.compile(r"^[a-zà-öø-ÿā-žßäöü'’ʻʿʾ\-]+$")
VOWEL = re.compile(r"[aeiouyäöüàáâãåæèéêëìíîïòóôõøùúû]")
STOP = {
    "der", "die", "das", "den", "dem", "des", "ein", "eine", "einer", "einem",
    "einen", "und", "oder", "von", "mit", "siehe", "vgl", "pl", "adv", "vulg",
    "türk", "pers", "arab", "auch", "nach", "aus", "bei", "nur", "noch", "wie",
    "als", "ist", "sich", "etwas", "the", "and", "for", "of", "to", "so", "ob",
    "am", "im", "in", "an", "zu", "es", "er", "sie", "wir", "ihr", "man", "wer",
    "was", "wo", "da", "dort", "vor", "bis", "seit", "über", "unter", "auf",
    "durch", "für", "gegen", "ohne", "um", "wenn", "dass", "weil", "aber",
    "doch", "schon", "sehr", "mehr", "nicht", "kein", "keine", "dann", "denn",
    "also", "selbst", "sondern", "entweder", "weder", "u", "s", "d", "v", "z",
    "b", "k", "od", "etc", "vergl", "bewegen", "seiner", "satte", "einschlagen",
    "dunkle", "öffnen", "stark", "gehen", "einige", "absonderlich", "zwei",
    "durchaus", "werde", "mü", "kommen", "bedecken", "trennen", "sein", "gäbe",
    "rosenfarb", "wird", "ward", "wort",
}


def clean_line(line: str) -> str:
    line = "".join(ch if ch == "\t" or ord(ch) >= 32 else " " for ch in line)
    return re.sub(r"\s+", " ", line).strip()


def paragraphs(lines: list[str], start: int) -> list[tuple[int, list[str]]]:
    out: list[tuple[int, list[str]]] = []
    cur: list[str] = []
    start_line = start + 1
    for i in range(start, len(lines)):
        clean = clean_line(lines[i])
        if not clean:
            if cur:
                out.append((start_line, cur))
                cur = []
            continue
        if re.fullmatch(r"\d{1,4}", clean) or clean.startswith("Wahrmund, Arab"):
            continue
        if not cur:
            start_line = i + 1
        cur.append(clean)
    if cur:
        out.append((start_line, cur))
    return out


def parse_part(text: str, part: int) -> list[dict]:
    lines = text.splitlines()
    if part == 1:
        start = next(
            i for i, line in enumerate(lines)
            if i > 800 and "Patriarch" in line and "ab" in line
        )
    else:
        start = next(
            i for i, line in enumerate(lines)
            if i > 20 and "Zahlzeichen" in re.sub(r"\s+", "", line)
        )
    rows: list[dict] = []
    for line_no, lines_block in paragraphs(lines, start):
        first = lines_block[0]
        full = " ".join(lines_block)
        first_chunk = first.split()[0] if first.split() else ""
        if re.fullmatch(r"[A-Za-zÀ-ÖØ-öø-ÿĀ-ž]{3,}", first_chunk) and not re.search(
            r"[A-ZÀ-ÖØ-Þ]", first_chunk[1:]
        ):
            continue
        head = None
        for token_index, chunk in enumerate(first.split()[:4]):
            token = chunk.strip(".,;:()[]{}“”„")
            if (
                2 <= len(token) <= 50
                and TOKEN.fullmatch(token)
                and VOWEL.search(token)
                and token not in STOP
            ):
                if token_index <= 2 and full.find(token, 0, 55) >= 0:
                    head = token
                break
        if not head:
            continue
        pos = full.find(head)
        body = full[pos + len(head):].strip(" .,;:-")
        if len(body) < 15 or len(re.findall(r"[A-Za-zÄÖÜäöüß]", body)) < 8:
            continue
        if len(re.findall(r"\d", body)) > len(body) * 0.35:
            continue
        eid = f"wahrmund-p{part}-{line_no}"
        rows.append({
            "id": eid,
            "part": part,
            "line": line_no,
            "headword": head,
            "body": body,
            "ocr": full,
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
    if hashlib.sha256(p1).hexdigest() != PART1_SHA256:
        raise SystemExit("Unexpected Wahrmund part 1 hash")
    if hashlib.sha256(p2).hexdigest() != PART2_SHA256:
        raise SystemExit("Unexpected Wahrmund part 2 hash")
    rows = parse_part(p1.decode("utf-8"), 1) + parse_part(p2.decode("utf-8"), 2)
    args.outdir.mkdir(parents=True, exist_ok=True)
    jsonl = args.outdir / "wahrmund-ocr-candidates.jsonl"
    with jsonl.open("w", encoding="utf-8") as out:
        for r in rows:
            out.write(json.dumps({
                "id": r["id"],
                "source_part": r["part"],
                "ocr_line": r["line"],
                "headword": r["headword"],
                "definition": r["body"],
                "review_status": "needs_review",
                "ocr": r["ocr"],
            }, ensure_ascii=False) + "\n")
    xml = args.outdir / "wahrmund-ar-de.xml"
    with xml.open("w", encoding="utf-8") as out:
        out.write('<?xml version="1.0" encoding="UTF-8"?>\n')
        out.write('<TEI xmlns="http://www.tei-c.org/ns/1.0">\n')
        out.write("<teiHeader><fileDesc><titleStmt>")
        out.write("<title>Wahrmund Handwörterbuch der neu-arabischen und deutschen Sprache (1887)</title>")
        out.write("</titleStmt><sourceDesc><p>")
        out.write(escape(HEADER))
        out.write("</p></sourceDesc></fileDesc></teiHeader>\n<text><body>\n")
        for r in rows:
            out.write(
                f'<entry xml:id="{r["id"]}" n="{r["id"]}">'
                f'<form><orth xml:lang="ar-Latn">{escape(r["headword"])}</orth></form>'
                f'<sense><def>{escape(r["body"])}</def></sense>'
                f'<note>Wahrmund 1887, part {r["part"]}, OCR line {r["line"]}; needs_review</note>'
                f"</entry>\n"
            )
        out.write("</body></text></TEI>\n")
    print(
        f"{len(rows)} entries; jsonl={hashlib.sha256(jsonl.read_bytes()).hexdigest()}; "
        f"xml={hashlib.sha256(xml.read_bytes()).hexdigest()}"
    )


if __name__ == "__main__":
    main()
