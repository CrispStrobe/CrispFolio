"""Apply the print-collated corrections to the audited Jastrow TEI XML.

Input is the unchanged 2026-12-31 Sefaria conversion with SHA-256
055800054db19571724b0ab17f2069bb1be919237374f95ddf82d1b5fb98bf2b.
The six entries checked against the London 1903 scans are recorded in
collation.json; two receive their printed definitions, two are verified
equivalences, and two are confirmed as bare printed headings.
"""

import argparse
import hashlib
import json
from pathlib import Path
import re
from xml.etree import ElementTree as ET
from xml.sax.saxutils import escape

SOURCE_SHA256 = "055800054db19571724b0ab17f2069bb1be919237374f95ddf82d1b5fb98bf2b"
HERE = Path(__file__).resolve().parent
AUDITED = {"A01175", "A01345", "H00049", "P01112", "Q00078", "U00622"}


def _entry(xml, rid, change):
    pattern = re.compile(
        rf'<entry xml:id="jastrow-{re.escape(rid)}"[^>]*>.*?</entry>', re.S
    )
    found = pattern.search(xml)
    if not found:
        raise ValueError(f"Missing entry {rid}")
    old = found.group(0)
    new = change(old)
    if new == old:
        raise ValueError(f"No change applied to {rid}")
    return xml[: found.start()] + new + xml[found.end() :]


def apply_collation(xml: str, record: dict, expected_entries: int | None = None) -> str:
    by_id = {e["rid"]: e for e in record["entries"]}
    if set(by_id) != AUDITED:
        raise ValueError("Expected the six audited entries")

    for rid, xr in (("A01175", "= אֶדְרְעָא"), ("A01345", "= הִמְנוֹן")):
        found = re.search(rf'<entry xml:id="jastrow-{rid}"[^>]*>(.*?)</entry>', xml, re.S)
        if not found or f"<xr>{xr}</xr>" not in found.group(1):
            raise ValueError(f"Equivalence changed in {rid}")

    gap = (
        '<note type="source-gap">[…]'
        '<gap reason="absent" unit="definition" /></note>'
    )

    def recovered(rid):
        entry = by_id[rid]
        definition = escape(entry["definition"])
        note = escape(entry["collation_note"])
        return (
            f"<sense><def>{definition}</def></sense>"
            f'<note type="collation">{note}</note></entry>'
        )

    xml = _entry(
        xml,
        "H00049",
        lambda s: s.replace("<sense />" + gap + "</entry>", recovered("H00049"), 1),
    )
    xml = _entry(
        xml,
        "Q00078",
        lambda s: s.replace(gap + "</entry>", recovered("Q00078"), 1),
    )
    for rid in ("P01112", "U00622"):
        note = escape(by_id[rid]["collation_note"])
        xml = _entry(
            xml,
            rid,
            lambda s, n=note: s.replace(
                gap + "</entry>",
                gap + f'<note type="collation">{n}</note></entry>',
                1,
            ),
        )

    root = ET.fromstring(xml)
    entries = [e for e in root.iter() if e.tag.endswith("entry")]
    if expected_entries is not None and len(entries) != expected_entries:
        raise ValueError(f"Expected {expected_entries} entries, got {len(entries)}")
    ids = {e.get("{http://www.w3.org/XML/1998/namespace}id") for e in entries}
    if not {f"jastrow-{rid}" for rid in AUDITED} <= ids:
        raise ValueError("An audited entry disappeared")
    return xml


def collate(source: Path, output: Path, notes: Path = HERE / "collation.json") -> dict:
    raw = source.read_bytes()
    if hashlib.sha256(raw).hexdigest() != SOURCE_SHA256:
        raise ValueError("Unexpected source XML digest")
    record = json.loads(notes.read_text(encoding="utf-8"))
    if record["source_xml_sha256"] != SOURCE_SHA256:
        raise ValueError("Collation record names another source digest")
    xml = apply_collation(raw.decode("utf-8"), record, expected_entries=32512)
    data = xml.encode("utf-8")
    output.write_bytes(data)
    return {
        "source_sha256": SOURCE_SHA256,
        "output_sha256": hashlib.sha256(data).hexdigest(),
        "bytes": len(data),
        "entries": 32512,
        "collated_entries": sorted(AUDITED),
    }


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("source", type=Path)
    ap.add_argument("output", type=Path)
    ap.add_argument("--collation", type=Path, default=HERE / "collation.json")
    args = ap.parse_args()
    result = collate(args.source, args.output, args.collation)
    for k, v in result.items():
        print(k, v)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
