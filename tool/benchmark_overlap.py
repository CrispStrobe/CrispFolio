"""Partial overlap controls on previously scored paired panels."""
from pathlib import Path
import json
import numpy as np
from benchmark_global_base import (EXPECTED, WIDE, PRIOR, SECOND, CONFIRM, read_inputs,
                                   normalized, read_base, scenarios, features, affinity, lattice,
                                   hybrid)
from benchmark_skip_path import guarded, recover, predict_skip
from benchmark_interval_transfer import predict, predict_wide, RECEIPTS


def load(directory, expected):
    m, small, audit = read_inputs(directory, directory/"vectors.jsonl")
    if audit["manifestSha256"] != expected:
        raise ValueError("Unexpected roster")
    big = normalized(np.frombuffer(read_base(directory), np.float32).reshape(len(small),768).astype(float))
    return m, small, big


def paired(m, small, big, extra=False):
    for one, two in zip(scenarios(m,small),scenarios(m,big),strict=True):
        panel, case, a, b = one
        if case != "intact":
            continue
        for n in ((0, len(a)-2) if extra else (1, 2, len(a)//2)):
            cut = (len(a)-n)//2
            for flip in (False, True):
                def clip(row):
                    _, _, x, y = row
                    return (x[cut:], y[:cut+n]) if flip else (x[:cut+n], y[cut:])
                yield panel, f"{n}-{'reverse' if flip else 'forward'}", clip(one), clip(two)


def infer(small, big):
    policy = json.loads((RECEIPTS/"window-splits-qualification.json").read_bytes())["policy"]
    a,b = small
    v = features(a,b)
    x,y = [len(t) for _,t in a], [len(t) for _,t in b]
    rel = predict_wide(a,b,predict(a,b,policy)["votes2"])["relative"]
    prior = guarded(rel,recover(rel,v,x,y),v,x,y)
    skip = predict_skip(rel,prior,v,x,y)
    path, prob, margin = lattice(affinity(v,x,y),x,y)
    large, post, _ = lattice(affinity(features(*big),x,y),x,y)
    result = hybrid(skip,x,y,path,prob,margin,large,post)
    gold = {(i,j) for i,(r,_) in enumerate(a) for j,(s,_) in enumerate(b) if r&s}
    return gold, result, path, prob, large, post


def topical(relative, wide, astronomy):
    """Match distinct works within medicine or astronomy, in both directions."""
    from benchmark_interval_transfer import FRESH, units
    panels = {}
    for d, sha, names in ((relative, EXPECTED, ["Cantica"]),
                          (wide, WIDE, ["Giles","Astrolabe"]),
                          (astronomy, FRESH, ["alhaz-conf","thab-ann"])):
        m, v, w = load(d, sha)
        for name in names:
            left, right = m["panels"][name]
            panels[name] = [(units(left, mat), units(right, mat, [-1]*len(right))) for mat in (v,w)]
    for subject in (["Giles","Cantica"], ["Astrolabe","alhaz-conf","thab-ann"]):
        for x in subject:
            for y in subject:
                if x != y and ("Astrolabe" in (x,y) or "Giles" in (x,y)):
                    yield x, y, *((u[0],v[1]) for u,v in zip(panels[x],panels[y],strict=True))


def summarize(rows, consensus=False):
    from collections import Counter
    from benchmark_global import compare
    from semantic_overlap import gate
    totals, changes = Counter(), {}
    for d, panel, case, small, big, gold, prior, path, prob, large, post in rows:
        def clean(pair):
            return tuple([v for _, v in side] for side in pair)
        result = gate(prior, clean(small), clean(big), path, prob, large, post)
        if consensus:
            from semantic_consensus import recover_consensus
            prior = result
            result = recover_consensus(prior, clean(small), clean(big), path, prob, large, post)
        if consensus == "rescue":
            from semantic_rescue import rescue
            prior = result
            result = rescue(prior, clean(small), clean(big), path, prob, large, post)
        row = compare(gold, prior, result)
        left = Counter(i for i, _ in gold)
        right = Counter(j for _, j in gold)
        many = {(i,j) for i,j in gold if left[i] > 1 or right[j] > 1}
        row.update(cases=1, priorCorrect=len(gold & prior), priorWrong=len(prior-gold),
                   manyBefore=len(prior & many), manyAfter=len(result & many),
                   removedWrong=len(prior-result-gold), priorNegativeWrong=0 if gold else len(prior))
        totals.update(row)
        if result != prior:
            changes[f"{d}/{panel}/{case}"] = dict(added=sorted(result-prior),
                removed=sorted(prior-result), newWrong=sorted(result-prior-gold),
                lost=sorted((prior-result)&gold))
    return dict(totals=totals, changes=changes)


def inputs(directory, expected, key, suite):
    from benchmark_interval_transfer import FRESH, astronomy_cases
    m, v, big = load(directory, expected)

    def cases(mat):
        if expected == FRESH:
            return astronomy_cases(m, mat, paired=key == "paired", child_swaps=key == "swapped")
        return scenarios(m, mat)

    if suite == "separated":
        from benchmark_interval_transfer import REFS, units
        for name, (left,right) in m["panels"].items():
            for i in range(len(right)):
                for j in range(i+2, len(right)):
                    def omit(mat):
                        a = [(frozenset(ref), mat[ids]) for ref, ids in
                             zip(REFS[name], left, strict=True)]
                        b = [item for k,item in enumerate(units(right,mat)) if k not in (i,j)]
                        return a, b
                    yield name, f"separated-{i}-{j}", omit(v), omit(big)
        return
    if suite in ("shift", "boundary"):
        yield from paired(m, v, big, extra=suite == "boundary")
        return
    for one, two in zip(cases(v), cases(big), strict=True):
        panel, case = one[:2]
        if one[:2] != two[:2]:
            raise ValueError("Scenario order mismatch")
        if suite == "prior":
            yield panel, case, one[2:], two[2:]
        elif case == "intact":
            cut = len(one[2])//4
            for side in (0, 1):
                def clip(row):
                    a, b = row[2:]
                    return (a[cut:-cut], b) if side == 0 else (a, b[cut:-cut])
                yield panel, f"middle-{side}", clip(one), clip(two)


def run(job, consensus=False):
    key, directory, expected, suite = job
    return summarize(((key,p,c,s,b,*infer(s,b)) for p,c,s,b in inputs(
        directory, expected, key, suite)), consensus)


def main():
    import argparse
    from collections import Counter
    from concurrent.futures import ProcessPoolExecutor
    from benchmark_interval_transfer import FRESH, PLATO
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("fresh", "relative", "wide", "previous"):
        parser.add_argument(name, type=Path)
    parser.add_argument("--workers", type=int, default=1)
    parser.add_argument("--consensus", action="store_true")
    parser.add_argument("--rescue", dest="consensus", action="store_const", const="rescue",
                        help="Measure candidate recovery against the consensus baseline")
    args = parser.parse_args()
    panels = [("relative", args.relative, EXPECTED), ("wide", args.wide, WIDE),
              ("wide/confirmation", args.wide/"confirmation", CONFIRM),
              ("trans", args.previous, PRIOR), ("trans/confirmation", args.previous/"confirmation", SECOND)]
    runs = panels + [("trans/natural", args.previous/"natural", PLATO)] + [
        (key, args.fresh, FRESH) for key in ("interval", "paired", "swapped")]
    jobs = [(*row, suite) for suite in ("prior", "shift", "boundary", "middle")
            for row in (runs if suite == "prior" else panels)]
    jobs.append(("interval", args.fresh, FRESH, "separated"))
    results = {}
    with ProcessPoolExecutor(max_workers=args.workers) as pool:
        for job, result in zip(jobs, pool.map(run, jobs, [args.consensus]*len(jobs)), strict=True):
            group = results.setdefault(job[-1], dict(totals=Counter(), changes={}))
            group["totals"].update(result["totals"])
            group["changes"].update(result["changes"])
    results["topic"] = summarize((("topic", p,c,s,b,*infer(s,b))
                                 for p,c,s,b in topical(args.relative,args.wide,args.fresh)), args.consensus)
    print(json.dumps(results, sort_keys=True, separators=(",",":")))


if __name__ == "__main__":
    main()
