"""Verify the Greek/English Anabasis witnesses; extract book-one references.

Edition addresses are a structural proxy, not reviewed sentence/word gold.
The converted reading text is local only. No distribution or reader pin.
"""
import argparse
import hashlib
import json
from pathlib import Path
import xml.etree.ElementTree as ET

REPO = "https://github.com/PerseusDL/canonical-greekLit"
REV = "7d430e754771db61a4ae6dc3e79965bf937623e9"
BASE = "data/tlg0032/tlg006/"
NS = {"t": "http://www.tei-c.org/ns/1.0"}
FILES = (
    ("tlg0032.tlg006.perseus-grc2.xml", 887660, "828fc2be2050a451f1a003f0403f83d9347f500bf95e625c8a4d8af6e5e8a876"),
    ("tlg0032.tlg006.perseus-eng2.xml", 1101658, "504980fa84770313518888b1dc20947cdf87d2bfabe00e7a3238d419e98f13c2"),
    ("__cts__.xml", 1077, "bca057cc8842d7cbc05aecbbd812681abfeb8d0f763c085e363cec6dbe08cedf"),
    ("README.md", 2356, "9733e53be0cb9adf77c1e3359fffc81911bbf0dc17b9095b3912768b1a663275"),
)


def local(tag):
    return tag.rsplit("}", 1)[-1]


def reading(element):
    name = local(element.tag)
    if name in {"note", "milestone", "head", "del", "bibl"}:
        return ""
    if name == "choice":
        if sorted(local(c.tag) for c in element) != ["corr", "sic"]:
            raise ValueError("Unreviewed editorial choice")
        return reading(element.find("t:corr", NS))
    if name not in {"div", "p", "add", "sic", "corr", "persName", "placeName",
                    "said", "q", "foreign", "gloss", "title", "date", "quote", "surname"}:
        raise ValueError(f"Unreviewed reading tag: {name}")
    out = element.text or ""
    for child in element:
        value = reading(child)
        if local(child.tag) in {"p", "said", "q", "quote"}:
            value = " " + value + " "
        out += value + (child.tail or "")
    return out


def sections(root, name):
    licences = root.findall("./t:teiHeader//t:licence", NS)
    if len(licences) != 1 or licences[0].get("target") != "https://creativecommons.org/licenses/by-sa/4.0/":
        raise ValueError("Edition licence not verified")
    bodies = root.findall("./t:text/t:body/t:div", NS)
    expected = "edition" if name.endswith("grc2.xml") else "translation"
    if (len(bodies) != 1 or bodies[0].get("n") != "urn:cts:greekLit:" + name[:-4]
            or bodies[0].get("type") != expected):
        raise ValueError("Edition identity mismatch")
    refs, book_one = [], {}
    def parts(parent, subtype, ignored=(), order=None):
        children = [c for c in parent if local(c.tag) not in ignored]
        expected_ids = order if order is not None else list(range(1, len(children) + 1))
        if (not children or any(local(c.tag) != "div" or c.get("subtype") != subtype
                                or c.get("type") != "textpart" for c in children)
                or [int(c.get("n")) for c in children] != expected_ids):
            raise ValueError(f"Unexpected {subtype} sequence")
        return children
    for book in parts(bodies[0], "book"):
        for chapter in parts(book, "chapter", ("head",)):
            # Both editions retain this explicit nonnumeric order in 6.3.
            order = ([*range(1, 14), 16, 17, 18, 14, 15, *range(19, 27)]
                     if (book.get("n"), chapter.get("n")) == ("6", "3") else None)
            for section in parts(chapter, "section", order=order):
                ref = ".".join(x.get("n") for x in (book, chapter, section))
                refs.append(ref)
                if book.get("n") == "1":
                    text = " ".join(reading(section).split())
                    if not text:
                        raise ValueError("Empty reading")
                    book_one[ref] = text
    if len(refs) != 1469 or len(book_one) != 205:
        raise ValueError("Unexpected edition census")
    return refs, book_one


def convert(directory):
    raw = {}
    for name, size, sha in FILES:
        data = (directory / name).read_bytes()
        if (len(data), hashlib.sha256(data).hexdigest()) != (size, sha):
            raise ValueError(f"Unverified source {name}")
        raw[name] = data
    a, grc = sections(ET.fromstring(raw[FILES[0][0]]), FILES[0][0])
    b, eng = sections(ET.fromstring(raw[FILES[1][0]]), FILES[1][0])
    if a != b or list(grc) != list(eng):
        raise ValueError("Edition addresses disagree")
    return {
        "repository": REPO, "revision": REV, "licence": "CC-BY-SA-4.0", "tier": "B",
        "editions": ["Marchant, Oxford 1904 (Greek)", "Brownson, 1921–1922 (English)"],
        "inputs": [{"file": name if name == "README.md" else BASE + name, "bytes": n, "sha256": sha}
                   for name, n, sha in FILES],
        "availableSections": len(a), "sharedOrderException": "6.3: 16–18 precede 14–15 in both editions; preserved, not scored", "scope": "Book 1, entire address census",
        "readingPolicy": "omit notes, milestones, heads, deleted readings and bibliographic annotations; choose corr in sic/corr; retain additions and standalone sic",
        "rows": [{"ref": r, "source": grc[r], "target": eng[r]} for r in grc],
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
    audit.update(sampleRefs=[row["ref"] for row in result["rows"]], convertedBytes=len(raw),
                 convertedSha256=hashlib.sha256(raw).hexdigest())
    print(json.dumps(audit, indent=2))


if __name__ == "__main__":
    main()
