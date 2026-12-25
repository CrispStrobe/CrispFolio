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
    "latin_check": {
        "aen12": "f6d3efb0d1c7d15a24e8f9f24d04226d4da31e24450dfbcb82e0efffd0166b3c",
        "met11": "267d1baa0790e5e93a11048f22c5b30f8233a2c029fc61939d34636865ef698a",
        "met12": "f4a14e87da1a0af87a0b77160208247e1387aab615822a07673ad3d8286c998c",
        "lucan4": "444fda18fa89581b60dea9eafa14b32938f227aa0c361e6c9bb666daccff9db2",
        "lucan5": "3048d4f5e9e38d1df0fb420d07c3b51eb73df6b5e0c8212a77ed1d5fe4552a2d",
    },
    "latin_final": {
        "aen10": "78bfa38fb99a18bef14e41e280a53fe51d14347a2a179c0b0d02e53006d275bd",
        "aen11": "84d8733da9a2e52139d3d195399c706375e4dff08b6bb63d431fb185334624ef",
        "met10": "157c8240b87354fc656e460ff67bf4bccfbc90e66661d36fba180884552de6ec",
        "lucan3": "96516de89dfffe51e56e915fa751f2bfae5828c9ab4b05d8411e7b46515901cb",
    },
    "latin_mixed": {
        "aen9": "7504c90c146b46894fb2e917f94a4180d7f3c50401f71f9e425fe645a1c5729c",
        "met9": "1c63b12c99551e71d815f6f00e55be81aee9870e81ce4075a09312499e0ce7d3",
        "lucan2": "f25bf996669fd838addedfdc0641d1e9472eb9d71626dba534a91f4760a6be0a",
    },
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
    # A final elision depends on the next line (synapheia), outside
    # the single-line task even when the remaining feet look complete.
    if language == "la" and elisions and elisions[-1] == len(words) - 1:
        return None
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
    prior = {"latin_check": ("la", "confirm", "latin_next", "latin_mixed", "latin_final"),
             "latin_final": ("la", "confirm", "latin_next", "latin_mixed"),
             "latin_mixed": ("la", "confirm", "latin_next"),
             "confirm": ("la",), "latin_next": ("la", "confirm"), "greek_next": ("grc",)}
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
