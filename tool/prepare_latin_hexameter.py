"""Convert pinned Hypotactic HTML annotations to unmarked Latin TSV.

Scansion by David Chamberlain, https://hypotactic.com/latin/about.html,
CC BY 4.0. Preserve this credit with the output. See docs/HEXAMETER.md.
"""
import argparse
import hashlib
import re
import sys
import unicodedata
import xml.etree.ElementTree as ET
from pathlib import Path

DEV = ("aen3", "met2")
TEST = ("aen4", "geo2", "met3", "lucan1", "lucretius2")
DIGESTS = {
    "aen3": "60843908460ad868226569cb9266e65f6cbbf9af1105262d3e39c62b53198180",
    "aen4": "93c25534ae00542fdb7d01e0d3baedbaa95dad093cdefdd188c1f826ae6b939b",
    "geo2": "17d1673055962e6c6e3626974b03bdd45fdf81e003ea9864ca90d3197bdc64cc",
    "lucan1": "7fcef9a3cc6f3bda5dc76fa1a70c353038f3911b1953fac4d9fd8393489d5955",
    "lucretius2": "619ad84229c5fa2262143dcfc9b560bb73ead1636171716c8eb6f0d5b8704e70",
    "met2": "629f7e577bb92c5d96444542b565338e157c6e53dad0ce11f929aab6d633742f",
    "met3": "c2d374e77ad089cb83a80ef38c67e23f2fcbf767c278b33e10c346af67724f4d",
}


def plain(text):
    return unicodedata.normalize("NFD", text).replace("\u0304", "").translate(
        str.maketrans("jJ", "iI")
    )


def key(text):
    return "".join(c for c in plain(text).lower() if c.isalpha())


def parse_line(row):
    """Read only complete hexameters. Keep elided vowels in the input."""
    try:
        root = ET.fromstring(row)
    except ET.ParseError:
        return None
    words = []
    weights = []
    for word in root.iter("span"):
        if "word" not in word.get("class", "").split():
            continue
        words.append("".join(word.itertext()).strip())
        for syllable in word.iter("span"):
            tags = syllable.get("class", "").split()
            if "syll" not in tags:
                continue
            if {"wrong", "fixme", "hypermetric", "half"} & set(tags):
                return None
            values = {"long": "-", "short": "u", "elided": ""}
            labels = [values[t] for t in tags if t in values]
            if len(labels) != 1:
                return None
            weights.append(labels[0])
    pattern = "".join(weights)
    if not re.fullmatch(r"(?:-uu|--){5}-[-u]", pattern):
        return None
    text = plain(" ".join(" ".join(words).split()))
    return pattern[:-2].replace("-uu", "D").replace("--", "S"), text


def existing():
    tools = Path(__file__).resolve().parents[1] / "packages/folio_tools"
    fixtures = (tools / "test/data/latin_verse.tsv").read_text(encoding="utf-8")
    seen = {key(line.split("\t")[2]) for line in fixtures.splitlines()}
    source = (tools / "tool/benchmark_metre.dart").read_text(encoding="utf-8")
    seen.update(key(t) for t in re.findall(r"\('[^']+', '([^']+)', '[DS]{5}',", source))
    return seen


def prepare(folder, split):
    seen = existing()
    for book in DEV + (TEST if split == "test" else ()):
        data = (folder / (book + ".html")).read_bytes()
        if hashlib.sha256(data).hexdigest() != DIGESTS[book]:
            raise ValueError(f"Unexpected source version for {book}")
        total = invalid = duplicate = 0
        for line in data.decode().splitlines():
            if not line.startswith('<div class="line'):
                continue
            total += 1
            pair = parse_line(line)
            if pair is None:
                invalid += 1
                continue
            scheme, text = pair
            normalized = key(text)
            if normalized in seen:
                duplicate += 1
                continue
            seen.add(normalized)
            if (book in DEV) == (split == "dev"):
                print(f"{book}.{total}", scheme, text, sep="\t")
        print(book, total, "invalid", invalid, "duplicates", duplicate, file=sys.stderr)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    parser.add_argument("split", choices=("dev", "test"))
    args = parser.parse_args()
    prepare(args.folder, args.split)
