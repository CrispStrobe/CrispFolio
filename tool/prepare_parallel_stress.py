#!/usr/bin/env python3
"""Prepare local-only, immutable paired passage panels (never commit text)."""
import argparse
import hashlib
import json
from pathlib import Path
import xml.etree.ElementTree as ET

from mirror_alcorpus import NS, metadata, reading_text

ROOT = Path(__file__).resolve().parent
HF = "https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/"
ARISTOTLE_REV = "f6bef505cf1e977965a31dbbe545a1c726bb13e1"
UGARIT_REV = "71ecd92479ae7025a6d3a3b340edf14ffe148281"
UGARIT = "https://raw.githubusercontent.com/UgaritAlignment/Alignment-Gold-Standards/" + UGARIT_REV + "/"


def checked(directory, name, size, digest):
    raw = (directory / name).read_bytes()
    if len(raw) != size or hashlib.sha256(raw).hexdigest() != digest:
        raise ValueError(f"Unverified input: {name}")
    return raw


def keyed(rows):
    result = {}
    for ref, text in rows:
        text = " ".join(text.split())
        if not ref or not text or ref in result:
            raise ValueError("Missing or repeated reference/text")
        result[ref] = text
    return result


def select(left, right, count):
    if list(left) != list(right) or len(left) < count or count < 6:
        raise ValueError("Mismatching references or undersized pool")
    refs = list(left)
    # Fixed evenly spaced indices, determined before any encoding.
    selected = [refs[i * (len(refs)-1) // (count-1)] for i in range(count)]
    rows = [{"ref": r, "source": left[r], "target": right[r]} for r in selected]
    for side in ("source", "target"):
        if len({r[side] for r in rows}) != count:
            raise ValueError("Repeated passage text")
    return rows


def prepare(directory):
    aristotle = json.loads((ROOT / "aristotle_works.json").read_text())
    alcorpus = json.loads((ROOT / "alcorpus_works.json").read_text())
    if alcorpus["revision"] != "367369bf22532f512d5437ff9c759f08babc27b6":
        raise ValueError("Changed Alcorpus registry")
    panels = []
    def add(name, pair, label, left, right, count, inputs):
        panels.append(dict(id=name, pair=pair, labelKind=label,
                           availablePairs=len(left), inputs=inputs,
                           rows=select(left, right, count)))
    for workid, langs, count in (("Poet", ("grc", "deu"), 8),
                                 ("Mem", ("grc", "eng"), 9)):
        work = next(w for w in aristotle["works"] if w["id"] == workid)
        sides, inputs = [], []
        for lang in langs:
            v = work["variants"][lang]
            name = f"{workid}-{lang}.json"
            raw = checked(directory, name, v["bytes"], v["sha256"])
            data = json.loads(raw)
            if len(data) != v["rows"]:
                raise ValueError("Unexpected column census")
            sides.append(keyed((r["ref"], r["text"]) for r in data))
            inputs.append(dict(url=HF+ARISTOTLE_REV+"/"+v["file"],
                               bytes=v["bytes"], sha256=v["sha256"],
                               licence=v["licence"], credit=v["credit"],
                               edition=v["edition"]))
        add(workid, "-".join(langs), "shared Bekker-column proxy",
            *sides, count, inputs)
    sides, inputs = [], []
    for lang in ("ar", "la"):
        id = "alcorpus-aver-mcint."+lang
        v = next(w for w in alcorpus["works"] if w["id"] == id)
        raw = checked(directory, id+".xml", v["bytes"], v["sha256"])
        # Exact source grant is checked by the existing corpus validator.
        metadata("aver-mcint_"+lang+".xml", raw)
        root = ET.fromstring(raw)
        sides.append(keyed((p.get("n"), reading_text(p))
                           for p in root.findall(".//t:body//t:p", NS) if p.get("n")))
        inputs.append(dict(url=HF+alcorpus["revision"]+"/"+v["path"],
                           bytes=v["bytes"], sha256=v["sha256"],
                           licence=v["licence"], credit=v["credit"],
                           edition=v["edition"]))
    if len(sides[0]) != 96 or len(sides[1]) != 96:
        raise ValueError("Unexpected paragraph census")
    add("aver-mcint", "ar-la", "shared scholarly paragraph-number proxy",
        *sides, 12, inputs)
    licence_hash = "f68d5a3f2bcfd9d310380132048d079898d0b67c7e457bfc3ee60397b6a3c8bd"
    data_hash = "281ba6e9b0e49d08c21d0b3b303b76c700dda9f8c098579521395a102a362978"
    checked(directory, "LICENSE-CC-BY-SA.md", 20132, licence_hash)
    rows = json.loads(checked(directory, "grc-lat-goldstandards.json", 51376, data_hash))
    if len(rows) != 100 or any(not r["alignment"] for r in rows):
        raise ValueError("Unexpected Ugarit census")
    add("ugarit-grc-lat", "grc-la", "independently annotated paired sentences",
        keyed((str(i), r["grc"]) for i,r in enumerate(rows)),
        keyed((str(i), r["lat"]) for i,r in enumerate(rows)), 24,
        [dict(url=UGARIT+"grc-lat/grc-lat-goldstandards.json", bytes=51376,
              sha256=data_hash, licence="CC-BY-SA-4.0 (annotations; local-only text)",
              credit="Palladino, Shamsian, Yousef, Wright, d’Orange Ferreira and dos Reis"),
         dict(url=UGARIT+"LICENSE-CC-BY-SA.md", bytes=20132, sha256=licence_hash)])
    return dict(schema="parallel-stress-v1", panels=panels)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input_dir", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    args.output.write_text(json.dumps(prepare(args.input_dir), ensure_ascii=False,
                                      sort_keys=True, separators=(",", ":"))+"\n")
