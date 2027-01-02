"""Historical replay. No production changes or fitting on labels."""
import argparse
from collections import Counter
import json
from pathlib import Path

import numpy as np

from benchmark_parallel_robustness import balanced, flatten, normalized, read_inputs
from benchmark_tatoeba_retrieval import csls, mutual
from benchmark_paragraph_splits import pack
from benchmark_window_splits import fixed_predictions, routed_evidence, split_scenarios
from semantic_length_support import build_evidence, eligible_blocks
from benchmark_window_support import apply_policy, rows


def whiten(a, b, ridge=1.0):
    """Transductive per-excerpt ZCA with shared regularized covariance."""
    x = np.vstack((a - a.mean(0), b - b.mean(0)))
    cov = x.T @ x / len(x)
    w, u = np.linalg.eigh(cov)
    floor = max(ridge * w.mean(), 1e-12)
    z = normalized((x @ u) / np.sqrt(w.clip(0) + floor))
    # Final common rotation is unnecessary for cosine.
    return z[:len(a)], z[len(a):]


def chain(weights):
    """Maximum weight strictly increasing chain, quadratic reference for small panels."""
    best = []
    for (i, j), value in sorted(weights.items()):
        score, path = max((state for state in best
                           if state[1][-1][0] < i and state[1][-1][1] < j),
                          default=(0., ()))
        if value > 0:
            best.append((score + value, path + ((i, j),)))
    return max(best, default=(0., ()))[1]


def proposals(a, b, vectors, ev, base):
    x, ax = flatten(a, vectors)
    y, by = flatten(b, vectors)
    wx, wy = whiten(x, y)
    white = mutual(csls(balanced(wx @ wy.T, ax, by)))
    centered = {link.edge for link in ev.centered}
    raw = balanced(x @ y.T, ax, by)
    # ChainAlign-inspired seed/chain/extend, restricted to single-unit seeds.
    seeds = {e: raw[e] ** 2 for e in centered & white if raw[e] >= .84}
    anchors = chain(seeds)
    path = set(anchors)
    bounds = ((-1, -1),) + anchors + ((len(a), len(b)),)
    for (i, j), (k, l) in zip(bounds, bounds[1:]):
        # Free skips. Only positive excess similarity inside this gap.
        path.update(chain({e: raw[e] - .84 for e in centered | white
                           if i < e[0] < k and j < e[1] < l}))
    occupied_a = {i for i, j in base}
    occupied_b = {j for i, j in base}
    additions = {e for e in anchors if e[0] not in occupied_a and e[1] not in occupied_b}
    guarded = base | additions if ev.multiscale_passed and len(anchors) >= 2 else base
    # Post-replay ablation: same gate and chain, no whitening requirement.
    plain = chain({e: raw[e] ** 2 for e in centered if raw[e] >= .84})
    simple = set(base)
    if ev.multiscale_passed and len(plain) >= 2:
        simple.update((i, j) for i, j in plain if i not in occupied_a and j not in occupied_b)
    return dict(centerOnlyGuard=simple, selected=base, reciprocal=apply_policy(ev, None), centered=centered,
                whitened=white, chained=path, guarded=guarded)


def compare(gold, base, pred):
    return dict(gold=len(gold), correct=len(pred & gold), wrong=len(pred - gold),
                addedCorrect=len((pred - base) & gold), lostCorrect=len((base & gold) - pred),
                newWrong=len((pred - base) - gold),
                negativeWrong=0 if gold else len(pred))


def block_chain(blocks, scores):
    """Select non-overlapping 1:1, 1:2 and 2:1 blocks by summed squared affinity."""
    states = []
    for block in sorted(tuple(sorted(b)) for b in blocks):
        i, j = block[0]
        best, path = max(((score, seq) for k, l, score, seq in states if k < i and l < j),
                         default=(0., ()))
        weight = sum(scores[e] ** 2 for e in block)
        states.append((*block[-1], best + weight, path + block))
    return set(max(((s, p) for _, _, s, p in states), default=(0., ()))[1])


def split_replay(manifest, vectors, reference):
    totals, cases = {}, {}
    chosen = reference["policy"]
    for panel in manifest["panels"]:
        def side(units):
            return [(frozenset([u["ref"]]), vectors[u["windows"]]) for u in units]

        inputs = panel["cases"]
        if "intact" in inputs:
            scenarios = split_scenarios(*map(side, inputs["intact"]))
        else:
            scenarios = [("cross-work", *map(side, inputs["cross-work"]))]
        for name, a, b in scenarios:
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
            # Add only whole corroborated blocks that fit the chain.
            candidate = base | set().union(*(s for s in shared if s <= path))
            if not all(gates.values()) or len(path & base) < 2:
                candidate = base
            gold = {(i, j) for i, (r, _) in enumerate(a)
                    for j, (s, _) in enumerate(b) if r & s}
            # Exploratory split-only repair: require an existing member of each block.
            attached = base | set().union(*(s for s in shared if s <= path and s & base and s <= candidate))
            preds = dict(attached=attached, raw=base, reciprocal=fixed["baseline"], chained=path, guarded=candidate)
            scores = {k: compare(gold, base, p) for k, p in preds.items()}
            key = panel["id"] + "/" + name
            old = reference["cases"][key]["raw"]
            if (scores["raw"]["correct"], scores["raw"]["wrong"]) != (old["correct"], old["false"]):
                raise ValueError(f"Split baseline drift in {key}")
            for method, counts in scores.items():
                totals.setdefault(method, Counter()).update(counts)
            cases[key] = scores
    if cases.keys() != reference["cases"].keys():
        raise ValueError("Missing split scenarios")
    return dict(totals=totals, cases=cases)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    parser.add_argument("vectors", type=Path)
    args = parser.parse_args()
    manifest, vectors, audit = read_inputs(args.directory, args.vectors)
    receipt = Path(__file__).resolve().parent.parent / "docs/benchmarks/window-support-qualification.json"
    reference = json.loads(receipt.read_bytes())
    for key in ("manifestSha256", "encodingSha256", "modelSha256", "vectorSha256"):
        if audit[key] != reference["audit"][key]:
            raise ValueError(f"Different #291 input: {key}")
    expected = {(c["panel"], c["scenario"]): c for c in reference["result"]["cases"]}
    cases, totals = [], {}
    for panel, name, a, b, ev, _ in rows(manifest, vectors):
        base = apply_policy(ev, reference["selected"])
        preds = proposals(a, b, vectors, ev, base)
        gold = {(i, j) for i, x in enumerate(a) for j, y in enumerate(b) if x["ref"] == y["ref"]}
        scores = {k: compare(gold, base, p) for k, p in preds.items()}
        old = expected.pop((panel, name))
        for method, original in (("selected", "selected"), ("reciprocal", "baseline")):
            if any(scores[method][key] != old[original][key] for key in ("gold", "correct", "wrong")):
                raise ValueError(f"Baseline drift in {panel} {name}")
        for method, counts in scores.items():
            totals.setdefault(method, Counter()).update(counts)
        cases.append(dict(panel=panel, scenario=name, scores=scores))
    if expected:
        raise ValueError("Missing cases")
    splits = json.loads(receipt.with_name("window-splits-qualification.json").read_bytes())
    print(json.dumps(dict(audit=audit, totals=totals, cases=cases,
                          splits=split_replay(manifest, vectors, splits)), indent=2))


if __name__ == "__main__":
    main()
