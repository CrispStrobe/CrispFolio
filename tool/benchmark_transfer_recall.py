"""First-use Arabic–Latin excerpts. Reference indices never enter prediction."""
from pathlib import Path
import subprocess
import json
import numpy as np
from prepare_global_review import packet, ROOT
from prepare_parallel_robustness import windows
from benchmark_parallel_robustness import MODEL, BASE, normalized
from encode_global_base import digest

# Body offsets followed by local Latin indices, one per Arabic paragraph.
PANELS = {
    "abeng-simplmed": (1, 6, tuple(range(7))),
    "ibntum-unione": (5, 23, tuple(range(4))),
    "nico-plan": (0, 0, tuple(range(10))),
    "albu-abbr": (1, 3, tuple(range(5))),
    "jazzar-obl": (9, 4, (0,0,0,0,0,1,1,2)),
}


def excerpts(source):
    registry = {w["id"]: w for w in json.loads((ROOT/"alcorpus_works.json").read_bytes())["works"]}
    roster = json.loads((ROOT/"global_review_roster.json").read_bytes())
    for name, (ar, la, refs) in PANELS.items():
        work = next(w for w in roster if w["ar"] == "alcorpus-"+name+".ar")
        data = packet(work, registry, source)["sources"]
        def side(lang, start, size):
            paragraphs = data[lang]["paragraphs"]
            if name == "ibntum-unione" and lang == "la":
                # Standalone rubric "Vinculum." between the first two texts.
                paragraphs = paragraphs[:24] + paragraphs[25:]
            return [windows(p["text"]) for p in paragraphs[start:start+size]]
        yield name, side("ar", ar, len(refs)), side("la", la, max(refs)+1)


def encode(encoder, model, sha, dim, texts):
    if digest(model.read_bytes()) != sha:
        raise ValueError("Wrong model")
    raw = subprocess.run([encoder.resolve(), model, "query: "],
                         input=("\n".join(texts)+"\n").encode(),
                         stdout=subprocess.PIPE, check=True).stdout
    vectors = np.frombuffer(raw, np.float32).reshape(len(texts), dim).astype(float)
    if not np.isfinite(vectors).all() or min(np.linalg.norm(vectors,axis=1)) < .01:
        raise ValueError("Invalid vectors")
    return normalized(vectors)


def suites(panels, small, base, rescue=False):
    from benchmark_overlap import infer, summarize
    def rows():
        index = 0
        works = {}
        for name, a, b in panels:
            refs = PANELS[name][2]
            sides = []
            for side, ids in ((a, refs), (b, range(len(b)))):
                units = []
                for group, ref in zip(side, ids, strict=True):
                    units.append((frozenset([ref]), slice(index, index+len(group))))
                    index += len(group)
                sides.append(units)
            works[name] = sides
        if index != len(small) or index != len(base):
            raise ValueError("Window count mismatch")
        for name, (a,b) in works.items():
            yield name, "original", a,b
            yield name, "reverse", b,a
            for i in range(len(a)):
                yield name, f"drop-ar-{i}", a[:i]+a[i+1:], b
            for j in range(len(b)):
                yield name, f"drop-la-{j}", a, b[:j]+b[j+1:]
            for other, (_,side) in works.items():
                if other != name:
                    yield name, "cross-"+other, a, [(frozenset(),s) for _,s in side]

    for name, case, a, b in rows():
        def bind(v):
            return tuple([(r,v[s]) for r,s in side] for side in (a,b))
        x,y = bind(small),bind(base)
        yield name, case, summarize([(name,name,case,x,y,*infer(x,y))], consensus="rescue" if rescue else True)


def main():
    import argparse
    parser = argparse.ArgumentParser(description=__doc__)
    for key in ("source", "encoder", "small", "base"):
        parser.add_argument(key, type=Path)
    parser.add_argument("--rescue", action="store_true", help="Compare against consensus")
    args = parser.parse_args()
    panels = list(excerpts(args.source))
    texts = [w for _,a,b in panels for part in a+b for w in part]
    small = encode(args.encoder, args.small, MODEL, 384, texts)
    base = encode(args.encoder, args.base, BASE, 768, texts)
    print(json.dumps(list(suites(panels,small,base,args.rescue)), separators=(",",":"), sort_keys=True))


if __name__ == "__main__":
    main()
