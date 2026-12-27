"""Create blind annotation sheets or compare two independently completed sheets."""
import argparse
from collections import Counter
import hashlib
import json
from pathlib import Path

TAGS = frozenset("ADJ ADP ADV AUX CCONJ DET INTJ NOUN NUM PART PRON PROPN PUNCT SCONJ SYM VERB X".split())


def template(panel):
    if panel["use"] != "evaluation_only" or panel["status"] != "needs_review":
        raise ValueError("expected screening output")
    rows = {}
    for genre, section in panel["panels"].items():
        for row in section:
            key = row["id"]
            identity = f"{row['source']}#{row['ref']}:{row['segment']} {row['text']}"
            if key in rows or hashlib.sha256(identity.encode()).hexdigest() != key:
                raise ValueError("duplicate or changed passage")
            rows[key] = dict(genre=genre, text=row["text"], tokens=[])
    if not rows:
        raise ValueError("no passages")
    return rows


def labels(text, tokens):
    spans = {}
    i = 0
    for word, tag in tokens:
        while i < len(text) and text[i].isspace():
            i += 1
        if not word or any(c.isspace() for c in word) or not text.startswith(word, i) or tag not in TAGS:
            raise ValueError(f"invalid token or tag at character {i}")
        spans[i, i+len(word)] = tag
        i += len(word)
    if not spans or text[i:].strip():
        raise ValueError(f"unfinished passage at character {i}")
    return spans


def compare(rows, first, second):
    if not rows.keys() == first.keys() == second.keys():
        raise ValueError("passage IDs differ")
    counts = Counter()
    review = []
    for key, row in rows.items():
        a, b = first[key], second[key]
        if a["text"] != row["text"] or b["text"] != row["text"]:
            raise ValueError(f"{key} text changed")
        left, right = (labels(row["text"], sheet["tokens"]) for sheet in (a, b))
        common = left.keys() & right.keys()
        equal = sum(left[k] == right[k] for k in common)
        counts.update(first=len(left), second=len(right), common=len(common), equal=equal)
        if left != right:
            review.append(key)
    size = counts["first"] + counts["second"]
    return dict(counts=dict(counts), span_f1=2*counts["common"]/size,
                span_pos_f1=2*counts["equal"]/size, adjudicate=review)


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("panel", type=Path)
    p.add_argument("--compare", nargs=2, type=Path)
    args = p.parse_args()
    rows = template(json.loads(args.panel.read_bytes()))
    result = compare(rows, *(json.loads(path.read_bytes()) for path in args.compare)) if args.compare else rows
    print(json.dumps(result, indent=2, ensure_ascii=False))
