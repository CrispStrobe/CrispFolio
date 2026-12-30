#!/usr/bin/env python3
"""Full-window directional evidence, passage repair and unrelated-excerpt veto.

The scorer sees only window vectors and group membership. Edition labels
enter only the metrics. One fixed grid is selected on the development
split and evaluated on previously unexamined works without refitting.
"""
import argparse
from dataclasses import dataclass
from itertools import product
import json
from pathlib import Path

import numpy as np

from benchmark_parallel_robustness import balanced, flatten, metrics, normalized, read_inputs
from benchmark_tatoeba_retrieval import csls, digest, mutual
from semantic_multiscale_comparability import evidence as multiscale_evidence, apply as apply_multiscale

RULE = ("Full windows; test relative per-case safety versus balanced reciprocal links, "
        "including no correct loss and no added wrong/absent links. Require positive "
        "aggregate correct gain. Select fewest disjoint/cross-work false links, then "
        "highest correct gain, then fewest total wrong links, then stable grid order. "
        "Freeze once; no reader promotion.")
PRIOR_MULTISCALE = dict(fineRawFloor=.72, fineMargin=.01, minimumFineGroups=2,
                       minimumFineFraction=.5, minimumCoarseAnchors=2,
                       legacyRequiresFine=False)


@dataclass(frozen=True)
class Link:
    source: int
    target: int
    raw: float
    # Minimum fraction across BOTH directional groups of windows for which
    # that parent is the unique winner over all competing parent groups.
    scaled: float
    centered: float

    @property
    def edge(self):
        return self.source, self.target


@dataclass(frozen=True)
class Support:
    n: int
    m: int
    base: tuple
    centered: tuple
    scaled: tuple
    consensus: tuple
    multiscale_passed: bool


def directional_support(matrix, ag, bg):
    """Fractions of source/target windows choosing this parent uniquely.

    A tie yields no vote; a long parent cannot donate multiple votes
    to the excerpt-level anchor census. The pooled score may use all
    windows while the coverage fraction is length-normalized.
    """
    best_target = np.stack([matrix[:, g].max(axis=1) for g in bg], axis=1)
    best_source = np.stack([matrix[g, :].max(axis=0) for g in ag], axis=0)
    win_target = best_target == best_target.max(axis=1, keepdims=True)
    win_source = best_source == best_source.max(axis=0, keepdims=True)
    win_target &= win_target.sum(axis=1, keepdims=True) == 1
    win_source &= win_source.sum(axis=0, keepdims=True) == 1
    return np.array([[min(win_target[a, j].mean(), win_source[i, b].mean())
                      for j, b in enumerate(bg)] for i, a in enumerate(ag)])


def support(source, target, vectors):
    a, ag = flatten(source, vectors)
    b, bg = flatten(target, vectors)
    if min(len(ag), len(bg)) < 2:
        raise ValueError("Need at least two mutually competing parent groups")
    raw = a @ b.T
    pooled = balanced(raw, ag, bg)
    scaled = csls(raw)
    centered = normalized(a-a.mean(axis=0)) @ normalized(b-b.mean(axis=0)).T
    sf = directional_support(scaled, ag, bg)
    cf = directional_support(centered, ag, bg)
    matches = {
        "base": mutual(csls(pooled)),
        "scaled": mutual(csls(balanced(scaled, ag, bg))),
        "centered": mutual(csls(balanced(centered, ag, bg))),
    }
    matches["consensus"] = matches["scaled"] & matches["centered"]

    def links(name):
        return tuple(Link(i, j, float(pooled[i, j]), float(sf[i, j]), float(cf[i, j]))
                     for i, j in sorted(matches[name]))

    ev = multiscale_evidence(raw, ag, bg)
    passed = apply_multiscale(ev, PRIOR_MULTISCALE)["passed"]
    return Support(len(ag), len(bg), *(links(k) for k in ("base", "centered", "scaled", "consensus")),
                   passed)


def supported(links, floor, fraction, view):
    return {link.edge for link in links if link.raw >= floor and
            (min(link.scaled, link.centered) if view == "both" else
             max(link.scaled, link.centered)) >= fraction}


def apply_policy(ev, policy):
    base = {link.edge for link in ev.base}
    if policy is None:
        return base
    floor, fraction, view = (policy[k] for k in ("rawFloor", "directionalFraction", "supportView"))
    candidate = supported(getattr(ev, policy["method"]), floor, fraction, view)
    # Agreement across the two score views is an excerpt-level witness,
    # separate from which score view proposes the final unit links.
    anchors = supported(ev.consensus, floor, fraction, view)
    coverage = min(len(anchors)/ev.n, len(anchors)/ev.m)
    gate = len(anchors) >= policy["minimumAnchors"] and coverage >= policy["minimumCoverage"]
    if policy["multiscale"]:
        gate &= ev.multiscale_passed
    if not gate:
        return base if policy["fallback"] == "baseline" else set()
    if policy["repair"] == "replace":
        return candidate
    # Replace only conflicting baseline links; preserve other links.
    aa, bb = {i for i, j in candidate}, {j for i, j in candidate}
    return candidate | {(i, j) for i, j in base if i not in aa and j not in bb}


def policies():
    return [dict(method=method, rawFloor=floor, directionalFraction=fraction, supportView=view,
                 minimumAnchors=anchors, minimumCoverage=coverage, multiscale=multi,
                 fallback=fallback, repair=repair)
            for method, floor, fraction, view, anchors, coverage, multi, fallback, repair in product(
                ("centered", "scaled", "consensus"),
                (0., .76, .80, .84), (0., .1, .2, .35, .5), ("both", "either"),
                (1, 2, 3), (0., .25, .5), (False, True), ("baseline", "abstain"),
                ("replace", "repair"))]


def rows(manifest, vectors):
    result = []
    for panel in manifest["panels"]:
        for name, (a, b) in panel["cases"].items():
            ev = support(a, b, vectors)
            baseline = metrics(a, b, apply_policy(ev, None))
            result.append((panel["id"], name, a, b, ev, baseline))
    return result


def evaluate(items, policy, details=False):
    safe = True
    correct = wrong = negative_wrong = gold = 0
    cases = []
    for panel, name, a, b, ev, old in items:
        new = metrics(a, b, apply_policy(ev, policy))
        delta = {k: new[k]-old[k] for k in ("correct", "wrong", "absentSource", "absentTarget")}
        safe &= delta["correct"] >= 0 and all(delta[k] <= 0 for k in ("wrong", "absentSource", "absentTarget"))
        correct += new["correct"]
        wrong += new["wrong"]
        gold += new["gold"]
        if not new["gold"]:
            negative_wrong += new["wrong"]
        if details:
            cases.append(dict(panel=panel, scenario=name, baseline=old, selected=new, delta=delta,
                              multiscalePassed=ev.multiscale_passed,
                              rawCentered=metrics(a,b,{l.edge for l in ev.centered}),
                              rawScaled=metrics(a,b,{l.edge for l in ev.scaled})))
    return dict(safe=bool(safe), gold=gold, correct=correct, wrong=wrong,
                negativeWrong=negative_wrong, **({"cases": cases} if details else {}))


def choose(items):
    baseline = evaluate(items, None)
    best = None
    best_key = None
    eligible = 0
    for p in policies():
        result = evaluate(items, p)
        if not result["safe"] or result["correct"] <= baseline["correct"]:
            continue
        eligible += 1
        key = (-result["negativeWrong"], result["correct"], -result["wrong"])
        if best_key is None or key > best_key:
            best, best_key = p, key
    return best, eligible


def witness_references(panels):
    """Bind selected edition references to actual text witness digests.

    A cross-work control has no selected shared references. A licence
    document may be common to unrelated witnesses and is not text.
    """
    refs={}
    for panel in panels:
        for record in panel["inputs"]:
            if record["url"].endswith((".json",".xml")):
                refs.setdefault(record["sha256"],set()).update(panel["selectedRefs"])
    return refs


def overlaps_examined(dev,current):
    before,after=witness_references(dev),witness_references(current)
    return any(before[k]&after[k] for k in before.keys()&after.keys())


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    parser.add_argument("cache", type=Path)
    parser.add_argument("--development-receipt", type=Path)
    args = parser.parse_args()
    manifest, vectors, audit = read_inputs(args.directory, args.cache)
    if manifest["maxWindowsPerUnit"] is not None or manifest["windowWidth"] != 24:
        raise ValueError("Need the full-window protocol")
    items = rows(manifest, vectors)
    split = manifest["split"]
    ids = {p["id"] for p in manifest["panels"]}
    frozen = None
    if split == "development":
        selected, eligible = choose(items)
    elif split == "qualification":
        if not args.development_receipt:
            raise ValueError("Need a frozen development receipt")
        raw = args.development_receipt.read_bytes()
        dev = json.loads(raw)
        if (dev["split"] != "development" or dev["rule"] != RULE or
                dev["audit"]["modelSha256"] != audit["modelSha256"] or
                dev["audit"]["encodingSha256"] == audit["encodingSha256"] or
                ids & {p["id"] for p in dev["panels"]} or
                overlaps_examined(dev["panels"],manifest["panels"]) or
                dev["selected"] not in policies()):
            raise ValueError("Invalid or reused development receipt")
        selected, eligible, frozen = dev["selected"], None, digest(raw)
    else:
        raise ValueError("Wrong split")
    baseline = evaluate(items, None)
    result = evaluate(items, selected, True)
    q = bool(split == "qualification" and result["safe"] and result["correct"] > baseline["correct"])
    print(json.dumps(dict(schema="parallel-window-support-v1", rule=RULE, split=split,
                          audit=audit, gridSize=len(policies()), eligiblePolicies=eligible,
                          developmentReceiptSha256=frozen, selected=selected, baseline=baseline,
                          result=result, qualified=q, readerPromotion=False,
                          panels=[{k:v for k,v in p.items() if k!="cases"} for p in manifest["panels"]]),
                     ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
