"""Count supplied Arabic marks by explicit TEI structural strata.

No inference of poetic meter, authorship, vocalization quality or gold labels.
Never count alternate editorial readings or include notes in the denominator.
"""
import argparse
from collections import Counter
import hashlib
import json
from pathlib import Path
import re
import xml.etree.ElementTree as ET

from alcorpus_marks import LETTER, PATTERNS, WORD
from alcorpus_index import REGISTRY, rows, REVISION, LICENSE
from alcorpus_supplement_index import REGISTRY as SUPPLEMENT, REVISION as DCGAS_REVISION, rows as supplement_rows
from dcgas_index import records as dcgas_base_records, REVISION as DCGAS_BASE_REVISION

STRATA = ("prose", "verse", "paratext", "other")
PARATEXT = {"head", "front", "back", "fw", "label", "titlePage", "opener", "closer"}
VERSE = {"lg", "l"}
OTHER = {"table", "row", "cell", "list", "item", "ab"}
BLOCK = PARATEXT | VERSE | OTHER | {"p", "div", "body", "text"}
SKIP = {"note", "figure", "listApp", "rdg"}


def strata(raw):
    root = ET.fromstring(raw)
    # DCGAS contains a documented malformed namespace URI in one pinned
    # upstream file. Use local names without rewriting any source bytes.
    text = next((x for x in root if x.tag.rsplit("}", 1)[-1] == "text"), None)
    if (root.tag.rsplit("}", 1)[-1] != "TEI" or text is None
            or not any(x.tag.rsplit("}", 1)[-1] == "body" for x in text)):
        raise ValueError("missing TEI text/body")
    counters = {k: Counter(dict(words=0, **dict.fromkeys(PATTERNS, 0))) for k in STRATA}
    fragments = []
    active = None

    def flush():
        nonlocal fragments
        if fragments:
            for word in WORD.findall("".join(fragments)):
                if not re.search(LETTER, word):
                    continue
                counters[active]["words"] += 1
                for key, pattern in PATTERNS.items():
                    counters[active][key] += int(pattern.search(word) is not None)
        fragments = []

    def emit(value, kind):
        nonlocal active
        if not value:
            return
        if kind != active:
            flush()
            active = kind
        fragments.append(value)

    def visit(node, kind, in_other=False):
        tag = node.tag.rsplit("}", 1)[-1]
        if tag in SKIP:
            return
        if tag in BLOCK:
            flush()
        if tag in PARATEXT:
            kind = "paratext"
        elif tag in VERSE and kind != "paratext":
            kind = "verse"
        elif tag in OTHER and kind not in ("verse", "paratext"):
            kind = "other"
            in_other = True
        elif tag == "p" and kind not in ("verse", "paratext") and not in_other:
            # A paragraph inside a table/list is still non-prose.
            kind = "prose"
        if tag == "app":
            lemmas = [c for c in node if c.tag.rsplit("}", 1)[-1] == "lem"]
            if len(lemmas) == 1:
                visit(lemmas[0], kind, in_other)
        elif tag == "choice":
            # Exactly the same preference as the ordinary ALCorpus reading.
            chosen = next((c for c in node if c.tag.rsplit("}", 1)[-1] in
                           {"sic", "orig", "abbr"}), next(iter(node), None))
            if chosen is not None:
                visit(chosen, kind, in_other)
        else:
            emit(node.text, kind)
            for child in node:
                visit(child, kind, in_other)
                emit(child.tail, kind)
        if tag in BLOCK:
            flush()

    # Start with "other": direct text not explicitly in a prose paragraph
    # (or in a TEI verse or paratext element) remains unclassified.
    visit(text, "other")
    flush()
    return {k: dict(v) for k, v in counters.items()}


def verified(root, info):
    path = (root / info["path"]).resolve()
    if not path.is_relative_to(root.resolve()):
        raise ValueError("invalid witness path")
    data = path.read_bytes()
    if len(data) != info["bytes"] or hashlib.sha256(data).hexdigest() != info["sha256"]:
        raise ValueError("witness changed: " + info["id"])
    return strata(data)


def report(alc, dcgas, dcgas_base=None, full=None, full_receipt=None, full_revision=None):
    reg = json.loads(REGISTRY.read_bytes())
    list(rows(reg))
    list(supplement_rows())
    supplement = json.loads(SUPPLEMENT.read_bytes())
    groups = [
        ("ALCorpus", REVISION, alc, [w for w in reg["works"] if w["language"] == "ar"]),
        ("DCGAS", DCGAS_REVISION, dcgas, [r["variants"] for r in supplement["records"]
                                          if r["variants"]["language"] == "ar"]),
    ]
    if dcgas_base is not None:
        groups.append(("DCGAS base", DCGAS_BASE_REVISION, dcgas_base,
                       [v for *_, v in dcgas_base_records()]))
    if full is not None:
        if full_receipt is None or not re.fullmatch(r"[a-f0-9]{40}", full_revision or ""):
            raise ValueError("full DCGAS needs immutable receipt and revision")
        receipt = json.loads(full_receipt.read_bytes())
        pins_path = REGISTRY.with_name("dcgas_full_pins.json")
        pins = json.loads(pins_path.read_bytes())
        if (receipt["release_id"] != hashlib.sha256(pins_path.read_bytes()).hexdigest()
                or receipt["count"] != len(receipt["records"]) or receipt["count"] != len(pins["pins"])):
            raise ValueError("full DCGAS receipt does not match local review")
        expected = {p["sha256"]: p["bytes"] for p in pins["pins"]}
        seen = set()
        for rec in receipt["records"]:
            v = rec["variants"]
            if v["sha256"] in seen or expected.get(v["sha256"]) != v["bytes"]:
                raise ValueError("full DCGAS pin mismatch")
            seen.add(v["sha256"])
        new_ar = [r["variants"] for r in receipt["records"] if r["variants"]["language"] == "ar"]
        if any((w["licence"], w["tier"]) not in ((LICENSE, "B"), ("CC-BY-4.0", "A")) for w in new_ar):
            raise ValueError("unexpected full DCGAS Arabic licence")
        for licence, tier in ((LICENSE, "B"), ("CC-BY-4.0", "A")):
            group = [w for w in new_ar if (w["licence"], w["tier"]) == (licence, tier)]
            if group:
                groups.append(("DCGAS full additions " + tier, full_revision, full, group))
    outputs = []
    for name, revision, root, witnesses in groups:
        results = []
        totals = {k: Counter(dict(words=0, **dict.fromkeys(PATTERNS, 0))) for k in STRATA}
        for w in witnesses:
            counts = verified(root, w)
            for kind, values in counts.items():
                totals[kind].update(values)
            results.append({"id": w["id"], "sha256": w["sha256"], "strata": counts})
        outputs.append({"source": name, "revision": revision, "licence": witnesses[0]["licence"], "tier": "A" if witnesses[0]["licence"] == "CC-BY-4.0" else "B", "editions": results,
                        "totals": {k: dict(v) for k, v in totals.items()}})
    return {"schema": 1, "licence": "CC-BY-SA-4.0", "tier": "B",
            "method": "explicit TEI structure; untagged verse not identified; excludes notes/figures/apparatus alternatives; source preference in choice; approximate Arabic word counts",
            "not_gold": True,
            "credit": "ALCorpus v0.4.0, Dag Nikolaus Hasse et al., https://doi.org/10.5281/zenodo.21065898; DCGAS, individual credits in alcorpus_supplement.json",
            "corpora": outputs}


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("alcorpus", type=Path)
    p.add_argument("dcgas", type=Path)
    p.add_argument("--dcgas-base", type=Path)
    p.add_argument("--full", type=Path)
    p.add_argument("--full-receipt", type=Path)
    p.add_argument("--full-revision")
    args = p.parse_args()
    print(json.dumps(report(args.alcorpus, args.dcgas, args.dcgas_base, args.full,
                            args.full_receipt, args.full_revision), ensure_ascii=False, indent=2, sort_keys=True))
