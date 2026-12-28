#!/usr/bin/env python3
"""Choose classical Persian books from Wikimedia's dump of Persian Wikisource.

    python3 tool/persian_wikisource.py FOLDER

Writes tool/persian_wikisource.json. FOLDER keeps the dump (30 MB), as for tool/mishneh_torah_gaps.py. The app gets the pages by
their numbers in the dump from the interface of Hugging Face, and checks them by a digest. `3.12` is paragraph 12 of page 3.
"""
from __future__ import annotations

import hashlib
import json
import os
import re
import sys

import pyarrow.parquet as pq

from mishneh_torah_gaps import DUMP, HERE, fetch

# id: page at Wikisource, author, title, kind.
WORKS = {
    "zinat-al-majales": ("زینت‌المجالس", "Majd al-Din Mohammad Hoseyni Majdi", "Zinat al-Majales", "literature"),
    "shah-waliallah-ezalat-al-khafa": ("إزالة الخفاء عن خلافة الخلفاء", "Shah Waliallah of Delhi", "Ezalat al-Khafaʾ ʿan Khelafat al-Kholafaʾ", "religion"),
    "shah-abdolaziz-tohfeh": ("تحفه اثنا عشریه", "Shah ʿAbd al-ʿAziz of Delhi", "Tohfeh-ye Esna ʿAshariyyeh", "religion"),
}

UNITS = {name: n for n, names in enumerate([
    ("مقدمه",), ("یک", "اول"), ("دو", "دوم"), ("سه", "سوم"), ("چهار", "چهارم"), ("پنج", "پنجم"), ("شش", "ششم"), ("هفت", "هفتم"),
    ("هشت", "هشتم"), ("نه", "نهم"), ("ده", "دهم"), ("یازدهم",), ("دوازدهم",)]) for name in names}


def numbers(name: str) -> list[int]:
    """`part two: chapter ten` is [2, 10]; the introduction is before all."""
    return [UNITS[word] for word in re.findall(r"\w+", name) if word in UNITS]


def main(folder: str) -> None:
    file = pq.ParquetFile(fetch(folder, "p0.parquet", DUMP.replace(".he/", ".fa/").replace("0000%d-of-00003", "00000-of-00001")))
    rows = file.read(columns=["title", "text"]).to_pylist()
    works = []
    for slug, (book, author, title, kind) in WORKS.items():
        # The page of the book itself has only a table of contents.
        pages = [(p["title"], row, p["text"]) for row, p in enumerate(rows) if p["title"].startswith(book + "/")]
        pages.sort(key=lambda p: numbers(p[0][len(book):]))
        digest = hashlib.sha256()
        for name, _, text in pages:
            digest.update(f"{name}\n{text}\n".encode())
        runs: list[list] = []
        for i, (_, row, _) in enumerate(pages, 1):
            if runs and runs[-1][1] + runs[-1][3] == row:
                runs[-1][3] += 1
            else:
                runs.append(["", row, i, 1])
        works.append({"id": slug, "author": author, "title": title, "kind": kind, "edition": "",
                      "page": pages[0][0] if not any(p["title"] == book for p in rows) else book,
                      "sha256": digest.hexdigest(), "bytes": sum(len(p[2].encode()) for p in pages), "parts": runs})
        print(slug, len(pages), "pages", works[-1]["bytes"] // 1000, "kB", " ; ".join(p[0][len(book) + 1:] for p in pages))
    with open(os.path.join(HERE, "persian_wikisource.json"), "w", encoding="utf-8") as f:
        f.write('{"works": [\n' + ",\n".join(json.dumps(w, ensure_ascii=False) for w in works) + "\n]}\n")


if __name__ == "__main__":
    main(sys.argv[1])
