#!/usr/bin/env python3
"""Measure potential source-reference correspondence, never semantic alignment."""
import argparse
import hashlib
import itertools
import json
from pathlib import Path
import re
from collections import defaultdict


def references(node, path=()):
    if isinstance(node, str):
        if re.sub(r"<[^>]*>", "", node).strip():
            yield path
    elif isinstance(node, list):
        for i, sub in enumerate(node, 1):
            yield from references(sub, path + (i,))
    elif isinstance(node, dict):
        for name, sub in node.items():
            yield from references(sub, path + (name,))
    else:
        raise ValueError("invalid text node")


def compare(a, b):
    ar, br = set(references(a["text"])), set(references(b["text"]))
    matched = ar & br
    same_schema = a.get("sectionNames") == b.get("sectionNames") and bool(a.get("sectionNames"))
    return dict(left_segments=len(ar), right_segments=len(br), common_reference_paths=len(matched),
                left_only=len(ar - br), right_only=len(br - ar),
                same_section_names=same_schema,
                structurally_identical=bool(ar) and same_schema and ar == br,
                review_status="unreviewed-structural-candidates" if same_schema else "schema-review-required")


def audit(rows, payload_root):
    groups = defaultdict(list)
    for r in rows:
        path = payload_root / r["path"]
        data = path.read_bytes()
        if hashlib.sha256(data).hexdigest() != r["sha256"]:
            raise ValueError("payload digest drift: " + r["path"])
        groups[r["title"]].append((r, json.loads(data)))
    pairs=[]
    for title, group in groups.items():
        for (a, ja), (b, jb) in itertools.combinations(group, 2):
            if a["language"] == b["language"]:
                continue
            # Not evidence that recensions or partial volumes actually correspond.
            pairs.append(dict(title=title, left=a["id"], right=b["id"],
                              left_language=a["language"], right_language=b["language"],
                              **compare(ja,jb)))
    return {"scope": "exact structural reference candidates; no reviewed semantic correspondence, no copied TorahCloud alignments",
            "pairs": pairs}


if __name__ == "__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("registry",type=Path)
    p.add_argument("payload_root",type=Path)
    p.add_argument("--output",type=Path)
    args=p.parse_args()
    result=audit(json.loads(args.registry.read_text())["works"],args.payload_root)
    text=json.dumps(result,ensure_ascii=False,indent=2)+"\n"
    if args.output:args.output.write_text(text)
    else:print(text)
