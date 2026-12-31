"""Replay already scored Arabic–Latin verse panels with short edge consensus.

Local only: prepare text windows from the exact pinned earlier units, encode
with the existing E5-small runner, then evaluate without source text or vectors
in the receipt. This is exploratory replay, NEVER independent qualification.
"""
import argparse
import json
from pathlib import Path

import numpy as np

from benchmark_tatoeba_retrieval import MODEL, digest, json_bytes
from semantic_boundary_consensus import (
    EncodedWindow, Policy, View, WIDTHS, boundary_windows, corroborate,
)

ROOT = Path(__file__).parent.parent / "docs" / "benchmarks"
POLICY = Policy()
RULE = ("Replay only. Preserve raw reciprocal and prior experimental edges. "
        "Two distinct short spans on both sides must pass local, opposite and "
        "global comparisons at matched raw/normalized scales. No policy fit, "
        "no independent qualification, no reader promotion.")


def read_units(root):
    audit = json.loads((ROOT / "boundary-bridge-source-audit.json").read_text())["fresh"]
    raw = (root / "bridge-fresh" / "units.json").read_bytes()
    if digest(raw) != audit["unitsSha256"]:
        raise ValueError("Unverified earlier verse units")
    units = json.loads(raw)
    names = [name for name, row in audit["panels"].items() if "variantOf" not in row]
    panels = {name: {lang: [r for r in units[lang] if r["panel"] == name]
                     for lang in ("ar", "la")} for name in names}
    if not panels or any(not side for rows in panels.values() for side in rows.values()):
        raise ValueError("Missing replay units")
    return panels, audit["unitsSha256"]


def build(root, normalize):
    panels, original_sha = read_units(root)
    specs = {}
    strings = {}
    for name, sides in panels.items():
        for lang, rows in sides.items():
            for i, unit in enumerate(rows):
                # Prior verse units use contiguous, non-overlapping chunks.
                raw = " ".join(unit["windows"])
                for (edge, scale), window in boundary_windows(raw).items():
                    normalized = normalize(window.text) if lang == "ar" else window.text
                    # A standalone diacritic must not change token positions.
                    if len(normalized.split()) != len(window.text.split()):
                        continue
                    key = (name, lang, i, edge, scale)
                    specs[key] = (window.text, normalized, window.span)
                    strings.setdefault(window.text, None)
                    strings.setdefault(normalized, None)
    if not strings:
        raise ValueError("No short windows")
    manifest = json_bytes({"pairs": {"windows": {"rows": [
        {"source": w, "target": w} for w in strings]}}})
    return panels, specs, list(strings), manifest, original_sha


def load_vectors(path, manifest, strings, *, prefix_count=None):
    raw = path.read_bytes()
    if prefix_count is not None:
        if not 0 < prefix_count < len(strings):
            raise ValueError("Invalid partial prefix count")
        # The full manifest still identifies the encoder input. Hash only
        # complete, validated prefix records, never an unfinished tail.
        raw = b"".join(raw.splitlines(keepends=True)[:prefix_count+1])
        if not raw.endswith(b"\n"):
            raise ValueError("Incomplete prefix record")
    records = [json.loads(line) for line in raw.splitlines()]
    header = dict(format="crispfolio-semantic-diagnostic-v1",
                  inputSha256=digest(manifest), modelSha256=MODEL,
                  prompt="query: ", count=len(strings),
                  sequenceSha256=digest(json_bytes(strings)))
    expected = len(strings) if prefix_count is None else prefix_count
    if len(records) != expected+1 or records[0] != header:
        raise ValueError("Wrong short-window vector identity")
    values = {}
    for i, (text, row) in enumerate(zip(strings, records[1:])):
        v = np.asarray(row["vector"], dtype=np.float64)
        if (row["index"] != i or row["truncated"] is not False
                or v.shape != (384,) or not np.isfinite(v).all()
                or abs(np.linalg.norm(v)-1) > 1e-4):
            raise ValueError("Invalid or truncated short vector")
        values[text] = v
    return values, digest(raw)


def selected_windows(specs, values, panel, lang, indices, normalized=False):
    remap = {i: new for new, i in enumerate(indices)}
    return {(remap[i], edge, scale): EncodedWindow(values[view[int(normalized)]], view[2])
            for (p, l, i, edge, scale), view in specs.items()
            if p == panel and l == lang and i in remap}


def cases(panels):
    for name, sides in panels.items():
        a = list(range(len(sides["ar"])))
        b = list(range(len(sides["la"])))
        for suffix, x, y in (
            ("intact", a, b),
            ("sourceOmissions", a[1:], b),
            ("targetOmissions", a, b[1:]),
            ("bothStaggered", a[1:], b[:-1]),
            ("disjointForward", a[:len(a)//2], b[-(len(b)//2):]),
            ("disjointReverse", a[-(len(a)//2):], b[:len(b)//2]),
            ("reversedTarget", a, b[::-1]),
        ):
            yield name+"/"+suffix, name, name, x, y
    # All directed distinct-panel negatives, not only convenient pairs.
    for a in panels:
        for b in panels:
            if a != b:
                yield "cross-work/"+a+"-"+b, a, b, list(range(len(panels[a]["ar"]))), list(range(len(panels[b]["la"])))


def cross_diagnostics(geometry, cross, raw, normalized):
    """Evaluator-only audit of known cross edges, never an input to scoring."""
    report = []
    for edge in sorted(cross):
        candidates = []
        for edges, g in geometry:
            if edge not in edges:
                continue
            # A true cross must be the off-diagonal in a three-edge proposal.
            left = sorted({i for i, _ in edges})
            right = sorted({j for _, j in edges})
            if edge in set(zip(left, right)):
                continue
            scales = {}
            for scale in (*map(str, WIDTHS), "clause"):
                def summarize(view):
                    evidence = view.evidence(edges, scale)
                    if evidence is None:
                        return None
                    features, spans = evidence
                    return dict(scores={k: v if np.isfinite(v) else None
                                        for k, v in features.items()}, spans=spans)
                scales[scale] = dict(raw=summarize(raw), normalized=summarize(normalized))
            candidates.append(dict(geometry={k: (v if isinstance(v, bool) or np.isfinite(v) else None)
                                             for k, v in g.items()}, scales=scales))
        report.append(dict(edge=edge, eligibleGeometryCount=len(candidates),
                           candidates=candidates))
    return report


def evaluate(root, vectorfile, *, first_panel_only=False):
    # Imports use the existing pinned raw/normalized replay and prior baseline.
    import benchmark_boundary_bridge as prior
    import benchmark_paragraph_splits as old
    from prepare_boundary_bridge_panels import load_bundle, normalize_arabic
    from semantic_boundary_bridge import extend_bridges

    development = (ROOT / "boundary-bridge-development.json").read_bytes()
    qualification = json.loads((ROOT / "boundary-bridge-qualification.json").read_text())
    if digest(development) != qualification["developmentReceiptSha256"]:
        raise ValueError("Prior bridge policy digest mismatch")
    frozen_bridge = json.loads(development)["selected"]

    panels, specs, strings, manifest, original_sha = build(root, normalize_arabic)
    prefix_count = None
    if first_panel_only:
        first = next(iter(panels))
        panels = {first: panels[first]}
        specs = {k:v for k,v in specs.items() if k[0] == first}
        needed = {w for entry in specs.values() for w in entry[:2]}
        prefix_count = len(needed)
        if set(strings[:prefix_count]) != needed:
            raise ValueError("First-panel inputs are not a contiguous prefix")
    values, vector_sha = load_vectors(vectorfile, manifest, strings, prefix_count=prefix_count)
    previous_panels, old_audit = load_bundle(root, "fresh")
    rows = {}
    for name, a, b, ii, jj in cases(panels):
        def get(panel, side, indices, normalized=False):
            raw = previous_panels[panel+("-norm" if normalized else "")][side]
            units = panels[panel][("ar", "la")[side]]
            if len(raw) != len(units) or any(r != frozenset(u["refs"])
                                            for (r, _), u in zip(raw, units)):
                raise ValueError("Prior view membership/order mismatch")
            result = [raw[i] for i in indices]
            if a != b and side == 1: # evaluator only; matcher gets vectors
                result = [(frozenset("other:"+r for r in refs), v) for refs, v in result]
            return result
        ra, rb = get(a, 0, ii), get(b, 1, jj)
        na, nb = get(a, 0, ii, True), get(b, 1, jj, True)
        _, _, base, previous, geometry = prior.prepare(ra, rb)
        if frozen_bridge is not None:
            previous = extend_bridges(base, previous, geometry, frozen_bridge)
        _, _, norm_base, _, _ = prior.prepare(na, nb)
        rv = View(selected_windows(specs, values, a, "ar", ii),
                  selected_windows(specs, values, b, "la", jj), len(ii), len(jj))
        nv = View(selected_windows(specs, values, a, "ar", ii, True),
                  selected_windows(specs, values, b, "la", jj, True), len(ii), len(jj))
        raw_short = corroborate(base, previous, geometry, rv, rv, POLICY)
        norm_short = corroborate(base, previous, geometry, nv, nv, POLICY)
        result = corroborate(base, previous, geometry, rv, nv, POLICY)
        gold = prior.gold_edges(ra, rb)
        cross = {(i, j) for i, (r, _) in enumerate(ra)
                 for j, (s, _) in enumerate(rb) if "cross" in r and "cross" in s}
        rows[name] = dict(rawReciprocal=old.metrics(base, ra, rb),
                          normalizedReciprocal=old.metrics(norm_base, ra, rb),
                          previous=old.metrics(previous, ra, rb),
                          rawShort=old.metrics(raw_short, ra, rb),
                          normalizedShort=old.metrics(norm_short, ra, rb),
                          consensus=old.metrics(result, ra, rb),
                          addedWrong=len((result-previous)-gold),
                          addedCorrect=len((result-previous)&gold),
                          crossBefore=len(previous&cross), crossAfter=len(result&cross),
                          crossGold=len(cross),
                          knownCrossDiagnostics=cross_diagnostics(geometry, cross, rv, nv)
                          if name.endswith("/intact") else [])
    def comparison(key):
        return old.totals({name: row[key] for name, row in rows.items()})
    out = {name: comparison(name) for name in
           ("rawReciprocal", "normalizedReciprocal", "previous", "rawShort", "normalizedShort", "consensus")}
    added_wrong = sum(row["addedWrong"] for row in rows.values())
    added_correct = sum(row["addedCorrect"] for row in rows.values())
    return dict(mode="exploratory-replay", rule=RULE, policy=vars(POLICY),
                priorUnitsSha256=original_sha, priorAudit=old_audit,
                priorBridgePolicySha256=digest(development),
                inputSha256=digest(manifest), modelSha256=MODEL,
                vectorSha256=vector_sha, manifestUniqueWindows=len(strings),
                uniqueVectors=len(values), partialFirstPanel=first_panel_only,
                truncatedVectors=0, **out,
                addedCorrect=added_correct, addedWrong=added_wrong,
                strictIncrementalSafety=added_wrong == 0,
                safetyVsReciprocal=old.safe(
                    {n:r["consensus"] for n,r in rows.items()},
                    {n:r["rawReciprocal"] for n,r in rows.items()}),
                qualifies=False, readerPromotion=False, scenarios=rows)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=("prepare", "replay"))
    parser.add_argument("root", type=Path)
    parser.add_argument("file", type=Path, help="manifest output or encoded JSONL")
    parser.add_argument("--first-panel-only", action="store_true",
                        help="Verify and replay just the first complete prefix (not qualification)")
    args = parser.parse_args()
    if args.mode == "prepare":
        if args.first_panel_only:
            parser.error("--first-panel-only applies only to replay")
        from prepare_boundary_bridge_panels import normalize_arabic
        _, _, strings, manifest, sha = build(args.root, normalize_arabic)
        args.file.parent.mkdir(parents=True, exist_ok=True)
        args.file.write_bytes(manifest)
        result = dict(mode="prepare", priorUnitsSha256=sha,
                      inputSha256=digest(manifest), uniqueWindows=len(strings),
                      qualification=False)
    else:
        result = evaluate(args.root, args.file, first_panel_only=args.first_panel_only)
    print(json.dumps(result, indent=2, allow_nan=False))


if __name__ == "__main__":
    main()
