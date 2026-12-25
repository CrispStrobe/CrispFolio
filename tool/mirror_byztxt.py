#!/usr/bin/env python3
"""Mirror the unaccented Robinson-Pierpont Byzantine Greek New Testament TEI.

    python3 tool/mirror_byztxt.py --output build/hf-crispfolio-sources

Pinned to `byztxt/byzantine-majority-text` at commit
ec71074459e13b7ef9c3831fcc804d5e364f2dfc (RP2018 with 2023 adjustments).
That repository's LICENSE places code and text in the public domain and
applies CC0 1.0. The unaccented TEI files are copied verbatim under
authors/new-testament/works/<book>/byztxt-rp2018-2023/grc-unaccented-tei.xml.
Writes tool/byztxt_works.json.
"""
from __future__ import annotations

import argparse
import concurrent.futures
import hashlib
import json
import os
import sys
import time
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SNAPSHOT = os.path.join(ROOT, "tool", "byztxt_works.json")
COMMIT = "ec71074459e13b7ef9c3831fcc804d5e364f2dfc"
REPO = "byztxt/byzantine-majority-text"
USER_AGENT = "CrispFolio-mirror/1.0 (https://github.com/CrispStrobe/CrispFolio)"

# code, order, work id, title, canonical Greek title (from the TEI header)
BOOKS = [
    ("MAT", 1, "matthew", "Matthew", "ΚΑΤΑ ΜΑΘΘΑΙΟΝ"),
    ("MAR", 2, "mark", "Mark", "ΚΑΤΑ ΜΑΡΚΟΝ"),
    ("LUK", 3, "luke", "Luke", "ΚΑΤΑ ΛΟΥΚΑΝ"),
    ("JOH", 4, "john", "John", "ΚΑΤΑ ΙΩΑΝΝΗΝ"),
    ("ACT", 5, "acts", "Acts", "ΠΡΑΞΕΙΣ ΑΠΟΣΤΟΛΩΝ"),
    ("ROM", 6, "romans", "Romans", "ΠΡΟΣ ΡΩΜΑΙΟΥΣ"),
    ("1CO", 7, "1-corinthians", "1 Corinthians", "ΠΡΟΣ ΚΟΡΙΝΘΙΟΥΣ Α"),
    ("2CO", 8, "2-corinthians", "2 Corinthians", "ΠΡΟΣ ΚΟΡΙΝΘΙΟΥΣ Β"),
    ("GAL", 9, "galatians", "Galatians", "ΠΡΟΣ ΓΑΛΑΤΑΣ"),
    ("EPH", 10, "ephesians", "Ephesians", "ΠΡΟΣ ΕΦΕΣΙΟΥΣ"),
    ("PHP", 11, "philippians", "Philippians", "ΠΡΟΣ ΦΙΛΙΠΠΗΣΙΟΥΣ"),
    ("COL", 12, "colossians", "Colossians", "ΠΡΟΣ ΚΟΛΟΣΣΑΕΙΣ"),
    ("1TH", 13, "1-thessalonians", "1 Thessalonians", "ΠΡΟΣ ΘΕΣΣΑΛΟΝΙΚΕΙΣ Α"),
    ("2TH", 14, "2-thessalonians", "2 Thessalonians", "ΠΡΟΣ ΘΕΣΣΑΛΟΝΙΚΕΙΣ Β"),
    ("1TI", 15, "1-timothy", "1 Timothy", "ΠΡΟΣ ΤΙΜΟΘΕΟΝ Α"),
    ("2TI", 16, "2-timothy", "2 Timothy", "ΠΡΟΣ ΤΙΜΟΘΕΟΝ Β"),
    ("TIT", 17, "titus", "Titus", "ΠΡΟΣ ΤΙΤΟΝ"),
    ("PHM", 18, "philemon", "Philemon", "ΠΡΟΣ ΦΙΛΗΜΟΝΑ"),
    ("HEB", 19, "hebrews", "Hebrews", "ΠΡΟΣ ΕΒΡΑΙΟΥΣ"),
    ("JAM", 20, "james", "James", "ΙΑΚΩΒΟΥ"),
    ("1PE", 21, "1-peter", "1 Peter", "ΠΕΤΡΟΥ Α"),
    ("2PE", 22, "2-peter", "2 Peter", "ΠΕΤΡΟΥ Β"),
    ("1JO", 23, "1-john", "1 John", "ΙΩΑΝΝΟΥ Α"),
    ("2JO", 24, "2-john", "2 John", "ΙΩΑΝΝΟΥ Β"),
    ("3JO", 25, "3-john", "3 John", "ΙΩΑΝΝΟΥ Γ"),
    ("JUD", 26, "jude", "Jude", "ΙΟΥΔΑ"),
    ("REV", 27, "revelation", "Revelation", "ΑΠΟΚΑΛΥΨΙΣ ΙΩΑΝΝΟΥ"),
]

CREDIT = (
    "Maurice A. Robinson and William G. Pierpont, The New Testament in the Original Greek: "
    "Byzantine Textform (RP2018 with 2023 adjustments), public domain / CC0 1.0, "
    "https://github.com/byztxt/byzantine-majority-text"
)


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


def make_snapshot() -> dict:
    works = []
    for code, order, work_id, title, greek in BOOKS:
        path = f"editions/rp2018-2023/tei/unaccented/{code}.xml"
        works.append({
            "author_id": "new-testament",
            "author": "New Testament",
            "work_id": work_id,
            "title": title,
            "original_title": greek,
            "order": order,
            "code": code,
            "source_id": "byztxt-rp2018-2023",
            "variant_id": "grc-unaccented-tei",
            "language": "grc",
            "licence": "CC0-1.0",
            "credit": CREDIT,
            "source_path": path,
            "source_url": f"https://raw.githubusercontent.com/{REPO}/{COMMIT}/{path}",
            "file": f"authors/new-testament/works/{work_id}/byztxt-rp2018-2023/grc-unaccented-tei.xml",
            "bytes": 0,
            "sha256": "",
        })
    return {
        "source": f"https://github.com/{REPO}",
        "commit": COMMIT,
        "checked": "2026-12-25",
        "edition": "The New Testament in the Original Greek: Byzantine Textform (RP2018 with 2023 adjustments)",
        "publisher": "byztxt / Robinson and Pierpont",
        "year": "2018/2023",
        "note": "Unaccented, unaspirated Greek TEI of the Robinson-Pierpont Byzantine Textform. "
                "Repository LICENSE: public domain and CC0 1.0.",
        "works": works,
    }


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--output", default=os.path.join(ROOT, "build", "hf-crispfolio-sources"))
    ap.add_argument("--workers", type=int, default=8)
    ap.add_argument("--refresh-metadata", action="store_true")
    args = ap.parse_args()
    if args.refresh_metadata or not os.path.exists(SNAPSHOT):
        snapshot = make_snapshot()
        with open(SNAPSHOT, "w", encoding="utf-8") as f:
            json.dump(snapshot, f, ensure_ascii=False, indent=2)
            f.write("\n")
    else:
        snapshot = json.load(open(SNAPSHOT, encoding="utf-8"))
    works = snapshot["works"]
    os.makedirs(args.output, exist_ok=True)
    errors = []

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
            if b"<TEI" not in raw[:2000] or b"<text" not in raw or b"</TEI>" not in raw[-1000:]:
                raise RuntimeError("unexpected TEI response")
            with open(dest, "wb") as f:
                f.write(raw)
            return idx, len(raw), hashlib.sha256(raw).hexdigest(), None
        except Exception as e:  # noqa: BLE001
            return idx, 0, "", str(e)

    with concurrent.futures.ThreadPoolExecutor(max_workers=args.workers) as ex:
        for idx, size, sha, err in ex.map(task, enumerate(works)):
            w = works[idx]
            if err:
                errors.append((w["file"], err))
                print(f"ERROR {w['file']}: {err}", file=sys.stderr, flush=True)
                continue
            w["bytes"], w["sha256"] = size, sha
    if errors:
        return 1
    with open(SNAPSHOT, "w", encoding="utf-8") as f:
        json.dump(snapshot, f, ensure_ascii=False, indent=2)
        f.write("\n")
    print(f"Mirrored {len(works)} Byzantine NT books, {sum(w['bytes'] for w in works)/1e6:.2f} MB")
    return 0


if __name__ == "__main__":
    sys.exit(main())
