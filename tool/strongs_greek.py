"""Convert Open Scriptures Strong's Greek Dictionary XML 1.4 to TEI.

Source: James Strong, Strong's Greek Dictionary (1890), public domain; XML
e-text version 1.4 by Ulrik Petersen, openscriptures/strongs commit
0acd2f251c2d35ff8db2dece4e0593979d3ac223.

Usage: python3 tool/strongs_greek.py strongsgreek.xml output.xml
"""

from __future__ import annotations

import argparse
import hashlib
import re
import xml.etree.ElementTree as ET
from pathlib import Path
from xml.sax.saxutils import escape

SOURCE_SHA256 = 'df928f01b37632f8af9f16289ce58d10b958014cb5dbd1e1ea715a8d311a0625'
HEADER = (
    "James Strong, Strong's Greek Dictionary (Strong's Exhaustive Concordance, 1890), "
    "public domain. XML e-text version 1.4 by Ulrik Petersen, Open Scriptures "
    "(openscriptures/strongs commit 0acd2f251c2d35ff8db2dece4e0593979d3ac223). "
    "CrispFolio converted the XML to plain-text entries."
)
WS = re.compile(r'[ \t\r\f\v]+')


def run_text(node: ET.Element) -> str:
    def walk(el: ET.Element) -> list[str]:
        if el.tag == 'greek':
            return [el.get('unicode') or el.get('translit') or '']
        if el.tag == 'strongsref':
            lang = (el.get('language') or '')[:1]
            return [f'{lang}{el.get("strongs", "")}']
        if el.tag == 'see':
            lang = (el.get('language') or '')[:1]
            return [f'see {lang}{el.get("strongs", "")}']
        out = [el.text or '']
        for c in el:
            out.extend(walk(c))
            out.append(c.tail or '')
        return out
    text = ''.join(walk(node)).replace('\n', ' ')
    return WS.sub(' ', text).strip()


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument('input', type=Path)
    ap.add_argument('output', type=Path)
    args = ap.parse_args()
    raw = args.input.read_bytes()
    if hashlib.sha256(raw).hexdigest() != SOURCE_SHA256:
        raise SystemExit('Unexpected Strong Greek XML SHA-256')
    root = ET.parse(args.input).getroot()
    entries = root.findall('.//entry')
    with args.output.open('w', encoding='utf-8') as out:
        out.write('<?xml version="1.0" encoding="UTF-8"?>\n')
        out.write('<TEI xmlns="http://www.tei-c.org/ns/1.0">\n')
        out.write('<teiHeader><fileDesc><titleStmt>')
        out.write("<title>Strong’s Greek Dictionary</title>")
        out.write('</titleStmt><sourceDesc><p>')
        out.write(escape(HEADER))
        out.write('</p></sourceDesc></fileDesc></teiHeader>\n<text><body>\n')
        for e in entries:
            number = (e.get('strongs') or '').lstrip('0') or '0'
            g = e.find('greek')
            head = (g.get('unicode') if g is not None else '') or f'G{number}'
            parts = []
            for tag, label in [('strongs_derivation', 'Derivation'), ('strongs_def', 'Definition'), ('kjv_def', 'KJV')]:
                for node in e.findall(tag):
                    txt = run_text(node)
                    if txt:
                        parts.append(f'{label}: {txt}')
            for node in e.findall('see') + e.findall('strongsref'):
                txt = run_text(node)
                if txt:
                    parts.append(txt)
            body = '\n'.join(parts) or e.text.strip()
            note = f'G{number}'
            pron = e.find('pronunciation')
            if pron is not None and pron.get('strongs'):
                note += f' · pron. {pron.get("strongs")}'
            if g is not None and g.get('translit'):
                note += f' · translit {g.get("translit")}'
            out.write(
                f'<entry xml:id="greek-{number}" n="G{number}">'
                f'<form><orth xml:lang="grc">{escape(head)}</orth></form>'
                f'<sense><def>{escape(body)}</def></sense>'
                f'<note>{escape(note)} · Strong’s Greek Dictionary, public domain</note>'
                f'</entry>\n'
            )
        out.write('</body></text></TEI>\n')
    print(f'entries={len(entries)}')


if __name__ == '__main__':
    main()
