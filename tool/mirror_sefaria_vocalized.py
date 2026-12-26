#!/usr/bin/env python3
"""Stage and verify the pointed Hebrew witnesses, preserving the original JSON bytes.

Run from the root with python tool/mirror_sefaria_vocalized.py --download.
Pass --check-versions to compare the live Sefaria versions API as well.
For offline verification, use --local-dir with <work_id>.json files.
No hub access or publishing credentials are required.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import tempfile
from urllib.request import urlopen

SNAPSHOT = Path(__file__).with_name("sefaria_vocalized_works.json")
LICENSES = {"CC0": "CC0-1.0", "Public Domain": "LicenseRef-Public-Domain"}


def verified(row, raw, versions=None):
    if len(raw) != row["bytes"] or hashlib.sha256(raw).hexdigest() != row["sha256"]:
        raise ValueError(f"{row['work_id']}: edition bytes changed")
    payload = json.loads(raw)
    expected = {"title": row["title"], "language": "he", "versionTitle": row["edition_title"],
                "license": row["expected_json_licence"]}
    if any(payload.get(k) != value for k, value in expected.items()) or not payload.get("text"):
        raise ValueError(f"{row['work_id']}: missing text or mismatched edition")
    rights = row["rights"]
    if (expected["license"] not in LICENSES or LICENSES[expected["license"]] != row["licence"]
            or rights.get("pass") is not True
            or any(rights.get(k) != expected[k] for k in ("language", "versionTitle", "license"))):
        raise ValueError(f"{row['work_id']}: unresolved rights")
    if versions is not None:
        candidates = [v for v in versions if v.get("language") == "he"
                      and v.get("versionTitle") == expected["versionTitle"]]
        if len(candidates) != 1 or candidates[0].get("license") != expected["license"]:
            raise ValueError(f"{row['work_id']}: versions API changed")


def get(url):
    with urlopen(url, timeout=90) as response:
        return response.read()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, default=Path("build/hf-crispfolio-sources"))
    source = parser.add_mutually_exclusive_group()
    source.add_argument("--local-dir", type=Path)
    source.add_argument("--download", action="store_true")
    parser.add_argument("--check-versions", action="store_true")
    args = parser.parse_args()
    snapshot = json.loads(SNAPSHOT.read_bytes())
    pending = {}
    for row in snapshot["works"]:
        expected = f"authors/{row['author_id']}/works/{row['work_id']}/sefaria-vocalized/he-json.json"
        if row["file"] != expected or ".." in Path(expected).parts or expected in pending:
            raise ValueError(f"Bad or repeated catalog path {expected}")
        dest = args.output / expected
        if args.local_dir:
            raw = (args.local_dir / (row["work_id"] + ".json")).read_bytes()
        elif dest.exists() or not args.download:
            raw = dest.read_bytes()
        else:
            raw = get(row["source_url"])
        api = json.loads(get(row["rights"]["api"])) if args.check_versions else None
        verified(row, raw, api)
        pending[expected] = raw
    pending["audit/" + SNAPSHOT.name] = SNAPSHOT.read_bytes()
    # Check every collision before writing any file. Never replace a different
    # payload, even when Sefaria serves an updated version at the same URL.
    for rel, data in pending.items():
        dest = args.output / rel
        if dest.exists() and dest.read_bytes() != data:
            raise ValueError(f"Would replace {rel}")
    for rel, data in pending.items():
        dest = args.output / rel
        if not dest.exists():
            dest.parent.mkdir(parents=True, exist_ok=True)
            with tempfile.NamedTemporaryFile(dir=dest.parent, delete=False) as f:
                f.write(data)
            try:
                os.link(f.name, dest)
            finally:
                os.unlink(f.name)
        print(rel, len(data))


if __name__ == "__main__":
    main()
