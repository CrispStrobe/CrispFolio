"""Verify the immutable Reichenau deposit against its publication receipt.

Download the six payloads into a directory (their basenames are unique)
and pass that directory. No images, credentials or uploads are needed.
"""
import argparse
import hashlib
import json
from pathlib import Path
import zipfile
from xml.etree import ElementTree as ET

from mirror_reichenau_ground_truth import page_data, XML_ID

RECEIPT = Path(__file__).with_name("reichenau_ground_truth_published.json")
EXPECTED = {"de": (205, 9671), "mul": (393, 18610), "la": (1609, 97047)}


def require(condition, message):
    if not condition:
        raise ValueError(message)


def verify(directory):
    receipt = json.loads(RECEIPT.read_text())
    for f in receipt["files"]:
        path = directory / Path(f["path"]).name
        data = path.read_bytes()
        require(len(data) == f["bytes"] and hashlib.sha256(data).hexdigest() == f["sha256"],
                f"Immutable payload mismatch: {path}")
    for lang, counts in EXPECTED.items():
        root = ET.parse(directory / f"{lang}-tei.xml").getroot()
        pages = root.findall(".//{*}div")
        with zipfile.ZipFile(directory / f"{lang}-page-xml.zip") as archive:
            manifest = json.loads(archive.read("manifest.json"))
            source_pages = manifest["pages"]
            members = ["manifest.json", *("page/" + p["member"] for p in source_pages)]
            require(manifest["image_payloads"] == 0 and
                    sorted(archive.namelist()) == sorted(members), "Unexpected archive member")
            require(len(pages) == len(source_pages) == counts[0], "Page count mismatch")
            lines_total = 0
            for source, page in zip(source_pages, pages):
                member = source["member"]
                raw = archive.read("page/" + member)
                require(len(raw) == source["bytes"] and
                        hashlib.sha256(raw).hexdigest() == source["sha256"], f"PAGE digest: {member}")
                image, lines = page_data(raw)
                require(page.get(XML_ID) == source["page_id"] ==
                        "p-" + hashlib.sha256(member.encode()).hexdigest() and
                        page.find("{*}pb").get("n") == image == source["image_filename"],
                        f"PAGE identity: {member}")
                expected = [(line["id"], line["text"],
                             "l-" + hashlib.sha256((member + "\0" + line["id"]).encode()).hexdigest())
                            for line in lines]
                actual = [(line.get("n"), line.text, line.get(XML_ID)) for line in page.findall("{*}l")]
                require(expected == actual and len(lines) == source["lines"], f"PAGE lines: {member}")
                lines_total += len(lines)
            require(lines_total == manifest["lines"] == counts[1], "Line count mismatch")
        print(lang, *counts, "exact PAGE/TEI roundtrip")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    verify(parser.parse_args().directory)
