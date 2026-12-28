#!/usr/bin/env python3
"""Mirror the selected Vetera Novis works as TEI into a Hugging Face dataset tree.

    python3 tool/mirror_vetera_novis.py --output build/hf-crispfolio-sources

Reads tool/vetera_novis_works.json, downloads the original-language TEI export
for each selected work from api.scholathomistica.com, writes
catalog paths from the snapshot, updates credits/checksums/sizes in the
snapshot, and writes audit/vetera_novis_manifest.jsonl and audit/vetera_novis.md.
Existing files are reused when their snapshot sha256 still matches.
"""
from __future__ import annotations

import argparse
import concurrent.futures
import hashlib
import html
import json
import os
import re
import sys
import time
import urllib.parse
import urllib.request
import xml.etree.ElementTree as ET

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DEFAULT_SNAPSHOT = os.path.join(ROOT, "tool", "vetera_novis_works.json")
USER_AGENT = "CrispFolio-mirror/1.0 (https://github.com/CrispStrobe/CrispFolio)"


def sha256_bytes(b: bytes) -> str:
    return hashlib.sha256(b).hexdigest()


def fetch(url: str, tries: int = 4) -> bytes:
    last = None
    for attempt in range(1, tries + 1):
        try:
            req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
            with urllib.request.urlopen(req, timeout=180) as r:
                return r.read()
        except Exception as e:  # noqa: BLE001
            last = e
            if attempt < tries:
                time.sleep(2 * attempt)
    raise RuntimeError(f"could not download {url}: {last}")


def local(tag: str) -> str:
    return tag.rsplit("}", 1)[-1]


def attribution_from_tei(raw: bytes) -> str:
    out = []
    try:
        root = ET.fromstring(raw)
        for el in root.iter():
            if local(el.tag) == "note" and el.attrib.get("type") == "attribution":
                text = " ".join("".join(el.itertext()).split())
                if text and text not in out:
                    out.append(text)
    except Exception:  # noqa: BLE001
        for m in re.finditer(r'<note type="attribution">(.*?)</note>', raw.decode("utf-8", "ignore"), re.S):
            text = " ".join(html.unescape(re.sub(r"<[^>]+>", " ", m.group(1))).split())
            if text and text not in out:
                out.append(text)
    credit = "; ".join(out)
    if "Vetera Novis" not in credit:
        credit = (credit + "; " if credit else "") + "Vetera Novis (veteranovis.org)"
    return credit[:1200]


def fetch_work(work: dict, out_root: str) -> dict:
    url = (
        "https://api.scholathomistica.com/api/works/"
        + urllib.parse.quote(work["slug"])
        + "/export?format=tei&languages="
        + urllib.parse.quote(work["language"])
    )
    dest = os.path.join(out_root, work["file"])
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    if os.path.exists(dest) and work.get("sha256"):
        raw = open(dest, "rb").read()
        if sha256_bytes(raw) == work["sha256"]:
            return {"slug": work["slug"], "bytes": len(raw), "sha256": work["sha256"],
                    "credit": work.get("credit", ""), "cached": True}
    raw = fetch(url)
    if len(raw) < 100 or b"<TEI" not in raw:
        raise RuntimeError(f"unexpected export for {work['slug']}")
    credit = attribution_from_tei(raw)
    with open(dest, "wb") as f:
        f.write(raw)
    return {"slug": work["slug"], "bytes": len(raw), "sha256": sha256_bytes(raw),
            "credit": credit, "cached": False}


def write_docs(snapshot: dict, out_root: str) -> None:
    folder = os.path.join(out_root, "audit")
    os.makedirs(folder, exist_ok=True)
    manifest_path = os.path.join(folder, "vetera_novis_manifest.jsonl")
    with open(manifest_path, "w", encoding="utf-8") as f:
        for w in snapshot["works"]:
            rec = {
                "slug": w["slug"], "collection": w["collection"],
                "title": w["title"], "original_title": w.get("original_title"),
                "author": w["author"], "language": w["language"],
                "available_languages": w.get("available_languages", []),
                "licence": w["licence"], "license_codes": w.get("license_codes", []),
                "credit": w.get("credit", ""), "work_url": w["work_url"],
                "file": w["file"], "sha256": w.get("sha256", ""), "bytes": w.get("bytes", 0),
                "source_rights_status": w.get("source_rights_status"),
                "contribution_license": w.get("contribution_license"),
            }
            f.write(json.dumps(rec, ensure_ascii=False) + "\n")
    readme = f"""# Vetera Novis mirror

Mirrored TEI exports of works from [Vetera Novis](https://veteranovis.org), a free
library of Scholastic texts with page scans and critical transcriptions. The
mirror is used by CrispFolio so the texts are readable without relying on the
upstream API's cross-origin policy.

- `authors/<author>/works/<work>/vetera-novis/<lang>-tei.xml`: original-language TEI export for each work
- `manifest.jsonl`: title, author, language, licence, credit, source URL and
  SHA-256 for every file

## Selection and licences

Only complete works were selected whose source and transcription components are
public domain, CC0 1.0 or CC BY 4.0 (collection `vetera-novis`), or additionally
CC BY-SA 4.0 (collection `vetera-novis-sa`, allowed only as a download and not
in store builds). Works with permission-only components and incomplete works are
omitted. Translations available on veteranovis.org are not mirrored here.

Each TEI header carries the bibliographic source and attribution of the print
edition. Credit lines are also in `catalog/sources.jsonl` and `manifest.jsonl`. The underlying prints are
public domain; Vetera Novis's transcriptions and editorial work are used under
the licences recorded per work.

Snapshot date: {snapshot.get('checked', '')}.
"""
    with open(os.path.join(folder, "vetera_novis.md"), "w", encoding="utf-8") as f:
        f.write(readme)


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--snapshot", default=DEFAULT_SNAPSHOT)
    ap.add_argument("--output", default=os.path.join(ROOT, "build", "hf-crispfolio-sources"))
    ap.add_argument("--workers", type=int, default=6)
    ap.add_argument("--refresh", action="store_true", help="download again even if a file exists")
    args = ap.parse_args()
    with open(args.snapshot, encoding="utf-8") as f:
        snapshot = json.load(f)
    from vn_legacy_holds import held
    works = [w for w in snapshot["works"] if not held(w)]
    if args.refresh:
        for w in works:
            w["sha256"] = ""
    changed = 0
    missing = 0
    total_bytes = 0
    errors = []

    def task(w):
        try:
            return w["slug"], fetch_work(w, args.output), None
        except Exception as e:  # noqa: BLE001
            return w["slug"], None, str(e)

    with concurrent.futures.ThreadPoolExecutor(max_workers=args.workers) as ex:
        futures = [ex.submit(task, w) for w in works]
        for i, fut in enumerate(concurrent.futures.as_completed(futures), 1):
            slug, res, err = fut.result()
            if err:
                errors.append((slug, err))
                print(f"[{i}/{len(works)}] ERROR {slug}: {err}", file=sys.stderr, flush=True)
                continue
            w = next(x for x in works if x["slug"] == slug)
            before = (w.get("bytes"), w.get("sha256"), w.get("credit"))
            w["bytes"] = res["bytes"]
            w["sha256"] = res["sha256"]
            w["credit"] = res["credit"]
            total_bytes += res["bytes"]
            if before != (w["bytes"], w["sha256"], w["credit"]):
                changed += 1
            if i % 20 == 0 or i == len(works):
                print(f"[{i}/{len(works)}] {slug}: {res['bytes']:,} bytes", flush=True)
    if errors:
        print(f"{len(errors)} downloads failed; snapshot not written", file=sys.stderr)
        for slug, err in errors[:10]:
            print(f"  {slug}: {err}", file=sys.stderr)
        return 1
    snapshot["checked"] = "2026-12-25"
    with open(args.snapshot, "w", encoding="utf-8") as f:
        json.dump(snapshot, f, ensure_ascii=False, indent=2)
        f.write("\n")
    write_docs(snapshot, args.output)
    print(f"Mirrored {len(works)} works, {total_bytes / 1e6:.1f} MB total, {changed} changed", flush=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
