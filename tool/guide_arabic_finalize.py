"""Assemble an Arabic-script draft in Munk order and report remaining review flags."""
from argparse import ArgumentParser
from collections import Counter
import json
from pathlib import Path
import re

from guide_arabic_batch import reasons
from guide_arabic_review import load_jsonl, write_jsonl


def read_cloud(path):
    if not path.exists():
        return []
    marker = "GUIDE_RESULT\t"
    with path.open(encoding="utf-8") as source:
        return [json.loads(line[len(marker):]) for line in source if line.startswith(marker)]


def candidate_score(row):
    # Preserve the shorter list of quality flags. Prefer an independent
    # contextual retry on ties, otherwise keep the first result.
    return len(row["flags"]), not row.get("reasoning", False)


def best_candidates(paths, sources):
    candidates = {}
    for path in paths:
        inputs = read_cloud(path) if path.suffix == ".log" else load_jsonl(path)
        for proposal in inputs:
            ref = proposal.get("id")
            text = proposal.get("arabic")
            if ref not in sources or not text:
                continue
            flags = proposal.get("flags", [])
            manuscript = sources[ref]["munk"]
            flags = list(dict.fromkeys([*flags, *reasons(ref, manuscript, text, None)]))
            proposal = {**proposal, "flags": flags}
            if ref not in candidates or candidate_score(proposal) < candidate_score(candidates[ref]):
                candidates[ref] = proposal
    return candidates


def assemble(sources, candidates, reviewed):
    for ref, source in sources.items():
        if ref in reviewed:
            yield {
                "id": ref, "arabic": reviewed[ref],
                "status": "machine-draft", "model": "independent Munk review",
                "flags": [],
            }
        elif source["munk"].strip() in source["preserve"]:
            yield {
                "id": ref, "arabic": source["munk"].strip(),
                "status": "machine-draft", "model": "verbatim Munk Hebrew quotation",
                "flags": [],
            }
        elif ref in candidates:
            yield candidates[ref]


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("review_records", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("receipt", type=Path)
    parser.add_argument("proposals", type=Path, nargs="+")
    parser.add_argument("--reviewed", type=Path, help="Local spot-check record with reference paragraphs")
    parser.add_argument("--plain-text", type=Path)
    parser.add_argument("--require-complete", action="store_true")
    args = parser.parse_args()
    sources = {row["id"]: row for row in load_jsonl(args.review_records)}
    reviewed = {}
    if args.reviewed:
        checks = json.loads(args.reviewed.read_text(encoding="utf-8"))
        reviewed = {row["id"]: row["reference"] for row in checks["paragraphs"]}
    candidates = best_candidates(args.proposals, sources)
    rows = list(assemble(sources, candidates, reviewed))
    present = {row["id"] for row in rows}
    missing = [ref for ref in sources if ref not in present]
    flags = Counter()
    flagged = []
    for row in rows:
        result = row["arabic"]
        row_flags = [*row["flags"]]
        for quot in sources[row["id"]]["preserve"]:
            if quot not in result and "known-quotation-changed" not in row_flags:
                row_flags.append("known-quotation-changed")
        if re.search(r"[A-Za-z]{4,}", result):
            row_flags.append("unexpected-latin-script")
        flags.update(row_flags)
        if row_flags:
            flagged.append({"id": row["id"], "flags": row_flags})
    summary = {
        "status": "machine-draft",
        "scope": "all numbered books, introductions, preface and letter in the pinned Munk transcription",
        "sourceParagraphs": len(sources),
        "draftParagraphs": len(rows),
        "numberedChapters": len({
            row["id"].rsplit(".", 1)[0] for row in rows
            if re.fullmatch(r"[IVX]+\.\d+\.\d+", row["id"])
        }),
        "models": dict(Counter(row["model"] for row in rows)),
        "missing": missing,
        "reviewFlags": dict(flags),
        "flaggedParagraphs": flagged,
    }
    write_jsonl(args.output, rows)
    if args.plain_text:
        with args.plain_text.open("w", encoding="utf-8") as plain:
            for index, row in enumerate(rows):
                if index:
                    print(file=plain)
                print(f"[{row['id']}]\n{row['arabic']}", file=plain)
    args.receipt.write_text(json.dumps(summary, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(json.dumps({key: value for key, value in summary.items() if key != "flaggedParagraphs"}))
    blocking = {"empty", "wrong-script", "known-quotation-changed", "truncated"}
    if args.require_complete and (missing or blocking.intersection(flags)):
        raise SystemExit("Draft has missing or incomplete segments. See receipt.")


if __name__ == "__main__":
    main()
