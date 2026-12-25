"""Convert CC BY 4.0 Hypotactic syllable annotations to blind break tests.

David Chamberlain, https://hypotactic.com/latin/about.html. Retain the
attribution and transformation notes from docs/HEXAMETER.md with derived data.
"""
import argparse
import hashlib
import json
import re
import sys
import unicodedata
import xml.etree.ElementTree as ET
from pathlib import Path

from prepare_latin_hexameter import existing, key, plain

BOOKS = {
    "latin_next": {
        "aen8": "4e2c7ba759bda4ac9e17a882f7b92a3458ccc625d316e39c652b2585da1aa32e",
        "met7": "b9f2c90a2475dbe869342ac65f665df08399e47227f2848e32db5817216cd629",
    },
    "greek_next": {
        "iliad8": "5232125ed2822cbbe32993e95a692696cc6985b7fe7615a7bd7338ab190b117e",
    },
    "la": {
        "aen6": "930bdfd0c8060f7e686bd70dd6e019c97ef313c539f5a5dd534d233f5b826e58",
        "met5": "12ddc8b1612e6ab278f5f0e062e98595a20944eac567e7add10b00d1028f35f8",
    },
    "confirm": {
        "aen7": "b486c2eaacff8656d2fb2ca1b51da575d1b6d701f9f8f5653ad839044c9a3ebb",
    },
    "grc": {
        "iliad6": "99b8a20de942a6cd26f2269ad3940c34e9fc09d78b0badc2010a321b63c86b3f",
        "iliad12": "396dd002382daace79be59452713290cfd82b2cac75bbda9920a267161032674",
    },
}


def tokens(text):
    return "".join(c if c.isalpha() or unicodedata.category(c).startswith("M")
                   else " " for c in text.replace("ʼ", "'")).split()


def reference(line, language):
    """Derive possible cuts from the source quantities before stripping markup."""
    try:
        root = ET.fromstring(line)
    except ET.ParseError:
        return None
    words = []
    weights = ""
    boundaries = {}
    marked = []
    elisions = []
    for word in root.iter("span"):
        if "word" not in word.get("class", "").split():
            continue
        surface = "".join(word.itertext()).strip()
        words.extend(tokens(plain(surface) if language == "la" else surface))
        last = None
        for part in word.iter("span"):
            tags = set(part.get("class", "").split())
            if "syll" not in tags:
                continue
            if tags & {"half", "wrong", "fixme", "hypermetric"}:
                return None
            values = {"long": "-", "short": "u", "elided": ""}
            labels = [v for k, v in values.items() if k in tags]
            if len(labels) != 1:
                return None
            last = labels[0]
            weights += last
            if last and "caesura" in tags:
                marked.append(f"{len(weights)}.{len(words) - 1}")
        if last == "":
            elisions.append(len(words) - 1)
        if last:
            boundaries[len(weights)] = (len(words) - 1, any(c in surface for c in ",.;:!?··;"))
    if not re.fullmatch(r"(?:-uu|--){5}-[-u]", weights):
        return None
    feet = re.findall("-uu|--", weights[:-2])
    cuts = []
    punctuated = []
    for foot, offset in ((3, 1), (3, 2), (4, 1)):
        pos = sum(map(len, feet[:foot - 1])) + offset
        if offset == len(feet[foot - 1]) or pos not in boundaries:
            continue
        left, punct = boundaries[pos]
        label = f"{foot}.{offset}.{pos}.{left}"
        cuts.append(label)
        if punct:
            punctuated.append(label)
    result = dict(text=" ".join(words), cuts=cuts, punctuated=punctuated, marked=marked,
                scheme="".join("D" if len(f) == 3 else "S" for f in feet))
    if language == "la":
        result["elisions"] = elisions
    return result


def prepare(folder, split):
    language = "grc" if split in ("grc", "greek_next") else "la"
    previous = ("dev.tsv", "test.tsv") if language == "la" else ("greek.tsv",)
    seen = existing()
    fixtures = Path(__file__).resolve().parents[1] / "packages/folio_tools/tool/benchmark_metre.dart"
    seen.update(key(t) for t in re.findall(r"'([^\n']*·[^\n']*\|[^\n']*)'", fixtures.read_text(encoding="utf-8")))
    for name in previous:
        for line in (folder / name).read_text(encoding="utf-8").splitlines():
            seen.add(key(line.split("\t")[2]))
    prior = {"confirm": ("la",), "latin_next": ("la", "confirm"), "greek_next": ("grc",)}
    for earlier in prior.get(split, ()):
        for line in (folder / (earlier + ".jsonl")).read_text(encoding="utf-8").splitlines():
            seen.add(key(json.loads(line)["text"]))
    for book, digest in BOOKS[split].items():
        data = (folder / (book + ".html")).read_bytes()
        if hashlib.sha256(data).hexdigest() != digest:
            raise ValueError(f"Unexpected version of {book}")
        total = invalid = duplicate = 0
        for line in data.decode().splitlines():
            if not line.startswith('<div class="line'):
                continue
            total += 1
            row = reference(line, language)
            if row is None:
                invalid += 1
                continue
            normalized = key(row["text"])
            if normalized in seen:
                duplicate += 1
                continue
            seen.add(normalized)
            print(json.dumps(dict(ref=f"{book}.{total}", **row), ensure_ascii=False))
        print(book, total, "invalid", invalid, "duplicates", duplicate, file=sys.stderr)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    parser.add_argument("split", choices=BOOKS)
    args = parser.parse_args()
    prepare(args.folder, args.split)
