"""Prepare fresh natural units and independent reference projections, locally."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import unicodedata
from urllib.request import urlopen
import xml.etree.ElementTree as ET

from mirror_alcorpus import reading_text
from prepare_parallel_robustness import windows, json_bytes
from prepare_parallel_stress import HF, UGARIT

# Chosen from the annotation roster before running E5, not by similarity.
GREEK = {"iliad":[28,29,30,31,32,33,34,35,40,41,42,43,44,45,46,47],"crito":[184,185,186,187,189,190,191,192,193,195],"cyropaedia":[240,241,242,243,244,245,247,248,250,251,252,256,257,258,259,260]}
EXCLUDED = [0,1,2,3,4,5,11,17,18,19,23,26,36,37,38,39,49,52,55,56,57,59,60,72,73,74,75,77,83,90,91,92,95,100,106,108,109,110,111,118,122,125,126,127,129,142,144,145,146,149,153,160,161,162,163,165,171,176,179,180,181,188,194,196,197,198,199,212,213,215,216,217,220,223,235,236,237,238,246,249,253,254,255,261,268,269,270,271,272,273]
PUNCT = {".", ";", "·", "·", ":", "?", "!"}
SECTIONS = (
    [[186, 187], [188], [189, 190], [191], [192], [193, 194],
     [195, 196, 197, 198], [199], [200], [201], [202], [203, 204],
     [205, 206, 207], [208], [209]],
    [[186], list(range(188, 203)), [203], list(range(204, 209)), [209]],
)


def norm(text):
    return " ".join(unicodedata.normalize("NFC", text).split())


def split(text, punctuation=PUNCT):
    """Existing punctuation only; keep short turns with an adjacent clause."""
    tokens = text.split()
    start, chunks, indexes = 0, [], []
    for i, t in enumerate(tokens):
        if t in punctuation and i - start >= 3 and len(tokens) - i - 1 >= 3:
            chunks.append(tokens[start:i+1])
            start = i + 1
    chunks.append(tokens[start:])
    if not tokens:
        raise ValueError("Empty annotated row")
    for i, chunk in enumerate(chunks):
        indexes.extend([i] * len(chunk))
    return [" ".join(c) for c in chunks], indexes


def project(row, punctuation=PUNCT):
    a, ai = split(row["grc"], punctuation)
    b, bi = split(row["eng"], punctuation)
    sure, possible = set(), set()
    for token in row["alignment"].split():
        match = re.fullmatch(r"(\d+)-(\d+)([SP])", token)
        if not match:
            raise ValueError("Unexpected token annotation")
        i, j, kind = match.groups()
        (sure if kind == "S" else possible).add((ai[int(i)], bi[int(j)]))
    # Unannotated within-row pairs are not certified negatives either.
    unknown = {(i, j) for i in range(len(a)) for j in range(len(b))} - sure
    return a, b, sure, unknown, possible - sure


def prepare(source, output, fetch=False):
    source.mkdir(parents=True, exist_ok=True)
    inputs, strings, panels = {}, {}, {}

    def checked(name, url, size, sha, licence, credit):
        path = source / name
        if not path.exists() and fetch:
            with urlopen(url, timeout=90) as response:
                raw = response.read(size + 1)
            if len(raw) != size or hashlib.sha256(raw).hexdigest() != sha:
                raise ValueError("Unverified download " + name)
            path.write_bytes(raw)
        raw = path.read_bytes()
        if len(raw) != size or hashlib.sha256(raw).hexdigest() != sha:
            raise ValueError("Unverified source " + name)
        inputs[name] = dict(url=url, bytes=size, sha256=sha, licence=licence, credit=credit)
        return raw

    def unit(text):
        return [strings.setdefault(w, len(strings)) for w in windows(text)]

    def panel(name, pair, left, right, sure, unknown, evidence, roster):
        panels[name] = dict(pair=pair, sides=[[unit(t) for t in s] for s in (left, right)],
                            sure=sorted(sure), unknown=sorted(unknown), evidence=evidence,
                            roster=roster)

    raw = checked("grc-eng-goldstandards.json", UGARIT + "grc-eng/grc-eng-goldstandards.json",
                  167981, "20f274234b87e05aa04b43f3f7f4a3069e24d792856bfd01f0c5cc5622e2ce45",
                  "CC-BY-SA-4.0 annotations; local-only text", "Ugarit Alignment Gold Standards")
    checked("LICENSE-CC-BY-SA.md", UGARIT + "LICENSE-CC-BY-SA.md", 20132,
            "f68d5a3f2bcfd9d310380132048d079898d0b67c7e457bfc3ee60397b6a3c8bd",
            "CC-BY-SA-4.0", "Ugarit licence")
    rows = json.loads(raw)
    if len(rows) != 274 or any(not r["alignment"] for r in rows):
        raise ValueError("Unexpected Ugarit annotation census")
    selected = [i for ids in GREEK.values() for i in ids]
    if len(set(selected)) != len(selected) or set(selected) & set(EXCLUDED):
        raise ValueError("Overlap with prior Greek roster")
    for side in ("grc", "eng"):
        prior = {norm(rows[i][side]) for i in EXCLUDED}
        if any(norm(rows[i][side]) in prior for i in selected):
            raise ValueError("Exact prior Greek row repeated")
    for name, ids in GREEK.items():
        a, b, sure, unknown, possible = [], [], set(), set(), set()
        for rowid in ids:
            x, y, s, u, p = project(rows[rowid])
            for edges, destination in ((s, sure), (u, unknown), (p, possible)):
                destination.update((len(a) + i, len(b) + j) for i, j in edges)
            a.extend(x)
            b.extend(y)
        if len(sure) <= min(len(a), len(b)):
            raise ValueError("No projected natural split " + name)
        panel(name, "grc-eng", a, b, sure, unknown, "human-sure word-edge projection",
              dict(rows=ids, possibleOnly=sorted(possible)))

    registry = json.loads(Path(__file__).with_name("alcorpus_works.json").read_bytes())
    if registry["revision"] != "367369bf22532f512d5437ff9c759f08babc27b6":
        raise ValueError("Unexpected ALCorpus revision")

    def paragraphs(name):
        item = next(w for w in registry["works"] if w["id"] == "alcorpus-" + name)
        if item["licence"] != "CC-BY-SA-4.0":
            raise ValueError("Unexpected source licence")
        raw = checked(name, HF+registry["revision"]+"/"+item["path"],
                      item["bytes"], item["sha256"], item["licence"], item["credit"])
        return [(" ".join(reading_text(p).split()),
                 [int(m.get("n")) for m in p.findall(".//{*}milestone")
                  if m.get("unit") == "section" and m.get("n", "").isdigit()])
                for p in ET.fromstring(raw).findall(".//{*}body//{*}p")
                ] if name.startswith("alhaz-conf") else [
                    (" ".join(reading_text(p).split()), [])
                    for p in ET.fromstring(raw).findall(".//{*}body//{*}p")]

    # Only the selected paragraphs' section markers matter (later markers
    # can use compound numbers). Do not manufacture split paragraphs.
    a, b = paragraphs("alhaz-conf.ar"), paragraphs("alhaz-conf.la")
    if ([s for _, s in a[80:95]], [s for _, s in b[22:27]]) != SECTIONS:
        raise ValueError("Unexpected Alhazen natural boundaries")
    sure = {(i, j) for i, (_, x) in enumerate(a[80:95])
            for j, (_, y) in enumerate(b[22:27]) if set(x) & set(y)}
    if len(sure) != 16:
        raise ValueError("Unexpected Alhazen section-overlap census")
    # Latin 24 begins before the first marker (203), continuing section
    # 202; do not score that possible unmarked boundary as a negative.
    panel("alhazen-solar", "ar-la", [t for t, _ in a[80:95]],
          [t for t, _ in b[22:27]], sure, {(10, 2)},
          "editorial section-overlap proxy",
          dict(ar=list(range(80, 95)), la=list(range(22, 27)), sections=SECTIONS))
    # Theodosius is a same-domain cross-work negative; no within-work gold.
    a, b = paragraphs("theod-habit.ar"), paragraphs("theod-habit.la")
    panels["theodosius"] = dict(pair="ar-la", sides=[[unit(t) for t, _ in a[:5]],
                               [unit(t) for t, _ in b[:5]]],
                               evidence="cross-work decoy only", roster=dict(ar=list(range(5)), la=list(range(5))))
    if any(len(side) < 3 for p in panels.values() for side in p["sides"]):
        raise ValueError("Insufficient candidate-parent units")
    output.mkdir(parents=True, exist_ok=True)
    encoding = json_bytes(dict(pairs={"windows": {"rows": [dict(source=w, target=w) for w in strings]}}))
    (output / "encoding.json").write_bytes(encoding)
    manifest = dict(schema="parallel-robustness-v1", encodingSha256=hashlib.sha256(encoding).hexdigest(),
                    inputs=inputs, panels=panels, excludedGreekRows=EXCLUDED)
    (output / "manifest.json").write_bytes(json_bytes(manifest))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("sources", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--fetch", action="store_true")
    args = parser.parse_args()
    prepare(args.sources, args.output, args.fetch)
