"""Frozen E5 parent validation on naturally split, reference-disjoint rosters."""
import argparse
from collections import Counter
import json
from pathlib import Path

import numpy as np

from benchmark_chain_transfer import predict
from benchmark_parallel_robustness import balanced, read_inputs
from benchmark_paragraph_splits import pack
from benchmark_tatoeba_retrieval import csls
from semantic_mass_support import recover
from semantic_interval_chain import complete, guarded
from semantic_parent_gate import gate
from semantic_wide_blocks import features, predict_wide

RECEIPTS = Path(__file__).resolve().parents[1] / "docs" / "benchmarks"


def strict_reciprocal(matrix):
    winners = set()
    for i, row in enumerate(matrix):
        j = int(row.argmax())
        if np.count_nonzero(row >= row[j]) == 1 and np.count_nonzero(matrix[:, j] >= row[j]) == 1:
            winners.add((i, j))
    return winners


def pipeline(a, b, policy):
    chain = predict(a, b, policy)
    relative = predict_wide(a, b, chain["votes2"])["relative"]
    views = features(a, b)
    lengths = ([len(v) for _, v in a], [len(v) for _, v in b])
    mass = recover(relative, views, *lengths)
    interval = complete(mass, views, *lengths)
    revised = guarded(relative, mass, views, *lengths)
    if not chain["raw"] <= chain["votes2"] <= relative <= mass:
        raise ValueError("Non-monotone pipeline")
    return dict(raw=chain["raw"], chain=chain["votes2"], relative=relative, mass=mass,
                interval=interval, revisedInterval=revised), views


def parent_validated(a, b, source_parents, target_parents, policy):
    """No reference labels in this function; compare against the original pool."""
    methods, views = pipeline(a, b, policy)
    base = methods["raw"]
    x, ax = pack(a)
    y, by = pack(b)
    anchors = base & strict_reciprocal(csls(balanced(x @ y.T, ax, by)))
    gated, support = gate(base, methods["revisedInterval"], anchors, source_parents, target_parents)
    methods["globalParent"] = gated
    # Freeze support in the original pool. A supported pair can propose
    # extensions in its own local mass/position coordinate system; do not
    # import new local raw matches or let a local score rerank the baseline.
    proposals = set(methods["revisedInterval"])
    for (p, q), evidence in support.items():
        if not evidence["passed"]:
            continue
        ii = [i for i, parent in enumerate(source_parents) if parent == p]
        jj = [j for j, parent in enumerate(target_parents) if parent == q]
        if len(ii) == len(a) and len(jj) == len(b):
            continue
        local, _ = pipeline([a[i] for i in ii], [b[j] for j in jj], policy)
        for k, l in local["revisedInterval"] - local["raw"]:
            i, j = ii[k], jj[l]
            # Require two global views to uniquely prefer the edge in
            # one common direction; mere local top rank is not sufficient.
            if (sum(np.count_nonzero(m[i] >= m[i, j]) == 1 for m, _ in views) >= 2 or
                    sum(np.count_nonzero(m[:, j] >= m[i, j]) == 1 for m, _ in views) >= 2):
                proposals.add((i, j))
    methods["localParent"], _ = gate(base, proposals, anchors, source_parents, target_parents)
    return methods, support


def cases(manifest):
    """Intact, mixed competition, cross-work absence and natural omissions."""
    panels = manifest["panels"]
    for name, pos in panels.items():
        if "sure" not in pos:
            continue
        others = [k for k, v in panels.items() if k != name and v["pair"] == pos["pair"]]
        for flip in (False, True):
            left, right = int(flip), int(not flip)
            def orient(edges):
                return {(j, i) if flip else (i, j) for i, j in edges}
            gold, unknown = orient(pos["sure"]), orient(pos["unknown"])
            source = pos["sides"][left]
            target = pos["sides"][right]
            yield (name, flip, "intact", source, target, [name]*len(source),
                   [name]*len(target), gold, unknown)
            # Decoy parent before the true parent, then remaining decoys.
            competing = [(k, panels[k]["sides"][right]) for k in others]
            pool = competing[:1] + [(name, target)] + competing[1:]
            shift = sum(len(v) for k, v in competing[:1])
            yield (name, flip, "mixed", source, [u for _, v in pool for u in v],
                   [name]*len(source), [k for k,v in pool for _ in v],
                   {(i, j+shift) for i,j in gold}, {(i, j+shift) for i,j in unknown})
            for k, v in competing:
                yield (name, flip, "absent-"+k, source, v, [name]*len(source),
                       [k]*len(v), set(), set())
            # Predeclared single-deletion and adjacent swap stress cases.
            for index in (0, len(source)//2):
                kept = [i for i in range(len(source)) if i != index]
                remap = {i:k for k,i in enumerate(kept)}
                yield (name, flip, "drop-source-"+str(index), [source[i] for i in kept], target,
                       [name]*len(kept), [name]*len(target),
                       {(remap[i],j) for i,j in gold if i in remap},
                       {(remap[i],j) for i,j in unknown if i in remap})
            kept = [j for j in range(len(target)) if j != len(target)//2]
            remap = {j:k for k,j in enumerate(kept)}
            yield (name, flip, "drop-target-middle", source, [target[j] for j in kept],
                   [name]*len(source), [name]*len(kept),
                   {(i,remap[j]) for i,j in gold if j in remap},
                   {(i,remap[j]) for i,j in unknown if j in remap})
            swapped = [1,0] + list(range(2,len(target)))
            remap = {j:k for k,j in enumerate(swapped)}
            yield (name, flip, "swap-target-first", source, [target[j] for j in swapped],
                   [name]*len(source), [name]*len(target),
                   {(i,remap[j]) for i,j in gold}, {(i,remap[j]) for i,j in unknown})


def compare(edges, reference, gold, unknown):
    additions = edges - reference
    lost = reference - edges
    wrong = edges - gold - unknown
    many_a, many_b = Counter(i for i,j in gold), Counter(j for i,j in gold)
    multi = {(i,j) for i,j in gold if many_a[i] > 1 or many_b[j] > 1}
    return dict(gold=len(gold), multiGold=len(multi), correct=len(edges & gold),
                multiCorrect=len(edges & multi), wrong=len(wrong), unknown=len(edges & unknown),
                addedCorrect=sorted(additions & gold), newWrong=sorted(additions - gold - unknown),
                newUnknown=sorted(additions & unknown), lostCorrect=sorted(lost & gold),
                removedWrong=sorted(lost - gold - unknown))


def benchmark(directory, vector_path):
    manifest, vectors, audit = read_inputs(directory, vector_path)
    policy = json.loads((RECEIPTS / "window-splits-qualification.json").read_bytes())["policy"]
    results, summaries = {}, {}
    for name, flip, case, a, b, ap, bp, gold, unknown in cases(manifest):
        # Opaque, mutually disjoint IDs: no row, section or gold identity.
        def side(units, prefix):
            return [(frozenset({(prefix, i)}), vectors[indices]) for i, indices in enumerate(units)]
        methods, support = parent_validated(side(a, 0), side(b, 1), ap, bp, policy)
        pair = manifest["panels"][name]["pair"]
        key = name + ("/reverse/" if flip else "/forward/") + case
        record = dict(pair=pair, units=[len(a), len(b)], support=[
            dict(source=p, target=q, **v) for (p,q), v in sorted(support.items())],
            methods={k: dict(vsRaw=compare(e, methods["raw"], gold, unknown),
                             vsMass=compare(e, methods["mass"], gold, unknown),
                             vsInterval=compare(e, methods["revisedInterval"], gold, unknown))
                     for k,e in methods.items()})
        results[key] = record
        family = summaries.setdefault(pair, {})
        for k, values in record["methods"].items():
            for comparator, measures in values.items():
                total = family.setdefault(k, {}).setdefault(comparator, Counter())
                total.update({n: len(v) if isinstance(v, list) else v for n,v in measures.items()})
                total.update(cases=1, unsafeCases=int(any(measures[n] for n in
                             ("newWrong", "newUnknown", "lostCorrect"))))
    qualified = {}
    for method in ("globalParent", "localParent"):
        qualified[method] = {}
        for pair, totals in summaries.items():
            raw, mass, interval = (totals[method][k] for k in ("vsRaw", "vsMass", "vsInterval"))
            # Require gain beyond raw AND no unsafe changes against either
            # baseline on each case; gain or error reduction beyond mass.
            qualified[method][pair] = bool(
                raw["addedCorrect"] and not raw["unsafeCases"] and not mass["unsafeCases"]
                and not interval["unsafeCases"]
                and (interval["addedCorrect"] or interval["removedWrong"]))
    return dict(schema="e5-parent-natural-v1", audit=audit, inputs=manifest["inputs"],
                panels={k: {n:p[n] for n in ("pair","evidence","roster")} for k,p in manifest["panels"].items()},
                excludedGreekRows=manifest["excludedGreekRows"],
                summary=summaries, qualification=qualified, cases=results)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    parser.add_argument("vectors", type=Path)
    args = parser.parse_args()
    print(json.dumps(benchmark(args.directory, args.vectors), sort_keys=True, indent=2))
