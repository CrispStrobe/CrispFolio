"""Pinned historical Arabic–Latin chapter benchmark; local CC-BY-SA text only.

Editorial chapter identifiers supply a structural reference proxy, including
the Latin division of Arabic chapter IV. They are NOT human word/span gold.
"""
import argparse
import hashlib
import json
from pathlib import Path
import re
import xml.etree.ElementTree as ET

REVISION = "367369bf22532f512d5437ff9c759f08babc27b6"
SHA = {"ar": "d27d8ddc9d601e43a0ecb6bc3efd3c41861d47fc381a22459c56fd25fcb0316a",
       "la": "e05a8709f3cbbfe7b6616984536b8c9ad11edb4ecfef267b9893605f04142698"}
NS = "{http://www.tei-c.org/ns/1.0}"
SKIP = {"head", "note", "fw", "milestone", "pb", "lb"}


def read_chapters(path, lang):
    raw = path.read_bytes()
    if hashlib.sha256(raw).hexdigest() != SHA[lang]:
        raise ValueError(f"Unverified {lang} witness")
    root = ET.fromstring(raw)
    if not any(n.get("target") == "https://creativecommons.org/licenses/by-sa/4.0/"
               for n in root.iter(NS + "licence")):
        raise ValueError("Missing edition licence")
    def text(node):
        s = node.text or ""
        for child in node:
            tag = child.tag.rsplit("}", 1)[-1]
            if tag not in SKIP:
                s += text(child)
            s += child.tail or ""
        return s
    chapters = []
    for node in root.iter(NS + "div"):
        if node.get("type") != "chapter":
            continue
        ref = node.get("n") or "4b"
        # The printed Latin witness has line-end hyphenation, unlike
        # genuine internal hyphens. Join only a hyphen before a line break.
        value = text(node)
        if lang == "la":
            value = re.sub(r"(?<=\w)-\s*\n\s*(?=\w)", "", value)
        words = value.split()
        windows = [" ".join(words[i:i+32]) for i in range(0, len(words), 32)]
        if not windows:
            raise ValueError("Empty chapter")
        chapters.append({"ref": ref, "words": len(words), "windows": windows})
    expected = [str(i) for i in range(1, 32)]
    if lang == "la":
        expected.insert(4, "4b")
    if [c["ref"] for c in chapters] != expected:
        raise ValueError("Unexpected chapter census")
    return chapters


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("arabic", type=Path)
    p.add_argument("latin", type=Path)
    p.add_argument("output", type=Path)
    args = p.parse_args()
    chapters = {l: read_chapters(path, l) for l, path in (("ar", args.arabic), ("la", args.latin))}
    strings = list(dict.fromkeys(w for rows in chapters.values() for c in rows for w in c["windows"]))
    # The generic offline encoder consumes source/target strings. Repeated
    # identical carriers are NOT aligned pairs; no editorial IDs reach it.
    manifest = {"pairs": {"windows": {"rows": [{"source": w, "target": w} for w in strings]}}}
    raw = json.dumps(manifest, ensure_ascii=False, separators=(",", ":")).encode()
    args.output.mkdir(parents=True, exist_ok=True)
    (args.output / "encoding.json").write_bytes(raw)
    chapter_raw = json.dumps(chapters, ensure_ascii=False).encode()
    (args.output / "chapters.json").write_bytes(chapter_raw)
    audit = {"source": "Arabic and Latin Corpus v0.4.0", "doi": "10.5281/zenodo.21065898",
             "mirrorRevision": REVISION, "licence": "CC-BY-SA-4.0",
             "witnessSha256": SHA, "manifestSha256": hashlib.sha256(raw).hexdigest(),
             "chaptersSha256": hashlib.sha256(chapter_raw).hexdigest(),
             "editions": {"ar": "Badawi 1955, pp. 3–33", "la": "Pattin 1966, pp. 134–203; Gerard of Cremona"},
             "referenceType": "Editorial chapter membership proxy, not word or omission gold",
             "chapterCounts": {l: len(c) for l, c in chapters.items()},
             "naturalSplit": {"source": "4", "targets": ["4", "4b"]},
             "goldEdges": 32, "uniqueLocalWindows": len(strings),
             "windowWidthWords": 32, "words": {l: sum(r["words"] for r in c) for l,c in chapters.items()},
             "windowCounts": {l: [len(r["windows"]) for r in c] for l,c in chapters.items()}}
    print(json.dumps(audit, indent=2))


if __name__ == "__main__":
    main()
