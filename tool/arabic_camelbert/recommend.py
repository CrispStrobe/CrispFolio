"""Generate optional offline suggestions for the reader from an --all export."""

import argparse
import json
import unicodedata
from pathlib import Path

MODEL_SHA = "8c4f14f11b596eda81eae5f5dc42840a8965bb44228bdc6cb236444527a4c729"
LABELS = Path(__file__).with_name("munqidh_readings.tsv")


def examples(passages):
    """Restore native order for scoring, retaining original pack offsets."""
    rows, offsets = [], {}
    for ref, passage in passages.items():
        for i, token in enumerate(passage["tokens"]):
            candidates = token["candidates"]
            if not candidates:
                continue
            if any("nativeRank" not in c or "contextScore" not in c for c in candidates):
                raise ValueError(f"{ref} token {i} requires --all-candidates")
            order = sorted(range(len(candidates)), key=lambda j: (
                candidates[j]["nativeRank"], candidates[j].get("modernOrder", j)
            ))
            offsets[ref, i] = order
            rows.append(("predict", (ref, i), token["word"], [], [candidates[j] for j in order]))
    return rows, offsets


def suggestions(passages, offsets, predictions):
    def letters(word):
        return "".join(c for c in word if not unicodedata.category(c).startswith("M"))

    def best(key, token):
        # Never suggest changing a source letter or an existing vocalization.
        word = token["word"]
        if not word or letters(word) != word:
            return None
        for rank in predictions.get(key, []):
            index = offsets[key][rank]
            form = token["candidates"][index].get("diac", "")
            if form != word and letters(form) == word:
                return index
        return None

    return [
        [best((ref, i), token) for i, token in enumerate(passage["tokens"])]
        for ref, passage in passages.items()
    ]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("training", "target", "model", "output"):
        parser.add_argument(name, type=Path)
    args = parser.parse_args()
    if args.output.exists():
        parser.error("Choose a new output file")

    from benchmark import encode_passages, fit_and_rank, load_examples, load_passages, sha
    if sha(args.model / "pytorch_model.bin") != MODEL_SHA:
        parser.error("Expected the pinned CAMeLBERT-CA checkpoint")
    training = load_passages(args.training)
    train = [row for row in load_examples(LABELS, training) if row[0] == "train"]
    target = load_passages(args.target, prefix="predict/")
    rows, offsets = examples(target)
    if not rows:
        parser.error("No CAMeL Morph candidates")
    passages = {ref: training[ref] for _, (ref, _), *_ in train}
    passages.update(target)
    vectors = encode_passages(passages, args.model)
    predictions = fit_and_rank(passages, train + rows, vectors, native=True)
    data = {
        "schema": 1, "model": MODEL_SHA, "labels": sha(LABELS),
        "training": sha(args.training), "target": sha(args.target),
        "indices": suggestions(target, offsets, predictions),
    }
    with args.output.open("x", encoding="utf-8") as stream:
        json.dump(data, stream)


if __name__ == "__main__":
    main()
