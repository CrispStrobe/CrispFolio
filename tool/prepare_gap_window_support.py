"""Audit explicitly licensed Latin/English chapter witnesses for a local diagnostic.

Only local reading text is extracted. Chapter addresses are structural proxies,
not an independent gold translation alignment; no reader pin or distribution.
"""
import argparse
import hashlib
import json
from pathlib import Path
import xml.etree.ElementTree as ET

REPO = "PerseusDL/canonical-latinLit"
REV = "b90cd90b1721c76bbf692540a9d006a2373c1e8a"
NS = {"t": "http://www.tei-c.org/ns/1.0"}
LICENCE = "https://creativecommons.org/licenses/by-sa/4.0/"
PANELS = {
    "development": {
        "work": "Caesar, De bello Gallico, book 1", "translators": ["William Alexander McDevitte", "W. S. Bohn"],
        "id": "phi0448.phi001", "book": "1", "census": 54,
        "files": (
            ("lat", 692009, "56a4e44f8a0ba3416980ed6b8ae82d51a621b9c5288658fe7fa63d6d50e1edab", "8313007609bcfe2e37ddc1296ff958fc8e1f779f"),
            ("eng", 658664, "fa4aa7c8892d986e6a12660c39ff2906d7295a7fee915fc2e23cf54d65b52d7c", "6426c3511e11c1b2a658f61fcb57577b6f673f45"),
        ),
    },
    "qualification": {
        "work": "Tacitus, Germania", "translators": ["Alfred John Church", "William Jackson Brodribb"],
        "id": "phi1351.phi002", "book": None, "census": 46,
        "files": (
            ("lat", 72808, "ecc70d87e3f8d6ef00ed30e8bf41ecd85841fcc8852b8e1884cb979b7f9f74a1", "d728544bca1c366d0e0b0b770b82725c09932f50"),
            ("eng", 65841, "c417d45d26f075c13e2072d5523bdd3fa12a8c46b5decb0cc825f4532c2e3d31", "fc17bbe981e7a27a883ca309100ecf0562e4f5ff"),
        ),
    },
}
READING_POLICY = "First twelve numbered chapters; retain inline name, date, quotation, emphasis and additions; exclude headings, notes and page/line markers; separate paragraphs and section divs; normalize whitespace."
SAMPLE = 12


def local(tag):
    return tag.rsplit("}", 1)[-1]


def reading(element):
    tag = local(element.tag)
    if tag in {"head", "note", "pb", "lb", "milestone"}:
        return ""
    if tag not in {"div", "p", "name", "placeName", "date", "add", "q", "emph"}:
        raise ValueError(f"Unreviewed tag {tag}")
    text = element.text or ""
    for child in element:
        value = reading(child)
        if local(child.tag) in {"div", "p"}:
            value = " " + value + " "
        text += value + (child.tail or "")
    return text


def convert(panel, directory):
    spec = PANELS[panel]
    sides, inputs = [], []
    for lang, size, digest, blob in spec["files"]:
        edition = f'{spec["id"]}.perseus-{lang}2'
        name = f"{edition}.xml"
        raw = (directory / name).read_bytes()
        if (len(raw), hashlib.sha256(raw).hexdigest(),
                hashlib.sha1(f"blob {len(raw)}\0".encode() + raw).hexdigest()) != (size, digest, blob):
            raise ValueError(f"Unverified edition {name}")
        root = ET.fromstring(raw)
        licences = root.findall("./t:teiHeader//t:licence", NS)
        bodies = root.findall("./t:text/t:body/t:div", NS)
        if (len(licences) != 1 or licences[0].get("target") != LICENCE
                or len(bodies) != 1
                or bodies[0].get("type") != ("edition" if lang == "lat" else "translation")
                or bodies[0].get("{http://www.w3.org/XML/1998/namespace}lang") != lang):
            raise ValueError("Edition or licence mismatch")
        if lang == "eng":
            editors = {" ".join("".join(e.itertext()).split()) for e in root.findall("./t:teiHeader//t:editor", NS)}
            if not set(spec["translators"]) <= editors:
                raise ValueError("Translator mismatch")
        group = bodies[0]
        if spec["book"] is not None:
            books = [d for d in group.findall("./t:div", NS)
                     if d.get("subtype") == "book" and d.get("n") == spec["book"]]
            if len(books) != 1:
                raise ValueError("Book mismatch")
            group = books[0]
        chapters = group.findall("./t:div", NS)
        if (any(c.get("subtype") != "chapter" for c in chapters)
                or [c.get("n") for c in chapters] != [str(i) for i in range(1, spec["census"] + 1)]):
            raise ValueError("Chapter order or census mismatch")
        selected = {}
        for c in chapters[:SAMPLE]:
            ref = ((spec["book"] + ".") if spec["book"] else "") + c.get("n")
            text = " ".join(reading(c).split())
            if not text:
                raise ValueError("Empty reading")
            selected[ref] = text
        sides.append(selected)
        inputs.append({"file": f'data/{spec["id"].replace(".", "/")}/{name}', "bytes": size,
                       "sha256": digest, "gitBlob": blob})
    source, target = sides
    if list(source) != list(target):
        raise ValueError("Reference mismatch")
    return {"repository": REPO, "revision": REV, "licence": "CC-BY-SA-4.0", "tier": "B",
            "panel": panel, "work": spec["work"], "translators": spec["translators"],
            "inputs": inputs, "availableChapters": spec["census"], "readingPolicy": READING_POLICY,
            "rows": [{"ref": r, "source": source[r], "target": target[r]} for r in source]}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("panel", choices=PANELS)
    parser.add_argument("directory", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    result = convert(args.panel, args.directory)
    raw = json.dumps(result, ensure_ascii=False, sort_keys=True, separators=(",", ":")).encode()
    args.output.write_bytes(raw)
    audit = {k: v for k, v in result.items() if k != "rows"}
    audit.update(sampleRefs=[row["ref"] for row in result["rows"]], convertedBytes=len(raw),
                 convertedSha256=hashlib.sha256(raw).hexdigest())
    print(json.dumps(audit, indent=2))


if __name__ == "__main__":
    main()
