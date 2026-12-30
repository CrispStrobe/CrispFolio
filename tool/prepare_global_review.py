"""Generate blind local annotation packets. Never publish source text."""
import argparse
import hashlib
import json
from pathlib import Path
import xml.etree.ElementTree as ET

from mirror_alcorpus import reading_text

ROOT = Path(__file__).resolve().parent


def packet(work, registry, source):
    result = {}
    for lang in ("ar", "la"):
        name = work[lang]
        item = registry[name]
        data = (source/name).read_bytes()
        if hashlib.sha256(data).hexdigest() != item["sha256"]:
            raise ValueError(name)
        paragraphs = ET.fromstring(data).findall(".//{*}body//{*}p")
        result[lang] = dict(id=name, sha256=item["sha256"], credit=item["credit"],
                            licence=item["licence"], source=item["source_url"],
                            paragraphs=[dict(id=i, text=reading_text(p))
                                        for i, p in enumerate(paragraphs)])
    return dict(sources=result, reviewer=None, blocks=[], complete=False)


def validate(review):
    if not review["reviewer"] or review["complete"] is not True:
        raise ValueError("Unfinished review")
    covered = {"ar": set(), "la": set()}
    for block in review["blocks"]:
        if block["kind"] not in ("translation", "commentary", "omission", "uncertain"):
            raise ValueError("Unknown block type")
        if not block["ar"] and not block["la"]:
            raise ValueError("Empty block")
        if block["kind"] == "translation" and not (block["ar"] and block["la"]):
            raise ValueError("Translation missing one side")
        if block["kind"] == "omission" and block["ar"] and block["la"]:
            raise ValueError("Omission must be one-sided")
        for lang in covered:
            covered[lang].update(block[lang])
    for lang, ids in covered.items():
        if ids != set(range(len(review["sources"][lang]["paragraphs"]))):
            raise ValueError("Incomplete or out-of-range references")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source", type=Path)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    registry = {w["id"]: w for w in json.loads((ROOT/"alcorpus_works.json").read_bytes())["works"]}
    roster = json.loads((ROOT/"global_review_roster.json").read_bytes())
    args.output.mkdir(parents=True, exist_ok=True)
    for work in roster:
        data = packet(work, registry, args.source)
        with (args.output/(work["ar"]+".json")).open("x", encoding="utf-8") as f:
            json.dump(data, f, ensure_ascii=False, indent=2)


if __name__ == "__main__":
    main()
