"""Prepare translator transfer from verified, edition-local files."""
import argparse
import hashlib
import json
from pathlib import Path
import xml.etree.ElementTree as ET

from mirror_alcorpus import reading_text
from prepare_parallel_robustness import pack
from prepare_parallel_stress import ARISTOTLE_REV, HF
from prepare_window_support import add_cross_work_cases

ROOT = Path(__file__).resolve().parent
# Zero-based TEI body paragraphs, matched by procedure before scoring.
ASTROLABE = [(1, 3), (2, 4), (3, 5), (4, 6), (7, 10), (8, 11),
             (9, 12), (11, 14), (12, 15), (13, 16), (14, 17), (19, 22)]


def prepare(directory, output, confirmation=False):
    al = json.loads((ROOT / "alcorpus_works.json").read_bytes())
    aris = json.loads((ROOT / "aristotle_works.json").read_bytes())
    panels = []

    def read(name, meta, url):
        raw = (directory / name).read_bytes()
        if len(raw) != meta["bytes"] or hashlib.sha256(raw).hexdigest() != meta["sha256"]:
            raise ValueError(name)
        inputs.append(dict(name=name, url=url, sha256=meta["sha256"], licence=meta["licence"]))
        return raw

    pair = ("GC", "Oec") if confirmation else ("IA", "Spir")
    for work in pair:
        inputs = []
        editions = next(x["variants"] for x in aris["works"] if x["id"] == work)
        sides = []
        for lang in ("grc", "eng"):
            m = editions[lang]
            data = json.loads(read(work + lang, m, HF + ARISTOTLE_REV + "/" + m["file"]))
            sides.append({x["ref"]: x["text"] for x in data})
        a, b = sides
        refs = [key for key in a if key in b][:6]
        panels.append(dict(id=work, pair="grc-eng", inputs=inputs,
                           rows=[dict(ref=k, source=a[k], target=b[k]) for k in refs]))
    inputs = []
    sides = []
    for name in ("saffar-astrolab.ar", "saffar-astrolab-pt.la"):
        m = next(x for x in al["works"] if x["id"] == "alcorpus-" + name)
        root = ET.fromstring(read(name, m, HF + al["revision"] + "/" + m["path"]))
        sides.append([" ".join(reading_text(p).split()) for p in root.findall(".//{*}body//{*}p")])
    mapping = [(i, i + 1) for i in range(27, 33)] if confirmation else ASTROLABE
    panels.append(dict(id="Saffar", pair="ara-lat", inputs=inputs,
                       rows=[dict(ref=f"{i}-{j}", source=sides[0][i], target=sides[1][j])
                             for i, j in mapping]))
    pack(panels, output, "qualification")
    add_cross_work_cases(output, [pair])



def natural(directory, output):
    """Contiguous Saffar paragraphs. Keep original boundaries on each side."""
    from prepare_parallel_robustness import windows, json_bytes
    al = json.loads((ROOT / "alcorpus_works.json").read_bytes())
    strings, sides = {}, []
    for name, indexes in (("saffar-astrolab.ar", range(17, 27)),
                          ("saffar-astrolab-pt.la", range(20, 28))):
        m = next(x for x in al["works"] if x["id"] == "alcorpus-" + name)
        raw = (directory / name).read_bytes()
        if hashlib.sha256(raw).hexdigest() != m["sha256"]:
            raise ValueError(name)
        ps = ET.fromstring(raw).findall(".//{*}body//{*}p")
        sides.append([dict(ref=str(i), windows=[strings.setdefault(w, len(strings))
                      for w in windows(reading_text(ps[i]))]) for i in indexes])
    output.mkdir(parents=True, exist_ok=True)
    data = json_bytes(dict(pairs={"windows": {"rows": [dict(source=w, target=w) for w in strings]}}))
    (output / "encoding.json").write_bytes(data)
    manifest = dict(schema="parallel-robustness-v1", encodingSha256=hashlib.sha256(data).hexdigest(),
                    panels=[dict(id="Saffar3", cases=dict(intact=sides))])
    (output / "manifest.json").write_bytes(json_bytes(manifest))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    prepare(args.input, args.output)
    natural(args.input, args.output / "natural")
    prepare(args.input, args.output / "confirmation", True)
