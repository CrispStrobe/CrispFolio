"""Prepare pinned Arabic–Latin passages. Keep reference assignments outside inference."""
import argparse
import hashlib
import json
from pathlib import Path
import xml.etree.ElementTree as ET

from mirror_alcorpus import reading_text
from prepare_parallel_robustness import windows, json_bytes
from prepare_parallel_stress import HF


def prepare(directory, output, confirmation=False):
    registry = json.loads(Path(__file__).with_name("alcorpus_works.json").read_bytes())
    inputs, strings, panels = {}, {}, {}

    def paragraphs(name):
        item = next(w for w in registry["works"] if w["id"] == "alcorpus-" + name)
        raw = (directory / name).read_bytes()
        if (len(raw) != item["bytes"] or hashlib.sha256(raw).hexdigest() != item["sha256"]
                or item["licence"] != "CC-BY-SA-4.0"):
            raise ValueError(name)
        inputs[name] = dict(url=HF + registry["revision"] + "/" + item["path"],
                            sha256=item["sha256"], licence=item["licence"])
        return [" ".join(reading_text(p).split()) for p in
                ET.fromstring(raw).findall(".//{*}body//{*}p")]

    def unit(text):
        return [strings.setdefault(w, len(strings)) for w in windows(text)]

    def panel(name, left, right):
        if len(left) != len(right):
            raise ValueError(name)
        panels[name] = [[unit(t) for t in side] for side in (left, right)]

    # Topic boundaries in the first Arabic paragraph, Latin body paragraphs 2–12.
    words = paragraphs("algorismi-algebra.ar")[0].split()
    cuts = [473, 551, 615, 660, 688, 758, 833, 890, 997, 1089, 1182, 1248]
    if not confirmation:
        panel("Chester", [" ".join(words[i:j]) for i, j in zip(cuts, cuts[1:])],
          paragraphs("algorismi-algebra-rc.la")[2:13])
    a, b = paragraphs("mesue-aph.ar"), paragraphs("mesue-aph-b.la")
    ids = list(range(1, 10)) + [12, 13] + list(range(16, 24))
    if confirmation:
        ids = range(28, 46)
    panel("Giles", [a[i] for i in ids], [b[i - (2 if confirmation else 1)] for i in ids])
    a, b = paragraphs("saffar-astrolab.ar"), paragraphs("saffar-astrolab-js.la")
    if confirmation:
        panel("Astrolabe", a[27:40], b[26:39])
    else:
        panel("Astrolabe", a[1:17], b[2:18])
        panels["boundary"] = [[unit(t) for t in side] for side in (a[19:27], b[20:26])]
    output.mkdir(parents=True, exist_ok=True)
    data = json_bytes(dict(pairs={"windows": {"rows": [dict(source=w, target=w) for w in strings]}}))
    (output / "encoding.json").write_bytes(data)
    manifest = dict(schema="parallel-robustness-v1", encodingSha256=hashlib.sha256(data).hexdigest(),
                    inputs=inputs, panels=panels)
    (output / "manifest.json").write_bytes(json_bytes(manifest))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    prepare(args.input, args.output)
    prepare(args.input, args.output / 'confirmation', True)
