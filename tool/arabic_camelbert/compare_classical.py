"""Score CrispOffice's portable reading order on held-out Folio tokens."""

import argparse
import csv
import json
import subprocess
from pathlib import Path

from reading import reading_key


def score(tool, export, labels):
    output = subprocess.check_output(["dart", str(tool), str(export)], encoding="utf-8")
    predictions = {}
    for line in output.splitlines():
        ref, index, word, original, classical = json.loads(line)
        if (ref, index) in predictions:
            raise ValueError(f"duplicate token {ref}/{index}")
        predictions[ref, index] = word, original, classical
    total = native = ranked = wins = losses = 0
    with labels.open(encoding="utf-8") as source:
        for row in csv.DictReader(source, delimiter="\t"):
            if row["split"] == "train":
                continue
            key = row["ref"], int(row["token"])
            word, a, b = predictions.pop(key)
            if row["split"] != "test" or word != row["word"]:
                raise ValueError(f"unexpected label at {key}")
            expected = reading_key(row["reading"])
            x, y = reading_key(a) == expected, reading_key(b) == expected
            total += 1
            native += x
            ranked += y
            wins += y and not x
            losses += x and not y
    return dict(total=total, native=native, classical=ranked, wins=wins, losses=losses)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("dart_tool", type=Path)
    parser.add_argument("--sample", nargs=2, type=Path, action="append", required=True,
                        metavar=("EXPORT", "LABELS"))
    args = parser.parse_args()
    for export, labels in args.sample:
        print(labels, json.dumps(score(args.dart_tool, export, labels)), flush=True)
