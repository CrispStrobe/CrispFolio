"""Generate review candidates from two pinned TEI editions. Never install links."""
import argparse
from collections import defaultdict
import json
from pathlib import Path

from alcorpus_find import verified_tei
from alcorpus_index import LICENSE, REGISTRY, REVISION
from mirror_alcorpus import NS, reading_text


def chapters(books):
    for i, book in enumerate(books, 1):
        for j, node in enumerate(book.findall("t:div[@type='chapter']", NS), 1):
            yield f"{i}.{j}", node


def bibliography(doc):
    refs = defaultdict(set)
    for entry in doc.findall(".//t:sourceDesc/t:bibl", NS):
        label = entry.get("{http://www.w3.org/XML/1998/namespace}id")
        description = " ".join(reading_text(entry).split())
        if not description:
            continue
        if label:
            refs["#" + label].add(description)
        if entry.get("type") in (None, "primary"):
            refs[None].add(description)
    return {k: next(iter(v)) for k, v in refs.items() if len(v) == 1}


def page_links(left, right, sources, targets):
    # A local XML ID only means something within its own document. The
    # caller must establish the same bibliography on both sides.
    def pages(ch, refs):
        return {(refs[p.get("edRef")], p.get("n")) for p in ch.findall(".//t:pb", NS)
                if p.get("edRef") in refs and p.get("n")}

    other = {key: pages(ch, targets) for key, ch in chapters(right)}
    for key, ch in chapters(left):
        source = pages(ch, sources)
        scores = {k: len(source & v) for k, v in other.items()}
        high = max(scores.values(), default=0)
        best = [k for k, v in scores.items() if v == high and high]
        yield dict(source=key, targets=best, shared=high, total=len(source),
                   review="unique" if len(best) == 1 else "ambiguous" if best else "gap")


def sequences(books, kind=None):
    def visit(parent, path):
        groups = defaultdict(list)
        for i, node in enumerate(parent.findall("t:div", NS), 1):
            name = node.get("type")
            if name and (not kind or name == kind):
                groups[name].append(node)
            yield from visit(node, path + [i])
        for name, nodes in groups.items():
            numbers = [n.get("n") for n in nodes]
            if len(nodes) >= 3 and numbers == list(map(str, range(1, len(nodes)+1))):
                yield dict(parent=path, kind=name,
                           words=[len(reading_text(n).split()) for n in nodes])

    for i, root in enumerate(books, 1):
        yield from visit(root, [i])


def profiles(left, right, source_type=None, target_type=None):
    """Compare sibling groups using total variation of normalized lengths."""
    candidates = []
    targets = list(sequences(right, target_type))
    for src in sequences(left, source_type):
        for dst in targets:
            a, b = src["words"], dst["words"]
            if len(a) != len(b) or min(a + b) == 0:
                continue
            na, nb = sum(a), sum(b)
            distance = sum(abs(x/na - y/nb) for x, y in zip(a, b)) / 2
            candidates.append(dict(source=src, target=dst, count=len(a),
                                   distance=round(distance, 6)))
    return sorted(candidates, key=lambda x: x["distance"])


def numbered(books, unit):
    items = defaultdict(list)
    path = ".//t:p" if unit == "p" else f".//t:milestone[@unit='{unit}']"
    for i, node in enumerate((n for b in books for n in b.findall(path, NS)), 1):
        if node.get("n"):
            items[node.get("n")].append(i)
    return items


def numbered_links(left, right, unit):
    a, b = numbered(left, unit), numbered(right, unit)
    return [dict(label=k, source=a.get(k, []), target=b.get(k, []),
                 review="unique" if len(a.get(k, [])) == len(b.get(k, [])) == 1 else "gap-or-duplicate")
            for k in dict.fromkeys([*a, *b])]


def load(root, registry, key):
    work, = (w for w in registry["works"] if w["id"] == key)
    return verified_tei(root, work)


def propose(root, source, target, mode, types=None):
    reg = json.loads(REGISTRY.read_text(encoding="utf-8"))
    if (reg["revision"], reg["licence"], reg["tier"]) != (REVISION, LICENSE, "B"):
        raise ValueError("unverified corpus release")
    if not source.endswith(".ar") or not target.endswith(".la"):
        raise ValueError("expected Arabic source and Latin translation")
    docs = [load(root, reg, k) for k in (source, target)]
    a, b = [doc.findall("t:text/t:body/t:div", NS) for doc in docs]
    if mode == "pages":
        left, right = map(bibliography, docs)
        common = set(left.values()) & set(right.values())
        if not common:
            raise ValueError("no shared page bibliography")
        rows = list(page_links(a, b, {k: v for k, v in left.items() if v in common}, right))
    elif mode == "profile":
        if types and len(types) != 2:
            raise ValueError("provide two TEI division types")
        rows = profiles(a, b, *(types or []))
    elif mode in ("p", "par", "chunk"):
        rows = numbered_links(a, b, mode)
    else:
        raise ValueError("unknown mode")
    return dict(revision=REVISION, source=source, target=target, mode=mode,
                types=types, status="candidates-only", rows=rows)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("snapshot", type=Path)
    parser.add_argument("source")
    parser.add_argument("target")
    parser.add_argument("mode", choices=["pages", "profile", "p", "par", "chunk"])
    parser.add_argument("--types", nargs=2)
    args = parser.parse_args()
    print(json.dumps(propose(args.snapshot, args.source, args.target, args.mode, args.types),
                     ensure_ascii=False, indent=2))
