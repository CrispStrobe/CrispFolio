"""Audit literal reference candidates for the Judaica supplement.

Run python tool/tc_supplement_paths.py SUPPLEMENT_PAYLOADS EARLIER_PAYLOADS.
Use --write only after reviewing a changed source, schema or comparison policy.
Every published match needs a unique, nonempty address in both installed packs.
"""
import argparse
from collections import Counter, defaultdict
from hashlib import sha256
from html import unescape
from itertools import combinations
import json
from pathlib import Path
import re

TOOL = Path(__file__).resolve().parent
REGISTRIES = ("tc_supplement", "torahcloud_editions", "judaica_witnesses")
OUTPUT = TOOL / "tc_supplement_paths.json"
ORDER = ("he", "en", "de")

# The German edition separates the gloss on Gen 16:13 and the closing
# comment on Gen 18:16 into 48.21. Both peers include them in 48.20.
GERMAN_SPLIT = ("sefaria-tc-5eebbb6d482d-de", (48, 21))
NOTES = re.compile(r'<sup\b[^>]*>.*?</sup>|<i class="footnote">(?:[^<]|<(?!/?i\b)|<i\b[^>]*>[^<]*</i>)*</i>', re.S)
COUNTER = re.compile(r"<small>(?:[א-ט]|[י-צ][א-ט]?)</small>")


def digest(data):
    return sha256(data).hexdigest()


def leaves(node, path=()):
    if isinstance(node, str):
        yield path, node
    elif isinstance(node, (dict, list)):
        entries = node.items() if isinstance(node, dict) else enumerate(node, 1)
        for key, child in entries:
            yield from leaves(child, path + (key,))
    elif node is not None and node is not False:
        raise ValueError("unexpected source node")


def address(path):
    # The reader counts original array slots and trims or omits object keys.
    return ".".join(str(key).strip() for key in path if str(key).strip())


def schema(doc):
    names, tree = doc.get("sectionNames"), doc.get("schema")
    # Daf uses special addressing and comment aggregation. No such texts here.
    if isinstance(names, list) and names and all(isinstance(n, str) and n.strip() for n in names):
        if names[0] == "Daf":
            return None
    elif not (isinstance(tree, dict) and tree.get("nodes")):
        return None
    return (names, tree, doc.get("addressTypes"))


def inspect(doc):
    paths = {}
    ambiguous = set()
    for path, text in leaves(doc["text"]):
        plain = unescape(re.sub(r"<[^>]*>", "", COUNTER.sub(" ", NOTES.sub("", text))))
        if not any(c.isalnum() or c == "⁊" for c in plain):
            continue
        ref = address(path)
        if not ref or ref in paths or re.search(r"~[0-9]+$|[\r\n]", ref):
            ambiguous.add(ref)
        # Keep numeric-only headings visible to the exclusion policy.
        paths[ref] = (path, any(c.isalpha() for c in plain))
    return schema(doc), paths, ambiguous


def load(root, row):
    raw = (root / row["path"]).read_bytes()
    if digest(raw) != row["sha256"] or len(raw) != row["bytes"]:
        raise ValueError("payload drift " + row["id"])
    doc = json.loads(raw)
    if (doc["title"] != row["title"] or doc["versionTitle"] != row["version"]
            or doc["language"] != row.get("export_language", row["language"])
            or doc.get("actualLanguage", doc["language"]) != row["language"]):
        raise ValueError("edition identity drift " + row["id"])
    return inspect(doc)


def compare(a, b, left, right):
    """Use a language-stable ordering, with Hebrew first and German last."""
    sa, x, ax = left
    sb, y, ay = right
    shared = x.keys() & y.keys()
    ambiguous = {k for k in shared if k in ax or k in ay or x[k][0] != y[k][0]}
    numeric = {k for k in shared if not x[k][1] or not y[k][1]}
    # A translated leaf outside its source's address space can signal a
    # shifted split. Hold all shared siblings unless a narrower boundary
    # was independently checked. Missing translations never shift numbering.
    splits, held = set(), set()
    for ref in y.keys() - x.keys():
        path = y[ref][0]
        if (b["id"], path) == GERMAN_SPLIT:
            held.add("48.20")
        else:
            splits.add(path[:-1])
    held.update(k for k in shared if y[k][0][:-1] in splits)
    excluded = shared & (ambiguous | numeric | held)
    same = bool(sa and sa == sb)
    candidates = shared - excluded if same else set()
    if not same:
        coverage = "schema-review"
    elif ambiguous:
        coverage = "ambiguous"
    elif not shared:
        coverage = "disjoint"
    elif x.keys() == y.keys() and not excluded:
        coverage = "identical"
    else:
        coverage = "partial"
    return dict(left=a["id"], right=b["id"], work=a["work"],
                left_language=a["language"], right_language=b["language"],
                left_segments=a["nonempty_segments"], right_segments=b["nonempty_segments"],
                left_addresses=len(x), right_addresses=len(y), common_reference_paths=len(shared),
                left_only=len(x) - len(shared), right_only=len(y) - len(shared),
                same_schema=same, coverage=coverage, ambiguous_paths=len(ambiguous),
                excluded_refs=sorted(excluded), candidate_paths=len(candidates),
                safe_literal=bool(candidates) and not excluded,
                safe_with_exclusions=bool(candidates) and bool(excluded))


def report(new, old, tool=TOOL):
    raw = {name: (tool / (name + ".json")).read_bytes() for name in REGISTRIES}
    rows = {name: json.loads(data)["works"] for name, data in raw.items()}
    new_ids = {r["id"] for r in rows["tc_supplement"]}
    groups = defaultdict(list)
    ids = set()
    for name in REGISTRIES:
        for r in rows[name]:
            if r["id"] in ids:
                raise ValueError("duplicate edition " + r["id"])
            ids.add(r["id"])
            if r["language"] in ORDER:
                groups[r["author"], r["work"], r["title"]].append(r)
    pairs, used = [], set()
    for key in sorted(groups):
        group = sorted(groups[key], key=lambda r: (ORDER.index(r["language"]), r["id"]))
        data = {}
        for a, b in combinations(group, 2):
            if a["language"] == b["language"] or not {a["id"], b["id"]} & new_ids:
                continue
            for r in (a, b):
                if r["id"] not in data:
                    data[r["id"]] = load(new if r["id"] in new_ids else old, r)
                used.add(r["id"])
            pairs.append(compare(a, b, data[a["id"]], data[b["id"]]))
    return dict(schema=1, registry_sha256={k: digest(v) for k, v in raw.items()},
                scope="Literal reference candidates only. No semantic or word alignment. Check unique populated references at runtime and always suppress excluded_refs.",
                summary=dict(pairs=len(pairs), coverage=dict(Counter(p["coverage"] for p in pairs)),
                             candidate_paths=sum(p["candidate_paths"] for p in pairs),
                             excluded=sum(len(p["excluded_refs"]) for p in pairs)),
                unpaired_supplement_ids=sorted(new_ids - used), pairs=pairs)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("supplement", type=Path)
    parser.add_argument("earlier", type=Path)
    parser.add_argument("--write", action="store_true")
    args = parser.parse_args()
    result = report(args.supplement, args.earlier)
    data = (json.dumps(result, indent=2, ensure_ascii=False) + "\n").encode()
    if args.write:
        OUTPUT.write_bytes(data)
    elif data != OUTPUT.read_bytes():
        raise ValueError("supplement comparison differs from the checked report")
    print(result["summary"])
