"""Extract local section-address references from the 1923 Falconer editions.

References are edition-level proxies, not independently annotated sentence or
word alignments. No text is committed or uploaded.
"""
import argparse
import hashlib
import json
from pathlib import Path
import xml.etree.ElementTree as ET

REPO = "https://github.com/PerseusDL/canonical-latinLit"
REV = "b90cd90b1721c76bbf692540a9d006a2373c1e8a"
NS = {"t": "http://www.tei-c.org/ns/1.0"}
FILES = (
    ("phi0474.phi052.perseus-lat2.xml", 95199, "31822cc94664b55dda848888c96d3fed7e0e3630b9cd3d70ef9a79a201b72426"),
    ("phi0474.phi052.perseus-eng2.xml", 131716, "11a5a71567491cbd41e9e1204500aa0c19b56786d2aa5e1e82ebc623f4a91d02"),
)


def local(tag):
    return tag.rsplit("}", 1)[-1]


def reading(element):
    kind = local(element.tag)
    if kind in {"note", "pb", "milestone", "label", "bibl"}:
        return ""
    if kind not in {"div", "p", "said", "foreign", "q", "title", "quote", "l",
                    "gloss", "emph", "cit", "reg"}:
        raise ValueError(f"Unknown text structure {kind}")
    out = element.text or ""
    for child in element:
        value = reading(child)
        if local(child.tag) in {"p", "said", "quote", "l"}:
            value = " " + value + " "
        out += value + (child.tail or "")
    return out


def sections(root, name):
    licences = root.findall("./t:teiHeader//t:licence", NS)
    if len(licences) != 1 or licences[0].get("target") != "https://creativecommons.org/licenses/by-sa/4.0/":
        raise ValueError("Edition licence not verified")
    bodies = root.findall("./t:text/t:body/t:div", NS)
    if len(bodies) != 1 or bodies[0].get("n") != "urn:cts:latinLit:" + name[:-4]:
        raise ValueError("Unexpected edition identity")
    expected = "edition" if name.endswith("lat2.xml") else "translation"
    if bodies[0].get("type") != expected:
        raise ValueError("Unexpected edition type")
    out = {}
    for s in bodies[0].findall("t:div", NS):
        if s.get("subtype") != "section":
            raise ValueError("Unexpected division")
        n = int(s.get("n"))
        if n in out:
            raise ValueError("Duplicate section")
        text = " ".join(reading(s).split())
        if not text:
            raise ValueError("Empty reading")
        out[n] = text
    if list(out) != list(range(1, 105)):
        raise ValueError("Unexpected or out-of-order section census")
    return out


def convert(directory):
    sources = []
    for name, size, digest in FILES:
        raw = (directory / name).read_bytes()
        if len(raw) != size or hashlib.sha256(raw).hexdigest() != digest:
            raise ValueError(f"Unverified source {name}")
        sources.append(sections(ET.fromstring(raw), name))
    a, b = sources
    return {
        "repository": REPO, "revision": REV, "licence": "CC-BY-SA-4.0",
        "edition": "W. A. Falconer, 1923 printing, 1927 reprint",
        "inputs": [{"file": name, "bytes": size, "sha256": sha} for name, size, sha in FILES],
        "rows": [{"ref": str(i), "source": a[i], "target": b[i], "sure": [], "possible": []}
                 for i in a],
    }


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("directory", type=Path)
    p.add_argument("output", type=Path)
    args = p.parse_args()
    result = convert(args.directory)
    raw = json.dumps(result, ensure_ascii=False, sort_keys=True, separators=(",", ":")).encode()
    args.output.write_bytes(raw)
    audit = {k: v for k, v in result.items() if k != "rows"}
    audit.update(rows=len(result["rows"]), convertedBytes=len(raw), convertedSha256=hashlib.sha256(raw).hexdigest())
    print(json.dumps(audit, indent=2))


if __name__ == "__main__":
    main()
