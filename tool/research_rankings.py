"""Re-score stored passage-reuse rankings offline. No retrieval or inference runs.

    python3 tool/research_rankings.py [docs/benchmarks/passage-reuse.json]

Each probe counts once, even when origins repeat. Any designated source is a
hit. The first such rank contributes 1/rank to MRR@5 and a miss contributes 0.
Controls have no designated match and report reviewer workload separately.
"""

import argparse
import hashlib
import json
import math
from pathlib import Path


RECEIPT = Path(__file__).resolve().parents[1] / "docs/benchmarks/passage-reuse.json"
PIN = "05067deff93860dc485280e9392a9816ccdf8c6f6c83635323530bd98034670e"
CHANNELS = ("lexical", "semantic", "hybrid")
SHORTLIST = "augustineShortlist"


def _unique_keys(pairs):
    row = dict(pairs)
    if len(row) != len(pairs):
        raise ValueError("Duplicate JSON field")
    return row


def _identifier(value):
    return isinstance(value, str) and value and value == value.strip()


def _validate(row, number):
    if not isinstance(row, dict) or row.get("kind") not in ("excerpt", "constructed", "control"):
        raise ValueError(f"Probe {number}: unknown kind")
    channels = CHANNELS if row["kind"] == "excerpt" else (*CHANNELS, SHORTLIST)
    fields = {"kind", "origin", "expected", "bestCosine", "gap", *channels}
    if row.keys() != fields or not _identifier(row["origin"]):
        raise ValueError(f"Probe {number}: invalid fields or origin")
    for field in ("bestCosine", "gap"):
        value = row[field]
        if type(value) not in (int, float) or not math.isfinite(value):
            raise ValueError(f"Probe {number}: invalid {field}")
    if abs(row["bestCosine"]) > 1 or row["gap"] < 0:
        raise ValueError(f"Probe {number}: invalid cosine or score gap")
    for name in ("expected", *channels):
        ids = row[name]
        if not isinstance(ids, list) or not all(map(_identifier, ids)) or len(set(ids)) != len(ids):
            raise ValueError(f"Probe {number}: expected distinct source IDs in {name}")
        if name != "expected" and len(ids) > 5:
            raise ValueError(f"Probe {number}: {name} has more than five ranks")
    if bool(row["expected"]) != (row["kind"] != "control"):
        raise ValueError(f"Probe {number}: only controls may have empty expected IDs")


def _score(rows, channel):
    count = len(rows)
    if rows[0]["kind"] == "control":
        sizes = [len(row[channel]) for row in rows]
        return dict(probes=count, with_suggestions=sum(map(bool, sizes)), suggestions=sum(sizes))
    ranks = [
        next((i for i, ref in enumerate(row[channel], 1) if ref in row["expected"]), None)
        for row in rows
    ]
    hits1, hits5 = ranks.count(1), sum(map(bool, ranks))
    return dict(
        probes=count, hits_at_1=hits1, hits_at_5=hits5,
        hit_at_1=hits1 / count, hit_at_5=hits5 / count,
        mrr_at_5=math.fsum(1 / rank for rank in ranks if rank) / count, ranks=ranks,
    )


def replay(data):
    """Validate a benchmark_reuse.py JSON receipt and score its saved top five."""
    doc = json.loads(data.decode("utf-8"), object_pairs_hook=_unique_keys)
    if not isinstance(doc, dict) or doc.keys() != {"probes", "verses", "windows"}:
        raise ValueError("Expected a passage-reuse receipt")
    if any(type(doc[k]) is not int or doc[k] < 1 for k in ("verses", "windows")):
        raise ValueError("Expected positive verse and window counts")
    if not isinstance(doc["probes"], list) or not doc["probes"]:
        raise ValueError("Expected a nonempty list of probes")
    groups = {}
    for number, row in enumerate(doc["probes"], 1):
        _validate(row, number)
        groups.setdefault(row["kind"], []).append(row)
    digest = hashlib.sha256(data).hexdigest()
    return {
        "provenance": {
            "mode": "offline_replay_of_stored_rankings",
            "sha256": digest,
            "source": "docs/benchmarks/passage-reuse.json" if digest == PIN else "custom",
            "generator": "tool/benchmark_reuse.py" if digest == PIN else None,
            "verses": doc["verses"], "windows": doc["windows"],
        },
        "groups": {
            kind: {channel: _score(rows, channel) for channel in CHANNELS}
            for kind, rows in groups.items()
        },
        # A smaller search space with prior knowledge of the source author.
        SHORTLIST: {k: _score(rows, SHORTLIST) for k, rows in groups.items() if k != "excerpt"},
        "scope": "Selected probes only. Rankings do not establish attribution or span accuracy.",
    }


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("receipt", nargs="?", type=Path, default=RECEIPT)
    args = parser.parse_args()
    try:
        print(json.dumps(replay(args.receipt.read_bytes()), indent=2, allow_nan=False))
    except (OSError, ValueError, OverflowError) as error:
        parser.error(str(error))
