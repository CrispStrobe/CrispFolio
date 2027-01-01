"""Convert RBT Hebrew Lexicons release tables to TEI dictionaries.

Adds Fürst 1867 (full English articles, CC BY 4.0 transcription) and
Gesenius–Tregelles 1857 (short extracts, marked needs_review). Source tables
are pinned by SHA-256; the RBT release zip is already mirrored with
Gesenius–Buhl.

Usage: python3 tool/rbt_hebrew_extra.py DIR OUTDIR
DIR must contain fuerst.jsonl.gz and gesenius_tregelles.jsonl.gz.
"""

from __future__ import annotations

import argparse
import gzip
import hashlib
import json
import re
from pathlib import Path
from xml.sax.saxutils import escape

PINS = {
    "fuerst.jsonl.gz": "d06429c89548fbb46a9436e6490a4d34e244d0fbde80103de5895e37aefe7355",
    "gesenius_tregelles.jsonl.gz": "342edf9740dd6a1b0df86bc2096c574f9575740d42e9aac91f16c2621203d5b8",
}
CTRL = re.compile(r"[\x00-\x08\x0b\x0c\x0e-\x1f]")


def clean(value: str) -> str:
    value = re.sub(r"_([^_\n]+)_", r"\1", value or "")
    return CTRL.sub("", value).strip()


def read_rows(path: Path) -> list[dict]:
    data = path.read_bytes()
    digest = hashlib.sha256(data).hexdigest()
    if digest != PINS[path.name]:
        raise SystemExit(f"Unexpected RBT table {path.name}: {digest}")
    with gzip.open(path, "rt", encoding="utf-8") as stream:
        return [json.loads(line) for line in stream]


def write_header(out, title: str, header: str) -> None:
    out.write('<?xml version="1.0" encoding="UTF-8"?>\n')
    out.write('<TEI xmlns="http://www.tei-c.org/ns/1.0">\n')
    out.write("<teiHeader><fileDesc><titleStmt>")
    out.write(f"<title>{escape(title)}</title></titleStmt>")
    out.write("<sourceDesc><p>")
    out.write(escape(header))
    out.write("</p></sourceDesc></fileDesc></teiHeader>\n<text><body>\n")


def write_entry(out, ident: str, head: str, lang: str, body: str, note: str) -> None:
    out.write(
        f'<entry xml:id="{escape(ident)}" n="{escape(ident)}">'
        f'<form><orth xml:lang="{lang}">{escape(head)}</orth></form>'
        f'<sense><def>{escape(body)}</def></sense>'
        f'<note>{escape(note)}</note></entry>\n'
    )


def convert_fuerst(rows: list[dict], path: Path) -> None:
    header = (
        "Julius Fürst, A Hebrew & Chaldee Lexicon to the Old Testament, translated by "
        "Samuel Davidson (1867). RBT Project digitization, CC BY 4.0, "
        "https://www.realbible.tech. Printed work public domain. Full entries, "
        "including cross-references; page scans named per entry."
    )
    with path.open("w", encoding="utf-8") as out:
        write_header(out, "Fürst Hebrew and Chaldee Lexicon (1867)", header)
        for r in rows:
            lang = "arc" if r.get("language") == "arc" else "he"
            body = clean(r.get("text", ""))
            note = (
                f"p. {r.get('pages','')} · scan {r.get('source_page','')} · "
                f"Strong {r.get('strongs','')} · RBT id {r.get('id','')}"
                + (" · cross-reference" if r.get("is_cross_reference") else "")
            )
            write_entry(out, f"fuerst-{r['id']}", r["headword"].strip(), lang, body, note)
        out.write("</body></text></TEI>\n")


def convert_tregelles(rows: list[dict], path: Path) -> None:
    header = (
        "Wilhelm Gesenius, Hebrew and Chaldee Lexicon to the Old Testament Scriptures, "
        "translated by S. P. Tregelles (1857). RBT short extracts (unchecked), CC BY 4.0, "
        "https://www.realbible.tech. Printed work public domain; these are condensed extracts, "
        "not full articles; consult page scans."
    )
    with path.open("w", encoding="utf-8") as out:
        write_header(out, "Gesenius–Tregelles Hebrew and Chaldee Lexicon (1857, extracts)", header)
        for r in rows:
            body = clean(r.get("definition", ""))
            note = (
                f"{r.get('part_of_speech','')} · translit {r.get('transliteration','')} · "
                f"root {r.get('root') or ''} · Strong {r.get('strongs_numbers') or ''} · "
                f"scan {r.get('source_page','')} · {r.get('status','unchecked')}"
            )
            write_entry(
                out, f"gesenius-tregelles-{r['id']}", r["hebrew_word"].strip(), "he", body, note
            )
        out.write("</body></text></TEI>\n")


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("dir", type=Path)
    ap.add_argument("outdir", type=Path)
    args = ap.parse_args()
    args.outdir.mkdir(parents=True, exist_ok=True)
    fuerst = read_rows(args.dir / "fuerst.jsonl.gz")
    treg = read_rows(args.dir / "gesenius_tregelles.jsonl.gz")
    convert_fuerst(fuerst, args.outdir / "fuerst-1867.xml")
    convert_tregelles(treg, args.outdir / "gesenius-tregelles-1857.xml")
    print(f"fuerst: {len(fuerst)} entries; gesenius-tregelles: {len(treg)} entries")


if __name__ == "__main__":
    main()
