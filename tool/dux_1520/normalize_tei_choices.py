#!/usr/bin/env python3
"""Check the layered TEI against its change ledger and label spelling choices."""

import argparse
from collections import defaultdict
import json
from pathlib import Path
import unicodedata
from xml.etree import ElementTree as ET

TEI = "http://www.tei-c.org/ns/1.0"
NS = {"t": TEI}
TYPOGRAPHY = str.maketrans(
    {
        "ſ": "s",
        "æ": "ae",
        "œ": "oe",
        "Æ": "Ae",
        "Œ": "Oe",
        "ę": "ae",
        "Ę": "Ae",
        "ﬀ": "ff",
        "ﬁ": "fi",
        "ﬂ": "fl",
        "ﬃ": "ffi",
        "ﬄ": "ffl",
        "ﬅ": "st",
        "ﬆ": "st",
        "v": "u",
        "V": "U",
    }
)


def spelling_key(value):
    return unicodedata.normalize("NFC", value).translate(TYPOGRAPHY)


def tag_choices(tei, ledger):
    expected = defaultdict(list)
    for row in ledger:
        expected[row["ref"]].append(row)
    reviewed = 0
    for passage in tei.findall("./t:text/t:body/t:ab", NS):
        reference = passage.get("n")
        changes = expected.pop(reference, ())
        choices = passage.findall("t:choice", NS)
        if len(choices) != len(changes):
            raise ValueError(f"Different change count at {reference}")
        for choice, change in zip(choices, changes, strict=True):
            original, normalized = choice
            if (original.text, normalized.text) != (
                change["diplomatic"],
                change["normalized"],
            ):
                raise ValueError(
                    f"TEI text differs from the change ledger at {reference}"
                )
            if spelling_key(original.text) == spelling_key(normalized.text):
                original.tag = f"{{{TEI}}}orig"
                normalized.tag = f"{{{TEI}}}reg"
            reviewed += 1
    if expected:
        raise ValueError("TEI is missing references from the change ledger")
    return reviewed


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for argument in ("tei", "changes", "output"):
        parser.add_argument(argument, type=Path)
    args = parser.parse_args()
    with args.changes.open(encoding="utf-8") as source:
        tei = ET.parse(args.tei)
        count = tag_choices(tei, map(json.loads, source))
    ET.register_namespace("", TEI)
    tei.write(args.output, encoding="utf-8", xml_declaration=True)
    print(f"Verified {count} TEI choices against the ledger")


if __name__ == "__main__":
    main()
