"""Publish the reviewed Sentences codices in bounded, independently verified batches."""
import argparse
import hashlib
import json
from pathlib import Path
import time
from urllib.error import URLError

import medieval_acquire as iiif
import mirror_medieval_texts as mirror

REVIEWED = ("bsb00140532", "bsb00106067", "bsb00083909")
PINS = Path(__file__).with_name("medieval_scan_pins.json")


def batch(entry, directory, receipt, first, last, pins):
    if (entry["id"] not in REVIEWED or entry["status"] != "cleared"
            or entry["provider"] != "mdz" or entry["image_rights"] != mirror.PDM + "/"
            or receipt["manifest_sha256"] != entry["manifest_sha256"]
            or receipt["id"] != entry["id"] or receipt["canvas_count"] != entry["canvases"]
            or not 1 <= first <= last <= entry["canvases"]):
        raise ValueError("unreviewed witness or changed manifest")
    raw = (directory / "manifest.json").read_bytes()
    if iiif.sha(raw) != entry["manifest_sha256"]:
        raise ValueError("manifest hash mismatch")
    pages = iiif.page_records(entry, json.loads(raw))
    images = []
    for page in pages[first-1:last]:
        name = f'{page["index"]:05d}.jpg'
        data = (directory / name).read_bytes()
        digest = hashlib.sha256(data).hexdigest()
        if not data.endswith(b"\xff\xd9") or pins.get(name, digest) != digest:
            raise ValueError("incomplete or changed scan " + name)
        row = dict(path=f'digitizations/mdz/{entry["id"]}/{name}', bytes=len(data),
                   sha256=digest, canvas=page["canvas"], index=page["index"],
                   download_url=page["url"], rights_uri=entry["image_rights"],
                   rights_evidence=entry["manifest"], credit=entry["credit"])
        mirror.verify_bytes(row, data)
        images.append(row)
    return dict(texts=[], images=images, witness=entry)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("id", choices=REVIEWED)
    parser.add_argument("--output", required=True, type=Path)
    parser.add_argument("--publish", action="store_true")
    args = parser.parse_args()
    doc = json.loads(iiif.REGISTRY.read_bytes())
    iiif.validate_registry(doc)
    entry, = [e for e in doc["witnesses"] if e["id"] == args.id]
    pins = json.loads(PINS.read_bytes())[args.id]
    root = args.output / "digitizations/mdz"
    audited = iiif.acquire(entry, root)
    if audited["manifest_sha256"] != entry["manifest_sha256"]:
        raise ValueError("manifest changed before acquisition")
    for first in range(1, entry["canvases"] + 1, 50):
        last = min(first + 49, entry["canvases"])
        for attempt in range(4):
            try:
                receipt = iiif.acquire(entry, root, last-first+1, first)
                break
            except (TimeoutError, URLError):
                if attempt == 3:
                    raise
                time.sleep(10 * 2**attempt)
        registry = batch(entry, root / args.id, receipt, first, last, pins)
        print(args.id, first, last, flush=True)
        if args.publish:
            audit = json.dumps(registry, ensure_ascii=False, indent=2).encode()
            mirror.publish(registry, args.output, audit)


if __name__ == "__main__":
    main()
