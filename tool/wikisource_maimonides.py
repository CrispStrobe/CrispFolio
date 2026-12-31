#!/usr/bin/env python3
"""Find Joseph Karo's Kessef Mishneh and Maggid Mishneh in Wikimedia's dump of Hebrew Wikisource, to stand beside the Mishneh Torah.

    python3 tool/wikisource_maimonides.py FOLDER

Writes tool/wikisource_maimonides.json. Kessef Mishneh has a page for each treatise. Maggid Mishneh has one for each chapter, but only
some of the chapters. FOLDER keeps the dump, as for tool/mishneh_torah_gaps.py. The app gets a page by its number in the
dump from the interface of Hugging Face, and checks it by its digest. Sefaria's own copies are CC BY-NC, or after
Torat Emet.
"""
from __future__ import annotations

import hashlib
import json
import os
import re
import sys

import pyarrow.parquet as pq

from mishneh_torah_gaps import DUMP, HERE, fetch, number
from sefaria_talmud_works import BOOKS

# In the order of BOOKS, without the introduction and the Order of Prayer, which have none.
PAGES = {
    "madda": "יסודי התורה|דעות|תלמוד תורה|עבודת כוכבים|תשובה",
    "ahavah": "קריאת שמע|תפלה וברכת כהנים|תפילין ומזוזה וספר תורה|ציצית|ברכות|מילה",
    "zemanim": "שבת|עירובין|שביתת עשור|יום טוב|חמץ ומצה|שופר וסוכה ולולב|שקלים|קידוש החדש|תעניות|מגילה וחנוכה",
    "nashim": "אישות|גירושין|יבום וחליצה|נערה בתולה|סוטה",
    "kedushah": "איסורי ביאה|מאכלות אסורות|שחיטה",
    "haflaah": "שבועות|נדרים|נזירות|ערכין וחרמין",
    "zeraim": "כלאים|מתנות עניים|תרומות|מעשר|מעשר שני|בכורים|שמיטה ויובל",
    "avodah": "בית הבחירה|כלי המקדש|ביאת המקדש|איסורי מזבח|מעשה הקרבנות|תמידין ומוספין|פסולי המוקדשין|"
              "עבודת יום הכפורים|מעילה",
    "korbanot": "קרבן פסח|חגיגה|בכורות|שגגות|מחוסרי כפרה|תמורה",
    "taharah": "טומאת מת|פרה אדומה|טומאת צרעת|מטמאי משכב ומושב|אבות הטומאה|טומאת אוכלין|כלים|מקואות",
    "nezikim": "נזקי ממון|גניבה|גזילה ואבידה|חובל ומזיק|רוצח ושמירת נפש",
    "kinyan": "מכירה|זכיה ומתנה|שכנים|שלוחין ושותפין|עבדים",
    "mishpatim": "שכירות|שאלה ופקדון|מלוה ולוה|טוען ונטען|נחלות",
    "shoftim": "סנהדרין|עדות|ממרים|אבל|מלכים",
}


def main(folder: str) -> None:
    pages: dict[str, tuple[int, str]] = {}
    chapters: dict[str, dict[int, tuple[int, str]]] = {}
    before = 0
    for i in range(3):
        file = pq.ParquetFile(fetch(folder, f"p{i}.parquet", DUMP % i))
        for group in range(file.num_row_groups):
            for row, page in enumerate(file.read_row_group(group, columns=["title", "text"]).to_pylist(), before):
                if page["title"].startswith("כסף משנה/הלכות "):
                    pages[page["title"].removeprefix("כסף משנה/הלכות ")] = (row, page["text"])
                elif m := re.fullmatch("מגיד משנה/הלכות ([^/]+)/פרק ([^/]+)", page["title"]):
                    name = {"שביתת יום טוב": "יום טוב"}.get(m[1], m[1])
                    chapter = number(m[2])
                    if name == "חמץ ומצה" and chapter in (5, 6):
                        # The page of chapter 6 has the comments on chapter 5. That of chapter 5 has only two of these.
                        chapter = 5 if chapter == 6 else 0
                    if chapter:
                        chapters.setdefault(name, {})[chapter] = (row, page["text"])
            before += file.metadata.row_group(group).num_rows
    with open(os.path.join(HERE, "sefaria_talmud_works.json"), encoding="utf-8") as f:
        texts = {w["id"]: w["files"] for w in json.load(f)["works"] if w["collection"] == "mishneh-torah"}
    def entry(slug: str, name: str, parts: list[tuple[int, str]]) -> dict:
        text = "\n".join(text for _, text in parts).encode()
        return {"rows": [row for row, _ in parts], "sha256": hashlib.sha256(text).hexdigest(), "bytes": len(text),
                "text": texts[slug][name]["path"]}

    karo, maggid = {}, {}
    for book, (slug, title, treatises) in BOOKS.items():
        if slug not in PAGES:
            continue
        names = [t for t in treatises.split("|") if t != "The Order of Prayer"]
        titles = PAGES[slug].split("|")
        assert len(names) == len(titles), slug
        karo[slug] = {"title": title, "treatises": {name: entry(slug, name, [pages[t]]) for name, t in zip(names, titles)}}
        # Of Forbidden Intercourse there are only four lines.
        some = {name: {**entry(slug, name, [c for _, c in sorted(chapters.pop(t).items())]), "chapters": have}
                for name, t in zip(names, titles) if t in chapters and slug != "kedushah" and (have := sorted(chapters[t]))}
        if some:
            maggid[slug] = {"title": title, "treatises": some}
    if left := set(pages) - {t for p in PAGES.values() for t in p.split("|")}:
        raise SystemExit(f"Pages without a treatise: {left}")
    print("Left out:", {t: sorted(c) for t, c in chapters.items()})
    with open(os.path.join(HERE, "wikisource_maimonides.json"), "w", encoding="utf-8") as f:
        json.dump({"kessef-mishneh": karo, "maggid-mishneh": maggid}, f, ensure_ascii=False, indent=1)
        f.write("\n")
    for out in (karo, maggid):
        print(len(out), "books,", sum(len(b["treatises"]) for b in out.values()), "treatises")
    print({n: t["chapters"] for b in maggid.values() for n, t in b["treatises"].items()})


if __name__ == "__main__":
    main(sys.argv[1])
