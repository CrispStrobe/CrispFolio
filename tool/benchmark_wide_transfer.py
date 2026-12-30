"""Development and locked Arabic–Latin transfer of wide blocks."""
import argparse
from collections import Counter
import json
from pathlib import Path
import numpy as np

from benchmark_chain_transfer import predict, RECEIPTS
from benchmark_window_chain import compare, read_inputs
from semantic_wide_blocks import predict_wide

WIDE = "0b50a229becd76c5e24bcf0d886765098275e53de20f74d810a1cd40a97b8eac"


def merge(items, start):
    group = items[start:start + 3]
    assert len(group) == 3
    return items[:start] + [(frozenset.union(*(r for r, _ in group)),
                             np.vstack([v for _, v in group]))] + items[start + 3:]


def cases(a, b):
    yield "intact", a, b
    yield "disjoint", a[:len(a)//2], b[-(len(b)//2):]
    for start in sorted({1, len(a)//2 - 1, len(a) - 4}):
        for reverse in (False, True):
            x, y = (b, a) if reverse else (a, b)
            group = merge(y, start)
            for label, small, large in (
                ("triple", x, group),
                ("missingMember", x[:start+1] + x[start+2:], group),
                ("missingParent", x, group[:start] + group[start+1:]),
                ("swap", x, group[:start-1] + [group[start], group[start-1]] + group[start+1:]),
            ):
                first, second = (large, small) if reverse else (small, large)
                yield f"{label}-{start}-{'1to3' if reverse else '3to1'}", first, second


def units(ids, vectors, refs=None):
    if refs is None:
        refs = range(len(ids))
    return [(frozenset([r]), vectors[u]) for r, u in zip(refs, ids, strict=True)]


def evaluate(items, policy):
    totals, changes, counts = {}, {}, Counter()
    for name, a, b in items:
        base = predict(a, b, policy)["votes2"]
        predictions = predict_wide(a, b, base)
        gold = {(i, j) for i, (r, _) in enumerate(a) for j, (s, _) in enumerate(b) if r & s}
        for method, edges in predictions.items():
            row = compare(gold, base, edges)
            totals.setdefault(method, Counter()).update(row)
            if edges != base:
                changes.setdefault(name, {})[method] = [row["addedCorrect"], row["newWrong"]]
        counts[name.split("-")[0]] += 1
    return dict(totals=totals, changes=changes, counts=counts)


def choose(panels):
    best, gain = "baseline", 0
    for method in ("two", "bracketed", "corroborated", "unanchored", "center"):
        rows = [panel["totals"][method] for panel in panels.values()]
        if any(r["newWrong"] or r["lostCorrect"] for r in rows):
            continue
        score = sum(r["addedCorrect"] for r in rows)
        if score > gain:
            best, gain = method, score
    return best


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("previous", type=Path)
    parser.add_argument("wide", type=Path, nargs="?")
    parser.add_argument("--confirm", action="store_true")
    args = parser.parse_args()
    if args.confirm and not args.wide:
        parser.error("--confirm requires the wide roster")
    policy = json.loads((RECEIPTS / "window-splits-qualification.json").read_bytes())["policy"]
    prior = json.loads((RECEIPTS / "chain-transfer.json").read_bytes())

    def load(directory, expected):
        m, v, audit = read_inputs(directory, directory / "vectors.jsonl")
        if audit["manifestSha256"] != expected:
            raise ValueError("Unexpected panel")
        return m, v, audit

    dev = {}
    m, v, audit = load(args.previous, prior["transfer"]["audit"]["manifestSha256"])
    for panel in m["panels"]:
        if "intact" in panel["cases"]:
            a, b = [units([u["windows"] for u in side], v) for side in panel["cases"]["intact"]]
            dev[panel["id"]] = evaluate(cases(a, b), policy)
    m, v, nat = load(args.previous / "natural", prior["natural"]["audit"]["manifestSha256"])
    left, right = m["panels"][0]["cases"]["intact"]
    a = units([u["windows"] for u in left], v, [0, 1, 2, 3, 3, 3, 4, 5, 6, 7])
    b = units([u["windows"] for u in right], v)
    dev["Plato"] = evaluate([("natural", a, b)], policy)
    result = dict(development=dev, audits=[audit, nat], selected=choose(dev))
    def test(directory, expected):
        m, v, audit = load(directory, expected)
        transfer = {}
        sides = {}
        for name, (left, right) in m["panels"].items():
            if name == "boundary":
                a = units(left, v, [0, 1, 1, 1, 2, 3, 4, 5])
                b = units(right, v)
                transfer[name] = evaluate([("natural", a, b)], policy)
            else:
                a, b = units(left, v), units(right, v)
                sides[name] = (a, b)
                transfer[name] = evaluate(cases(a, b), policy)
        controls = [(k + "-vs-" + l, a, [(frozenset(), vec) for _, vec in b])
                    for k, (a, _) in sides.items() for l, (_, b) in sides.items() if k != l]
        transfer["crossWork"] = evaluate(controls, policy)
        return transfer, audit, m["inputs"]

    if args.wide:
        transfer, audit, inputs = test(args.wide, WIDE)
        result.update(transfer=transfer, audit=audit, inputs=inputs)
        # Both first-round rosters are now development. Lock before confirmation.
        panels = list(dev.values()) + list(transfer.values())
        safe = [k for k in ("bracketed", "length", "lengthCenter", "baseline")
                if all(not p["totals"][k]["newWrong"] and not p["totals"][k]["lostCorrect"]
                       for p in panels)]
        selected = max(safe, key=lambda k: sum(p["totals"][k]["addedCorrect"] for p in panels))
        result["secondRule"] = selected
        if args.confirm:
            confirmation, audit, _ = test(args.wide / "confirmation",
                    "287599c46b182a1e3bf3e42d9ca937ef0ab671a430e9d9e48a4d07948fadb4ea")
            result.update(confirmation=confirmation, confirmationAudit=audit)
    print(json.dumps(result, indent=2))


if __name__ == "__main__":
    main()
