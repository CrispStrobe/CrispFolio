"""Measure a native CrispNLP model against a completed, adjudicated POS sheet."""
import argparse
from collections import Counter
import hashlib
import json
from pathlib import Path
import subprocess

from compare_nlp_reviews import labels, template


def native_spans(text, doc):
    if doc["text"] != text:
        raise ValueError("input text changed")
    # Convert the UTF-8 byte boundaries reported by the native helper to the
    # character indices used by the independent review sheets.
    offsets = {0: 0}
    size = 0
    for i, char in enumerate(text, 1):
        size += len(char.encode())
        offsets[size] = i
    result = {}
    last = 0
    for token in doc["tokens"]:
        start, end = offsets.get(token["start"]), offsets.get(token["end"])
        if start is None or end is None or not last <= start < end or text[start:end] != token["text"]:
            raise ValueError("bad UTF-8 token offsets")
        result[start, end] = token["pos"]
        last = end
    return result


def compare(rows, sheet, predict):
    if sheet.keys() != rows.keys():
        raise ValueError("different panel")
    totals = Counter()
    groups = {}
    for key, row in rows.items():
        text = row["text"]
        if sheet[key]["text"] != text:
            raise ValueError("passage changed")
        gold = labels(text, sheet[key]["tokens"])
        pred = native_spans(text, predict(text))
        common = gold.keys() & pred.keys()
        scores = dict(passages=1, gold=len(gold), predicted=len(pred), shared=len(common),
                      correct=sum(gold[k] == pred[k] for k in common))
        totals.update(scores)
        groups.setdefault(row["genre"], Counter()).update(scores)

    def report(count):
        size = count["gold"] + count["predicted"]
        return dict(count, span_f1=2*count["shared"]/size, span_pos_f1=2*count["correct"]/size)
    return dict(total=report(totals), genres={k: report(c) for k, c in groups.items()})


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for key in ("panel", "adjudicated", "binary", "model"):
        parser.add_argument(key, type=Path)
    args = parser.parse_args()
    panel = json.loads(args.panel.read_bytes())
    language, = {s["lang"] for s in panel["sources"]}
    if language not in {"he", "ar", "fa", "grc", "la"}:
        raise ValueError("unsupported language")

    def predict(text):
        output = subprocess.check_output(
            [args.binary.resolve(), "--model", args.model.resolve(), "--language", language], input=text.encode(),
            timeout=90)
        return json.loads(output)

    scores = compare(template(panel), json.loads(args.adjudicated.read_bytes()), predict)
    scores["language"] = language
    scores["sha256"] = {k: hashlib.sha256(path.read_bytes()).hexdigest() for k, path in vars(args).items()}
    print(json.dumps(scores, indent=2))


if __name__ == "__main__":
    main()
