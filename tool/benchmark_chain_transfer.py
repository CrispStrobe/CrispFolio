"""Frozen guarded-chain transfer and exact edge audit on structural proxies."""
import argparse
from collections import Counter
import json
from pathlib import Path

from benchmark_window_chain import (apply_policy, balanced, block_chain, build_evidence,
                                    compare, csls, eligible_blocks, fixed_predictions,
                                    pack, proposals, read_inputs, routed_evidence, rows,
                                    split_scenarios, whiten)
from benchmark_tatoeba_retrieval import mutual
from benchmark_paragraph_splits import metrics
from benchmark_parallel_robustness import normalized

RECEIPTS = Path(__file__).resolve().parents[1] / "docs" / "benchmarks"
MANIFEST = "17d0b6889d70dfc7bbd5132391b55ae4b09cfccccdbb232eaf000a342b55bac2"


def window_counts(raw, ax, by):
    left = {u: i for i, group in enumerate(ax) for u in group}
    right = {u: j for j, group in enumerate(by) for u in group}
    return Counter((left[i], right[j]) for i, j in mutual(csls(raw)) if raw[i, j] >= .70)


def extend(base, blocks, votes, minimum):
    """Require independent reciprocal window pairs on each proposed member."""
    result = set(base)
    for block in blocks:
        if all(votes[e] >= minimum for e in block):
            result.update(block)
    return result


def local_extension(base, raw, centered, white, ax, by, minimum=2):
    """For a split, demand an unoccupied member independently prefers its neighbor's partner."""
    if len(base) < 2:
        return set(base)
    votes = window_counts(raw, ax, by)
    result = set(base)
    for flip in (False, True):
        edges = {(j, i) if flip else (i, j) for i, j in base}
        groups = by if flip else ax
        views = [m.T if flip else m for m in (centered, white)]
        for i, group in enumerate(groups):
            if any(k == i for k, _ in edges):
                continue
            j = int(views[0][i].argmax())
            if not all(m[i, j] > max(v for k, v in enumerate(m[i]) if k != j) for m in views):
                continue
            if (i - 1, j) not in edges and (i + 1, j) not in edges:
                continue
            edge = (j, i) if flip else (i, j)
            if votes[edge] >= max(minimum, len(group) / 4):
                result.add(edge)
    return result


def predict(a, b, chosen):
    evidence = routed_evidence(a, b)
    fixed, gates = fixed_predictions(evidence, chosen)
    base = fixed["raw"]
    x, ax = pack(a)
    y, by = pack(b)
    wx, wy = whiten(x, y)
    raw = x @ y.T
    score = balanced(raw, ax, by)
    white = build_evidence(raw, ax, by, routing=csls(wx @ wy.T))
    views = [set(map(frozenset, eligible_blocks(ev[1], chosen["policy"], raw.shape)))
             for ev in (evidence[1], white)]
    shared = views[0] & views[1]
    anchors = {frozenset([e]) for e in base if score[e] >= .84}
    path = block_chain(shared | anchors, score)
    blocks = [s for s in shared if s <= path] if all(gates.values()) and len(path & base) >= 2 else []
    votes = window_counts(raw, ax, by)
    center = normalized(x - x.mean(0)) @ normalized(y - y.mean(0)).T
    c = csls(balanced(center, ax, by))
    w = csls(balanced(wx @ wy.T, ax, by))
    local = local_extension(base, raw, c, w, ax, by)
    strict = extend(base, blocks, votes, 2)
    anchors = base & mutual(c) & mutual(w)
    # Second round, after inspecting first transfer. Require comparable parents.
    supported = sum(votes[e] >= 2 for e in anchors) >= 2
    relaxed = local_extension(base, raw, c, w, ax, by, minimum=1)
    return dict(raw=base, local=local, combined=local | strict,
                supported=strict | local if supported else strict,
                relaxed=strict | relaxed if supported else strict,
                guarded=extend(base, blocks, votes, 0),
                **{f"votes{n}": extend(base, blocks, votes, n) for n in (1, 2, 3)})


def split_cases(manifest, vectors, chosen):
    for panel in manifest["panels"]:
        def side(units):
            return [(frozenset([u["ref"]]), vectors[u["windows"]]) for u in units]

        inputs = panel["cases"]
        if "intact" in inputs:
            scenarios = split_scenarios(*map(side, inputs["intact"]))
        else:
            scenarios = [("cross-work", *map(side, inputs["cross-work"]))]
        for name, a, b in scenarios:
            pred = predict(a, b, chosen)
            gold = {(i, j) for i, (r, _) in enumerate(a)
                    for j, (s, _) in enumerate(b) if r & s}
            scores = {}
            for method, edges in pred.items():
                m = metrics(edges, a, b)
                scores[method] = dict(compare(gold, pred["raw"], edges),
                                      splitCorrect=m["splitCorrectEdges"], splitGold=m["splitGoldEdges"],
                                      absentSource=m["absentSourceEdges"], absentTarget=m["absentTargetEdges"])
            yield panel["id"] + "/" + name, scores


def single_cases(manifest, vectors, policy):
    for panel, name, a, b, ev, _ in rows(manifest, vectors):
        base = apply_policy(ev, policy)
        pred = proposals(a, b, vectors, ev, base)
        gold = {(i, j) for i, x in enumerate(a) for j, y in enumerate(b) if x["ref"] == y["ref"]}
        yield panel + "/" + name, {k: compare(gold, base, pred[k])
                                    for k in ("selected", "centerOnlyGuard", "guarded")}


def summarize(items):
    cases = dict(items)
    totals = {}
    panels = {}
    for key, scores in cases.items():
        by_panel = panels.setdefault(key.split("/")[0], {})
        for method, row in scores.items():
            totals.setdefault(method, Counter()).update(row)
            by_panel.setdefault(method, Counter()).update(row)
    return dict(totals=totals, panels=panels, cases=cases)


def run(directory, cache, expected, policy, chosen):
    manifest, vectors, audit = read_inputs(directory, cache)
    if audit["manifestSha256"] != expected:
        raise ValueError("Unexpected roster")
    return dict(audit=audit, inputs={p["id"]: p["inputs"] for p in manifest["panels"]
                                    if "intact" in p["cases"]},
                single=summarize(single_cases(manifest, vectors, policy)),
                splits=summarize(split_cases(manifest, vectors, chosen)))


def select(totals):
    safe = [k for k in ("votes3", "votes2", "votes1", "guarded", "raw")
            if not totals[k]["newWrong"] and not totals[k]["lostCorrect"]]
    best = max(safe, key=lambda k: totals[k]["addedCorrect"])
    return best if totals[best]["addedCorrect"] else "raw"


def second_round(rosters):
    best, gain = "raw", 0
    for name in ("supported", "relaxed"):
        if any(r[name]["newWrong"] or r[name]["lostCorrect"] for r in rosters):
            continue
        score = sum(r[name]["addedCorrect"] for r in rosters)
        if score > gain:
            best, gain = name, score
    return best


def natural_replay(directory, chosen):
    manifest, vectors, audit = read_inputs(directory, directory / "vectors.jsonl")
    if audit["manifestSha256"] != "62e5ca92327e24e6ee96e9af50bb70b4357d691b7ef2755d552a610821a03646":
        raise ValueError("Unexpected natural panel")
    a, b = [[(None, vectors[u["windows"]]) for u in side]
            for side in manifest["panels"][0]["cases"]["intact"]]
    preds = predict(a, b, chosen)
    # Arabic body paragraphs 20–22 correspond to Latin paragraph 23.
    gold = set(enumerate([0, 1, 2, 3, 3, 3, 4, 5, 6, 7]))
    return dict(audit=audit, scores={k: dict(compare(gold, preds["raw"], p),
                tripleCorrect=len(p & {(3, 3), (4, 3), (5, 3)})) for k, p in preds.items()})


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("development", type=Path)
    parser.add_argument("cache", type=Path)
    parser.add_argument("transfer", type=Path, nargs="?")
    parser.add_argument("vectors", type=Path, nargs="?")
    args = parser.parse_args()
    if bool(args.transfer) != bool(args.vectors):
        parser.error("Provide the transfer directory and cache together")
    reference = json.loads((RECEIPTS / "window-support-qualification.json").read_bytes())
    chosen = json.loads((RECEIPTS / "window-splits-qualification.json").read_bytes())["policy"]
    dev = run(args.development, args.cache, reference["audit"]["manifestSha256"],
              reference["selected"], chosen)
    if dev["audit"]["vectorSha256"] != reference["audit"]["vectorSha256"]:
        raise ValueError("Original vectors required")
    result = dict(development=dev, selected=select(dev["splits"]["totals"]))
    if args.transfer:
        result["natural"] = natural_replay(args.transfer / "natural", chosen)
        result["transfer"] = run(args.transfer, args.vectors, MANIFEST, reference["selected"], chosen)
        result["secondRule"] = second_round([dev["splits"]["totals"],
                result["transfer"]["splits"]["totals"], result["natural"]["scores"]])
        confirm = args.transfer / "confirmation"
        if confirm.is_dir():
            result["confirmation"] = run(confirm, confirm / "vectors.jsonl",
                    "b18c599dde75b52a9c8640a6aad0e82ab8a821994f55d1c6efdd67ff4329ab67",
                    reference["selected"], chosen)
    # Keep case-level exceptions and all panel totals in the public report.
    for key in ("development", "transfer", "confirmation"):
        if key in result:
            for task in ("single", "splits"):
                rows_by_case = result[key][task]["cases"]
                result[key][task]["caseCount"] = len(rows_by_case)
                result[key][task]["changes"] = {
                    case: {k: [r["addedCorrect"], r["newWrong"], r["lostCorrect"]]
                           for k, r in scores.items() if r["addedCorrect"] or r["newWrong"] or r["lostCorrect"]}
                    for case, scores in rows_by_case.items()}
                del result[key][task]["cases"]
    print(json.dumps(result, indent=2))


if __name__ == "__main__":
    main()
