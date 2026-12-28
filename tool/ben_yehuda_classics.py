#!/usr/bin/env python3
"""Choose the works of Project Ben-Yehuda by authors who died by 1925.

    python3 tool/ben_yehuda_classics.py [--cache FOLDER]

Writes tool/ben_yehuda_classics.json. The texts stay in the public-domain dump of the project; the import fetches
them from the pinned commit and checks their digest.

A work is chosen if it is in neither of the other two collections, the dump and the rights index of HeOCR/htext say that
it is in the public domain in Israel, all its authors and translators died by 1925, and its edition is named and of their
time. Then Israel did not protect it on 1 January 1996, so that the United States restored no copyright, either.

Left out are

* editions by scholars and publishers of our time, mostly from Israel. Many have notes and introductions by an
  editor, whom the dump does not name: Yavetz's history has those of B. M. Levin, who died in 1944;
* works that are or may be translated from another language, when the dump does not name the translator;
* texts by others that the dump gives to the author.

Of authors before 1740, the editions are chosen by hand. Works of less than 5,000 words come in one text for each author.
"""
from __future__ import annotations

import argparse
import collections
import concurrent.futures
import gzip
import hashlib
import json
import os
import re

from mirror_ben_yehuda import (
    CREATORS_URL, CREDIT, HTEXT_COMMIT, PBY_COMMIT, PBY_REPO, RAW_BASE, RIGHTS_URL, ROOT, fetch, slugify)
from pointed_ben_yehuda import SCHOLARLY, WORD, reason

SNAPSHOT = os.path.join(ROOT, "tool", "ben_yehuda_classics.json")
OTHERS = ("ben_yehuda_works.json", "ben_yehuda_pointed_works.json")
SHORT = 5000
POINTS = re.compile("[\u0591-\u05c7]")

MODERN = re.compile(
    "תל.?אביב|ת\"א|דביר|פועלים|חיפה|עם עולם|גבעתיים|רמת גן|קרית גת|אחיעבר|זליגר|יאדר|מסדה|דינור|שינקין|שיינקין|"
    "מס, ירושלים|אריאל|מקור$|שקמונה|גרא?ייבסקי|תרשיש|בן.*יהודה|קרן.*סמולנסקין|יד יצחק|משפחת המחבר|צאצאי|קופמן|"
    "ירושלים$|עמדה|טרקלין|ירושלים : מוציא|יוהנסבורג|ביתן|לוין$|סימן קריאה|עקד|קדימה|אין פרטי|ארק|חתניו|"
    "^[?]$|ההסתדרות העברית")

# Their other works were in Yiddish or German, and the dump names no translator.
UNSURE = {"שלום עליכם", "לודוויג אוגוסט פרנקל", "מאיר להמן", "נחמן סירקין"}
# Written by somebody else, or with an editor's additions of 1946.
NOT_THEIRS = {52118, 31610}

# Editions of authors before 1740, and translations of them, that are known to be old. Those of Abraham ibn Ezra and his
# family are by David Kahana (died 1915), Warsaw 1894; Modena's Life of Judah is of Kiev 1911.
OLD = {
    5160, 11124, 12942, 17480, 17928, 18379, 18394, 21179, 21238, 21664, 25961, 27967, 30440, 31022, 31251, 31508, 32986,
    33055, 33347, 52398, 60137, 66454}
# PBY's rights index omits the print year for 33347. The work's own page
# https://benyehuda.org/read/33347 identifies Warsaw: Traklin, 1924, public
# domain; the exact text is in the pinned public-domain dump.
EDITION_OVERRIDES = {33347: "וארשה: טרקלין, 1924"}
OLD_EDITION = "ווארשא : אחיאסף"
IBN_EZRA = "אברהם אבן עזרא"

# Not in the table of creators, or without an English name there.
NAMES = {
    "אברהם היימן חרל\"פ": "Avraham Heiman Charlap",
    "אשר למל לוי": "Asher Lemel Levi",
    "דוד זמושץ'": "David Samosz",
    "חיים אליעזר מושקט": "Hayyim Eliezer Muschkat",
    "טוביה בן משה כץ": "Tobias ben Moses Katz",
    "יוסף יהודה לרנר": "Joseph Judah Lerner",
    "יעקב בודק": "Jacob Bodek",
    "פסח רודרמן": "Pesach Ruderman",
    "שמואל בן שלום": "Samuel ben Shalom",
    "שמואל דוד לוצטו": "Samuel David Luzzatto",
    "שם טוב בן יוסף אבן פלקירה": "Shem Tov ibn Falaquera",
}


def chosen(row: dict) -> bool:
    edition = POINTS.sub("", row["source_edition"] or "").strip()
    people = row["authors"] + row["translators"]
    if row["pby_work_id"] in OLD or (edition == OLD_EDITION and people[0]["name"] == IBN_EZRA):
        return (row["pd_israel"] is True and row["pby_public_domain"] is True
                and row["source_licence"] == "Public Domain" and all(c["death_year"] <= 1925 for c in people))
    return (reason(row) == "authors and translators died by 1925" and not MODERN.search(edition)
            and row["pby_work_id"] not in NOT_THEIRS
            and (bool(row["translators"]) or people[0]["name"] not in UNSURE))


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--cache", help="folder that keeps the downloaded texts")
    args = ap.parse_args()
    taken = set()
    for name in OTHERS:
        with open(os.path.join(ROOT, "tool", name), encoding="utf-8") as f:
            taken |= {w["pby_id"] for w in json.load(f)["works"]}
    rows = [json.loads(line) for line in gzip.decompress(fetch(RIGHTS_URL)).splitlines() if line.strip()]
    creators = {c["qid"]: c for c in json.loads(fetch(CREATORS_URL))["creators"] if c.get("qid")}

    def english(creator: dict) -> str:
        return (NAMES.get(creator["name"]) or creators.get(creator["wikidata_qid"], {}).get("label_en")
                or creator["name"])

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

    works = sorted((r for r in rows if r["pby_work_id"] not in taken and chosen(r)), key=lambda r: r["pby_work_id"])
    with concurrent.futures.ThreadPoolExecutor(max_workers=12) as pool:
        texts = dict(zip((r["pby_work_id"] for r in works), pool.map(text, works)))
    words = {i: len(WORD.findall(raw.decode("utf-8"))) for i, raw in texts.items()}
    groups = collections.defaultdict(list)
    for r in works:
        n = words[r["pby_work_id"]]
        if n < 20:
            print(f"Left out, {n} words: {r['title']}")
        elif n < SHORT:
            groups[tuple(sorted(english(c) for c in r["authors"]))].append(r)
        else:
            groups[r["pby_work_id"]].append(r)
    out = []
    for key, group in groups.items():
        # The import reads them as text, without the mark that some begin with.
        raw = b"".join(texts[r["pby_work_id"]].removeprefix(b"\xef\xbb\xbf") for r in group)
        editions = collections.Counter(
            re.sub(r"[\s\u200e\u200f\u202a-\u202e]+", " ", EDITION_OVERRIDES.get(r["pby_work_id"], r["source_edition"])).strip(" ;:") for r in group)
        translators = sorted({english(c) for r in group for c in r["translators"]})
        alone = len(group) == 1
        out.append({
            "id": f"pby-{group[0]['pby_work_id']}" if alone else slugify(" ".join(key)),
            "title": group[0]["title"].strip() if alone
            else "Poems" if all(r["genre"] == "poetry" for r in group) else "Shorter writings",
            "authors": [english(c) for c in group[0]["authors"]],
            "translators": translators,
            "deaths": sorted({c["death_year"] for r in group for c in r["authors"] + r["translators"]}),
            "editions": [e for e, _ in editions.most_common()],
            "paths": [r["pby_path"].strip("/") for r in group],
            "words": sum(words[r["pby_work_id"]] for r in group),
            "bytes": len(raw),
            "sha256": hashlib.sha256(raw).hexdigest(),
        })
    out.sort(key=lambda w: (w["authors"], len(w["paths"]) == 1, w["id"]))
    ids = collections.Counter(w["id"] for w in out)
    if clash := [i for i, n in ids.items() if n > 1 or i == "author"]:
        raise SystemExit(f"The same name twice, or none: {clash}, {[w['authors'] for w in out if w['id'] in clash]}")
    with open(SNAPSHOT, "w", encoding="utf-8") as f:
        json.dump({
            "source": f"https://github.com/{PBY_REPO}",
            "commit": PBY_COMMIT,
            "rights_index": f"https://github.com/HeOCR/htext/tree/{HTEXT_COMMIT}",
            "credit": CREDIT,
            "works": out,
        }, f, ensure_ascii=False, indent=1)
        f.write("\n")
    print(f"{sum(len(w['paths']) for w in out)} works in {len(out)} texts, {sum(w['words'] for w in out):,} words, "
          f"{sum(w['bytes'] for w in out) / 1e6:.1f} MB")
    print("Without an English name:", sorted({a for w in out for a in w["authors"] + w["translators"]
                                              if re.search("[\u05d0-\u05ea]", a)}))


if __name__ == "__main__":
    main()
