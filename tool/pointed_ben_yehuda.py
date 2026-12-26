#!/usr/bin/env python3
"""Choose the pointed works of Project Ben-Yehuda that CrispFolio offers.

    python3 tool/pointed_ben_yehuda.py [--cache FOLDER]

Writes tool/ben_yehuda_pointed_works.json. The texts stay in the public-domain
dump of the project; the import fetches them from the pinned commit and checks
their digest.

A work is chosen if the dump and the rights index of HeOCR/htext say that it is
in the public domain in Israel, all its authors and translators died by 1955,
at least 200 of its words and four of five have points, its edition is named, and

* the edition is dated 1930 or earlier, or
* all authors and translators died by 1925. Their works were in the public domain
  in Israel on 1 January 1996, so that the United States restored no copyright, or
* it is one of the works in FIRST_PRINTED, whose first edition is known.

Editions by scholars and publishers of our time are left out: their points can be
the work of an editor whom the dump does not name.
"""
from __future__ import annotations

import argparse
import concurrent.futures
import gzip
import hashlib
import json
import os
import re

from mirror_ben_yehuda import (
    CREATORS_URL, CREDIT, HTEXT_COMMIT, MANUAL_AUTHORS, PBY_COMMIT, PBY_REPO, RAW_BASE, RIGHTS_URL, ROOT, fetch)

SNAPSHOT = os.path.join(ROOT, "tool", "ben_yehuda_pointed_works.json")

# Sefer HaAggadah by Bialik (died 1934) and Ravnitzky (died 1944), Odessa 1908-1911. Its text is
# pointed throughout; the notes, two of five words, are not.
FIRST_PRINTED = {i: "Odessa 1908–1911" for i in (19690, 20104, 21166, 20266, 23825, 22661)}

# Berechiah's Fox Fables, Mantua 1557; the dump gives no year.
OLD_PRINT = re.compile("מנטובה: דפוס יוסף")

# Not in the table of creators.
NAMES = {
    "שמואל דוד לוצטו": "Samuel David Luzzatto",
    "הנרי וודסוורת' לונגפלו": "Henry Wadsworth Longfellow",
}

SCHOLARLY = re.compile(
    "מוסד הרב קוק|מוסד ביאליק|מחברות לספרות|מכון בן צבי|שוקן|האקדמיה|אוניברסיט|מקיצי נרדמים|שירמן|ירדן|"
    "הברמן|הקיבוץ המאוחד|הוצאת רמות|עורכ|בעריכת|מהדיר|ההדיר|ניומן|יזרעאל|שרברק|העובד הציוני|"
    "תל.אביב ?: ?(?:דביר|אמנות|אריאל)|מורשת מיכה|עם עובד|יבנה")

WORD = re.compile("[\u05d0-\u05ea][\u0591-\u05c7\u05d0-\u05ea]*")
POINT = re.compile("[\u05b0-\u05bc\u05c1\u05c2\u05c7]")


def reason(row: dict) -> str | None:
    """Why the work may be offered in the United States, too."""
    if row["pd_israel"] is not True or row["pby_public_domain"] is not True:
        return None
    if row["source_licence"] != "Public Domain" or not row["authors"]:
        return None
    deaths = [c["death_year"] for c in row["authors"] + row["translators"]]
    if not all(isinstance(d, int) and d <= 1955 for d in deaths):
        return None
    edition, year = (row["source_edition"] or "").strip(), row["source_edition_year"]
    if row["pby_work_id"] in FIRST_PRINTED:
        return "first printed " + FIRST_PRINTED[row["pby_work_id"]]
    if row["pd_us"] is True and isinstance(year, int) and year <= 1930:
        return "edition of 1930 or earlier"
    if OLD_PRINT.search(edition):
        return "edition of 1557"
    if not edition or (year and year > 1930) or SCHOLARLY.search(edition):
        return None
    if min(deaths) >= 1740 and max(deaths) <= 1925:
        return "authors and translators died by 1925"
    return None


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--cache", help="folder that keeps the downloaded texts")
    args = ap.parse_args()
    rows = [json.loads(line) for line in gzip.decompress(fetch(RIGHTS_URL)).splitlines() if line.strip()]
    creators = {c["qid"]: c for c in json.loads(fetch(CREATORS_URL))["creators"] if c.get("qid")}

    def english(creator: dict) -> str:
        if creator["name"] in NAMES:
            return NAMES[creator["name"]]
        if creator["name"] in MANUAL_AUTHORS:
            return MANUAL_AUTHORS[creator["name"]][1]
        return creators.get(creator["wikidata_qid"], {}).get("label_en") or creator["name"]

    def text(row: dict) -> bytes:
        kept = args.cache and os.path.join(args.cache, f"{row['pby_work_id']}.txt")
        if kept and os.path.exists(kept):
            with open(kept, "rb") as f:
                return f.read()
        got = fetch(f"{RAW_BASE}/txt{row['pby_path']}.txt")
        if kept:
            with open(kept, "wb") as f:
                f.write(got)
        return got

    def work(row: dict) -> dict | None:
        raw = text(row)
        words = WORD.findall(raw.decode("utf-8"))
        pointed = sum(1 for w in words if POINT.search(w))
        least = 0.5 if row["pby_work_id"] in FIRST_PRINTED else 0.8
        if pointed < 200 or pointed < least * len(words):
            return None
        return {
            "pby_id": row["pby_work_id"],
            "path": f"txt{row['pby_path']}.txt",
            "title": row["title"].strip(),
            "authors": [english(c) for c in row["authors"]],
            "translators": [english(c) for c in row["translators"]],
            "deaths": [c["death_year"] for c in row["authors"] + row["translators"]],
            "edition": re.sub(r"\s+", " ", row["source_edition"]).strip(),
            "genre": row["genre"],
            "rights": reason(row),
            "words": len(words),
            "pointed": pointed,
            "bytes": len(raw),
            "sha256": hashlib.sha256(raw).hexdigest(),
        }

    chosen = [r for r in rows if reason(r)]
    with concurrent.futures.ThreadPoolExecutor(max_workers=12) as pool:
        works = sorted((w for w in pool.map(work, chosen) if w), key=lambda w: w["pby_id"])
    with open(SNAPSHOT, "w", encoding="utf-8") as f:
        json.dump({
            "source": f"https://github.com/{PBY_REPO}",
            "commit": PBY_COMMIT,
            "rights_index": f"https://github.com/HeOCR/htext/tree/{HTEXT_COMMIT}",
            "credit": CREDIT,
            "works": works,
        }, f, ensure_ascii=False, indent=1)
        f.write("\n")
    print(f"{len(works)} of {len(chosen)} works, {sum(w['pointed'] for w in works):,} pointed words, "
          f"{sum(w['bytes'] for w in works) / 1e6:.1f} MB")


if __name__ == "__main__":
    main()
