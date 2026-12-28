#!/usr/bin/env python3
"""Choose the commentaries on the Mishneh Torah to offer from Sefaria, with a text for each commentary and book.

    python3 tool/sefaria_maimonides_works.py

Writes tool/sefaria_maimonides_works.json. The comments have the chapter and the halakhah that they explain. The rules are
those of tool/sefaria_library_works.py: a free licence, no file after Torat Emet, and authors who died by 1925, or a work
that was out by 1910. By that are left out Ra'avad, Maggid Mishneh, Kessef Mishneh and Lechem Mishneh (after Torat Emet, or
without a known licence), and Avodat HaMelekh, Chemdat Yisrael, Even HaAzel, Haggahot Kevod Melakhim, Ma'asai LaMelekh and
Yekhahen Pe'er (too late).
"""
from __future__ import annotations

import collections
import concurrent.futures
import json
import os
import re
import urllib.request

from sefaria_bible_works import FILES, INDEX, LICENCES, NAMES, start, value
from sefaria_talmud_works import BOOKS, UNCERTAIN

SNAPSHOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "sefaria_maimonides_works.json")
# What most files have. The others say what differs, which keeps the snapshot short.
USUAL = {"version": "Friedberg Edition", "source": "https://fjms.genizah.org", "licence": "Public Domain"}
# Books of which a commentary has less than this are a line or two.
FEWEST = 2000

# As Sefaria names it: id, author, title.
COMMENTARIES = {
    "Migdal Oz": ("migdal-oz", "Shem Tov ibn Gaon", "Migdal Oz"),
    "Sefer HaMenucha": ("sefer-hamenucha", "Manoach of Narbonne", "Sefer HaMenucha"),
    "Birkat Avraham": ("birkat-avraham", "Abraham Maimonides", "Birkat Avraham"),
    "Maharam of Padua": ("maharam-of-padua", "Meir Katzenellenbogen (Maharam of Padua)", "Maharam of Padua"),
    "Yekar Tiferet": ("yekar-tiferet", "David ibn Zimra (Radbaz)", "Yekar Tiferet"),
    "Commentary of Mahari Kurkus and Radbaz": (
        "kurkus-and-radbaz", "Joseph Corcos and David ibn Zimra (Radbaz)", "Mahari Kurkus and Radbaz"),
    "Kiryat Sefer": ("kiryat-sefer", "Moses di Trani (Mabit)", "Kiryat Sefer"),
    "Peri Chadash": ("peri-chadash", "Hezekiah da Silva", "Peri Chadash"),
    "Chidushei Mayim Chayim": ("mayim-chayim", "Hezekiah da Silva", "Mayim Chayim"),
    "Mishneh LaMelech": ("mishneh-lamelech", "Judah Rosanes", "Mishneh LaMelech"),
    "Chidushim of Machaneh Ephraim": ("machaneh-ephraim", "Ephraim Navon", "Machaneh Ephraim"),
    "Rishon Letzion": ("rishon-letzion", "Chaim ibn Attar", "Rishon LeTzion"),
    "Benei Ahuvah": ("benei-ahuvah", "Jonathan Eybeschutz", "Benei Ahuvah"),
    "Binah LeIttim": ("binah-leittim", "Jonathan Eybeschutz", "Binah LeIttim"),
    "Maaseh Rokeach": ("maaseh-rokeach", "Masud Hai Rokeach", "Maaseh Rokeach"),
    "Sha'ar HaMelekh": ("shaar-hamelekh", "Isaac Nunez Belmonte", "Sha'ar HaMelekh"),
    "Lechem Shamayim": ("lechem-shamayim", "Yaakov Emden", "Lechem Shamayim"),
    "Lev Shalem": ("lev-shalem", "Solomon Shalem", "Lev Shalem"),
    "Yitzchak Yeranen": ("yitzchak-yeranen", "Elyakim Gatigno", "Yitzchak Yeranen"),
    "Annotations of R' Yeshaya Berlin": ("yeshaya-berlin", "Isaiah Berlin", "Yeshaya Berlin"),
    "Shorshei HaYam": ("shorshei-hayam", "Isaac Mayo", "Shorshei HaYam"),
    "Seder Mishnah": ("seder-mishnah", "Benjamin Wolf Boskowitz", "Seder Mishnah"),
    "Chiddushei Rabbi Akiva Eiger": ("eiger", "Akiva Eiger", "Rabbi Akiva Eiger"),
    "Melekhet Shelomoh": ("melekhet-shelomoh", "Solomon Hakim", "Melekhet Shelomoh"),
    "Kovetz Al Yad HaChazakah": ("kovetz", "Nahum Trebitsch", "Kovetz Al Yad HaChazakah"),
    "Nachal Eitan": ("nachal-eitan", "Avraham Maskil LeEitan", "Nachal Eitan"),
    "Yad Eitan": ("yad-eitan", "Avraham Maskil LeEitan", "Yad Eitan"),
    "Annotations of Maharatz Chajes": ("chajes", "Zvi Hirsch Chajes", "Maharatz Chajes"),
    "Ben Aryeh": ("ben-aryeh", "Zev ben Aryeh", "Ben Aryeh"),
    "Mekorei HaRambam LeRashash": ("rashash", "Samuel Strashun (Rashash)", "Rashash, Mekorei HaRambam"),
    "Annotations of Minchat Chinukh": ("minchat-chinukh", "Joseph Babad", "Annotations of Minchat Chinukh"),
    "Divrei Yirmiyahu": ("divrei-yirmiyahu", "Jeremiah Löw", "Divrei Yirmiyahu"),
    "Divrei Shaul Edut BeYosef": ("edut-beyosef", "Joseph Saul Nathanson", "Divrei Shaul, Edut BeYosef"),
    "Har HaMoriyah": ("har-hamoriyah", "Meir Jonah Barancki", "Har HaMoriyah"),
    "Tziunei Maharan": ("tziunei-maharan", "Nachum Asch", "Tziunei Maharan"),
    "Cheshek Shlomo": ("cheshek-shlomo", "Shlomo HaKohen of Vilna", "Cheshek Shlomo"),
    "Teshuvah MeYirah": ("teshuvah-meyirah", "Eliyahu David Rabinowitz-Teomim", "Teshuvah MeYirah"),
    "Benei Binyamin": ("benei-binyamin", "Eliyahu David Rabinowitz-Teomim", "Benei Binyamin"),
    "Ohr Sameach": ("ohr-sameach", "Meir Simcha of Dvinsk", "Ohr Sameach"),
    "Tzafnat Pa'neach": ("tzafnat-paneach", "Joseph Rosen (Rogatchover)", "Tzafnat Pa'neach"),
}


def letters(name: str) -> str:
    return re.sub("[^a-z ]", "", name.lower())


def main() -> None:
    with urllib.request.urlopen(INDEX, timeout=120) as r:
        index = json.load(r)["books"]
    found = [b for b in index if b["language"] == "Hebrew" and b["versionTitle"] != "merged"
             and b["categories"][:3] == ["Halakhah", "Mishneh Torah", "Commentary"] and b["categories"][3] in COMMENTARIES]
    with concurrent.futures.ThreadPoolExecutor(max_workers=24) as pool:
        starts = list(pool.map(lambda b: start(b["json_url"]), found))
    treatises = {letters(t): (book, t) for book, (_, _, names) in BOOKS.items() for t in names.split("|")}
    works: dict = collections.defaultdict(dict)
    for b, (text, size) in zip(found, starts):
        licence, source = value(text, "license"), value(text, "versionSource").strip("/ ")
        name, version = b["categories"][3], b["versionTitle"].strip()
        if licence not in LICENCES or re.search(UNCERTAIN, version + source):
            continue
        if not (m := re.fullmatch(r".*? on (?:Mishneh Torah, )?(.*)", b["title"])) or letters(m[1]) not in treatises:
            print(f"Left out, not on a treatise: {b['title']}, {size} bytes")
            continue
        file = {"path": b["json_url"].removeprefix(FILES), "version": version, "source": source, "licence": licence}
        book, treatise = treatises[letters(m[1])]
        if size > works[name, book].get(treatise, {"bytes": 0})["bytes"]:
            works[name, book][treatise] = {k: v for k, v in file.items() if USUAL.get(k) != v} | {"bytes": size}
    out, short = [], 0
    for name, (slug, author, title) in COMMENTARIES.items():
        for book, (of, english, order) in BOOKS.items():
            files = works.get((name, book), {})
            if sum(f["bytes"] for f in files.values()) < FEWEST:
                short += bool(files)
                continue
            licence = max((f.get("licence", USUAL["licence"]) for f in files.values()), key=LICENCES.index)
            out.append({"collection": "mishneh-torah-commentaries", "id": f"{slug}.{of}", "author": author,
                        "title": f"{title} on Mishneh Torah: {english}", "licence": NAMES[licence],
                        "files": {t: files[t] for t in order.split("|") if t in files}})
    print(f"{len(out)} works, {sum(f['bytes'] for w in out for f in w['files'].values()) / 1e6:.0f} MB; {short} too short")
    print("Without a work:", [n for n in COMMENTARIES if not any(w["id"].startswith(COMMENTARIES[n][0] + ".") for w in out)])
    with open(SNAPSHOT, "w", encoding="utf-8") as f:
        lines = ",\n".join(json.dumps(w, ensure_ascii=False, separators=(",", ":")) for w in out)
        f.write(f'{{"index": "{INDEX}",\n"files": "{FILES}",\n"usual": {json.dumps(USUAL)},\n"works": [\n{lines}\n]}}\n')


if __name__ == "__main__":
    main()
