"""Prepare pinned Arabic–Latin passages. Keep reference assignments outside inference."""
import argparse
import hashlib
import json
from pathlib import Path
import xml.etree.ElementTree as ET

from mirror_alcorpus import reading_text
from prepare_parallel_robustness import windows, json_bytes
from prepare_parallel_stress import HF


def prepare(directory, output):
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

    for name, stop in (("thab-ann", 30), ("alhaz-conf", 19)):
        a = paragraphs(name + ".ar")[:stop]
        b = paragraphs(name + ".la")[:6]
        if name == "alhaz-conf":
            a = a[5:]
            # Only the first two sentences continue Latin paragraph 5.
            a[-1] = ". ".join(a[-1].split(". ")[:2]) + "."
        panels[name] = [[unit(t) for t in side] for side in (a, b)]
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
