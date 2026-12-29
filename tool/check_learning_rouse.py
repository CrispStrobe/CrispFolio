"""Measure independent anchor agreement without merging or exporting either text."""
import argparse
from collections import Counter, defaultdict
import hashlib
import json
from pathlib import Path
import unicodedata


def read(path, digest):
    data = path.read_bytes()
    if hashlib.sha256(data).hexdigest() != digest:
        raise ValueError(f"Unexpected edition: {path}")
    return data.decode().splitlines()


def anchors(rows):
    # Literal case and accents after canonical composition. Punctuation, spacing
    # and non-Greek text do not participate. No joining across row boundaries.
    found = defaultdict(list)
    for ref, text in rows:
        chars = []
        for c in unicodedata.normalize("NFC", text):
            if c.isalpha() and "GREEK" in unicodedata.name(c, ""):
                chars.append(c)
            elif unicodedata.category(c).startswith("M") and chars and chars[-1] != " ":
                chars.append(c)
            else:
                chars.append(" ")
        words = "".join(chars).split()
        for i in range(len(words)-4):
            found[tuple(words[i:i+5])].append(ref)
    return {key: refs[0] for key, refs in found.items() if len(refs) == 1}


def compare(gltp, reader):
    a = anchors(row.split(maxsplit=1) for row in gltp if len(row.split(maxsplit=1)) == 2)
    b = anchors(row.split("\t", 1) for row in reader)
    pairs = Counter((b[key], a[key]) for key in a.keys() & b.keys())
    agrees = {(left, right) for left, right in pairs if left.split('.')[0] == right.split('.')[0]}
    return {
        "unique_shared_five_word_windows": sum(pairs.values()),
        "distinct_reader_lines": len({left for left, _ in pairs}),
        "distinct_gltp_rows": len({right for _, right in pairs}),
        "candidate_row_pairs": len(pairs),
        "pairs_with_same_section_number": len(agrees),
        "pairs_with_different_section_number": len(pairs) - len(agrees),
        "inspect_sections_reader_to_gltp": sorted({(l.split('.')[0], r.split('.')[0])
                                                  for l, r in pairs.keys() - agrees}),
    }


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("gltp", type=Path)
    parser.add_argument("reader", type=Path)
    args = parser.parse_args()
    tool = Path(__file__).parent
    def edition(name, key):
        entries = json.loads((tool / name).read_text(encoding="utf8"))
        return next(e for e in entries if e['id'] == key)
    original = edition("learning_gltp_supplement.json", "gltp-rouse-greek-boy-1909")
    other = edition("learning_readers.json", "rouse-greek-boy-at-home-exocortex")
    print(json.dumps(compare(read(args.gltp, original['files'][0]['sha256']),
                             read(args.reader, other['tsv_sha256'])), indent=2))
