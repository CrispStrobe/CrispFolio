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

# id: page at Wikisource, author, title, kind, edition remark.
WORKS = {
    "zinat-al-majales": ("زینت‌المجالس", "Majd al-Din Mohammad Hoseyni Majdi", "Zinat al-Majales", "literature", ""),
    "shah-waliallah-ezalat-al-khafa": ("إزالة الخفاء عن خلافة الخلفاء", "Shah Waliallah of Delhi", "Ezalat al-Khafaʾ ʿan Khelafat al-Kholafaʾ", "religion", ""),
    "shah-abdolaziz-tohfeh": ("تحفه اثنا عشریه", "Shah ʿAbd al-ʿAziz of Delhi", "Tohfeh-ye Esna ʿAshariyyeh", "religion", ""),
    "attar-tadhkirat-al-awliya": ("تذکرة الاولیاء", "Farid al-Din ʿAttar", "Tadhkirat al-Awliyaʾ", "religion", ""),
    "nasrallah-kalila-wa-dimna": ("کلیله و دمنه", "Abu al-Maʿali Nasrallah Monshi", "Kalileh va Demneh", "literature", ""),
    "tafsir-e-quran-e-pak": ("تفسیر قرآن پاک", "Anonymous (11th century)", "Tafsir-e Qurʾan-e Pak", "religion", ""),
    "katib-chelebi-taqwim-al-tawarikh": ("تقویم‌التواریخ", "Katib Çelebi (Hajji Khalifa)", "Taqvim al-Tavarikh", "history", "creation to 7th century AH"),
    "astarabad-jahangushay-e-naderi": ("جهانگشای نادری", "Mirza Mahdi Khan Astarabadi", "Jahangosha-ye Naderi", "history", "opening through 1140 AH"),
    "narshakhi-tarikh-e-bukhara": ("تاریخ بخارا", "Abu Bakr Mohammad Narshakhi (tr. Qobavi)", "Tarikh-e Bokhara", "history", ""),
    "ahsai-hayat-al-nafs": ("حیات‌النفس فی حضرت‌القدس", "Shaykh Ahmad al-Ahsaʾi (tr. Sayyid Kazim Rashti)", "Hayat al-Nafs fi Hadrat al-Qods", "religion", ""),
    "bibi-khanum-maayib-al-rijal": ("معایب الرجال", "Bibi Khanum Astarabadi", "Maʿayeb al-Rejal", "literature", ""),
    "baydawi-nizam-al-tawarikh": ("نظام‌التواریخ", "Qadi Nasir al-Din al-Baydawi", "Nezam al-Tavarikh", "history", ""),
    "nasafi-insan-e-kamil": ("انسان کامل", "ʿAziz al-Din Nasafi", "Ensan-e Kamel", "religion", "introduction and first treatise"),
}

# Works whose subpages are ordered by Persian ordinal words rather than dump row order.
SORT_BY_ORDINALS = {
    "zinat-al-majales",
    "shah-waliallah-ezalat-al-khafa",
    "shah-abdolaziz-tohfeh",
    "narshakhi-tarikh-e-bukhara",
    "ahsai-hayat-al-nafs",
    "bibi-khanum-maayib-al-rijal",
}

UNITS = {name: n for n, names in enumerate([
    ("مقدمه", "پیشگفتار"), ("یک", "یکم", "اول"), ("دو", "دوم"), ("سه", "سوم"), ("چهار", "چهارم"),
    ("پنج", "پنجم"), ("شش", "ششم"), ("هفت", "هفتم"), ("هشت", "هشتم"), ("نه", "نهم"),
    ("ده", "دهم"), ("یازدهم",), ("دوازدهم",)]) for name in names}


def numbers(name: str) -> list[int]:
    """`part two: chapter ten` is [2, 10]; the introduction is before all."""
    return [UNITS[word] for word in re.findall(r"\w+", name) if word in UNITS]


def main(folder: str) -> None:
    file = pq.ParquetFile(fetch(folder, "p0.parquet", DUMP.replace(".he/", ".fa/").replace("0000%d-of-00003", "00000-of-00001")))
    rows = file.read(columns=["title", "text"]).to_pylist()
    works = []
    for slug, (book, author, title, kind, edition) in WORKS.items():
        # Prefer subpages (the root page of a multi-page book is only a table of contents), else take the page itself.
        pages = [(p["title"], row, p["text"]) for row, p in enumerate(rows) if p["title"].startswith(book + "/")]
        if slug == "bibi-khanum-maayib-al-rijal":
            # Exclude individual scan-page subpages (بخش X/صفحه N) and the TOC page (فهرست).
            pages = [p for p in pages if "/" not in p[0][len(book) + 1:] and p[0][len(book) + 1:] != "فهرست"]
        if not pages:
            pages = [(p["title"], row, p["text"]) for row, p in enumerate(rows) if p["title"] == book]
        if slug == "nasafi-insan-e-kamil":
            pages.sort(key=lambda p: (0 if p[0].startswith(book + "/مقدمه") else 1, p[1]))
        elif slug in SORT_BY_ORDINALS:
            pages.sort(key=lambda p: numbers(p[0][len(book):]))
        digest = hashlib.sha256()
        for name, _, text in pages:
            digest.update(f"{name}\n{text}\n".encode())
        runs: list[list] = []
        for i, (_, row, _) in enumerate(pages, 1):
            if runs and runs[-1][1] + runs[-1][3] == row:
                runs[-1][3] += 1
            else:
                runs.append(["", row, i if len(pages) > 1 else None, 1])
        works.append({"id": slug, "author": author, "title": title, "kind": kind, "edition": edition,
                      "page": pages[0][0] if not any(p["title"] == book for p in rows) else book,
                      "sha256": digest.hexdigest(), "bytes": sum(len(p[2].encode()) for p in pages), "parts": runs})
        print(slug, len(pages), "pages", works[-1]["bytes"] // 1000, "kB",
              " ; ".join(p[0][len(book) + 1:] for p in pages[:8]))
    with open(os.path.join(HERE, "persian_wikisource.json"), "w", encoding="utf-8") as f:
        f.write('{"works": [\n' + ",\n".join(json.dumps(w, ensure_ascii=False) for w in works) + "\n]}\n")


if __name__ == "__main__":
    main(sys.argv[1])
