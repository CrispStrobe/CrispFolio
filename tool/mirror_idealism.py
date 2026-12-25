#!/usr/bin/env python3
"""Mirror the Edition Deutscher Idealismus TEI volumes into a catalog tree.

    python3 tool/mirror_idealism.py --output build/hf-crispfolio-sources

Fetches each author edition's metadata (`assets/edition-data.js`), the edition
version from its home page, and the TEI volume files. The raw text is public
domain; the transcription/markup/TEI are CC BY 4.0 by Giuliano Infantino.
Writes files under authors/<author>/works/<work>/idealism-edition/<variant>.xml
and updates tool/idealism_works.json.
"""
from __future__ import annotations

import argparse
import concurrent.futures
import hashlib
import json
import os
import re
import sys
import time
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SNAPSHOT = os.path.join(ROOT, "tool", "idealism_works.json")
USER_AGENT = "CrispFolio-mirror/1.0 (https://github.com/CrispStrobe/CrispFolio)"

HOSTS = {
    "fichte": "Johann Gottlieb Fichte",
    "schelling": "Friedrich Wilhelm Joseph Schelling",
    "hegel": "Georg Wilhelm Friedrich Hegel",
    "jacobi": "Friedrich Heinrich Jacobi",
    "reinhold": "Karl Leonhard Reinhold",
    "maimon": "Salomon Maimon",
    "schulze": "Gottlob Ernst Schulze",
    "herder": "Johann Gottfried Herder",
    "goethe": "Johann Wolfgang Goethe",
    "schiller": "Friedrich Schiller",
}


def sha256_file(path: str) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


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


def tei_path(host: str, work: dict) -> str:
    if work.get("tei"):
        return "assets/tei/" + work["tei"] + ".xml"
    wid = work.get("work_id") or ""
    if host == "hegel":
        n = int(wid.split("-")[1])
        return f"assets/dtabf/GW{n:02d}.xml"
    if host in ("jacobi", "reinhold", "maimon", "schulze"):
        return "assets/tei/" + re.sub(r"[^A-Za-z0-9]", "", wid).upper() + ".xml"
    return "assets/dtabf/" + re.sub(r"[^A-Za-z0-9]", "", wid).upper() + ".xml"


def make_snapshot() -> dict:
    works = []
    authors = {}
    for host, author_name in HOSTS.items():
        base = f"https://{host}.idealismedition.com"
        raw = fetch(base + "/assets/edition-data.js").decode("utf-8", "ignore")
        data = json.loads(raw[raw.find("=") + 1:].strip().rstrip(";"))
        md = data.get("metadata", {})
        lic = md.get("license", {})
        page = fetch(base + "/").decode("utf-8", "ignore")
        vm = re.search(r'st-zahl-fassung.*?<dd><a[^>]*>([^<]+)</a>', page, re.S)
        version = vm.group(1).strip() if vm else "current"
        attribution = (lic.get("attribution") or f"Giuliano Infantino, Digitale {author_name}-Edition").strip()
        credit = f"{attribution}, Version {version}, {host}.idealismedition.com, CC BY 4.0"
        authors[host] = {
            "id": host,
            "name": author_name,
            "edition_title": md.get("collection_title") or md.get("title") or author_name,
            "version": version,
            "attribution": credit,
            "license": "CC-BY-4.0",
            "url": base + "/",
        }
        for w in data.get("works", []):
            wid = w["work_id"]
            slug = wid.lower()
            path = tei_path(host, w)
            variant = f"de-tei-{version}"
            works.append({
                "author": host,
                "author_name": author_name,
                "work_id": wid,
                "work_slug": slug,
                "title": w.get("title") or wid,
                "short_title": w.get("short_title") or "",
                "original_title": w.get("source_title") or "",
                "siglum": w.get("siglum") or "",
                "series": w.get("series") or "",
                "edition_version": version,
                "edition_title": md.get("collection_title") or md.get("title") or author_name,
                "language": "de",
                "licence": "CC-BY-4.0",
                "credit": credit,
                "source_url": f"{base}/{path}",
                "file": f"authors/{host}/works/{slug}/idealism-edition/{variant}.xml",
                "bytes": 0,
                "sha256": "",
            })
    return {
        "source": "https://www.idealismedition.com",
        "checked": "2026-12-25",
        "note": "Edition Deutscher Idealismus TEI volumes (DTABf): public-domain texts; transcription, markup and TEI under CC BY 4.0 by Giuliano Infantino. Tools data are not mirrored.",
        "authors": authors,
        "works": works,
    }


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--output", default=os.path.join(ROOT, "build", "hf-crispfolio-sources"))
    ap.add_argument("--workers", type=int, default=10)
    ap.add_argument("--refresh-metadata", action="store_true")
    args = ap.parse_args()
    if args.refresh_metadata or not os.path.exists(SNAPSHOT):
        snapshot = make_snapshot()
        with open(SNAPSHOT, "w", encoding="utf-8") as f:
            json.dump(snapshot, f, ensure_ascii=False, indent=2)
            f.write("\n")
    else:
        with open(SNAPSHOT, encoding="utf-8") as f:
            snapshot = json.load(f)
    works = snapshot["works"]
    os.makedirs(args.output, exist_ok=True)
    total = 0
    errors = []
    changed = 0

    def task(item):
        idx, w = item
        try:
            dest = os.path.join(args.output, w["file"])
            os.makedirs(os.path.dirname(dest), exist_ok=True)
            if os.path.exists(dest) and w.get("sha256"):
                got = sha256_file(dest)
                if got == w["sha256"]:
                    return idx, os.path.getsize(dest), got, None
            raw = fetch(w["source_url"])
            if len(raw) < 100 or b"<TEI" not in raw[:4000]:
                raise RuntimeError("unexpected TEI response")
            with open(dest, "wb") as f:
                f.write(raw)
            return idx, len(raw), hashlib.sha256(raw).hexdigest(), None
        except Exception as e:  # noqa: BLE001
            return idx, 0, "", str(e)

    with concurrent.futures.ThreadPoolExecutor(max_workers=args.workers) as ex:
        for i, (idx, size, sha, err) in enumerate(ex.map(task, enumerate(works)), 1):
            w = works[idx]
            if err:
                errors.append((w["file"], err))
                print(f"[{i}/{len(works)}] ERROR {w['file']}: {err}", file=sys.stderr, flush=True)
                continue
            before = (w.get("bytes"), w.get("sha256"))
            w["bytes"], w["sha256"] = size, sha
            total += size
            if before != (size, sha):
                changed += 1
            if i % 25 == 0 or i == len(works):
                print(f"[{i}/{len(works)}] {w['file']}: {size:,} bytes", flush=True)
    if errors:
        print(f"{len(errors)} downloads failed; snapshot not written", file=sys.stderr)
        return 1
    snapshot["checked"] = "2026-12-25"
    with open(SNAPSHOT, "w", encoding="utf-8") as f:
        json.dump(snapshot, f, ensure_ascii=False, indent=2)
        f.write("\n")
    print(f"Mirrored {len(works)} Idealism Edition volumes, {total/1e6:.1f} MB, {changed} changed")
    return 0


if __name__ == "__main__":
    sys.exit(main())
