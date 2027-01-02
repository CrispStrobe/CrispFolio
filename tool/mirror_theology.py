#!/usr/bin/env python3
"""Mirror pinned public-domain Project Gutenberg theology works.

    python3 tool/mirror_theology.py --output build/hf-crispfolio-sources

The snapshot tool/theology_works.json is created by
tool/ocl_pg_theology_intake.py. This script verifies every pinned byte count
and SHA-256 digest, checks the PG header, and mirrors raw texts verbatim.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import sys
import time
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SNAPSHOT = ROOT / "tool" / "theology_works.json"
USER_AGENT = "CrispFolio-mirror/1.0 (https://github.com/CrispStrobe/CrispFolio)"


def fetch(url: str, tries: int = 4) -> bytes:
    last = None
    for attempt in range(1, tries + 1):
        try:
            request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
            with urllib.request.urlopen(request, timeout=180) as response:
                return response.read()
        except Exception as exc:  # noqa: BLE001
            last = exc
            if attempt < tries:
                time.sleep(2 * attempt)
    raise RuntimeError(f"could not download {url}: {last}")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, default=ROOT / "build" / "hf-crispfolio-sources")
    parser.add_argument("--snapshot", type=Path, default=SNAPSHOT,
                        help="pinned work snapshot JSON (default: theology_works.json)")
    args = parser.parse_args()
    doc = json.loads(args.snapshot.read_text(encoding="utf-8"))
    args.output.mkdir(parents=True, exist_ok=True)
    for work in doc["works"]:
        dest = args.output / work["mirror_path"]
        if dest.exists():
            raw = dest.read_bytes()
            if len(raw) == work["bytes"] and hashlib.sha256(raw).hexdigest() == work["sha256"]:
                continue
        raw = fetch(work["source_url"])
        if b"Project Gutenberg" not in raw[:5000]:
            raise RuntimeError(f"not a Project Gutenberg text: {work['id']}")
        if len(raw) != work["bytes"] or hashlib.sha256(raw).hexdigest() != work["sha256"]:
            raise RuntimeError(f"Project Gutenberg source changed for {work['id']}")
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_bytes(raw)
        print(f"{work['id']}: {len(raw) / 1000:.0f} kB")
    print(f"Mirrored {len(doc['works'])} works, "
          f"{sum(w['bytes'] for w in doc['works']) / 1e6:.1f} MB")
    return 0


if __name__ == "__main__":
    sys.exit(main())
