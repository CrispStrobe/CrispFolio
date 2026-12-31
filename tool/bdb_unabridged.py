"""Convert Eliran Wong's public-domain unabridged BDB CSV to TEI.

The source is the revised tab-separated CSV from
eliranwong/unabridged-BDB-Hebrew-lexicon (commit 6e8326c6884f8ef1399c7a365d660da9bb9e2d01),
public domain document; original BDB is Brown, Driver & Briggs (1906), public domain.
HTML markup is reduced to plain Unicode text; citation placeholders remain as
plain text. This is separate from the skeletal OpenScriptures BDB.

Usage: python3 tool/bdb_unabridged.py unabridged-BDB-Hebrew-lexicon.csv output.xml
"""

from __future__ import annotations

import argparse
import csv
import hashlib
import html.parser
import re
from pathlib import Path
from xml.sax.saxutils import escape

CSV_SHA256 = "5e865974edbc704b58e6b33c2ccf96690fe1e2cda2fbc3442d2a30e8b2292ccc"
HEADER = (
    "Francis Brown, S. R. Driver and Charles A. Briggs, A Hebrew and English Lexicon "
    "of the Old Testament (Oxford: Clarendon Press, 1906), public domain. Unabridged "
    "transcription provided by Tim Morton (Bible Analyzer), revised and formatted by "
    "Eliran Wong (eliranwong/unabridged-BDB-Hebrew-lexicon, commit "
    "6e8326c6884f8ef1399c7a365d660da9bb9e2d01), public-domain document. CrispFolio "
    "stripped HTML markup to plain Unicode text; not independently collated."
)
WS = re.compile(r"[ \t\r\f\v]+")
NAV = re.compile(r'<div class="navigation">.*?</div>', re.S | re.I)
H1 = re.compile(r"<h1>.*?</h1>", re.S | re.I)
HEAD = re.compile(r"<bdbheb>(.*?)</bdbheb>", re.S | re.I)


class Plain(html.parser.HTMLParser):
    def __init__(self) -> None:
        super().__init__(convert_charrefs=True)
        self.out: list[str] = []

    def handle_starttag(self, tag, attrs):
        if tag in ("p", "br", "div", "li", "hr", "tr", "h1", "h2", "h3"):
            self.out.append("\n")

    def handle_endtag(self, tag):
        if tag in ("p", "div", "li", "tr", "h1", "h2", "h3"):
            self.out.append("\n")

    def handle_data(self, data):
        self.out.append(data)


def strip_html_fragment(value: str) -> str:
    parser = Plain()
    parser.feed(value or "")
    parser.close()
    return "".join(parser.out)


def plain(value: str) -> str:
    text = strip_html_fragment(value)
    lines = [WS.sub(" ", line).strip() for line in text.splitlines()]
    return "\n".join(line for line in lines if line)


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("input", type=Path)
    ap.add_argument("output", type=Path)
    args = ap.parse_args()
    raw = args.input.read_bytes()
    if hashlib.sha256(raw).hexdigest() != CSV_SHA256:
        raise SystemExit("Unexpected unabridged BDB CSV SHA-256")
    csv.field_size_limit(10**8)
    with args.input.open(encoding="utf-8", newline="") as f:
        rows = list(csv.DictReader(f, delimiter="\t"))
    out_entries = []
    for row in rows:
        content = row["content"] or ""
        body_html = H1.sub("", NAV.sub("", content))
        m = HEAD.search(body_html)
        head = plain(m.group(1)).strip() if m else ""
        if not head:
            head = row["BDBid"].strip()
        body = plain(body_html).strip()
        if not body:
            body = head
        out_entries.append((row["BDBid"].strip(), row.get("StrongNumber", "").strip(), head, body))
    with args.output.open("w", encoding="utf-8") as out:
        out.write('<?xml version="1.0" encoding="UTF-8"?>\n')
        out.write('<TEI xmlns="http://www.tei-c.org/ns/1.0">\n')
        out.write("<teiHeader><fileDesc><titleStmt>")
        out.write("<title>Brown-Driver-Briggs Hebrew and English Lexicon (unabridged)</title>")
        out.write("</titleStmt><sourceDesc><p>")
        out.write(escape(HEADER))
        out.write("</p></sourceDesc></fileDesc></teiHeader>\n<text><body>\n")
        for ident, strong, head, body in out_entries:
            ref = f"BDB {ident}" + (f" · Strong {strong}" if strong else "")
            out.write(
                f'<entry xml:id="{escape(ident)}" n="{escape(ident)}">'
                f'<form><orth xml:lang="he">{escape(head)}</orth></form>'
                f'<sense><def>{escape(body)}</def></sense>'
                f'<note>{escape(ref)} · public-domain unabridged BDB</note></entry>\n'
            )
        out.write("</body></text></TEI>\n")
    print(f"rows={len(rows)} entries={len(out_entries)}")


if __name__ == "__main__":
    main()
