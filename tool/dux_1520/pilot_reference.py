#!/usr/bin/env python3
"""Register image-first row reviews to the Dux pilot's exact source loci."""

import argparse
from hashlib import sha256
from pathlib import Path

from pilot import canonical, read, write


def register(prepared, reviews, omissions):
    groups = {page["witnesses"]["bamberg"]["scan"]: page for page in prepared["pages"]}
    reviewed = {page["scan"]: page["rows"] for page in reviews}
    if len(reviewed) != len(reviews) or reviewed.keys() != groups.keys():
        raise ValueError("Review must cover each frozen group exactly once")
    if not omissions <= groups.keys():
        raise ValueError("Omission is outside the frozen split")
    lines, missing = [], []
    for key, group in groups.items():
        visual_rows = reviewed[key]
        if len(visual_rows) != 5:
            raise ValueError(
                f"Expected the first five complete main-text rows on {key}"
            )
        first = int(key in omissions)
        if first:
            row = visual_rows[0]
            missing.append(
                {
                    "group": group["id"],
                    "beforeSourceRef": group["lines"][0]["sourceRef"],
                    "text": canonical(row["text"]),
                    "unclear": row["unclear"],
                    "source": group["witnesses"]["munich"]["url"],
                    "reason": "Image shows a body line that the published layout classified outside MainZone.",
                }
            )
        for index, row in enumerate(visual_rows[first:]):
            target = group["lines"][index]
            lines.append(
                row
                | {
                    "id": target["id"],
                    "sourceRef": target["sourceRef"],
                    "visualLine": index + first + 1,
                }
            )
    return {
        "status": "Provisional image-only agent reference. First five body rows, not a whole-page scholarly transcription.",
        "lines": lines,
        "omissions": missing,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("prepared", "review", "output"):
        parser.add_argument(name, type=Path)
    parser.add_argument(
        "--first-line-omitted",
        type=int,
        action="append",
        default=[],
        metavar="BAMBERG_GROUP",
    )
    args = parser.parse_args()
    result = register(
        read(args.prepared), read(args.review), set(args.first_line_omitted)
    )
    result["independentReviewSha256"] = sha256(args.review.read_bytes()).hexdigest()
    write(args.output, result)


if __name__ == "__main__":
    main()
