"""Pivot one complete CrispFolio features CSV into a document-feature matrix.

    python3 tool/research_matrix.py pos.csv > counts.csv
    python3 tool/research_matrix.py --per-10k < pos.csv > rates.csv

Only observed tokens contribute to the rate denominator. A unit without
annotations has NA in each feature column. Always inspect the missing count.
"""

import argparse
import csv
import sys


IDENTIFIERS = ["pack", "unit", "ref", "layer"]
TOTALS = ["tokens", "observed", "missing"]
FIELDS = IDENTIFIERS + TOTALS + ["value", "count", "per_10k", "coverage"]


def write_matrix(source, destination, *, per_10k=False):
    """Read UTF-8 CSV text, validate the entire table, then write wide CSV."""
    reader = csv.DictReader(source, strict=True)
    if sorted(reader.fieldnames or []) != sorted(FIELDS):
        raise ValueError("Expected one features table without a reference comparison")

    groups = {}
    features = set()
    schema = None
    for row in reader:
        if None in row or None in row.values():
            raise ValueError(f"Wrong column count on line {reader.line_num}")
        unit, layer = row["unit"], row["layer"]
        if unit not in {"pack", "part", "passage"} or not layer or not row["pack"]:
            raise ValueError(f"Invalid identifiers on line {reader.line_num}")
        if schema is not None and schema != (unit, layer):
            raise ValueError("Use one unit and one layer per matrix")
        schema = unit, layer
        key = tuple(row[name] for name in IDENTIFIERS)
        if not all(row[name].isascii() and row[name].isdigit() for name in TOTALS + ["count"]):
            raise ValueError(f"Invalid counts for {key}")
        totals = tuple(int(row[name]) for name in TOTALS)
        tokens, observed, missing = totals
        expected, counts = groups.setdefault(key, (totals, {}))
        if expected != totals or tokens != observed + missing:
            raise ValueError(f"Inconsistent denominators for {key}")
        value, count = row["value"], int(row["count"])
        if bool(value) != bool(observed) or bool(count) != bool(observed):
            raise ValueError(f"Invalid missing-value row for {key}")
        if value in counts:
            raise ValueError(f"Duplicate feature {value!r} for {key}")
        counts[value] = count
        if value:
            features.add(value)

    if not groups:
        raise ValueError("Empty features table")
    for key, ((_, observed, _), counts) in groups.items():
        if sum(counts.values()) != observed:
            raise ValueError(f"Incomplete or inconsistent counts for {key}")

    vocabulary = sorted(features)
    writer = csv.writer(destination)
    writer.writerow(IDENTIFIERS + TOTALS + [f"{layer}={value}" for value in vocabulary])
    for key, (totals, counts) in groups.items():
        observed = totals[1]
        if not observed:
            values = ["NA"] * len(vocabulary)
        else:
            values = [counts.get(value, 0) for value in vocabulary]
            if per_10k:
                values = [10000 * n / observed for n in values]
        writer.writerow([*key, *totals, *values])


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input", nargs="?", default="-", help="features CSV, default stdin")
    parser.add_argument("--per-10k", action="store_true", help="rates per 10,000 observed tokens")
    args = parser.parse_args()
    sys.stdout.reconfigure(encoding="utf-8", newline="")
    try:
        if args.input == "-":
            sys.stdin.reconfigure(encoding="utf-8-sig", newline="")
            write_matrix(sys.stdin, sys.stdout, per_10k=args.per_10k)
        else:
            with open(args.input, encoding="utf-8-sig", newline="") as stream:
                write_matrix(stream, sys.stdout, per_10k=args.per_10k)
    except (OSError, ValueError, csv.Error) as error:
        parser.error(str(error))
