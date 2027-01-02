"""Compare lemma evidence locally. No MorphGNT annotations enter a reader or a card."""
import argparse
from collections import Counter, defaultdict
from hashlib import sha256
import json
from pathlib import Path

from build_learning_authorities import MACULA, verified, nfc

MORPHGNT = "f5c7b1fed14f605e89b3d5c0d08795c9ce680c42d6bb2ca21939c0b768066b02"
BOOKS = ("MAT MRK LUK JHN ACT ROM 1CO 2CO GAL EPH PHP COL 1TH 2TH 1TI 2TI TIT "
         "PHM HEB JAS 1PE 2PE 1JN 2JN 3JN JUD REV").split()


def audit(macula, directory):
    data = b"".join(p.read_bytes() for p in sorted(directory.glob("*-morphgnt.txt")))
    if sha256(data).hexdigest() != MORPHGNT:
        raise ValueError("Unexpected MorphGNT edition")
    witness = defaultdict(list)
    for row in data.decode().splitlines():
        ref, _, _, _, form, _, lemma = row.split()
        verse = f"{BOOKS[int(ref[:2])-1]} {int(ref[2:4])}:{int(ref[4:])}"
        witness[verse].append((nfc(form), nfc(lemma)))
    primary = defaultdict(list)
    ids = defaultdict(set)
    rows = iter(verified(macula, MACULA).splitlines())
    header = next(rows).split("\t")
    columns = [header.index(k) for k in ("ref", "text", "lemma", "strong")]
    for row in rows:
        cells = row.split("\t", max(columns)+1)
        ref, form, lemma, number = (nfc(cells[i]) for i in columns)
        ids[lemma].add(number)
        primary[ref.split("!")[0]].append((ref, form, lemma, number))
    counts = Counter()
    conflicts = []
    for verse, tokens in primary.items():
        other = witness.get(verse, [])
        # Reject the entire verse when token boundaries or readings differ.
        same = [w[1] for w in tokens] == [w[0] for w in other]
        for i, (ref, _, lemma, number) in enumerate(tokens):
            if len(ids[lemma]) < 2:
                continue
            if not same:
                counts["incomparable"] += 1
            elif lemma == other[i][1]:
                counts["same_lemma"] += 1
            else:
                counts["different_lemma"] += 1
                conflicts.append(ref)
    return {"multi_id_lemmas": sum(len(values) > 1 for values in ids.values()),
            "tokens": dict(counts), "inspect_macula_refs": conflicts}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("macula", type=Path)
    parser.add_argument("directory", type=Path)
    print(json.dumps(audit(**vars(parser.parse_args())), indent=2))
