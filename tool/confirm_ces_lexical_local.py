"""Local anchor bracket for the frozen CES lexical parent rule.

Offline research. Use only pinned human CES alignment groups for adjudication;
the bracket scorer sees the ordered surface baseline and candidate parent
boundaries, never reference labels. Reproduce the independently measured
review receipt with --verify. No source text or learned table is published.
"""
import argparse
from itertools import product
import json
from pathlib import Path

import numpy as np

from benchmark_ces_lexical_residual import (
    TRAIN, DEV, FRESH, PINS, REVISION, read_work, train, norm, terms,
    reciprocal, report, require,
)
from confirm_ces_lexical_full import (
    WORK, CONFIRM_PINS, known_texts, sparse_score, parent_support,
)

NEW_PINS = {
    "AlicesAdventuresInWonderland_EN-FR/cut_AlicesAdventuresInWonderland_en.xml":
        "39bc4c607c1f2d0f42b95441f39595dcd3d851b8",
    "AlicesAdventuresInWonderland_EN-FR/cut_AlicesAdventuresInWonderland_fr.xml":
        "1771c87b1eedf0355cdc4fe9f6eac3e73de86eae",
    "AlicesAdventuresInWonderland_EN-FR/AlicesAdventuresInWonderland_sent_align_en-fr.xml":
        "54e998174e4418a6693c8d28bbef3229c04e8744",
    "Candide_EN-FR/cut_Candide_en.xml": "bd0811b892dd351aabe8a9d9f7e056ea26c0b06b",
    "Candide_EN-FR/cut_Candide_fr.xml": "f9e2f44cb90dc71bb104ab1ec2ede023feef87e2",
    "Candide_EN-FR/Candide_sent_align_en-fr.xml":
        "6021def1d905ab0c5916ceebbd79d8e4d4bbd299",
}
REPLAY = ("AlicesAdventuresInWonderland", "Candide")
DEVELOPMENT = DEV + (WORK,)
AXIS = tuple(product((24, 48, 96, 192), (.10, .20, .30), (1.5, 2.)))
DECISIONS = ("addedCorrect", "newWrong", "newUnknown", "lostCorrect")
COUNTS = ("gold", "baselineCorrect", "baselineWrong", "correct", "wrong")
DEV_DECOYS = ((FRESH[0], 192, 288), (FRESH[1], 192, 288), (FRESH[2], 96, 192))
REPLAY_DECOYS = {
    REPLAY[0]: ((REPLAY[1], 128, 224), (WORK, 256, 352)),
    REPLAY[1]: ((REPLAY[0], 512, 608), (WORK, 256, 352)),
}
TAIL_DECOYS = ((REPLAY[0], 384, 480), (REPLAY[1], 384, 480))
TAIL_START = 96
LEXICAL_POLICY = (.16, .005, 2, False)
RECEIPTS = Path(__file__).resolve().parents[1] / "docs" / "benchmarks"


def clip_window(groups, starts, lengths):
    """Independent edition cuts; no inference of a null from clipping."""
    gold, unknown, null = set(), [set(), set()], [set(), set()]
    closed = set()
    seen = [set(), set()]
    for group in groups:
        parts = tuple(tuple(i - starts[k] for i in g
                            if starts[k] <= i < starts[k] + lengths[k])
                      for k, g in enumerate(group))
        if not any(parts):
            continue
        for k, g in enumerate(parts):
            require(not seen[k].intersection(g), "Overlapping CES units")
            seen[k].update(g)
        if not all(group):
            for k, g in enumerate(parts):
                null[k].update(g)
        elif any(len(g) != len(group[k]) for k, g in enumerate(parts)):
            for k, g in enumerate(parts):
                unknown[k].update(g)
        else:
            closed.add(parts)
            gold.update(product(*parts))
    require(all(seen[k] == set(range(n)) for k, n in enumerate(lengths)),
            "Unreviewed units")
    return gold, unknown, null, closed


def local_accept(edge, base, bounds, policy):
    """Nearest independent same-parent anchors must contain the candidate.

    No bridge across parent boundaries, extrapolation or rematching.
    The gap is measured along the source witness; reversing the inputs is
    an independent test and can legitimately lead to a different decision.
    """
    if policy is None:
        return False
    i, j = edge
    span, tolerance, ratio = policy
    lo = 0
    hi = None
    for end in bounds:
        if lo <= j < end:
            hi = end
            break
        lo = end
    if hi is None:
        return False
    left = max(((u, v) for u, v in base if u < i and lo <= v < hi), default=None)
    right = min(((u, v) for u, v in base if u > i and lo <= v < hi), default=None)
    if left is None or right is None or not left[1] < j < right[1]:
        return False
    ds = right[0] - left[0]
    dt = right[1] - left[1]
    return (ds <= span and 1 / ratio <= dt / ds <= ratio
            and abs((i-left[0])/ds - (j-left[1])/dt) <= tolerance)


def cases_for(corpus, work, table, specs, start=0):
    docs, groups, _ = corpus[work]
    docs = [d[start:] for d in docs]
    decoy_segments = [[corpus[w][0][k][lo:hi] for w, lo, hi in specs]
                      for k in (0, 1)]
    decoy_docs = [sum(parts, []) for parts in decoy_segments]
    a, b = [list(map(terms, d)) for d in docs]
    x, y = [list(map(terms, d)) for d in decoy_docs]
    known = known_texts(corpus)
    true = sparse_score(a, b, table) + sparse_score(a, b, {}, True)
    ar = sparse_score(a, y, table) + sparse_score(a, y, {}, True)
    br = sparse_score(x, b, table) + sparse_score(x, b, {}, True)
    reverse = {}
    for u, ps in table.items():
        for v, weight in ps.items():
            reverse.setdefault(v, {})[u] = weight
    out = []
    for d in (0, 1):
        src, tgt = (a, b) if d == 0 else (b, a)
        neg = y if d == 0 else x
        mapping = groups if d == 0 else [(v, u) for u, v in groups]
        gold, unknown, null, closed = clip_window(mapping, (start, start),
                                                  (len(src), len(tgt)))
        t = true if d == 0 else tuple(v.T for v in true)
        n = ar if d == 0 else tuple(v.T for v in br)
        bad_src = {i for i, v in enumerate(docs[d]) if norm(v) in known}
        for label, target, raw, truth in (
                ("intact", tgt, t, True), ("absent", neg, n, False),
                ("mixed", tgt+neg, tuple(np.concatenate(pair, axis=1)
                                        for pair in zip(t, n)), True)):
            s, c, x0, y0 = raw
            base = reciprocal(x0, y0, .10, .01, 2)
            target_text = (docs[1-d] if label == "intact" else decoy_docs[1-d]
                           if label == "absent" else docs[1-d] + decoy_docs[1-d])
            bad_dst = {j for j, v in enumerate(target_text) if norm(v) in known}
            eligible = reciprocal(s, c, LEXICAL_POLICY[0], LEXICAL_POLICY[1],
                                  LEXICAL_POLICY[2])
            blocked = {(i, j) for i, j in eligible if i in bad_src or j in bad_dst}
            sizes = ([len(tgt)] if label == "intact" else
                     [len(v) for v in decoy_segments[1-d]] if label == "absent" else
                     [len(tgt)] + [len(v) for v in decoy_segments[1-d]])
            bounds = np.cumsum(sizes).tolist()
            support = parent_support(base, bounds, len(src))
            parent_blocked = {(i, j) for i, j in eligible if any(
                not p["accepted"] and p["start"] <= j < p["end"] for p in support)}
            out.append(dict(id=f"{d}:{label}", a=src, b=target, scores=s, counts=c,
                            base=base, gold=gold if truth else set(),
                            unknown=unknown if truth else (set(), set()),
                            null=null if truth else (set(), set()),
                            closed=closed if truth else set(),
                            table=table if d == 0 else reverse,
                            mixed=label == "mixed", targetLength=len(tgt),
                            blocked=blocked, eligible=eligible, bounds=bounds,
                            parentBlocked=parent_blocked, parentAudit=support))
    return out


def reduced(view):
    """Report exact additions and compatible counts; no source payload."""
    rows = [{k: c[k] for k in ("case",)+COUNTS+DECISIONS} for c in view["cases"]]
    totals = {k: view["totals"][k] for k in COUNTS+DECISIONS+("safe",)}
    distinct = {tuple(e if c["case"].startswith("0:") else reversed(e))
                for c in rows for e in c["addedCorrect"]}
    totals["uniqueAddedCorrect"] = len(distinct)
    return dict(totals=totals, cases=rows)


def local_report(cases, policy):
    return reduced(report([dict(c, blocked=c["blocked"] | {
        edge for edge in c["eligible"]
        if not local_accept(edge, c["base"], c["bounds"], policy)})
        for c in cases], LEXICAL_POLICY))


def global_report(cases):
    return report([dict(c, blocked=c["blocked"] | c["parentBlocked"])
                   for c in cases], LEXICAL_POLICY)


def select(development):
    grid = []
    for policy in AXIS:
        rows = [local_report(c, policy)["totals"] for c in development.values()]
        total = dict(gain=sum(r["addedCorrect"] for r in rows),
                     unique=sum(r["uniqueAddedCorrect"] for r in rows),
                     wrong=sum(r["newWrong"] for r in rows),
                     unknown=sum(r["newUnknown"] for r in rows))
        grid.append(dict(policy=policy, totals=total))
    safe = [r for r in grid if r["totals"]["gain"] > 0
            and not r["totals"]["wrong"] and not r["totals"]["unknown"]]
    winner = max(safe, key=lambda r: (r["totals"]["unique"], r["totals"]["gain"],
                 *(-v for v in r["policy"]))) if safe else None
    return winner["policy"] if winner else None, grid


def comparable(view, expected):
    return (all(view["totals"].get(k) == expected["totals"][k]
                for k in expected["totals"] if k in view["totals"])
            and len(view["cases"]) == len(expected["cases"])
            and all(a["case"] == b["case"]
                    and all(a[k] == b[k] for k in COUNTS)
                    and all(sorted(map(tuple, a[k])) == sorted(map(tuple, b[k]))
                            for k in DECISIONS)
                    for a, b in zip(view["cases"], expected["cases"])))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("sources", type=Path)
    parser.add_argument("--verify", action="store_true",
                        help="Check all measured edge IDs against the independent review receipt")
    args = parser.parse_args()
    prior = json.loads((RECEIPTS/"ces-lexical-parent-decoys.json").read_bytes())
    all_pins = PINS | CONFIRM_PINS | NEW_PINS
    corpus = {w: read_work(args.sources, w, all_pins)
              for w in TRAIN+DEV+FRESH+(WORK,)+REPLAY}
    table, audit = train(corpus)
    require(audit == prior["training"] and tuple(prior["selected"]) == LEXICAL_POLICY,
            "Frozen lexical table or policy changed")
    development = {w: cases_for(corpus, w, table, DEV_DECOYS) for w in DEVELOPMENT}
    require(comparable(global_report(development[WORK]), prior["parentGuarded"]),
            "Original parent replay differs")
    policy, grid = select(development)
    result = dict(revision=REVISION, lexicalPolicy=LEXICAL_POLICY, selected=policy,
                  training=audit, grid=grid, development={w: local_report(c, policy)
                      for w, c in development.items()}, replay={}, tail={},
                  sourcePins={w: corpus[w][2] for w in corpus}, readerPromotion=False)
    for work in REPLAY:
        c = cases_for(corpus, work, table, REPLAY_DECOYS[work])
        result["replay"][work] = dict(local=local_report(c, policy),
                                      globalParent=reduced(global_report(c)))
    for work in FRESH:
        c = cases_for(corpus, work, table, TAIL_DECOYS, TAIL_START)
        result["tail"][work] = dict(local=local_report(c, policy),
                                    globalParent=reduced(global_report(c)))
    if args.verify:
        expected = json.loads((RECEIPTS/"ces-lexical-local-bracket.json").read_bytes())
        require(tuple(expected["selected"]) == policy, "Local policy differs")
        require(expected["revision"] == REVISION, "Source revision differs")
        require(all(audit[k] == v for k, v in expected["training"].items()),
                "Training counts differ")
        require(all(corpus[w][2][p["file"]]["gitBlob"] == p["gitBlob"]
                    and corpus[w][2][p["file"]]["bytes"] == p["bytes"]
                    for w, pins in expected["sourcePins"].items() for p in pins),
                "Independent source fingerprints differ")
        expected_grid = [(tuple(row["policy"][k] for k in ("maxSpan", "tol", "ratio")),
                          row["totals"]) for row in expected["grid"]]
        require([(row["policy"], row["totals"]) for row in grid] == expected_grid,
                "Development selection grid differs")
        for w, v in result["development"].items():
            require(comparable(v, expected["development"][w]),
                    "Development changed-edge mismatch: "+w)
        for stage in ("replay", "tail"):
            for w, v in result[stage].items():
                require(comparable(v["local"], expected[stage][w]["evaluation"]),
                        stage+" "+w+" local changed-edge mismatch")
                require(all(v["globalParent"]["totals"].get(k) == n
                            for k, n in expected[stage][w]["priorParent"].items()
                            if k in v["globalParent"]["totals"]),
                        stage+" "+w+" parent totals differ")
    print(json.dumps(result, indent=2, ensure_ascii=False))


if __name__ == "__main__":
    main()
