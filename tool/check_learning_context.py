"""Cross-check Greek reader locations using evidence outside each line."""
import argparse
from bisect import bisect_left
from collections import Counter, defaultdict
import hashlib
import json
from pathlib import Path

from check_learning_rouse import (EDITIONS, candidates_for, compare, greek_words, repair,
                                  review_candidates, verified_rows)


def starts(rows):
    offsets = {}
    total = 0
    for ref, tokens in rows.items():
        offsets[ref] = total
        total += len(tokens)
    return offsets


class Context:
    """Nearest independent, non-overlapping unique windows on either side."""

    def __init__(self, source, target, positions):
        self.source = source
        self.left = starts(source)
        self.right = starts(target)
        self.pairs = sorted((self.left[l] + i, self.right[r] + j)
                            for (l, r), hits in positions.items() for i, j in hits)
        self.keys = [i for i, _ in self.pairs]

    def check(self, left, right, hits):
        begin = self.left[left]
        end = begin + len(self.source[left])
        # Five-word windows cannot cross lines. Exclude every hit inside the
        # line, including any pointing at other paragraphs.
        a = bisect_left(self.keys, begin) - 1
        b = bisect_left(self.keys, end)
        if a < 0 or b == len(self.keys):
            return "missing"
        i, x = self.pairs[a]
        j, y = self.pairs[b]
        if begin - (i + 5) > 32 or j - end > 32:
            return "missing"
        if y - x < 10 or abs((y - x) - (j - i)) > 2:
            return "unstable"
        if not hits:
            return "no_anchor"
        for u, v in hits:
            actual = self.right[right] + v
            if actual < x + 5 or actual + 5 > y:
                return "outside"
            delta = actual - (begin + u)
            if abs(delta - (x - i)) > 2 or abs(delta - (y - j)) > 2:
                return "shifted"
        return "supported"


def reject_overlaps(rows, ctx):
    """Compare half-open spans, keeping previously reviewed extents fixed."""
    ordered = []
    for row in rows:
        span = row.get("target_span") or row.get("proposed_span") or row.get("candidate_span")
        if not span:
            continue
        (first, begin), (last, end) = span
        start = (ctx.right[first] + begin, row.get("start_character", 0))
        stop = (ctx.right[last] + end - int("end_character" in row), row.get("end_character", 0))
        ordered.append((ctx.left[row["reader_ref"]], start, stop, row))
    ordered.sort(key=lambda t: t[0])
    for reverse in (False, True):
        limit = None
        for _, start, stop, row in reversed(ordered) if reverse else ordered:
            if limit is not None and (stop > limit if reverse else start < limit):
                if "candidate_span" in row:
                    row["context"] = "overlap"
                    row.pop("candidate_span")
            point = start if reverse else stop
            limit = point if limit is None else (min if reverse else max)(point, limit)


def assess(gltp, reader):
    gltp, reader = list(gltp), list(reader)
    baseline = []
    compare(gltp, reader, baseline, reconcile=True)
    source, target, positions, _, choices, candidates = candidates_for(
        repair(gltp, " "), repair(reader, "\t"))
    ctx = Context(source, target, positions)
    old = {row["reader_ref"]: row for row in baseline}
    eligible = {l: r for l, r, _ in candidates}
    by_line = defaultdict(list)
    for left, right in positions:
        by_line[left].append(right)
    rows, inspect = [], []
    for left, rights in by_line.items():
        anchor = eligible.get(left, rights[0])
        if left in old:
            row = old[left]
            anchor = row["gltp_ref"]
            row["group"] = ("baseline_exact" if row["location"] == "exact" else
                            "unresolved" if row["location"] == "manual" else "variant")
        else:
            group = ("additional" if left in eligible else
                     "competing" if choices[left] > 1 else "single")
            row = dict(reader_ref=left, gltp_ref=anchor, group=group)
        results = {r: ctx.check(left, r, positions[left, r]) for r in rights}
        if len(results) > 1:
            row["alternatives"] = results
        row["context"] = results.get(anchor, "no_anchor")
        rows.append(row)
        if row["group"] in ("baseline_exact", "variant"):
            continue
        if not all(status == "supported" for status in results.values()):
            if len(results) > 1:
                row["context"] = "ambiguous"
            continue
        # Competing rows may be pieces of one exact split. Require all
        # supporting windows to imply the very same full-line start.
        offsets = {ctx.right[r] + v - u for r in rights for u, v in positions[left, r]}
        if len(offsets) == 1:
            inspect.append(dict(reader_ref=left, gltp_ref=anchor))
    # Preserve a baseline pair even when every anchor has disappeared.
    for left in old.keys() - by_line.keys():
        rows.append(dict(old[left], context="no_anchor", group="unresolved"))
    rows.sort(key=lambda row: ctx.left[row["reader_ref"]])
    # Compute full-line agreement before the joint order check. Crossings
    # are checked against both exact and provisional spans below.
    review_candidates(source, target, positions, inspect)
    spans = {r["reader_ref"]: r["target_span"] for r in inspect if "target_span" in r}
    for row in rows:
        if row["reader_ref"] in spans:
            row["candidate_span"] = spans[row["reader_ref"]]
    reject_overlaps(rows, ctx)
    return rows


def navigable(row):
    return row["context"] == "supported" and ("target_span" in row or "candidate_span" in row)


def displacement_test(gltp, reader, decisions):
    """Move isolated whole lines while preserving every word and window count."""
    accepted = {row["reader_ref"] for row in decisions if navigable(row)}
    altered = list(reader)
    waiting = {}
    moved = set()
    for i, line in enumerate(reader):
        ref, sep, body = line.partition("\t")
        if i % 4 or ref not in accepted:
            continue
        length = len(greek_words(body.replace("µ", "μ")))
        if length not in waiting:
            waiting[length] = (i, ref, body)
            continue
        j, other, text = waiting.pop(length)
        if body == text:
            continue
        altered[i], altered[j] = ref + sep + text, other + sep + body
        moved.update((ref, other))
    errors = [r["reader_ref"] for r in assess(gltp, altered)
              if r["reader_ref"] in moved and navigable(r)]
    return dict(moved=len(moved), accepted_after_move=len(errors))


def summary(rows):
    groups = {}
    for group in ("baseline_exact", "variant", "unresolved", "additional", "single", "competing"):
        selected = [r for r in rows if r["group"] == group]
        exact = [r for r in selected if "candidate_span" in r]
        groups[group] = {
            "lines": len(selected),
            "context": dict(Counter(r["context"] for r in selected)),
            "new_exact": len(exact),
            "of_which_split": sum(r["candidate_span"][0][0] != r["candidate_span"][1][0]
                                  for r in exact),
        }
    payload = json.dumps(rows, sort_keys=True, separators=(",", ":")).encode()
    return dict(groups=groups, decisions_sha256=hashlib.sha256(payload).hexdigest())


def audit(root, details=False, controls=False):
    report = {}
    for name in EDITIONS:
        folder = root / name
        gltp, reader = verified_rows(name, folder, folder / "readings.tsv")
        rows = assess(gltp, reader)
        report[name] = summary(rows)
        if controls:
            report[name]["displacement_test"] = displacement_test(gltp, reader, rows)
        if details:
            report[name]["decisions"] = rows
    return report


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path, help="Local directory with one folder per edition")
    parser.add_argument("--links", action="store_true", help="Include reference-only decisions")
    parser.add_argument("--controls", action="store_true", help="Swap equal-length lines in memory")
    args = parser.parse_args()
    print(json.dumps(audit(args.root, args.links, args.controls), indent=2))
