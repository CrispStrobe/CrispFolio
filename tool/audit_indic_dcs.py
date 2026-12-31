#!/usr/bin/env python3
"""Verify Ambuda DCS parse files against reviewed Git blobs.

This is an annotation audit, not a continuous-text converter or publisher.
The raw surface, lemma and feature columns must remain distinct.
"""
import argparse
from collections import Counter
import hashlib
import json
from pathlib import Path
import re

KNOWN_FIELDS = frozenset(("c", "comp", "f", "g", "l", "n", "p", "pos"))
REGISTRY = Path(__file__).with_name("indic_dcs_review.json")


def audit(raw):
    """Return structural evidence without interpreting unknown feature values."""
    source = raw.decode("utf-8", errors="strict")
    seen = set()
    sizes = Counter()
    fields = Counter()
    unknown = Counter()
    empty_values = Counter()
    counts = Counter()
    current = None
    for line in source.splitlines():
        if not line.strip():
            continue
        if line.startswith("# id = "):
            label = line[7:]
            if not label or any(c.isspace() for c in label):
                counts["invalid_ids"] += 1
                current = None
                continue
            if label in seen:
                counts["duplicate_ids"] += 1
            seen.add(label)
            current = label
            continue
        if line.startswith("#"):
            counts["comments"] += 1
            continue
        cells = line.split("\t")
        if len(cells) != 3:
            counts["invalid_rows"] += 1
            continue
        if not all(cells):
            counts["empty_fields"] += 1
        if current is None:
            counts["orphan_rows"] += 1
        else:
            sizes[current] += 1
        counts["tokens"] += 1
        for atom in cells[2].split(","):
            key, eq, value = atom.partition("=")
            if not eq or key not in KNOWN_FIELDS:
                unknown[atom] += 1
            else:
                fields[key] += 1
                if not value:
                    empty_values[key] += 1
    counts["empty_passages"] = sum(not sizes[i] for i in seen)
    return {
        "bytes": len(raw), "sha256": hashlib.sha256(raw).hexdigest(),
        "git_blob_sha": hashlib.sha1(f"blob {len(raw)}\0".encode() + raw).hexdigest(),
        "passages": len(seen),
        **{key: counts[key] for key in ("tokens", "duplicate_ids", "invalid_ids",
              "invalid_rows", "empty_fields", "orphan_rows", "empty_passages", "comments")},
        "known_fields": dict(sorted(fields.items())),
        "unknown_feature_atoms": dict(sorted(unknown.items())),
        "empty_feature_values": dict(sorted(empty_values.items())),
    }


def verify(raw, expected):
    got = audit(raw)
    for key in ("bytes", "git_blob_sha", "passages", "tokens", "duplicate_ids",
                "invalid_rows", "empty_fields", "orphan_rows", "comments"):
        if got[key] != expected[key]:
            raise ValueError(f"{expected['file']}: {key} mismatch")
    if any(got[k] for k in ("invalid_ids", "empty_passages")):
        raise ValueError(f"{expected['file']}: malformed or empty passage")
    return got


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path, help="directory with the original DCS .txt files")
    parser.add_argument("--registry", type=Path, default=REGISTRY)
    parser.add_argument("--allow-subset", action="store_true", help="explicit local pilot mode")
    a = parser.parse_args()
    expected = json.loads(a.registry.read_text(encoding="utf-8"))["files"]
    results = []
    for record in expected:
        name = record["file"]
        if not re.fullmatch(r"[a-z0-9-]+\.txt", name):
            raise ValueError("Invalid source filename")
        path = a.directory / name
        if not path.is_file() and a.allow_subset:
            continue
        results.append({"file": name, **verify(path.read_bytes(), record)})
    if not results:
        raise ValueError("No matching source files")
    print(json.dumps({"scope": "parse annotation audit only", "files": results}, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
