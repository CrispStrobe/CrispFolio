#!/usr/bin/env python3
"""Apply image-reviewed first-body-line restorations to a derived Dux pilot."""

import argparse
from copy import deepcopy
from pathlib import Path

from pilot import canonical, read, write


def restore_layout(document, receipt):
    if document["splitSha256"] != receipt["splitSha256"]:
        raise ValueError("Restorations belong to a different frozen split")
    if document["sourceWitness"] != receipt["sourceWitness"]:
        raise ValueError("Restorations belong to a different source witness")
    restored = deepcopy(document)
    pages = {page["id"]: page for page in restored["pages"]}
    candidates = {
        (row["group"], row["id"]): row for row in restored["layoutCandidates"]
    }
    applied = set()
    for entry in receipt["lines"]:
        group, identifier = entry["group"], entry["sourceLine"]
        if group in applied:
            raise ValueError(
                f"More than one restoration before the first line of {group}"
            )
        applied.add(group)
        page = pages[group]
        if page["reviewImage"]["sha256"] != entry["imageSha256"]:
            raise ValueError(f"Review image changed for {group}")
        candidate = candidates[group, identifier]
        first = page["lines"][0]
        witness = page["witnesses"][document["sourceWitness"]]
        if (
            first["sourceRef"] != entry["beforeSourceRef"]
            or candidate["beforeSourceRef"] != first["sourceRef"]
        ):
            raise ValueError(f"First body line changed for {group}")
        if (
            candidate["source"] != witness["url"]
            or candidate["text"] != entry["expectedOcr"]
        ):
            raise ValueError(f"Original layout candidate changed for {group}")
        if entry["followingBoundary"] not in ("b", "s"):
            raise ValueError(f"Invalid reviewed boundary for {group}")
        text = canonical(entry["diplomatic"])
        if not text:
            raise ValueError(f"Empty restored transcription for {group}")
        reference = f"{witness['scan']}.0"
        if any(
            line["sourceRef"] == reference or line["id"] == identifier
            for line in page["lines"]
        ):
            raise ValueError(f"Restored line already exists for {group}")
        pending = [
            change
            for change in first["changes"]
            if change.get("sourceLine") == identifier
        ]
        if (
            len(pending) != 1
            or pending[0]["kind"] != "layout-omission"
            or pending[0]["status"] != "pending"
        ):
            raise ValueError(f"Expected exactly one pending omission for {group}")
        first["changes"].remove(pending[0])
        first["readingBefore"] = entry["followingBoundary"]
        page["lines"].insert(
            0,
            {
                "id": identifier,
                "sourceRef": reference,
                "bbox": candidate["bbox"],
                "diplomatic": text,
                "reading": text.replace("ſ", "s"),
                "v2Before": "b",
                "changes": [],
                "restoredFrom": {
                    "sourceLine": identifier,
                    "imageSha256": entry["imageSha256"],
                    "previousRegion": candidate["priorRegion"],
                    "originalOcr": candidate["text"],
                    "beforeSourceRef": entry["beforeSourceRef"],
                    "reason": entry["reason"],
                },
            },
        )
        candidate["status"] = "restored-in-derived-pilot"
    restored["layoutRestorations"] = receipt["lines"]
    return restored


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for field in ("panel", "receipt", "output"):
        parser.add_argument(field, type=Path)
    args = parser.parse_args()
    write(args.output, restore_layout(read(args.panel), read(args.receipt)))


if __name__ == "__main__":
    main()
