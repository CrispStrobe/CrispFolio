"""Offline inspection of Alpheios's aligned Propertius examples.

No fetch or publication. Derived row JSON stays in a local scratch directory;
only aggregate counts and the source grants/digests belong in the repository.
"""
import argparse
from collections import Counter
import hashlib
from html.parser import HTMLParser
import json
from pathlib import Path
import re

BASE = "https://www.alpheios.net/alpheios-texts/Perseus.text.1999.02.0066/"
LICENCE = "CC-BY-NC-SA-3.0-US"
GRANT = "http://creativecommons.org/licenses/by-nc-sa/3.0/us/"
INPUTS = (
    ("book1_poem1.html", 149163, "8cde817e405f4695f08f191b339c0fdbec94eeeabe55083f544c2dfaa8c76c3e"),
    ("book1_poem2.html", 131397, "94b92ada24c23f39066351057914abcd4a722560e91ee540b4c5b80c8e1c803a"),
)
WORD = re.compile(r"(s\d+[a-z]?)_w\d+")
SELECTOR = re.compile(r"#aligned-text-(lat|eng) \*\[data-alpheios_align_word=([^\]]+)\]")


def group(ident):
    match = WORD.fullmatch(ident)
    if not match:
        raise ValueError(f"Bad token id: {ident}")
    return match[1]


class AlignmentPage(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.tokens = {"lat": [], "eng": []}
        self.side = None
        self.depth = 0
        self.current = None
        self.licence = False

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        if tag == "a" and attrs.get("href") == GRANT:
            self.licence = True
        if attrs.get("id") in ("aligned-text-lat", "aligned-text-eng"):
            if tag != "div" or self.side is not None:
                raise ValueError("Unexpected aligned-text container")
            self.side = attrs["id"][-3:]
            self.depth = 1
        elif self.side is not None and tag == "div":
            self.depth += 1
        if "data-alpheios_align_word" in attrs:
            if self.side is None or tag != "span" or self.current is not None:
                raise ValueError("Unexpected token container")
            ident = attrs["data-alpheios_align_word"]
            group(ident)
            self.current = [ident, attrs["nrefs"], attrs["data-alpheios_align_ref"], []]

    def handle_data(self, data):
        if self.current is not None:
            self.current[3].append(data)

    def handle_endtag(self, tag):
        if tag == "span" and self.current is not None:
            ident, legacy, selector, text = self.current
            words = "".join(text).split()
            if len(words) != 1:
                raise ValueError("Unexpected token text")
            self.tokens[self.side].append((ident, legacy, selector, words[0]))
            self.current = None
        if self.side is not None and tag == "div":
            self.depth -= 1
            if self.depth == 0:
                self.side = None


def selector_refs(value, expected_side):
    """Both the CSS and legacy nrefs appeared in the source pages.

    Some CSS strings contain bare IDs rather than selectors. Accept bare IDs
    only if the caller confirms that the two source encodings agree as sets.
    """
    refs = []
    bare = 0
    for part in value.split(","):
        part = part.strip()
        if not part:
            continue
        match = SELECTOR.fullmatch(part)
        if match:
            if match[1] != expected_side:
                raise ValueError("Alignment selector names wrong side")
            refs.append(match[2])
        else:
            ids = part.split()
            if not all(WORD.fullmatch(ident) for ident in ids):
                raise ValueError("Unknown selector expression")
            refs.extend(ids)
            bare += len(ids)
    if not all(WORD.fullmatch(ident) for ident in refs):
        raise ValueError("Bad referenced id")
    return set(refs), bare


def parse_page(text, page):
    parser = AlignmentPage()
    parser.feed(text)
    parser.close()
    if not parser.licence or parser.side is not None or parser.current is not None:
        raise ValueError("Missing edition-specific grant or unfinished markup")
    tokens = parser.tokens
    by_side = {side: Counter(t[0] for t in items) for side, items in tokens.items()}
    if not all(by_side.values()):
        raise ValueError("No aligned token spans")
    groups = {side: {group(ident) for ident in ids} for side, ids in by_side.items()}
    if groups["lat"] != groups["eng"]:
        raise ValueError("Missing source or target segment")
    held = {group(ident) for ids in by_side.values() for ident, count in ids.items() if count > 1}
    edges = {"lat": set(), "eng": set()}
    duplicates, bare, mismatch = 0, 0, 0
    for side, items in tokens.items():
        other = "eng" if side == "lat" else "lat"
        for ident, legacy, selector, _ in items:
            refs = legacy.split()
            duplicates += len(refs) - len(set(refs))
            if not all(WORD.fullmatch(ref) for ref in refs):
                raise ValueError("Bad legacy reference")
            parsed, count = selector_refs(selector, other)
            bare += count
            if parsed != set(refs):
                mismatch += 1
                held.add(group(ident))
            for ref in set(refs):
                if group(ref) != group(ident) or ref not in by_side[other]:
                    raise ValueError("Dangling or cross-segment link")
                edges[side].add((ident, ref) if side == "lat" else (ref, ident))
    sure = edges["lat"] & edges["eng"]
    possible = edges["lat"] ^ edges["eng"]
    rows = []
    for segment in dict.fromkeys(group(ident) for ident, *_ in tokens["lat"]):
        if segment in held:
            continue
        a, b = ([t for t in tokens[side] if group(t[0]) == segment] for side in ("lat", "eng"))
        ai = {t[0]: i for i, t in enumerate(a)}
        bi = {t[0]: i for i, t in enumerate(b)}
        links = lambda choices: sorted([ai[x], bi[y]] for x, y in choices if x in ai)
        rows.append(dict(ref=f"{page}:{segment}",
                         source=" ".join(t[-1] for t in a),
                         target=" ".join(t[-1] for t in b),
                         sure=links(sure), possible=links(possible)))
    audit = dict(page=page, segments=len(groups["lat"]), admittedSegments=len(rows),
                 heldSegments=sorted(held), latinTokens=len(tokens["lat"]),
                 englishTokens=len(tokens["eng"]), duplicateIds=sum(
                     n - 1 for ids in by_side.values() for n in ids.values()),
                 repeatedLegacyRefs=duplicates, bareSelectorRefs=bare,
                 disagreeingSelectorSets=mismatch,
                 reciprocal=sum(len(r["sure"]) for r in rows),
                 oneWay=sum(len(r["possible"]) for r in rows))
    return rows, audit


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    parser.add_argument("output", type=Path, help="Local scratch JSON output (not for vendoring)")
    args = parser.parse_args()
    pages, audit = [], []
    for name, length, digest in INPUTS:
        raw = (args.directory / name).read_bytes()
        if len(raw) != length or hashlib.sha256(raw).hexdigest() != digest:
            raise ValueError(f"Unverified source {name}")
        rows, summary = parse_page(raw.decode("utf-8"), name)
        pages.append(dict(page=name, rows=rows))
        audit.append(dict(url=BASE + name, bytes=length, sha256=digest, **summary))
    args.output.write_text(json.dumps(dict(licence=LICENCE, pages=pages), ensure_ascii=False))
    print(json.dumps(dict(licence=LICENCE, grant=GRANT, inputs=audit), indent=2))


if __name__ == "__main__":
    main()
