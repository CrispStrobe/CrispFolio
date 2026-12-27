"""Measure supplied marks on verified ALCorpus paragraphs, without modifying text."""
import argparse
import csv
import hashlib
import json
from pathlib import Path
import re
import sys
import xml.etree.ElementTree as ET

from alcorpus_index import REGISTRY, rows
from mirror_alcorpus import NS, reading_text

LETTER = r"[\u0621-\u063a\u0641-\u064a\u0671]"
MARKS = r"[\u064b-\u065f\u0670]*"
VOWEL = r"[\u064b-\u0650\u0652]"
WORD = re.compile(r"[\u0621-\u063a\u0641-\u064a\u064b-\u065f\u0670\u0671]+")
PATTERNS = {
    "marked": re.compile(r"[\u064b-\u0652\u0670]"),
    "vowel_or_sukun": re.compile(VOWEL),
    "final": re.compile(VOWEL + MARKS + "$"),
    "shadda": re.compile(r"\u0651"),
    "hamza": re.compile(r"[ءأؤإئ\u0654\u0655]"),
    "internal": re.compile(VOWEL + MARKS + LETTER),
}


def counts(raw):
    body = ET.fromstring(raw).find("t:text/t:body", NS)
    if body is None:
        raise ValueError("missing TEI body")
    totals = dict(words=0, **dict.fromkeys(PATTERNS, 0))

    def paragraphs(node):
        kind = node.tag.rsplit("}", 1)[-1]
        if kind in {"note", "figure", "head", "fw", "front", "back", "lg", "l"}:
            return
        if kind == "p":
            yield reading_text(node)
            return
        for child in node:
            yield from paragraphs(child)

    for paragraph in paragraphs(body):
        for word in WORD.findall(paragraph):
            if not re.search(LETTER, word):
                continue
            totals["words"] += 1
            for key, pattern in PATTERNS.items():
                totals[key] += int(pattern.search(word) is not None)
    return totals


def report(root, limit=None):
    registry = json.loads(REGISTRY.read_bytes())
    list(rows(registry))
    for w in registry["works"]:
        if w["language"] != "ar" or (limit is not None and w["bytes"] >= limit):
            continue
        raw = (root / w["path"]).read_bytes()
        if len(raw) != w["bytes"] or hashlib.sha256(raw).hexdigest() != w["sha256"]:
            raise ValueError("changed edition: " + w["id"])
        yield {"id": w["id"], **counts(raw)}


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("snapshot", type=Path)
    parser.add_argument("--under-bytes", type=int)
    args = parser.parse_args()
    records = list(report(args.snapshot, args.under_bytes))
    writer = csv.DictWriter(sys.stdout, fieldnames=["id", "words", *PATTERNS], lineterminator="\n")
    writer.writeheader()
    writer.writerows(records)
