#!/usr/bin/env python3
"""Build a text-only Munich body-line review from the image and pack receipts."""

import argparse
import re
from pathlib import Path
from xml.etree import ElementTree as ET

from pilot import canonical, layout_candidates, pack_anchors, read, write
from pilot_review import build_review

EDITION = "maimonides-dux-1520-munich-body-review"
SOURCE_EDITION = "maimonides-dux-1520-munich"


def lower_sha256(value):
    return isinstance(value, str) and re.fullmatch(r"[a-f0-9]{64}", value)


def prepare_pages(inventory, reviews, source, anchors):
    eligible = {
        entry["id"]: entry
        for entry in inventory["candidates"]
        if entry["status"] == "body"
    }
    pages = []
    scans = set()
    for review in sorted(reviews, key=lambda row: row["scan"]):
        scan = review["scan"]
        line_id = review["sourceLine"]
        candidate = eligible.get(line_id)
        if candidate is None or candidate["scan"] != scan or scan in scans:
            raise ValueError(f"Unknown, non-body, or repeated restoration at {scan}")
        scans.add(scan)
        if (
            review["originalOcr"] != candidate["text"]
            or review["classificationImageSha256"] != candidate["imageSha256"]
            or not lower_sha256(review["cropSha256"])
        ):
            raise ValueError(f"Review evidence changed at {scan}")
        transcription = canonical(review["text"])
        notes = review["notes"].strip()
        if (
            not transcription
            or type(review["unclear"]) is not bool
            or (review["unclear"] and not notes)
        ):
            raise ValueError(f"Incomplete transcription review at {scan}")

        raw = read(source / f"{scan:05d}.json")
        actual_candidates = {row["id"]: row for row in layout_candidates(raw)}
        actual = actual_candidates.get(line_id)
        if (
            raw["scan"] != scan
            or raw["source_url"] != candidate["source"]
            or actual is None
            or any(actual[key] != candidate[key] for key in actual)
        ):
            raise ValueError(f"Source OCR or geometry changed at {scan}")
        following = [
            row
            for row in raw["lines"]
            if anchors.get(row["id"], (None,))[0] == candidate["beforeSourceRef"]
        ]
        if (
            candidate["beforeSourceRef"] != f"{scan}.1"
            or len(following) != 1
            or f"{scan}.0"
            in {anchors[row["id"]][0] for row in raw["lines"] if row["id"] in anchors}
            or line_id in anchors
            or following[0]["region"] != "body"
            or not following[0]["prediction"].strip()
        ):
            raise ValueError(f"Original first body anchor changed at {scan}")
        after = following[0]
        diplomatic = canonical(after["prediction"])
        pages.append(
            {
                "id": f"munich-{scan:05d}",
                "witnesses": {"munich": {"scan": scan, "url": candidate["source"]}},
                "lines": [
                    {
                        "id": line_id,
                        "sourceRef": f"{scan}.0",
                        "bbox": candidate["bbox"],
                        "diplomatic": transcription,
                        "reading": transcription,
                        "restoredFrom": {
                            "sourceLine": line_id,
                            "imageSha256": candidate["imageSha256"],
                            "cropSha256": review["cropSha256"],
                            "originalOcr": candidate["text"],
                            "previousRegion": candidate["priorRegion"],
                            "beforeSourceRef": candidate["beforeSourceRef"],
                            "transcriptionReview": {
                                "method": "agent-image-transcription",
                                "unclear": review["unclear"],
                                "notes": notes,
                            },
                        },
                    },
                    {
                        "id": after["id"],
                        "sourceRef": candidate["beforeSourceRef"],
                        "bbox": after["bbox"],
                        "diplomatic": diplomatic,
                        "reading": diplomatic,
                    },
                ],
            }
        )
    return pages


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("inventory", "transcriptions", "source", "pack", "v2", "outdir"):
        parser.add_argument(name, type=Path)
    args = parser.parse_args()
    inventory = read(args.inventory)
    reviews = read(args.transcriptions)
    edition, digest, anchors, _ = pack_anchors(
        args.pack, args.v2, {row["scan"] for row in reviews}
    )
    if edition != SOURCE_EDITION or inventory["sourceEdition"] != edition:
        raise ValueError("Expected the inventoried Munich edition")
    if inventory["sourcePackSha256"] != digest:
        raise ValueError("Munich edition differs from the inventoried source pack")
    pages = prepare_pages(inventory, reviews, args.source, anchors)
    tei, ledger = build_review(
        pages,
        edition_id=EDITION,
        source_witness="munich",
        title="Dux neutrorum (1520) · Munich body-line review",
    )
    ledger["sourcePackSha256"] = digest
    args.outdir.mkdir(parents=True, exist_ok=True)
    ET.ElementTree(tei).write(
        args.outdir / f"{EDITION}.xml", encoding="utf-8", xml_declaration=True
    )
    write(args.outdir / "review.json", ledger)


if __name__ == "__main__":
    main()
