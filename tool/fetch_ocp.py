"""Fetch only source files required by the pinned OCP manifest for local replay."""
import argparse
import hashlib
import json
from pathlib import Path
import urllib.request

ROOT = Path(__file__).resolve().parents[1]

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    args = parser.parse_args()
    args.folder.mkdir(parents=True, exist_ok=True)
    manifest = json.loads((ROOT / "tool/ocp_editions.json").read_text())
    files = {}
    for entry in manifest["editions"]:
        files[entry["file"]] = (entry["info"]["source"], entry["sha256"])
    for filename, (url, expected) in files.items():
        path = args.folder / filename
        if path.exists():
            data = path.read_bytes()
        else:
            with urllib.request.urlopen(url, timeout=60) as response:
                data = response.read()
        if hashlib.sha256(data).hexdigest() != expected:
            raise ValueError(f"Pinned OCP digest mismatch: {filename}")
        if not path.exists():
            path.write_bytes(data)
        print(filename, len(data), expected)

if __name__ == "__main__":
    main()
