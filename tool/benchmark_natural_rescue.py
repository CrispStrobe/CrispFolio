"""Arabic–Latin natural boundaries, single omissions and cross-work negatives."""
import argparse
import json
from pathlib import Path
from prepare_global_review import ROOT, packet
from prepare_parallel_robustness import windows

# Arabic and Latin start, Latin count, local Latin IDs for each Arabic paragraph.
# Latin 0 in Juzjani is a translator's preface without an Arabic counterpart.
REFERENCES = {
    "kindi-int": (0, 0, 8, [(0,1,2), (3,), (3,), (3,), (3,4), (4,5), (6,), (7,)]),
    "gazali-maqasid": (116, 8, 4, [(0,1), (1,), (1,), (1,2,3), (3,), (3,)]),
    "theod-habit": (0, 0, 5, [(0,), (0,), (1,2), (3,), (4,)]),
    "juzjani-prol": (0, 0, 6, [(1,2,3,4,5)]),
}


CONFIRMATION = {
    "albu-intro": (36, 20, 3, [(0,), (0,), (0,1), (1,), (), (2,)]),
    "kindi-som": (3, 3, 6, [(0,), (0,), (1,), (2,), (3,4), (4,), (5,), (5,)]),
    "alcab-intro": (2, 1, 10, [(i,) for i in range(10)]),
}


FINAL = {
    "ps-aris-caus": (1, 18, 18, [tuple(range(8)), tuple(range(8,18))]),
    "albu-coni": (1, 1, 10, [(i,) for i in range(10)]),
}


def prepare(source, references=REFERENCES):
    registry = {w["id"]: w for w in json.loads((ROOT/"alcorpus_works.json").read_bytes())["works"]}
    roster = json.loads((ROOT/"global_review_roster.json").read_bytes())
    texts, works = [], {}
    for name, (ar, la, count, refs) in references.items():
        work = next(w for w in roster if w["ar"] == "alcorpus-"+name+".ar")
        data = packet(work, registry, source)["sources"]

        def side(lang, start, ids):
            units = []
            for index, labels in enumerate(ids, start):
                pos = len(texts)
                texts.extend(windows(data[lang]["paragraphs"][index]["text"]))
                units.append((frozenset(labels), slice(pos, len(texts))))
            return units

        works[name] = side("ar", ar, refs), side("la", la, [(i,) for i in range(count)])
    return works, texts


def cases(works):
    for name, (a,b) in works.items():
        yield name, "original", a,b
        yield name, "reverse", b,a
        for lang, items in (("ar", a), ("la", b)):
            if len(items) == 1:
                continue
            for i in range(len(items)):
                cut = items[:i] + items[i+1:]
                yield name, f"drop-{lang}-{i}", cut if lang == "ar" else a, cut if lang == "la" else b
        for other, (_,side) in works.items():
            if name != other:
                yield name, "cross-"+other, a, [(frozenset(),s) for _,s in side]


def evaluate(works, small, base):
    from benchmark_overlap import infer, summarize
    for name, case, a, b in cases(works):
        def bind(v):
            return tuple([(r,v[s]) for r,s in side] for side in (a,b))
        x,y = bind(small), bind(base)
        yield name, case, summarize([("natural",name,case,x,y,*infer(x,y))], "rescue")


def main():
    from benchmark_transfer_recall import encode, MODEL, BASE
    parser = argparse.ArgumentParser(description=__doc__)
    for key in ("source", "encoder", "small", "base"):
        parser.add_argument(key, type=Path)
    group = parser.add_mutually_exclusive_group()
    group.add_argument("--confirmation", action="store_true")
    group.add_argument("--final", action="store_true")
    args = parser.parse_args()
    works, texts = prepare(args.source, FINAL if args.final else CONFIRMATION if args.confirmation else REFERENCES)
    small = encode(args.encoder, args.small, MODEL, 384, texts)
    base = encode(args.encoder, args.base, BASE, 768, texts)
    print(json.dumps(list(evaluate(works, small, base)), separators=(",",":"), sort_keys=True))


if __name__ == "__main__":
    main()

