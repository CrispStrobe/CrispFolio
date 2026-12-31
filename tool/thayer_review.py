#!/usr/bin/env python3
"""Measure the Thayer OCR extraction against the 1889 Internet Archive text.

This is a diagnostic sample, not a claim of critical accuracy. Run with the
mirrored raw JSONL and an Internet Archive djvu.txt copy:

    python3 tool/thayer_review.py thayer_lexicon.jsonl --scan scan.txt > tool/thayer_review.json
"""
from __future__ import annotations

import argparse
from collections import OrderedDict
import json
from pathlib import Path
import re
import unicodedata


def fold(text: str) -> str:
    text = unicodedata.normalize("NFKD", text)
    text = "".join(c for c in text if not unicodedata.combining(c))
    return re.sub(r"[^a-z0-9]+", " ", text.lower()).strip()


def group_text(rows: list[dict]) -> str:
    out = []
    for row in rows:
        paragraphs = [p for p in (row.get("paragraphs") or []) if fold(p)]
        if paragraphs:
            out.extend(paragraphs)
        elif fold(row.get("text") or ""):
            out.append(row["text"])
        elif row.get("grammar"):
            out.append(row["grammar"])
    return " ".join(out)


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("raw", type=Path)
    ap.add_argument("--scan", type=Path)
    args = ap.parse_args()
    rows = [json.loads(line) for line in args.raw.read_text(encoding="utf-8").splitlines() if line.strip()]
    groups: OrderedDict[tuple[str, str], list[dict]] = OrderedDict()
    for row in rows:
        groups.setdefault((row["id"], row["lemma"]), []).append(row)
    scan = fold(args.scan.read_text(encoding="utf-8", errors="ignore")) if args.scan else ""
    fixed = {"G792", "G3056", "G26", "G5599", "G71", "G2412", "T0001", "G1803", "G5450"}
    keys = list(groups)
    sample = []
    seen = set()
    for key in keys:
        if key[0] in fixed and key not in seen:
            sample.append(key)
            seen.add(key)
    for i in range(25):
        if len(sample) >= 25:
            break
        key = keys[(i * len(keys)) // 25]
        if key not in seen:
            sample.append(key)
            seen.add(key)
    details = []
    matched = 0
    for key in sample:
        text = fold(group_text(groups[key]))
        words = text.split()
        found = None
        if scan:
            for start in range(max(0, len(words) - 3)):
                shingle = " ".join(words[start : start + 4])
                if shingle in scan:
                    found = shingle
                    break
        if found:
            matched += 1
        details.append(
            {
                "id": key[0],
                "lemma": key[1],
                "print_pages": sorted({p for row in groups[key] for p in row["source"]["print_pages"]}),
                "matched_4gram": bool(found),
                "match": found,
            }
        )
    empty_text_rows = [
        row["id"]
        for row in rows
        if len((row.get("text") or "").strip()) < 2
        and len(group_text(groups[(row["id"], row["lemma"])]).strip()) > 2
    ]
    result = {
        "checked": "2026-12-31",
        "source": "nigelmsipa/thayers-greek-lexicon-dataset data/thayer_lexicon.jsonl (CC0 digitization; 1889 print public domain)",
        "scan": "Internet Archive greekenglishlexi00grimuoft (1889)",
        "raw_rows": len(rows),
        "unique_ids": len({r["id"] for r in rows}),
        "unique_id_lemma_groups": len(groups),
        "ids_with_multiple_rows": sum(1 for v in groups.values() if len(v) > 1),
        "collapsed_continuation_or_duplicate_rows": len(rows) - len(groups),
        "empty_text_rows_recovered_from_grammar": sorted(set(empty_text_rows)),
        "sample_size": len(details),
        "sample_with_matching_4gram": matched if scan else None,
        "sample_match_ratio": round(matched / len(details), 3) if scan else None,
        "note": "Presence of at least one normalized 4-word shingle in the Internet Archive OCR is a diagnostic recovery check, not proof of correct sense boundaries or a precision measurement. All entries remain needs_review; continuation rows are merged by id and lemma and differing lemmas remain separate.",
        "sample": details,
    }
    json.dump(result, __import__("sys").stdout, ensure_ascii=False, indent=2)
    print()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
