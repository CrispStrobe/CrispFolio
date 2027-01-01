#!/usr/bin/env python3
"""Publish the Weiss reading draft, provenance, and optional alignment candidates."""
import argparse
import gzip
from hashlib import sha256
import json
from pathlib import Path
import xml.etree.ElementTree as ET

from publish_assets import REPO, index_row, sha256_file
from publish_dux_witnesses import publish

ID = "maimonides-guide-weiss"
SOURCE = "authors/moses-maimonides/works/guide-for-the-perplexed/weiss-1923-24"


def prepare(folder):
    audit = folder / "weiss.audit.json"
    parts = json.loads(audit.read_bytes())["volumes"]
    if [len(part["chapter_starts"]) for part in parts] != [76, 48, 54]:
        raise ValueError("The audit does not cover all 178 chapters")
    if any(part["empty_chapters"] for part in parts):
        raise ValueError("The audit reports empty chapters")
    pack = folder / f"{ID}.folio.gz"
    entry = index_row(pack)
    if entry["licence"] != "LicenseRef-Public-Domain":
        raise ValueError("Expected the original public-domain Weiss edition")
    tei = folder / "weiss.tei.xml"
    files = {
        f"packs/{pack.name}": pack,
        f"{SOURCE}/reading.tei.xml": tei,
        f"{SOURCE}/ocr-audit.json": audit,
    }
    text = folder / "weiss.txt.gz"
    root = ET.parse(tei)
    text_blocks = [
        "Moses Maimonides · Führer der Unschlüssigen",
        "Adolf Weiss · Leipzig 1923–24 · machine transcription draft",
        json.loads(audit.read_bytes())["credit"],
    ]
    for part in root.findall(".//{*}body/{*}div"):
        for section in part.findall("{*}div"):
            if section.get("type") == "chapter":
                heading = section.findtext("{*}head", "").strip()
                text_blocks.append(f'{part.get("n")}.{section.get("n")} {heading}')
            for para in section.findall("{*}p"):
                if passage := "".join(para.itertext()).strip():
                    text_blocks.append(passage)
    text.write_bytes(gzip.compress(("\n\n".join(text_blocks) + "\n").encode(), mtime=0))
    files[f"{SOURCE}/reading.txt.gz"] = text
    candidates = folder / "alignments-structural.json"
    if candidates.exists():
        candidate_bytes = candidates.read_bytes()
        if json.loads(candidate_bytes)["status"] != "candidates-only":
            raise ValueError("Unexpected status of the alignment candidates")
        candidate_name = f"chapter-alignment-candidates-{sha256(candidate_bytes).hexdigest()[:16]}.json"
        snapshot = folder / candidate_name
        snapshot.write_bytes(candidate_bytes)
        files[f"{SOURCE}/{candidate_name}"] = snapshot
    return files, entry


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    parser.add_argument("--upload", action="store_true")
    args = parser.parse_args()
    files, entry = prepare(args.folder)
    print(
        f"{len(files)} text and metadata files, {sum(f.stat().st_size for f in files.values()):,} bytes"
    )
    if args.upload:
        revision = publish(
            files, [entry], "Add the German Weiss Guide for the Perplexed e-text"
        )
        pins = {
            "dataset": REPO,
            "revision": revision,
            "entry": entry,
            "files": {name: sha256_file(path) for name, path in files.items()},
        }
        (args.folder / "weiss.published.json").write_text(
            json.dumps(pins, indent=2) + "\n"
        )
        print(revision)


if __name__ == "__main__":
    main()
