"""Convert the public-domain Project Gutenberg Döderlein Latin synonymes text
(eBook #33197) to a TEI dictionary.

Entries are blank-line separated articles; each heading synonym gets an entry
pointing at the same article, including redirects. Greek and emphasis are
converted to plain text; the source text is pinned by SHA-256.

Usage: python3 tool/doederlein.py 33197-0.txt output.xml
"""

from __future__ import annotations

import argparse
import hashlib
import re
from pathlib import Path
from xml.sax.saxutils import escape

SOURCE_SHA256 = "213e18ea524e5f79eedb39da338c4d2bcef43d9de57b566786709bb18f9b0054"
HEADER = (
    "Ludwig von Doederlein, Döderlein’s Hand-book of Latin Synonymes, translated by "
    "Henry Hamilton Arnold, with an introduction by Samuel H. Taylor (Andover: "
    "Warren F. Draper, 1875). Project Gutenberg eBook #33197; public domain in the USA. "
    "Converted to CrispFolio entries from the Project Gutenberg text; Greek and "
    "emphasis markup made plain."
)
HEAD_RE = re.compile(r"^(?:\[\[)?([A-ZÆŒÄÖÜ][A-ZÆŒÄÖÜ\-]+(?:\s*;\s*[A-ZÆŒÄÖÜ][A-ZÆŒÄÖÜ\-]+)*)")


def plain(value: str) -> str:
    value = value.replace("\u00a0", " ")
    value = re.sub(r"\+([^+\n]+)\+", r"\1", value)
    value = re.sub(r"_([^_\n]+)_", r"\1", value)
    value = re.sub(r"\s+", " ", value)
    return value.strip()


def parse(text: str) -> list[dict]:
    lines = text.splitlines()
    start = next(i for i, line in enumerate(lines) if line.strip() == "HANDBOOK")
    end = next(i for i, line in enumerate(lines) if line.strip() == "INDEX OF GREEK WORDS.")
    body = "\n".join(lines[start:end])
    blocks = [b.strip() for b in re.split(r"\n\s*\n", body) if b.strip()]
    entries = []
    for block in blocks:
        value = plain(block)
        if not value or value in {"HANDBOOK", "OF", "LATIN SYNONYMES."}:
            continue
        if re.fullmatch(r"[A-Z]\.", value):
            continue
        match = HEAD_RE.match(value)
        if not match:
            continue
        words = [w.strip() for w in match.group(1).split(";") if w.strip()]
        if not words:
            continue
        for word in words:
            entries.append({"headword": word, "body": value})
    return entries


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("input", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    raw = args.input.read_bytes()
    digest = hashlib.sha256(raw).hexdigest()
    if digest != SOURCE_SHA256:
        raise SystemExit(f"Unexpected Döderlein text SHA-256: {digest}")
    entries = parse(raw.decode("utf-8"))
    with args.output.open("w", encoding="utf-8") as out:
        out.write('<?xml version="1.0" encoding="UTF-8"?>\n')
        out.write('<TEI xmlns="http://www.tei-c.org/ns/1.0">\n')
        out.write("<teiHeader><fileDesc><titleStmt>")
        out.write("<title>Döderlein’s Hand-book of Latin Synonymes</title>")
        out.write("</titleStmt><sourceDesc><p>")
        out.write(escape(HEADER))
        out.write("</p></sourceDesc></fileDesc></teiHeader>\n<text><body>\n")
        for n, entry in enumerate(entries, 1):
            out.write(
                f'<entry xml:id="dod-{n:05d}" n="dod-{n:05d}">'
                f'<form><orth xml:lang="la">{escape(entry["headword"])}</orth></form>'
                f'<sense><def>{escape(entry["body"])}</def></sense>'
                f'</entry>\n'
            )
        out.write("</body></text></TEI>\n")
    print(f"{len(entries)} entries")


if __name__ == "__main__":
    main()
