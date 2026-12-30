"""Aggregate paired learn-coverage summaries locally, without exposing profile data."""
import argparse
import json
from pathlib import Path
from statistics import mean

SKILLS = ("recognition", "production", "spelling", "morphology", "diacritics",
          "inflection", "principalParts", "syntax")


def counts(snapshot, skill):
    row = snapshot["review_summary"]["skills"][skill]
    hits, total = row["delayed_correct"], row["delayed_attempts"]
    if type(hits) is not int or type(total) is not int or not 0 <= hits <= total:
        raise ValueError("Invalid delayed counters")
    return hits, total


def summarize(pairs):
    results = {}
    for skill in SKILLS:
        hits = attempts = 0
        rates = []
        for before, after in pairs:
            a, b = counts(before, skill)
            c, d = counts(after, skill)
            if not 0 <= c-a <= d-b:
                raise ValueError("Incompatible snapshots or reset counters")
            if d > b:
                hits += c-a
                attempts += d-b
                rates.append((c-a) / (d-b))
        results[skill] = dict(observed=len(rates), unobserved=len(pairs)-len(rates),
                              correct=hits, attempts=attempts,
                              learner_mean=mean(rates) if rates else None,
                              pooled=hits/attempts if attempts else None)
    return results


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pair", nargs=2, action="append", type=Path, required=True,
                        metavar=("BEFORE", "AFTER"))
    paths = parser.parse_args().pair
    if len({p.resolve() for pair in paths for p in pair}) != 2 * len(paths):
        parser.error("Use each learner snapshot exactly once")
    observations = [tuple(json.loads(p.read_text(encoding="utf8")) for p in pair) for pair in paths]
    print(json.dumps(summarize(observations), indent=2))
