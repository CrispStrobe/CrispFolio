"""Look up a zero-based token in offline alignment JSON in either direction."""
import argparse
import json
from pathlib import Path


def project(row, token, reverse=False):
    """Interpolate between neighboring landmarks, with endpoints as fallback."""
    src, dst = ("target", "source") if reverse else ("source", "target")
    start, end = row[src][:2]
    lo, hi = row[dst][:2]
    if not start <= token <= end or start >= end or lo >= hi:
        raise ValueError("invalid span or token")
    linear = lo + (token-start) * (hi-lo) / (end-start)
    before, after = (start, lo), (end, hi)
    for pair in row.get("landmarks", []):
        x, y = reversed(pair) if reverse else pair
        if x == start or y == lo:
            continue
        if x > token:
            after = x, y
            break
        before = x, y
    u, v = before
    s, t = after
    return linear, v + (token-u) * (t-v) / (s-u), before, after


def lookup(data, token, reverse=False):
    src, dst = ("target", "source") if reverse else ("source", "target")
    for row in data["rows"]:
        if src not in row:
            continue
        start, end = row[src][:2]
        if start <= token < end:
            result = dict(status="candidates-only", trust=data["trust"], kind=row["kind"],
                          side=dst, inputToken=token, sha256=data[dst+"Sha256"])
            if dst not in row:
                return result
            lo, hi, first, last = row[dst]
            linear, estimate, before, after = project(row, token, reverse)
            result.update(token=min(hi-1, round(estimate)), span=[lo, hi],
                          refs=data[dst]["refs"][first:last+1],
                          linearToken=min(hi-1, round(linear)), bounds=[before, after])
            return result
    raise ValueError("token outside the aligned window")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("alignment", type=Path)
    parser.add_argument("token", type=int)
    parser.add_argument("--reverse", action="store_true")
    args = parser.parse_args()
    try:
        data = json.loads(args.alignment.read_text(encoding="utf-8"))
        print(json.dumps(lookup(data, args.token, args.reverse), ensure_ascii=False))
    except (ValueError, KeyError, TypeError, IndexError, OSError) as exc:
        parser.error(str(exc))
