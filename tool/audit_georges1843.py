"""Measure candidate recovery at the selected scan anchors before correction."""

import argparse
from collections import Counter
import json
from pathlib import Path
from georges1843 import DATA, VOLUMES, fold, reviews


def audit(rows, expected):
    counts = Counter()
    for row in rows:
        counts["articles"] += 1
        counts["senses"] += len(row["senses"])
        counts["citations"] += sum(len(s["citations"]) for s in row["senses"])
        known = expected.get(row["id"])
        if any(s["reviewed"] for s in row["senses"]):
            raise ValueError("Audit requires --ocr-only output")
        if not known:
            continue
        counts["start_line"] += 1
        counts["end_line_given_start"] += int(row["lines"][-1][1] == known["end"])
        counts["lemma_given_start"] += int(fold(row["lemma"]) == fold(known["lemma"]))
        counts["grammar_class_given_start"] += int(row["pos"] == known["pos"])
        candidates = {fold(q) for s in row["senses"] for q in s["citations"]}
        for _, definition, examples in known["senses"]:
            counts["example_recovered"] += sum(fold(q) in candidates for q in examples)
            counts["definition_recovered"] += any(
                fold(definition) in fold(s["definition"]) for s in row["senses"]
            )
    counts["expected_articles"] = len(expected)
    counts["expected_senses"] = sum(len(a["senses"]) for a in expected.values())
    counts["expected_examples"] = sum(
        len(q) for a in expected.values() for _, _, q in a["senses"]
    )
    return counts


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("ocr", type=Path)
    args = parser.parse_args()
    expected = {
        f"georges-1843.{v}.{key}": item
        for v in VOLUMES
        for key, item in reviews(DATA / "georges1843_reviews.json", v).items()
    }
    with args.ocr.open() as f:
        print(json.dumps(audit(map(json.loads, f), expected), indent=2))


if __name__ == "__main__":
    main()
