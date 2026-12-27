#!/usr/bin/env python3
"""Choose the commentaries on the Babylonian Talmud and the books of the Mishneh Torah to offer from Sefaria.

    python3 tool/sefaria_talmud_works.py

Writes tool/sefaria_talmud_works.json. Of the commentaries, those are taken whose comments stand at a leaf and
line of the Talmud: Rashi, Rashbam, Tosafot, and the commentaries printed in place of Rashi on Nedarim and Tamid.
Sefaria has many others, but orders them only by leaf. The licences are those of tool/sefaria_bible_works.py.
"""
from __future__ import annotations

import collections
import concurrent.futures
import json
import os
import re
import urllib.request

from sefaria_bible_works import FILES, INDEX, LICENCES, NAMES, start, value

SNAPSHOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "sefaria_talmud_works.json")

# As Sefaria names it: id, author, and what stands before the tractate in the title.
COMMENTARIES = {
    "Rashi": ("rashi", "Rashi", "Rashi on"),
    "Rashbam": ("rashbam", "Samuel ben Meir (Rashbam)", "Rashbam on"),
    "Tosafot": ("tosafot", "Tosafists", "Tosafot on"),
    "Ran": ("ran", "Nissim of Gerona (Ran)", "Ran on"),
    "Mefaresh": ("mefaresh", "Anonymous (Mefaresh)", "Mefaresh on"),
}
COMMENTARY = re.compile(rf"({'|'.join(COMMENTARIES)}) on (.*)")

# Id, title, and the treatises in the order of Maimonides.
BOOKS = {
    "Introduction": ("introduction", "Introduction and list of the commandments",
        "Transmission of the Oral Law|Positive Mitzvot|Negative Mitzvot|Overview of Mishneh Torah Contents"),
    "Sefer Madda": ("madda", "Book of Knowledge",
        "Foundations of the Torah|Human Dispositions|Torah Study|Foreign Worship and Customs of the Nations|"
        "Repentance"),
    "Sefer Ahavah": ("ahavah", "Book of Love",
        "Reading the Shema|Prayer and the Priestly Blessing|Tefillin Mezuzah and the Torah Scroll|Fringes|"
        "Blessings|Circumcision|The Order of Prayer"),
    "Sefer Zemanim": ("zemanim", "Book of Seasons",
        "Sabbath|Eruvin|Rest on the Tenth of Tishrei|Rest on a Holiday|Leavened and Unleavened Bread|"
        "Shofar Sukkah and Lulav|Sheqel Dues|Sanctification of the New Month|Fasts|"
        "Scroll of Esther and Hanukkah"),
    "Sefer Nashim": ("nashim", "Book of Women",
        "Marriage|Divorce|Levirate Marriage and Release|Virgin Maiden|Woman Suspected of Infidelity"),
    "Sefer Kedushah": ("kedushah", "Book of Holiness",
        "Forbidden Intercourse|Forbidden Foods|Ritual Slaughter"),
    "Sefer Haflaah": ("haflaah", "Book of Asseverations",
        "Oaths|Vows|Nazariteship|Appraisals and Devoted Property"),
    "Sefer Zeraim": ("zeraim", "Book of Seeds",
        "Diverse Species|Gifts to the Poor|Heave Offerings|Tithes|Second Tithes and Fourth Years Fruit|"
        "First Fruits and other Gifts to Priests Outside the Sanctuary|Sabbatical Year and the Jubilee"),
    "Sefer Avodah": ("avodah", "Book of Temple Service",
        "The Chosen Temple|Vessels of the Sanctuary and Those Who Serve Therein|Admission into the Sanctuary|"
        "Things Forbidden on the Altar|Sacrificial Procedure|Daily Offerings and Additional Offerings|"
        "Sacrifices Rendered Unfit|Service on the Day of Atonement|Trespass"),
    "Sefer Korbanot": ("korbanot", "Book of Offerings",
        "Paschal Offering|Festival Offering|Firstlings|Offerings for Unintentional Transgressions|"
        "Offerings for Those with Incomplete Atonement|Substitution"),
    "Sefer Taharah": ("taharah", "Book of Purity",
        "Defilement by a Corpse|Red Heifer|Defilement by Leprosy|Those Who Defile Bed or Seat|"
        "Other Sources of Defilement|Defilement of Foods|Vessels|Immersion Pools"),
    "Sefer Nezikim": ("nezikim", "Book of Torts",
        "Damages to Property|Theft|Robbery and Lost Property|One Who Injures a Person or Property|"
        "Murderer and the Preservation of Life"),
    "Sefer Kinyan": ("kinyan", "Book of Acquisition",
        "Sales|Ownerless Property and Gifts|Neighbors|Agents and Partners|Slaves"),
    "Sefer Mishpatim": ("mishpatim", "Book of Civil Laws",
        "Hiring|Borrowing and Deposit|Creditor and Debtor|Plaintiff and Defendant|Inheritances"),
    "Sefer Shoftim": ("shoftim", "Book of Judges",
        "The Sanhedrin and the Penalties within Their Jurisdiction|Testimony|Rebels|Mourning|Kings and Wars"),
}


def sections(url: str) -> list[str]:
    with urllib.request.urlopen(url, timeout=120) as r:
        return json.load(r).get("sectionNames") or []


def main() -> None:
    with urllib.request.urlopen(INDEX, timeout=120) as r:
        index = json.load(r)["books"]

    def kind(b: dict) -> str:
        if b["language"] != "Hebrew" or b["versionTitle"] == "merged":
            return ""
        if b["categories"][:2] == ["Talmud", "Bavli"] and COMMENTARY.fullmatch(b["title"]):
            return "talmud-commentaries"
        if b["categories"][:2] == ["Halakhah", "Mishneh Torah"] and b["title"].startswith("Mishneh Torah, "):
            return "mishneh-torah"
        return ""

    found = [(k, b) for b in index if (k := kind(b))]
    with concurrent.futures.ThreadPoolExecutor(max_workers=16) as pool:
        starts = list(pool.map(lambda f: start(f[1]["json_url"]), found))
    versions, category = collections.defaultdict(list), {}
    for (k, b), (text, size) in zip(found, starts):
        licence, source = value(text, "license"), value(text, "versionSource")
        if licence in LICENCES and not re.search("(?i)torat.?emet", b["versionTitle"] + source):
            versions[k, b["title"]].append({
                "path": b["json_url"].removeprefix(FILES), "version": b["versionTitle"].strip(),
                "source": source, "licence": licence, "bytes": size})
            category[b["title"]] = b["categories"][-1]
    # The largest, since the others are fragments. For the Mishneh Torah that is the text from Wikisource.
    chosen = {key: max(files, key=lambda v: v["bytes"]) for key, files in versions.items()}

    out = []
    commentaries = sorted((title for k, title in chosen if k == "talmud-commentaries"),
                          key=lambda t: (list(COMMENTARIES).index(COMMENTARY.fullmatch(t)[1]), t))
    with concurrent.futures.ThreadPoolExecutor(max_workers=8) as pool:
        ordered = pool.map(lambda t: sections(FILES + chosen["talmud-commentaries", t]["path"]), commentaries)
    for title, names in zip(commentaries, ordered):
        file = chosen["talmud-commentaries", title]
        if names != ["Daf", "Line", "Comment"]:
            print(f"Left out, by {names}: {title}")
            continue
        who, tractate = COMMENTARY.fullmatch(title).groups()
        slug, author, before = COMMENTARIES[who]
        out.append({"collection": "talmud-commentaries", "id": f"{slug}.{re.sub('[^a-z]+', '-', tractate.lower())}",
                    "author": author, "title": f"{before} {tractate}", "licence": NAMES[file["licence"]],
                    "files": {"": file}})
    treatises = collections.defaultdict(dict)
    for (k, title), file in chosen.items():
        if k == "mishneh-torah":
            name = re.sub("[^A-Za-z ]", "", title.removeprefix("Mishneh Torah, "))
            treatises[category[title]][name] = file
    for book, (slug, title, order) in BOOKS.items():
        files = treatises.pop(book)
        if sorted(files) != sorted(order.split("|")):
            raise SystemExit(f"{book} has other treatises: {sorted(files)}")
        licence = max((f["licence"] for f in files.values()), key=LICENCES.index)
        out.append({"collection": "mishneh-torah", "id": slug, "author": "Moses Maimonides",
                    "title": f"Mishneh Torah: {title}", "licence": NAMES[licence],
                    "files": {name: files[name] for name in order.split("|")}})
    if treatises:
        raise SystemExit(f"Books that are not named here: {list(treatises)}")
    for w in out:
        print(w["collection"], w["id"], w["licence"], len(w["files"]), sum(f["bytes"] for f in w["files"].values()))
    with open(SNAPSHOT, "w", encoding="utf-8") as f:
        json.dump({"index": INDEX, "files": FILES, "works": out}, f, ensure_ascii=False, indent=1)
        f.write("\n")


if __name__ == "__main__":
    main()
