#!/usr/bin/env python3
"""Choose the Targums, Hebrew commentaries on the Bible and further pointed works to offer from Sefaria.

    python3 tool/sefaria_bible_works.py

Writes tool/sefaria_bible_works.json. Each work is put together from one file for each book of
the Bible, or from a single file. For each file, the script reads the licence from the start
of the file and takes only public domain, CC0, CC BY and CC BY-SA. Texts from Torat Emet are left out:
Sefaria gives most of them as CC BY-NC, and some as public domain, without a reason for the difference.
"""
from __future__ import annotations

import collections
import concurrent.futures
import json
import os
import re
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SNAPSHOT = os.path.join(ROOT, "tool", "sefaria_bible_works.json")
EXPORT = "b271cadec2cb978599a7742a7626eefc37a41cfa"
INDEX = f"https://raw.githubusercontent.com/Sefaria/Sefaria-Export/{EXPORT}/books.json"
FILES = "https://storage.googleapis.com/sefaria-export/json/"

# From free to bound. A work has the licence of its most bound part.
LICENCES = ["Public Domain", "PD", "CC0", "CC-BY", "CC-BY-SA"]
NAMES = {"Public Domain": "LicenseRef-Public-Domain", "PD": "LicenseRef-Public-Domain", "CC0": "CC0-1.0",
         "CC-BY": "CC-BY-4.0", "CC-BY-SA": "CC-BY-SA-4.0"}

BOOKS = dict(zip(
    "GEN EXO LEV NUM DEU JOS JDG 1SA 2SA 1KI 2KI ISA JER EZK HOS JOL AMO OBA JON MIC NAM HAB ZEP HAG ZEC MAL "
    "PSA PRO JOB SNG RUT LAM ECC EST DAN EZR NEH 1CH 2CH".split(),
    "Genesis|Exodus|Leviticus|Numbers|Deuteronomy|Joshua|Judges|I Samuel|II Samuel|I Kings|II Kings|Isaiah|"
    "Jeremiah|Ezekiel|Hosea|Joel|Amos|Obadiah|Jonah|Micah|Nahum|Habakkuk|Zephaniah|Haggai|Zechariah|Malachi|"
    "Psalms|Proverbs|Job|Song of Songs|Ruth|Lamentations|Ecclesiastes|Esther|Daniel|Ezra|Nehemiah|"
    "I Chronicles|II Chronicles".split("|")))
CODES = list(BOOKS)
TORAH, PROPHETS, WRITINGS = CODES[:5], CODES[5:26], CODES[26:]
REST = PROPHETS + WRITINGS

VOCALIZED = "Sefaria Vocalized Edition"
TARGUMS, COMMENTARIES, POINTED = "targums", "bible-commentaries", "sefaria-pointed"

# id, author, title, the names of its files with the books of each, and how the versions to take begin,
# the best first. A name without {} is one file with several books.
WORKS = {
    TARGUMS: [
        ("onkelos", "Targum Onkelos", "Targum Onkelos on the Torah", [("Onkelos {}", TORAH)], ["Targum Onkelos"]),
        ("jonathan", "Targum Jonathan", "Targum Jonathan on the Prophets",
         [("Targum Jonathan on {}", PROPHETS)], ["Mikraot Gedolot"]),
        ("jerusalem", "Targum Yerushalmi", "Targum Yerushalmi on the Torah, fragments",
         [("Targum Jerusalem", None)], ["Targum Jerusalem"]),
        ("writings", "Targum", "Targums on the Writings",
         [("Aramaic Targum to {}", WRITINGS), ("Targum of {}", WRITINGS)],
         ["Mikraot Gedolot", "Wikisource Aramaic"]),
    ],
    COMMENTARIES: [
        ("rashi", "Rashi", "Rashi on the Prophets and Writings", [("Rashi on {}", REST)],
         [VOCALIZED, "The Metsudah", "The Book of Joshua, Metsudah"]),
        ("rashbam", "Samuel ben Meir (Rashbam)", "Rashbam on the Torah", [("Rashbam on {}", TORAH)],
         ["Rashbam", "daat"]),
        ("ibn-ezra", "Abraham ibn Ezra", "Ibn Ezra on the Bible", [("Ibn Ezra on {}", CODES)],
         ["On Your Way", "Ibn Ezra", "Kol Sason", "Wikisource"]),
        ("ramban", "Nahmanides (Ramban)", "Ramban on the Torah", [("Ramban on {}", TORAH)], [VOCALIZED]),
        ("radak-psalms", "David Kimhi (Radak)", "Radak on Psalms", [("Radak on {}", ["PSA"])], ["Derekh Mesilah"]),
        ("bekhor-shor", "Joseph Bekhor Shor", "Bekhor Shor on Genesis and Exodus",
         [("Bekhor Shor", None)], ["Bekhor Shor, Leipzig"]),
        ("daat-zekenim", "Tosafists", "Da'at Zekenim on the Torah", [("Da'at Zekenim on {}", TORAH)], [""]),
        ("hadar-zekenim", "Tosafists", "Hadar Zekenim on the Torah", [("Hadar Zekenim on Torah", None)], [""]),
        ("chizkuni", "Hezekiah ben Manoah (Chizkuni)", "Chizkuni on the Torah", [("Chizkuni", None)], [""]),
        ("rosh", "Asher ben Jehiel (Rosh)", "Rosh on the Torah", [("Rosh on Torah", None)], [""]),
        ("bahya", "Bahya ben Asher", "Rabbeinu Bahya on the Torah", [("Rabbeinu Bahya", None)], ["Midrash Rab"]),
        ("bahya-genesis", "Bahya ben Asher", "Rabbeinu Bahya on Genesis, pointed",
         [("Rabbeinu Bahya", None)], [VOCALIZED]),
        ("tur-haarokh", "Jacob ben Asher", "Tur HaArokh on the Torah", [("Tur HaArokh", None)], [""]),
        ("baal-haturim", "Jacob ben Asher", "Ba'al HaTurim on the Torah",
         [("Kitzur Ba'al HaTurim on {}", TORAH)], ["On Your Way"]),
        ("ralbag-torah", "Levi ben Gerson", "Ralbag on the Torah", [("Ralbag on Torah", None)], ["Ralbag"]),
        ("ralbag-words", "Levi ben Gerson", "Ralbag on the words of the Torah",
         [("Ralbag Beur HaMilot on Torah", None)], ["Ralbag"]),
        ("ralbag-prophets-writings", "Levi ben Gerson", "Ralbag on the Prophets and Writings",
         [("Ralbag on {}", REST), ("Ralbag {}", REST)], ["On Your Way", "Perush"]),
        ("toledot-yitzchak", "Isaac Karo", "Toledot Yitzchak on the Torah",
         [("Toledot Yitzchak on Torah", None)], [""]),
        ("tzror-hamor", "Abraham Saba", "Tzror HaMor on the Torah", [("Tzror HaMor on Torah", None)], ["Tzeror"]),
        ("sforno", "Obadiah Sforno", "Sforno on the Torah", [("Sforno on {}", TORAH)], [VOCALIZED]),
        ("mizrachi", "Elijah Mizrachi", "Mizrachi on Rashi", [("Mizrachi", None)], [""]),
        ("alshekh", "Moses Alshekh", "Alshekh on the Torah", [("Alshekh on Torah", None)], [""]),
        ("kli-yakar", "Solomon Ephraim Luntschitz", "Kli Yakar on the Torah", [("Kli Yakar on {}", TORAH)], [VOCALIZED]),
        ("minchat-shai", "Jedidiah Solomon Norzi", "Minchat Shai on the Bible",
         [("Minchat Shai on Torah", None), ("Minchat Shai on {}", REST)], ["Minchat Shai", "Arba"]),
        ("or-hachaim", "Hayyim ibn Attar", "Or HaChaim on the Torah", [("Or HaChaim on {}", TORAH)], [VOCALIZED]),
        ("metzudat-david", "David and Jehiel Hillel Altschuler", "Metzudat David on the Prophets and Writings",
         [("Metzudat David on {}", REST)], ["On Your Way"]),
        ("metzudat-zion", "David and Jehiel Hillel Altschuler", "Metzudat Zion on the Prophets and Writings",
         [("Metzudat Zion on {}", REST)], ["On Your Way"]),
        ("reggio", "Isaac Samuel Reggio", "Reggio on the Torah", [("Reggio on Torah", None)], [""]),
        ("shadal", "Samuel David Luzzatto", "Shadal on the Torah and Isaiah", [("Shadal on {}", CODES)], [""]),
        ("haketav-vehakabalah", "Jacob Zvi Mecklenburg", "HaKtav VeHaKabalah on the Torah",
         [("HaKtav VeHaKabalah", None)], [""]),
        # His commentary on Leviticus is one on the Sifra, and does not go by verses.
        ("malbim", "Meir Leibush Wisser (Malbim)", "Malbim on the Bible",
         [("Malbim on {}", [c for c in CODES if c != "LEV"])], [""]),
        ("haamek-davar", "Naftali Zvi Yehuda Berlin", "Ha'amek Davar on the Torah",
         [("Haamek Davar on {}", TORAH)], ["Sefer Torat"]),
        ("torah-temimah", "Baruch Epstein", "Torah Temimah on the Torah", [("Torah Temimah on Torah", None)], [""]),
    ],
    POINTED: [
        ("ein-yaakov", "Jacob ibn Habib", "Ein Yaakov", [("Ein Yaakov", None)], ["Daat"]),
        ("ben-sira", "Ben Sira", "Ben Sira", [("Ben Sira", None)], ["Ben Sira, David Kahana"]),
        ("kuzari", "Judah Halevi", "Kuzari", [("Kuzari", None)], ["Sefer haKuzari - Project Ben-Yehuda"]),
        ("bechinat-olam", "Jedaiah ben Abraham Bedersi", "Bechinat Olam", [("Bechinat Olam", None)], ["Bechinat Olam, Vilna"]),
        ("orchot-tzadikim", "Anonymous (Orchot Tzadikim)", "Orchot Tzadikim",
         [("Orchot Tzadikim", None)], ["Orchot Tzadikim -- Vocalized"]),
        ("kav-hayashar", "Tzvi Hirsch Kaidanover", "Kav HaYashar", [("Kav HaYashar", None)], ["Kav HaYashar, Metsudah"]),
        ("sefer-hahiggayon", "Moshe Chaim Luzzatto", "Sefer HaHiggayon", [("Sefer HaHiggayon", None)], ["Jerusalem"]),
        ("sippurei-maasiyot", "Nachman of Breslov", "Sippurei Maasiyot", [("Sippurei Maasiyot", None)], ["OYW"]),
        ("kinnot", "Jewish liturgy", "Kinnot for Tisha B'Av, Ashkenaz",
         [("Kinnot for Tisha B'Av (Ashkenaz)", None)], ["Kinnot"]),
        ("siddur-ashkenaz", "Jewish liturgy", "Siddur Ashkenaz", [("Siddur Ashkenaz", None)], ["Daat"]),
    ],
}


def start(url: str) -> tuple[str, int]:
    """The beginning of a file, and the size of all of it."""
    request = urllib.request.Request(url, headers={"Range": "bytes=0-4000"})
    with urllib.request.urlopen(request, timeout=60) as r:
        return r.read().decode("utf-8", "ignore"), int(r.headers["Content-Range"].split("/")[-1])


def value(text: str, key: str) -> str:
    found = re.search(rf'"{key}": ("(?:[^"\\]|\\.)*")', text)
    return json.loads(found[1]) if found else ""


def main() -> None:
    with urllib.request.urlopen(INDEX, timeout=120) as r:
        index = json.load(r)["books"]
    wanted = {name.format(BOOKS[c]) if books else name
              for works in WORKS.values() for w in works for name, books in w[3] for c in books or CODES[:1]}
    found = [b for b in index if b["language"] == "Hebrew" and b["versionTitle"] != "merged" and b["title"] in wanted]
    with concurrent.futures.ThreadPoolExecutor(max_workers=16) as pool:
        starts = list(pool.map(lambda b: start(b["json_url"]), found))
    versions = collections.defaultdict(list)
    for b, (text, size) in zip(found, starts):
        licence, source = value(text, "license"), value(text, "versionSource")
        if licence in LICENCES and size > 400 and not re.search("(?i)torat.?emet", b["versionTitle"] + source):
            versions[b["title"]].append({
                "path": b["json_url"].removeprefix(FILES), "version": b["versionTitle"].strip(),
                "source": source, "licence": licence, "bytes": size})

    def best(title: str, begins: list[str]) -> dict | None:
        for begin in begins:
            if fit := [v for v in versions[title] if v["version"].startswith(begin)]:
                return max(fit, key=lambda v: v["bytes"])
        return None

    out = []
    for collection, works in WORKS.items():
        for work, author, title, names, begins in works:
            files = {}
            for name, books in names:
                for code in books or [""]:
                    if file := best(name.format(BOOKS.get(code)), begins):
                        files.setdefault(code, file)
            files = {c: files[c] for c in [""] + CODES if c in files}
            if not files:
                raise SystemExit(f"Nothing found for {title}")
            licence = max((f["licence"] for f in files.values()), key=LICENCES.index)
            out.append({"collection": collection, "id": work, "author": author, "title": title,
                        "licence": NAMES[licence], "files": files})
            print(f"{title}: {len(files)} files, {sum(f['bytes'] for f in files.values()) / 1e6:.1f} MB, {licence}")
    with open(SNAPSHOT, "w", encoding="utf-8") as f:
        json.dump({"index": INDEX, "files": FILES, "works": out}, f, ensure_ascii=False, indent=1)
        f.write("\n")


if __name__ == "__main__":
    main()
