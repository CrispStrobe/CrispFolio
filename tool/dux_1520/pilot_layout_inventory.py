#!/usr/bin/env python3
"""Inventory layout omissions above packed body lines."""

import argparse
from collections import Counter
from hashlib import sha256
import json
from pathlib import Path

from pilot import layout_candidates, pack_anchors, read, write


JUDGMENTS = {"body", "running-head", "chapter-heading", "numbered-list"}


def inventory(source, review, *, consecutive=False):
    reviewed = {row["id"]: row for row in review}
    if len(reviewed) != len(review):
        raise ValueError("Duplicate image-review line IDs")
    pages = set()
    digest = sha256()
    candidates = []
    matched = set()
    for path in sorted(source.glob("*.json")):
        data = path.read_bytes()
        page = json.loads(data)
        scan = page["scan"]
        if scan in pages:
            raise ValueError(f"Duplicate source scan {scan}")
        pages.add(scan)
        digest.update(sha256(data).digest())
        for candidate in layout_candidates(page, consecutive=consecutive):
            info = {
                "scan": scan,
                "source": page["source_url"],
                **candidate,
                "status": "pending",
            }
            if decision := reviewed.get(candidate["id"]):
                if (
                    decision["scan"] != scan
                    or decision["expectedOcr"] != candidate["text"]
                ):
                    raise ValueError(f"Reviewed OCR differs for {candidate['id']}")
                if decision["status"] not in JUDGMENTS or not decision["imageSha256"]:
                    raise ValueError(f"Invalid image review for {candidate['id']}")
                matched.add(candidate["id"])
                info.update(
                    status=decision["status"], imageSha256=decision["imageSha256"]
                )
            candidates.append(info)
    if matched != reviewed.keys():
        raise ValueError("Some reviews no longer match the candidate list")
    return {
        "scansExamined": len(pages),
        "sourceSha256": digest.hexdigest(),
        "counts": dict(Counter(row["status"] for row in candidates)),
        "candidates": candidates,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--review", type=Path)
    parser.add_argument(
        "--pack", type=Path, help="Exact Munich source pack for reader anchors"
    )
    parser.add_argument(
        "--v2", type=Path, help="Boundary map verifying the pack digest"
    )
    parser.add_argument(
        "--consecutive",
        action="store_true",
        help="Follow chains above the first body line",
    )
    args = parser.parse_args()
    result = inventory(
        args.source,
        read(args.review) if args.review else [],
        consecutive=args.consecutive,
    )
    if bool(args.pack) != bool(args.v2):
        parser.error("--pack and --v2 must be supplied together")
    if args.pack:
        scans = {row["scan"] for row in result["candidates"]}
        edition, digest, anchors, _ = pack_anchors(args.pack, args.v2, scans)
        first = {}
        for ref, _ in anchors.values():
            scan, position = map(int, ref.split("."))
            first[scan] = min(position, first.get(scan, position))
        for candidate in result["candidates"]:
            scan = candidate["scan"]
            if scan in first:
                candidate["beforeSourceRef"] = f"{scan}.{first[scan]}"
        result.update(sourceEdition=edition, sourcePackSha256=digest)
    write(args.output, result)
    print(result["scansExamined"], result["counts"])


if __name__ == "__main__":
    main()
