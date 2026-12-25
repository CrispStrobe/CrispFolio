#!/usr/bin/env python3
"""Mirror the unvocalized Arabic hadiths of Open-Hadith-Data (nine books).

    python3 tool/mirror_hadith.py --output build/hf-crispfolio-sources

Source: https://github.com/mhashim6/Open-Hadith-Data pinned at
1515f6cba21efed20d8916bf55acef1dffa0d2d5. The repository places the database
under ODbL 1.0 and its individual contents under DbCL 1.0; the Arabic hadith
texts are public domain. The CSVs were originally prepared by IslamWare
(ceefour/hadith-islamware). Only the clean unvocalized files are mirrored;
the source also offers vocalized files with commentary.

Files are written as authors/<author>/works/<work>/open-hadith-data/ar-plain.csv
and listed in tool/hadith_works.json.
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
SNAPSHOT = os.path.join(ROOT, "tool", "hadith_works.json")
COMMIT = "1515f6cba21efed20d8916bf55acef1dffa0d2d5"
REPO = "mhashim6/Open-Hadith-Data"
USER_AGENT = "CrispFolio-mirror/1.0 (https://github.com/CrispStrobe/CrispFolio)"
CREDIT = (
    "Open-Hadith-Data Project (mhashim6), https://github.com/mhashim6/Open-Hadith-Data, "
    "ODbL 1.0 / DbCL 1.0; original CSV from IslamWare via ceefour/hadith-islamware; "
    "Arabic hadith texts are public domain"
)

BOOKS = [
    ("bukhari", "Muhammad al-Bukhari", "sahih", "Sahih al-Bukhari", "صحيح البخاري",
     "Sahih_Al-Bukhari/sahih_al-bukhari_ahadith.utf8.csv", "870"),
    ("muslim-ibn-al-hajjaj", "Muslim ibn al-Hajjaj", "sahih", "Sahih Muslim", "صحيح مسلم",
     "Sahih_Muslim/sahih_muslim_ahadith.utf8.csv", "875"),
    ("abu-dawud", "Abu Dawud al-Sijistani", "sunan", "Sunan Abi Dawud", "سنن أبي داود",
     "Sunan_Abu-Dawud/sunan_abu-dawud_ahadith.utf8.csv", "889"),
    ("tirmidhi", "Muhammad al-Tirmidhi", "jami", "Jami' at-Tirmidhi", "جامع الترمذي",
     "Sunan_Al-Tirmidhi/sunan_al-tirmidhi_ahadith.utf8.csv", "892"),
    ("nasai", "Ahmad al-Nasa'i", "sunan", "Sunan al-Nasa'i", "السنن الصغرى",
     "Sunan_Al-Nasai/sunan_al-nasai_ahadith.utf8.csv", "915"),
    ("ibn-majah", "Ibn Majah", "sunan", "Sunan Ibn Majah", "سنن ابن ماجه",
     "Sunan_Ibn-Maja/sunan_ibn-maja_ahadith.utf8.csv", "887"),
    ("malik-ibn-anas", "Malik ibn Anas", "muwatta", "Muwatta Malik", "موطأ الإمام مالك",
     "Maliks_Muwataa/maliks_muwataa_ahadith.utf8.csv", "795"),
    ("ahmad-ibn-hanbal", "Ahmad ibn Hanbal", "musnad", "Musnad Ahmad ibn Hanbal", "مسند الإمام أحمد بن حنبل",
     "Musnad_Ahmad_Ibn-Hanbal/musnad_ahmad_ibn-hanbal_ahadith.utf8.csv", "855"),
    ("darimi", "Abd Allah al-Darimi", "sunan", "Sunan al-Darimi", "سنن الدارمي",
     "Sunan_Al-Darimi/sunan_al-darimi_ahadith.utf8.csv", "869"),
]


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
    for aid, author, wid, title, arabic, path, year in BOOKS:
        works.append({
            "author_id": aid,
            "author": author,
            "work_id": wid,
            "title": title,
            "original_title": arabic,
            "source_id": "open-hadith-data",
            "variant_id": "ar-plain",
            "language": "ar",
            "licence": "LicenseRef-ODbL-1.0",
            "credit": CREDIT,
            "source_title": title,
            "edition_title": "Open-Hadith-Data unvocalized Arabic CSV (from IslamWare)",
            "publisher": "Open-Hadith-Data Project",
            "year": year,
            "source_path": path,
            "source_url": f"https://raw.githubusercontent.com/{REPO}/{COMMIT}/{path}",
            "file": f"authors/{aid}/works/{wid}/open-hadith-data/ar-plain.csv",
            "bytes": 0,
            "sha256": "",
        })
    return {
        "source": f"https://github.com/{REPO}",
        "commit": COMMIT,
        "checked": "2026-12-25",
        "licence": "ODbL-1.0 / DbCL-1.0",
        "note": "Nine canonical hadith collections in unvocalized Arabic. Database licence: ODbL 1.0; "
                "individual contents: DbCL 1.0. Original text is public domain. Source repository also "
                "contains vocalized texts with commentary, not mirrored here.",
        "works": works,
    }


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--output", default=os.path.join(ROOT, "build", "hf-crispfolio-sources"))
    ap.add_argument("--workers", type=int, default=4)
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
            raw = fetch(w["source_url"])
            if len(raw) < 100_000:
                raise RuntimeError("unexpectedly small hadith CSV")
            dest = os.path.join(args.output, w["file"])
            os.makedirs(os.path.dirname(dest), exist_ok=True)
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
    print(f"Mirrored {len(works)} hadith collections, {sum(w['bytes'] for w in works)/1e6:.2f} MB")
    return 0


if __name__ == "__main__":
    sys.exit(main())
