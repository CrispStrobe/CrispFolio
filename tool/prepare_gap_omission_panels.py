"""Audit pinned Perseus witnesses for independent omission-margin panels.

The extracted reading text is local only. Addresses are editorial proxies,
not adjudicated alignment gold. No text redistribution or reader pin.
"""
import argparse
import hashlib
import json
from pathlib import Path
import xml.etree.ElementTree as ET

from prepare_xenophon_retrieval import NS, REPO, REV, local

# Local files independently matched to the Git blob IDs in the pinned tree.
PANELS = {
    "development": {
        "work": "Plutarch, Lycurgus", "translator": "Bernadotte Perrin",
        "id": "tlg0007.tlg004", "chapters": 5, "census": 153, "sample": 26,
        "files": (
            ("grc", 156510, "e19fa1fe43c789f14eee24f047c49e43a3ed59552b1d57e57dc05331b2ff823e", "d2d80ded617f8ab24becc37e7c2ed57ff398fe1f"),
            ("eng", 112585, "87fc9b4652e4897a5b56b03e929cb9e4888502ea83b073a610e293c72d9a6c9c", "cc1baa96ed2e491a3ad7411266d461e77b2b8a0b"),
        ),
    },
    "qualification": {
        "work": "Lysias, In Defense of Mantitheus", "translator": "W.R.M. Lamb",
        "id": "tlg0540.tlg016", "chapters": None, "census": 21, "sample": 21,
        "files": (
            ("grc", 24873, "cbfee6729fafdd128b12f75d495828372b545849a7729e37f989704d141cda0e", "8da67d228dea19f19da37f8cfd72a151d332b0ce"),
            ("eng", 16716, "f45c01b42f9708648152646272f434ca48cfeda76950601c94a9148eca3c9843", "3da0b7201bf3e27b3c69b27194a605a425535891"),
        ),
    },
}
READING_POLICY = (
    "Omit notes, page breaks, milestones, heads, speaker/document labels, deleted readings and bibliographic annotations; "
    "retain additions, quotations, foreign words, glosses and inline reading markup; normalize whitespace."
)


def reading(element):
    name = local(element.tag)
    if name in {"note", "pb", "milestone", "head", "label", "del", "bibl"}:
        return ""
    if name not in {"div", "p", "q", "foreign", "hi", "l", "quote", "gloss",
                    "emph", "title", "add", "placeName", "date"}:
        raise ValueError(f"Unreviewed reading tag: {name}")
    result = element.text or ""
    for child in element:
        value = reading(child)
        if local(child.tag) in {"p", "l", "quote"}:
            value = " " + value + " "
        result += value + (child.tail or "")
    return result


def parts(parent, subtype):
    children = [c for c in parent if local(c.tag) not in {"head", "pb", "milestone"}]
    if (not children or any(local(c.tag) != "div" or c.get("type") != "textpart"
                            or c.get("subtype") != subtype for c in children)
            or [int(c.get("n")) for c in children] != list(range(1, len(children) + 1))):
        raise ValueError(f"Unexpected {subtype} sequence")
    return children


def convert(panel, directory):
    spec = PANELS[panel]
    inputs, sides = [], []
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
        if (len(licences) != 1 or licences[0].get("target") != "https://creativecommons.org/licenses/by-sa/4.0/"
                or len(bodies) != 1 or bodies[0].get("n") != "urn:cts:greekLit:" + edition
                or bodies[0].get("type") != ("edition" if lang == "grc" else "translation")):
            raise ValueError("Edition identity or licence mismatch")
        if spec["translator"] not in [" ".join("".join(e.itertext()).split())
                                      for e in root.findall(".//t:editor", NS)]:
            raise ValueError("Editor identity mismatch")
        sections = {}
        chaptered = spec["chapters"] is not None
        groups = parts(bodies[0], "chapter") if chaptered else [bodies[0]]
        for chapter in groups:
            for section in parts(chapter, "section"):
                ref = (chapter.get("n") + "." if chaptered else "") + section.get("n")
                text = " ".join(reading(section).split())
                if not text:
                    raise ValueError("Empty reading")
                sections[ref] = text
        if len(sections) != spec["census"]:
            raise ValueError("Unexpected edition census")
        sides.append(sections)
        inputs.append({"file": f'data/{spec["id"].replace(".", "/")}/{name}',
                       "bytes": size, "sha256": digest, "gitBlob": blob})
    source, target = sides
    if list(source) != list(target):
        raise ValueError("Address order mismatch")
    refs = [r for r in source if spec["chapters"] is None or int(r.split(".")[0]) <= spec["chapters"]]
    if len(refs) != spec["sample"]:
        raise ValueError("Unexpected panel size")
    return {
        "repository": REPO, "revision": REV, "licence": "CC-BY-SA-4.0", "tier": "B",
        "work": spec["work"], "translator": spec["translator"], "panel": panel,
        "inputs": inputs, "availableSections": len(source), "readingPolicy": READING_POLICY,
        "rows": [{"ref": r, "source": source[r], "target": target[r],
                  "chapter": r.split(".")[0] if spec["chapters"] is not None else "1"} for r in refs],
    }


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
