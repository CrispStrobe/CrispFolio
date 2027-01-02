"""Local editorial-segment references for LDLT Bellum Alexandrinum.
Do not treat matching addresses as word links or independent sentence gold.
No text is published by this tool; the output is a local scratch file.
"""
import argparse
import hashlib
import json
from pathlib import Path
import xml.etree.ElementTree as ET

REPO = "https://github.com/Library-of-Digital-Latin-Texts/balex"
REVISION = "0e6ee82976a6ffeff41b5515594826719bfdfb0f"
LICENCE = "CC-BY-SA-4.0"
GRANT = "https://creativecommons.org/licenses/by-sa/4.0/legalcode"
NS = {"t": "http://www.tei-c.org/ns/1.0"}
FILES = (
    ("ldlt-balex.xml", 1123840, "3591fc0db9d0e8e5c2943850e65221a1705b7487abc032c9c28e6d533888d46f"),
    ("translation.xml", 156666, "a7c857e9ea791b3c033b45bce5b8a1bdc0c292dd491e6cf7a93e09cc8d3924a7"),
)


def tag(node):
    return node.tag.rsplit("}", 1)[-1]


def reading(node):
    """Only the selected reading, not apparatus or editorial commentary."""
    kind = tag(node)
    if kind in {"note", "rdg", "surplus", "anchor", "ptr", "witDetail", "lacunaEnd"}:
        return ""
    if kind == "gap":
        raise ValueError("gap")
    if kind == "app":
        lem = node.findall("t:lem", NS)
        if len(lem) != 1:
            raise ValueError("ambiguous apparatus")
        return reading(lem[0])
    if kind not in {"seg", "lem", "hi", "supplied", "sic", "ref", "name", "foreign"}:
        raise ValueError("unknown reading element")
    return (node.text or "") + "".join(reading(child) + (child.tail or "") for child in node)


def segments(root):
    grants = root.findall("./t:teiHeader//t:licence", NS)
    if len(grants) != 1 or grants[0].get("target") != GRANT:
        raise ValueError("Unexpected edition grant")
    body = root.findall("./t:text/t:body/t:div[@type='edition']", NS)
    if len(body) != 1:
        raise ValueError("Expected one edition")
    out = {}
    for para in body[0].findall(".//t:p[@n]", NS):
        for seg in para.findall("t:seg[@n]", NS):
            key = tuple(int(v) for v in (para.get("n"), seg.get("n")))
            if any(v < 1 for v in key) or key in out:
                raise ValueError("Invalid or duplicate segment")
            out[key] = seg
    if len(out) != len(body[0].findall(".//t:seg[@n]", NS)):
        raise ValueError("Unaccounted numbered segments")
    return out


def convert(a, b):
    # A missing segment could shift subsequent local numbering. Hold its
    # whole paragraph, rather than matching other labels by assumption.
    differing = sorted({key[0] for key in a.keys() ^ b.keys()})
    rows, held = [], []
    for key in sorted(a.keys() | b.keys()):
        ref = ".".join(map(str, key))
        if key[0] in differing:
            held.append({"ref": ref, "reason": "paragraph segment sets differ"})
            continue
        try:
            source, target = (" ".join(reading(s).split()) for s in (a[key], b[key]))
            if not source or not target:
                raise ValueError("empty reading")
        except ValueError as exc:
            held.append({"ref": ref, "reason": str(exc)})
            continue
        rows.append({"ref": ref, "source": source, "target": target, "sure": [], "possible": []})
    # Contiguous chapter-disjoint partitions. If exact normalized text repeats
    # across them, hold both occurrences rather than leaking it across sets.
    dev = [r for r in rows if int(r["ref"].split(".")[0]) <= 39]
    test = [r for r in rows if int(r["ref"].split(".")[0]) > 39]
    repeated = {
        key: {r[key] for r in dev} & {r[key] for r in test} for key in ("source", "target")
    }
    def keep(split):
        out = []
        for r in split:
            if any(r[key] in repeated[key] for key in repeated):
                held.append({"ref": r["ref"], "reason": "cross-split exact duplicate"})
            else:
                out.append(r)
        return out
    dev, test = keep(dev), keep(test)
    return {
        "repository": REPO, "revision": REVISION, "licence": LICENCE,
        "inputs": [{"file": name, "bytes": n, "sha256": sha} for name, n, sha in FILES],
        "sourceSegments": len(a), "targetSegments": len(b),
        "heldParagraphs": differing, "held": sorted(held, key=lambda x: tuple(map(int, x["ref"].split(".")))),
        "development": dev, "test": test,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    roots = []
    for name, n, sha in FILES:
        raw = (args.directory / name).read_bytes()
        if len(raw) != n or hashlib.sha256(raw).hexdigest() != sha:
            raise ValueError(f"Unverified input: {name}")
        roots.append(segments(ET.fromstring(raw)))
    result = convert(*roots)
    if (result["sourceSegments"], result["targetSegments"]) != (338, 337):
        raise ValueError("Unexpected segment census")
    raw = json.dumps(result, ensure_ascii=False, sort_keys=True, separators=(",", ":")).encode()
    args.output.write_bytes(raw)
    audit = {k: v for k, v in result.items() if k not in {"development", "test"}}
    audit.update(developmentRows=len(result["development"]), testRows=len(result["test"]),
                 convertedBytes=len(raw), convertedSha256=hashlib.sha256(raw).hexdigest())
    print(json.dumps(audit, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
