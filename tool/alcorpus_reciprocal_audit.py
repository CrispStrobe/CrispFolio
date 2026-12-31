"""Audit reciprocal paragraph candidates from ALCorpus editorial coordinates.

A conservative subset of existing candidates, never a new correspondence or
gold. Paragraph numbering alone is not shared-bibliography evidence.
"""
import argparse
from collections import defaultdict, Counter
import json
from pathlib import Path

from alcorpus_batch import edges, extract, match
from alcorpus_find import verified_tei
from alcorpus_index import REGISTRY, rows, LICENSE, REVISION


def reciprocal(anchors):
    """Reject endpoints with competing targets and all crossing pairs.

    Use *all* unique candidates to detect conflicts, including weak labels,
    but require at least one shared-bibliography coordinate to propose a pair.
    Ambiguous occurrences veto their touched endpoints without pairing them.
    """
    pairs = defaultdict(set)
    left, right = defaultdict(set), defaultdict(set)
    blocked_left, blocked_right = set(), set()
    for a in anchors:
        if a["status"] == "ambiguous-or-unanchored":
            blocked_left.update(x["paragraph"] for x in a["source"]
                                if x["paragraph"] is not None)
            blocked_right.update(x["paragraph"] for x in a["target"]
                                 if x["paragraph"] is not None)
        if a["status"] != "unique-candidate":
            continue
        x, y = (a[k][0]["paragraph"] for k in ("source", "target"))
        pairs[x, y].add(a["method"])
        left[x].add(y)
        right[y].add(x)
    # Strictly increasing one-to-one pairs. All other unique candidates,
    # even if they are themselves ambiguous, can contradict their ordering.
    ordered = sorted(pairs)
    prefix = {}
    high = 0
    for x in sorted(left):
        prefix[x] = high
        high = max(high, max(left[x]))
    suffix = {}
    low = float("inf")
    for x in sorted(left, reverse=True):
        suffix[x] = low
        low = min(low, min(left[x]))
    counts = Counter()
    retained = []
    for x, y in ordered:
        if x in blocked_left or y in blocked_right:
            reason = "ambiguous-occurrence"
        elif len(left[x]) != 1 or len(right[y]) != 1:
            reason = "competing-paragraph"
        elif y <= prefix[x] or y >= suffix[x]:
            reason = "crossing"
        elif "shared-bibliography-coordinate" not in pairs[x, y]:
            reason = "label-only"
        else:
            reason = "reciprocal-coordinate-candidate"
            retained.append({"source": x, "target": y,
                             "methods": sorted(pairs[x, y])})
        counts[reason] += 1
    return {"unique_paragraph_pairs": len(pairs), "counts": dict(counts),
            "candidates": retained, "status": "research-only-not-gold"}


def lookup(result, side, paragraph):
    """Exact reciprocal lookup; never interpolate or offer multiple guesses."""
    if side not in ("source", "target") or type(paragraph) is not int or paragraph < 1:
        raise ValueError("expected side and positive paragraph ordinal")
    hits = [r for r in result["candidates"] if r[side] == paragraph]
    if len(hits) > 1:
        raise ValueError("nonreciprocal receipt")
    return hits[0] if hits else None


def audit(snapshot, registry):
    list(rows(registry))
    cache = {}
    pairs = []
    for w, v, scope, method in edges(registry):
        for edition in (w, v):
            if edition["id"] not in cache:
                cache[edition["id"]] = extract(verified_tei(snapshot, edition))
        a, b = cache[w["id"]], cache[v["id"]]
        lp, rp = a["positions"], b["positions"]
        common = {k[1] for k in lp} & {k[1] for k in rp}
        anchors = match({k: r for k, r in lp.items() if k[1] in common},
                        {k: r for k, r in rp.items() if k[1] in common},
                        "shared-bibliography-coordinate")
        anchors += match(a["labels"], b["labels"], "unique-editorial-label-review")
        summary = reciprocal(anchors)
        # Existing reviewed 96 paragraph labels are an integration check,
        # not independent hidden gold. Never count them as qualified precision.
        if (w["id"], v["id"]) == ("alcorpus-aver-mcint.ar", "alcorpus-aver-mcint.la"):
            gold = {(r["source"][0]["paragraph"], r["target"][0]["paragraph"])
                    for r in anchors if r["status"] == "unique-candidate"
                    and r["key"][0] == "p-label"
                    and r["key"][1] in set(map(str, range(1, 97)))}
            if len(gold) != 96:
                raise ValueError("reviewed paragraph coverage changed")
            proposed = {(r["source"], r["target"]) for r in summary["candidates"]}
            summary["reviewed_label_check"] = {
                "reference": len(gold), "recovered": len(gold & proposed),
                "other_unreviewed": len(proposed - gold)}
        for side in ("source", "target"):
            positions = [r[side] for r in summary["candidates"]]
            if positions != sorted(set(positions)):
                raise ValueError("nonreciprocal candidate set")
        # Keep aggregate counts only in the repository; detailed derived
        # coordinates are optional Tier B output if explicitly requested.
        pairs.append({"source": w["id"], "target": v["id"],
                      "source_sha256": w["sha256"], "target_sha256": v["sha256"],
                      "scope": scope, "work_evidence": method, **summary})
    counts = Counter()
    for p in pairs:
        counts.update(p["counts"])
    return {"schema": 1, "source_revision": REVISION, "licence": LICENSE,
            "tier": "B", "credit": "Arabic and Latin Corpus v0.4.0, Dag Nikolaus Hasse et al.; https://doi.org/10.5281/zenodo.21065898",
            "reader_promotion": False, "pairs": pairs, "summary": {
                "pairs": len(pairs), "witnesses": len(cache),
                "counts": dict(counts), "pairs_with_candidates": sum(bool(p["candidates"]) for p in pairs)}}


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("snapshot", type=Path)
    p.add_argument("--with-coordinates", action="store_true")
    args = p.parse_args()
    receipt = audit(args.snapshot, json.loads(REGISTRY.read_bytes()))
    if not args.with_coordinates:
        for pair in receipt["pairs"]:
            del pair["candidates"]
    print(json.dumps(receipt, ensure_ascii=False, sort_keys=True, indent=2))


if __name__ == "__main__":
    main()
