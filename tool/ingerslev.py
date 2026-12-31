"""Extract candidate entries from the pinned ETH OCR of Ingerslev's Latin-German
school dictionary (Braunschweig 1853).

The OCR is public domain (ETH PDM), but the heuristic segmentation is only a
candidate extraction: pages, OCR substitutions, running heads and article
boundaries require review. The script preserves the OCR line number and keeps
the original OCR available in the mirror; it never modifies the source file.

Usage: python3 tool/ingerslev.py ingerslev_ocr.txt OUTDIR
"""

from __future__ import annotations

import argparse
import hashlib
import json
import re
from pathlib import Path
from xml.sax.saxutils import escape

SOURCE_SHA256 = "6a058a2653dbd117254b4e082eecf0096c7034234cac9ad31dc8f64b461b699d"
SOURCE_BYTES = 4510246
HEADER = (
    "C. F. Ingerslev, Lateinisch-deutsches Schulwörterbuch (Braunschweig: "
    "Friedrich Vieweg und Sohn, 1853). ETH-Bibliothek Zürich, Rar 43608, "
    "Public Domain Mark 1.0. OCR text from e-rara; heuristic entry extraction "
    "by CrispFolio, marked needs_review."
)
PAGE_RE = re.compile(r"^\d{1,3}$")
RUNNING_RE = re.compile(r"^[A-ZÄÖÜ][A-Za-zÀ-žäöüß\-]+\.$")
POS_RE = (
    r"adv|adj|praep|prep|conj|subst|verb|intr|trans|dep|etc|m|f|n|pl|part|"
    r"pron|num|term|v|od|und|s|ae|a|us|um|is|e|o|on|er|es|em|im|in"
)
SEP_RE = re.compile(rf"^\s*(?:,|\(|\[|\s+(?:{POS_RE})\.?)")
BAD_HEADS = {
    "Hiervon", "Jnsbes", "Jnsbesondere", "Ueber", "Oder", "Aber", "Doch", "Nur",
    "Schon", "Wenn", "Wo", "Was", "Wer", "Wie", "Nicht", "In", "Im", "Am", "An",
    "Auf", "So", "Sich", "Man", "Es", "Er", "Sie", "Die", "Der", "Das", "Den",
    "Dem", "Ein", "Eine", "Einer", "Als", "Auch", "Bei", "Bis", "Aus", "Mit",
    "Nach", "Von", "Zum", "Zur", "Dav", "Dah", "Derselbe", "Dieselbe", "Dass",
    "Da", "Durch", "Für", "Gegen", "Ohne", "Seit", "Trotz", "Während", "Wegen",
    "Zwischen", "Sondern", "Allein", "Denn", "Nun", "Hier", "Dort", "Jetzt",
    "Dann", "Indem", "Sowie", "Sobald", "Damit", "Dabei", "Dadurch", "Dagegen",
    "Daher", "Darum", "Daraus", "Darin", "Darauf", "Darunter", "Davor", "Dazu",
    "Daneben", "Romam",
}


def find_body(lines: list[str]) -> int:
    marker = next(
        (i for i, line in enumerate(lines) if "Vorklaff" in line), 150
    )
    for i in range(marker, len(lines)):
        if lines[i].strip() == "A.":
            return i
    raise ValueError("Ingerslev body heading not found")


def parse(text: str) -> list[dict]:
    lines = text.splitlines()
    start = find_body(lines)
    entries: list[dict] = []
    current: dict | None = None
    page = 1
    for i in range(start, len(lines)):
        raw = lines[i]
        s = raw.strip()
        if not s:
            continue
        if PAGE_RE.fullmatch(s):
            value = int(s)
            if 1 <= value <= 944:
                page = value
            continue
        if "Ingersler" in s or "Schulwörterbuch" in s or "Vorrede" in s:
            continue
        if i == start:
            current = {
                "headword": "A", "page": page, "line": i + 1,
                "parts": [], "raw": [raw],
            }
            entries.append(current)
            continue
        if RUNNING_RE.fullmatch(s):
            continue
        head = None
        m = re.search(r"[A-ZÄÖÜ]", s[:8])
        if m:
            tail = s[m.start():]
            hm = re.match(r"([A-ZÄÖÜ][A-Za-zÀ-žäöüß\.\-]+)", tail)
            if hm:
                candidate = hm.group(1)
                rest = tail[hm.end():]
                if (
                    len(candidate) > 1
                    and candidate not in BAD_HEADS
                    and SEP_RE.match(rest)
                ):
                    head = candidate
        if head is not None:
            cleaned = s[m.start():].strip()
            current = {
                "headword": head, "page": page, "line": i + 1,
                "parts": [cleaned], "raw": [raw],
            }
            entries.append(current)
        elif current is not None:
            current["parts"].append(s)
            current["raw"].append(raw)
    for n, entry in enumerate(entries, 1):
        entry["id"] = f"ingerslev-{entry['line']}"
        entry["ordinal"] = n
        entry["body"] = " ".join(entry.pop("parts"))
        entry["status"] = "needs_review"
    return entries


def write_outputs(entries: list[dict], outdir: Path) -> None:
    outdir.mkdir(parents=True, exist_ok=True)
    with (outdir / "ingerslev-ocr-candidates.jsonl").open("w", encoding="utf-8") as out:
        for e in entries:
            out.write(json.dumps(e, ensure_ascii=False) + "\n")
    with (outdir / "ingerslev-1853.xml").open("w", encoding="utf-8") as out:
        out.write('<?xml version="1.0" encoding="UTF-8"?>\n')
        out.write('<TEI xmlns="http://www.tei-c.org/ns/1.0">\n')
        out.write("<teiHeader><fileDesc><titleStmt>")
        out.write("<title>Ingerslev Lateinisch-deutsches Schulwörterbuch (OCR candidates)</title>")
        out.write("</titleStmt><sourceDesc><p>")
        out.write(escape(HEADER))
        out.write("</p></sourceDesc></fileDesc></teiHeader>\n<text><body>\n")
        for e in entries:
            out.write(
                f'<entry xml:id="{e["id"]}" n="{e["id"]}">'
                f'<form><orth xml:lang="la">{escape(e["headword"])}</orth></form>'
                f'<sense><def>{escape(e["body"])}</def></sense>'
                f'<note>Ingerslev 1853, OCR line {e["line"]}; page marker {e["page"]}; needs_review</note>'
                f"</entry>\n"
            )
        out.write("</body></text></TEI>\n")


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("input", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    raw = args.input.read_bytes()
    digest = hashlib.sha256(raw).hexdigest()
    if len(raw) != SOURCE_BYTES or digest != SOURCE_SHA256:
        raise SystemExit(f"Unexpected Ingerslev OCR: {len(raw)} bytes, {digest}")
    entries = parse(raw.decode("utf-8"))
    write_outputs(entries, args.output)
    print(f"{len(entries)} candidate entries")


if __name__ == "__main__":
    main()
