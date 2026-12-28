#!/usr/bin/env python3
"""Find Joseph Karo's Kessef Mishneh in Wikimedia's dump of Hebrew Wikisource, a page for each treatise of the Mishneh Torah.

    python3 tool/kessef_mishneh.py FOLDER

Writes tool/kessef_mishneh.json. FOLDER keeps the dump, as for tool/mishneh_torah_gaps.py. The app gets a page by its number in the
dump from the interface of Hugging Face, and checks it by its digest. Sefaria's own copy is CC BY-NC.
"""
from __future__ import annotations

import hashlib
import json
import os
import sys

import pyarrow.parquet as pq

from mishneh_torah_gaps import DUMP, HERE, fetch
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
    pages, before = {}, 0
    for i in range(3):
        file = pq.ParquetFile(fetch(folder, f"p{i}.parquet", DUMP % i))
        for group in range(file.num_row_groups):
            for row, page in enumerate(file.read_row_group(group, columns=["title", "text"]).to_pylist(), before):
                if page["title"].startswith("כסף משנה/הלכות "):
                    pages[page["title"].removeprefix("כסף משנה/הלכות ")] = (row, page["text"].encode())
            before += file.metadata.row_group(group).num_rows
    with open(os.path.join(HERE, "sefaria_talmud_works.json"), encoding="utf-8") as f:
        texts = {w["id"]: w["files"] for w in json.load(f)["works"] if w["collection"] == "mishneh-torah"}
    out = {}
    for book, (slug, title, treatises) in BOOKS.items():
        if slug not in PAGES:
            continue
        names = [t for t in treatises.split("|") if t != "The Order of Prayer"]
        titles = PAGES[slug].split("|")
        assert len(names) == len(titles), slug
        out[slug] = {"title": title, "treatises": {
            name: {"row": pages[t][0], "sha256": hashlib.sha256(pages[t][1]).hexdigest(), "bytes": len(pages[t][1]),
                   "text": texts[slug][name]["path"]} for name, t in zip(names, titles)}}
    if left := set(pages) - {t for p in PAGES.values() for t in p.split("|")}:
        raise SystemExit(f"Pages without a treatise: {left}")
    with open(os.path.join(HERE, "kessef_mishneh.json"), "w", encoding="utf-8") as f:
        json.dump(out, f, ensure_ascii=False, indent=1)
        f.write("\n")
    print(len(out), "books,", sum(len(b["treatises"]) for b in out.values()), "treatises")


if __name__ == "__main__":
    main(sys.argv[1])
