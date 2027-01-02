"""Build separate, locally encoded whole-work identity controls.

Source provenance and reading rules are inherited from the pinned excerpt
benchmark. Identity is not passage-level gold. Never publish source text.
"""
import argparse
import json
from pathlib import Path

from prepare_excerpt_comparability import NS, digest, verified, windows

# Development uses editions already examined during historical benchmark work.
# Qualification editions are disjoint from #277 and the development panel.
PANELS = {
    "development": ("alcorpus-albu-abbr", "alcorpus-ps-aris-caus",
                    "alcorpus-avic-gen", "alcorpus-aris-anim2"),
    "qualification": ("alcorpus-averiunior-int", "alcorpus-avic-log",
                      "alcorpus-avic-qual", "alcorpus-gazali-maqasid",
                      "alcorpus-ibntum-unione"),
}
GROUPS = 8
SAMPLES = 3


def sample(items):
    if len(items) < GROUPS:
        raise ValueError("Insufficient reading windows")
    result = []
    for i in range(GROUPS):
        lo, hi = len(items)*i//GROUPS, len(items)*(i+1)//GROUPS
        n = hi-lo
        picks = list(range(lo, hi)) if n <= SAMPLES else [
            lo+(n-1)*j//(SAMPLES-1) for j in range(SAMPLES)]
        result.append([items[j] for j in picks])
    return result


def prepare(source, split):
    registry = json.loads(Path(__file__).with_name("alcorpus_works.json").read_text())
    records = {r["id"]: r for r in registry["works"]}
    data, witnesses = {}, {}
    for work in PANELS[split]:
        data[work], witnesses[work] = {}, {}
        for lang in ("ar", "la"):
            r = records[work+"."+lang]
            raw = (source/(r["id"]+".xml")).read_bytes()
            root = verified(raw, r["bytes"], r["sha256"])
            body = root.find(NS+"text/"+NS+"body")
            if body is None:
                raise ValueError("Missing edition body")
            all_windows = windows(body, lang)
            groups = sample(all_windows)
            data[work][lang] = groups
            witnesses[work][lang] = {
                "id": r["id"], "sha256": r["sha256"], "bytes": r["bytes"],
                "credit": r["credit"], "fullWindows": len(all_windows),
                "sampledWindows": sum(map(len, groups)),
            }
    unique = list(dict.fromkeys(w for panel in data.values()
                               for side in panel.values() for g in side for w in g))
    enc = lambda x: json.dumps(x, ensure_ascii=False, separators=(",", ":")).encode()
    manifest = enc({"pairs": {"windows": {"rows": [
        {"source": w, "target": w} for w in unique]}}})
    units = enc(data)
    return manifest, units, {
        "split": split, "source": "Arabic and Latin Corpus v0.4.0",
        "revision": registry["revision"], "doi": "10.5281/zenodo.21065898",
        "licence": "CC-BY-SA-4.0", "witnesses": witnesses,
        "manifestSha256": digest(manifest), "unitsSha256": digest(units),
        "groupsPerSide": GROUPS, "maxWindowsPerGroup": SAMPLES,
        "windowWords": 32, "uniqueWindows": len(unique),
        "referenceType": "Work identity only; no exhaustive passage-null or alignment labels.",
    }


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("source", type=Path)
    p.add_argument("split", choices=PANELS)
    p.add_argument("out", type=Path)
    a = p.parse_args()
    m, u, audit = prepare(a.source, a.split)
    a.out.mkdir(parents=True, exist_ok=True)
    (a.out/"encoding.json").write_bytes(m)
    (a.out/"units.json").write_bytes(u)
    print(json.dumps(audit, indent=2))


if __name__ == "__main__":
    main()
