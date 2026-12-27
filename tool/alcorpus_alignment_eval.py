"""Measure the generic Dart matcher on pinned Arabic–Latin samples."""
import argparse
from collections import Counter, defaultdict
import json
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory

from alcorpus_find import verified_tei
from alcorpus_index import REGISTRY, REVISION
from mirror_alcorpus import NS, reading_text


def score(result, expected):
    """Vote by source tokens. Abstain on cross-boundary rows and tied winners."""
    votes = defaultdict(Counter)
    left, right = (result[k]["refs"] for k in ("source", "target"))
    for row in result["rows"]:
        if row["kind"] == "gap":
            continue
        a, b = row["source"], row["target"]
        if a[2] == a[3] and b[2] == b[3]:
            votes[left[a[2]]][right[b[2]]] += a[1] - a[0]
    hits = abstained = 0
    for key, answer in expected.items():
        top = votes[key].most_common(2)
        if not top or len(top) == 2 and top[0][1] == top[1][1]:
            abstained += 1
        elif top[0][0] == answer:
            hits += 1
    return dict(correct=hits, total=len(expected), abstained=abstained)


def evaluate(snapshot, executable, tmp):
    registry = json.loads(REGISTRY.read_text(encoding="utf-8"))
    if registry["revision"] != REVISION:
        raise ValueError("unexpected registry")
    works = {w["id"]: w for w in registry["works"]}

    def edition(key):
        work = works["alcorpus-" + key]
        doc = verified_tei(snapshot, work)
        return snapshot / work["path"], doc.find("t:text/t:body", NS)

    def report(name, a, b, expected):
        data = json.loads(subprocess.check_output([executable, "ar", a, "la", b]))
        print(name, data["trust"], round(data["proof"], 4), score(data, expected), flush=True)

    def paragraphs(key):
        path, body = edition(key)
        nodes = body.findall(".//t:p", NS)
        labels = [p.get("n") for p in nodes]
        return path, labels

    a, left = paragraphs("aver-mcint.ar")
    b, right = paragraphs("aver-mcint.la")

    data = json.loads(subprocess.check_output([executable, "ar", a, "la", b]))

    def keyed(side, numbers):
        refs = [r for r in data[side]["refs"] if "head" not in r]
        pairs = {n: ref for n, ref in zip(numbers, refs, strict=True) if n}
        if len(pairs) != 96 or len(set(refs)) != len(refs):
            raise ValueError("unexpected commentary references")
        return pairs
    src, dst = keyed("source", left), keyed("target", right)
    print("aver-mcint", data["trust"], round(data["proof"], 4),
          score(data, {ref: dst[n] for n, ref in src.items()}), flush=True)

    def parts(key, kind):
        _, body = edition(key)
        return [" ".join(reading_text(d).split()) for d in body.findall(".//t:div", NS)
                if d.get("type") == kind]

    def sample(name, left, right, order=None):
        if len(left) != len(right) or not all(left + right):
            raise ValueError(name)
        a, b = tmp / "ar.txt", tmp / "la.txt"
        a.write_text("\n\n".join(left), encoding="utf-8")
        b.write_text("\n\n".join(right), encoding="utf-8")
        order = order or range(1, len(left) + 1)
        report(name, a, b, {str(i): str(j) for i, j in enumerate(order, 1)})

    sample("logic", parts("gazali-maqasid.ar", "art"), parts("gazali-maqasid-log.la", "pars"))
    for name, count in [("avic-met", 8), ("avic-gen", 5)]:
        sample(name, parts(name + ".ar", "chapter")[:count], parts(name + ".la", "chapter")[:count])
    sample("heart", parts("avic-vircord.ar", None)[2:10], parts("avic-vircord.la", None)[2:10])
    # Latin headings start at I.2 and place I.12 after II.4.
    left, right = parts("avic-log.ar", "chapter")[1:], parts("avic-log.la", None)
    sample("isagoge-printed", left, right, [*range(1, 11), 17, *range(11, 17)])
    sample("isagoge-restored", left, right[:10] + right[-1:] + right[10:-1])


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("snapshot", type=Path)
    parser.add_argument("executable", type=Path)
    args = parser.parse_args()
    with TemporaryDirectory() as folder:
        evaluate(args.snapshot, args.executable.resolve(), Path(folder))
