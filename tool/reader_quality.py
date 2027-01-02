"""Reconcile deployment artifacts and flag lost translations across catalogue revisions."""
from collections import Counter
import gzip
import hashlib
import json
from pathlib import Path
import re
import sys


def coverage(catalog):
    result = {}
    for wid, _, _, _, variants in catalog["works"]:
        if wid in result:
            raise ValueError(f"duplicate work {wid}")
        result[wid] = {v[2] for v in variants if v[8] == "reader-mapped" and v[6]}
    return result


def audit(site, previous=None):
    folder = site / "dataset-index"

    def read(name):
        return json.loads((folder / name).read_bytes())

    summary, catalog, gaps = map(read, ("summary.json", "catalog.json", "work-gaps.json"))
    revision, commit = summary["revision"], summary["readerCommit"]
    if (catalog["revision"] != revision or gaps["revision"] != revision
            or gaps["readerCommit"] != commit):
        raise ValueError("mixed catalogue revisions")
    current = coverage(catalog)
    held = {wid for wid, languages in current.items() if not languages}
    if (held != {g["id"] for g in gaps["works"]} or len(held) != len(gaps["works"])
            or len(held) != summary["worksWithoutReader"]
            or len(current) != summary["works"]
            or len(current) - len(held) != summary["worksWithReader"]
            or Counter(g["status"] for g in gaps["works"]) != summary["workGapCounts"]):
        raise ValueError("inconsistent work coverage")

    routes = {}
    with gzip.open(site / "assets/reader-index.tsv.gz", "rt", encoding="utf-8") as rows:
        if rows.readline().rstrip("\n").split("\t") != ["crispfolio-reader-index-v2", commit, revision]:
            raise ValueError("stale reader index")
        for line in rows:
            collection, *cells = line.rstrip("\n").split("\t")
            if collection != "dataset-etext":
                continue
            rid = cells[0]
            path, pin, digest = cells[6].split("|")
            if (pin != revision or rid in routes or not re.fullmatch("[0-9a-f]{64}", digest)
                    or rid != "dataset-etext." + hashlib.sha256(path.encode()).hexdigest()):
                raise ValueError(f"invalid edition ticket {rid}")
            routes[rid] = path

    seen = set()
    for wid, _, _, _, variants in catalog["works"]:
        for v in variants:
            if v[8] != "reader-mapped":
                continue
            if not v[6]:
                raise ValueError(f"missing reader for {wid}")
            for rid in v[6]:
                if rid.startswith("dataset-etext."):
                    if routes.get(rid) != v[1]:
                        raise ValueError(f"broken reader link {rid}")
                    seen.add(rid)
    if seen != set(routes):
        raise ValueError("orphaned edition tickets")
    lost = []
    if previous:
        for wid, languages in coverage(json.loads(previous.read_bytes())).items():
            for language in languages - current.get(wid, set()):
                lost.append({"work": wid, "language": language})
    return sorted(lost, key=lambda row: (row["work"], str(row["language"])))


if __name__ == "__main__":
    lost = audit(Path(sys.argv[1]), Path(sys.argv[2]) if len(sys.argv) > 2 else None)
    if lost:
        # A reviewed withdrawal is allowed. Never reactivate a held ticket.
        print(f"::warning::{len(lost)} previously readable work/language pairs lost")
        print(json.dumps(lost, ensure_ascii=False))
    print("Catalogue, work holds and edition tickets reconcile")
