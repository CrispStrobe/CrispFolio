"""Independently verify valid 2x2 context tables against SciPy (descriptive G²)."""
import argparse
import hashlib
import json
import math
from pathlib import Path

import scipy
from scipy.stats import chi2_contingency

PROTOCOL = "study24-collocation-opportunity-v1"
CELL_KEYS = ("near_term", "near_other", "far_term", "far_other")
TOLERANCE = 1e-9


def compare(row):
    cells = row["cells"]
    if set(cells) != set(CELL_KEYS):
        raise ValueError("unexpected cells")
    a, b, c, d = (cells[k] for k in CELL_KEYS)
    if any(type(n) is not int or n < 0 for n in (a, b, c, d)):
        raise ValueError("cells must be nonnegative integers")
    if min(a + b, c + d, a + c, b + d) == 0:
        expected = 0.0
    else:
        expected = float(chi2_contingency(
            [[a, b], [c, d]], correction=False, lambda_="log-likelihood"
        ).statistic)
        expected = math.copysign(expected, a * d - b * c) if a * d != b * c else 0.0
    actual = row["signed_g2"]
    if type(actual) not in (int, float) or not math.isfinite(actual):
        raise ValueError("invalid score")
    delta = abs(expected - actual)
    if delta > TOLERANCE:
        raise ValueError(f"G² mismatch: {cells}, expected {expected}, got {actual}")
    return delta


def validate(data):
    if data["protocol"] != PROTOCOL or len(data["tables"]) != 518:
        raise ValueError("incomplete mathematical panel")
    fixture = data["fixture"]
    if {k: fixture[k] for k in ("population", "context", "nodes", "matches")} != {
        "population": 10, "context": 3, "nodes": 2, "matches": 2
    }:
        raise ValueError("incorrect overlap/population geometry")
    expected = {"x": (2, 1, 3, 4), "the": (1, 2, 0, 7)}
    if set(fixture["rows"]) != set(expected):
        raise ValueError("incorrect collocation candidates")
    for word, cells in expected.items():
        if fixture["rows"][word]["cells"] != dict(zip(CELL_KEYS, cells)):
            raise ValueError(f"incorrect fixture cells for {word}")
    rows = data["tables"] + list(fixture["rows"].values())
    return {
        "protocol": PROTOCOL,
        "scipy_version": scipy.__version__,
        "tables_compared": len(rows),
        "production_fixture_rows": len(fixture["rows"]),
        "absolute_tolerance": TOLERANCE,
        "max_absolute_error": max(map(compare, rows)),
        "passed": True,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("observations", type=Path)
    parser.add_argument("receipt", type=Path)
    args = parser.parse_args()
    raw = args.observations.read_bytes()
    receipt = validate(json.loads(raw))
    receipt["observations_sha256"] = hashlib.sha256(raw).hexdigest()
    args.receipt.write_text(json.dumps(receipt, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(receipt))


if __name__ == "__main__":
    main()
