#!/usr/bin/env python3
"""Full-window robustness panels, including independent cross-work negatives."""
import argparse
import json
from pathlib import Path

from prepare_parallel_robustness import aristotle_panel, digest, json_bytes, pack, ugarit_english
from prepare_parallel_stress import ARISTOTLE_REV, HF, ROOT, checked, keyed, prepare, select


def german_analytics(directory):
    work = next(w for w in json.loads((ROOT / "aristotle_works.json").read_text())["works"]
                if w["id"] == "APr")
    sides, inputs = [], []
    for language in ("grc", "deu"):
        variant = work["variants"][language]
        rows = json.loads(checked(directory, f"APr-{language}.json", variant["bytes"], variant["sha256"]))
        if len(rows) != variant["rows"]:
            raise ValueError("Unexpected column census")
        sides.append(keyed((r["ref"], r["text"]) for r in rows))
        inputs.append(dict(url=HF+ARISTOTLE_REV+"/"+variant["file"], bytes=variant["bytes"],
                           sha256=variant["sha256"], licence=variant["licence"],
                           credit=variant["credit"], edition=variant["edition"]))
    return dict(id="APr-deu", pair="grc-deu", labelKind="shared Bekker-column proxy",
                availablePairs=len(sides[0]), inputs=inputs, rows=select(*sides, 8))


def add_cross_work_cases(directory, pairs):
    """Reuse exact windows; labels receive work prefixes only in the evaluator."""
    path = directory/"manifest.json"
    manifest = json.loads(path.read_bytes())
    original = {p["id"]: p for p in manifest["panels"]}
    for a, b in pairs:
        left, right = original[a], original[b]
        if left["pair"] != right["pair"]:
            raise ValueError("Cross-work pair has a different language pair")
        for p, q in ((left, right), (right, left)):
            source = [dict(u, ref=p["id"]+":"+u["ref"]) for u in p["cases"]["intact"][0]]
            target = [dict(u, ref=q["id"]+":"+u["ref"]) for u in q["cases"]["intact"][1]]
            if {r["ref"] for r in source} & {r["ref"] for r in target}:
                raise ValueError("Cross-work control is not disjoint")
            manifest["panels"].append(dict(id=p["id"]+"-vs-"+q["id"], pair=p["pair"],
                                           labelKind="different works, no expected edition links",
                                           availablePairs=0, selectedRefs=[],
                                           inputs=p["inputs"]+q["inputs"],
                                           cases={"cross-work": [source, target]}))
    path.write_bytes(json_bytes(manifest))


def sentence_qualification(directory):
    """New rows from the same independent annotation collections, not new works.

    Exclude every exact normalized source/target text from the six development
    panels. Keep unique text within the entire annotation file in each language.
    """
    from collections import Counter
    prior=prepare(directory)["panels"]+[aristotle_panel(directory,"Poet",8),ugarit_english(directory)]
    seen={" ".join(row[k].split()) for panel in prior for row in panel["rows"]
          for k in ("source","target")}
    panels=[]
    for language, size, sha in (
        ("eng",167981,"20f274234b87e05aa04b43f3f7f4a3069e24d792856bfd01f0c5cc5622e2ce45"),
        ("lat",51376,"281ba6e9b0e49d08c21d0b3b303b76c700dda9f8c098579521395a102a362978"),
    ):
        data=json.loads(checked(directory,f"grc-{language}-goldstandards.json",size,sha))
        if not all(row["alignment"] for row in data):
            raise ValueError("Missing independent annotation")
        norm=lambda s:" ".join(s.split())
        a,b=[Counter(norm(r[k]) for r in data) for k in ("grc",language)]
        eligible=[(str(i),r) for i,r in enumerate(data) if
                  a[norm(r["grc"])]==b[norm(r[language])]==1 and
                  norm(r["grc"]) not in seen and norm(r[language]) not in seen]
        source=keyed((i,r["grc"]) for i,r in eligible)
        target=keyed((i,r[language]) for i,r in eligible)
        selected=select(source,target,16)
        # Disjoint exact text between the two held-out samples too.
        seen.update(norm(r[k]) for r in selected for k in ("source","target"))
        original=next(p for p in prior if p["id"]=="ugarit-grc-"+language)
        panels.append(dict(id="ugarit-new-grc-"+language,pair="grc-"+language,
                           labelKind="independent paired sentences, disjoint rows; same annotation source",
                           availablePairs=len(eligible),inputs=original["inputs"],rows=selected))
    return panels


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("split", choices=("development", "qualification", "sentence-qualification"))
    parser.add_argument("input", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    if args.split == "development":
        panels = prepare(args.input)["panels"] + [aristotle_panel(args.input, "Poet", 8),
                                                  ugarit_english(args.input)]
        pairs = [("Mem", "Poet-eng")]
    elif args.split == "qualification":
        panels = [aristotle_panel(args.input, "DA", 8),
                  aristotle_panel(args.input, "APr", 8), german_analytics(args.input)]
        pairs = [("DA", "APr")]
    else:
        panels=sentence_qualification(args.input)
        pairs=[]
    pack(panels, args.output, "development" if args.split=="development" else "qualification")
    add_cross_work_cases(args.output, pairs)


if __name__ == "__main__":
    main()
