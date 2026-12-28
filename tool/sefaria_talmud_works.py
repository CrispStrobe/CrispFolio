#!/usr/bin/env python3
"""Choose the commentaries on the Babylonian Talmud and the books of the Mishneh Torah to offer from Sefaria.

    python3 tool/sefaria_talmud_works.py

Writes tool/sefaria_talmud_works.json, and tool/sefaria_acharonim_works.json for talmud-acharonim. The comments of talmud-commentaries stand at a leaf and line of the Talmud:
Rashi, Rashbam, Tosafot, and the commentaries printed in place of Rashi on Nedarim and Tamid. Sefaria orders those of
talmud-novellae only by leaf; the importer finds the lines (packages/folio_import/lib/src/talmud_lines.dart), and gets
the tractate for that. Those of talmud-acharonim explain Rashi and Tosafot as well, so it gets these, too. The licences are those of tool/sefaria_bible_works.py.
"""
from __future__ import annotations

import collections
import concurrent.futures
import json
import os
import re
import urllib.request

from sefaria_bible_works import FILES, INDEX, LICENCES, NAMES, start, value

HERE = os.path.dirname(os.path.abspath(__file__))
SNAPSHOT = os.path.join(HERE, "sefaria_talmud_works.json")
LATER = os.path.join(HERE, "sefaria_acharonim_works.json")

# As Sefaria names it: id, author, and what stands before the tractate in the title.
COMMENTARIES = {
    "Rashi": ("rashi", "Rashi", "Rashi on"),
    "Rashbam": ("rashbam", "Samuel ben Meir (Rashbam)", "Rashbam on"),
    "Tosafot": ("tosafot", "Tosafists", "Tosafot on"),
    "Ran": ("ran", "Nissim of Gerona (Ran)", "Ran on"),
    "Mefaresh": ("mefaresh", "Anonymous (Mefaresh)", "Mefaresh on"),
}
# Those that explain the Rif (Ran, Nimukei Yosef) are left out, as their words are found in too few lines, and Meiri, who
# tells the Talmud in his own words.
NOVELLAE = {
    "Rabbeinu Chananel": ("chananel", "Chananel ben Chushiel", "Rabbeinu Chananel on"),
    "Rabbeinu Gershom": ("gershom", "Gershom ben Judah", "Rabbeinu Gershom on"),
    "Chiddushei Ramban": ("ramban", "Nachmanides (Ramban)", "Ramban on"),
    "Rashba": ("rashba", "Solomon ibn Adret (Rashba)", "Rashba on"),
    "Ritva": ("ritva", "Yom Tov Asevilli (Ritva)", "Ritva on"),
    "Tosafot Rid": ("rid", "Isaiah di Trani (Rid)", "Tosafot Rid on"),
    "Commentary of the Rosh": ("rosh", "Asher ben Jehiel (Rosh)", "Commentary of the Rosh on"),
    "Ri Migash": ("migash", "Joseph ibn Migash (Ri Migash)", "Ri Migash on"),
    "Yad Ramah": ("ramah", "Meir Abulafia (Ramah)", "Yad Ramah on"),
    "Chidushei Agadot": ("agadot", "Samuel Eidels (Maharsha)", "Maharsha, Chidushei Agadot on"),
}
# Haflaah and Chiddushei HaRim are left out: beside the places that Sefaria gives, 86 and 66 % of the lines are right.
# Those of Azulai (1959, 1960) and of Yosef Chaim of Baghdad (2019) are new editions.
ACHARONIM = {
    "Shita Mekubetzet": ("shita", "Bezalel Ashkenazi", "Shita Mekubetzet on"),
    "Shita Mekubbetzet": ("shita", "Bezalel Ashkenazi", "Shita Mekubetzet on"),
    "Chokhmat Shlomo": ("chokhmat-shlomo", "Solomon Luria (Maharshal)", "Chokhmat Shlomo on"),
    "Chidushei Halachot": ("halachot", "Samuel Eidels (Maharsha)", "Maharsha, Chidushei Halachot on"),
    "Maharam": ("maharam", "Meir of Lublin (Maharam)", "Maharam on"),
    "Maharam Schiff": ("schiff", "Meir Schiff (Maharam Schiff)", "Maharam Schiff on"),
    "Be'er Sheva": ("beer-sheva", "Issachar Ber Eilenburg", "Be'er Sheva on"),
    "Penei Yehoshua": ("penei-yehoshua", "Jacob Joshua Falk", "Penei Yehoshua on"),
    "Gevurat Ari": ("gevurat-ari", "Aryeh Leib Ginzburg", "Gevurat Ari on"),
    "Gilyon HaShas": ("gilyon-hashas", "Akiva Eiger", "Gilyon HaShas on"),
    "Chiddushei Rabbi Akiva Eiger": ("eiger", "Akiva Eiger", "Rabbi Akiva Eiger on"),
    "Chidushei Chatam Sofer": ("chatam-sofer", "Moses Sofer (Chatam Sofer)", "Chatam Sofer on"),
    "Rashash": ("rashash", "Samuel Strashun (Rashash)", "Rashash on"),
}
KINDS = {"talmud-commentaries": COMMENTARIES, "talmud-novellae": NOVELLAE, "talmud-acharonim": ACHARONIM}
COMMENTARY = re.compile(rf"({'|'.join(name for names in KINDS.values() for name in names)}) on (.*?)(?: ((?:First|Second|Third) Recension))?")
TRACTATE = "Wikisource Talmud Bavli"
# A new edition, which Sefaria gives as in the public domain without a reason.
UNCERTAIN = "(?i)torat.?emet|gerlitz"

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
        book = json.load(r)
    # Two series of comments, which both go by leaf.
    if isinstance(book["text"], dict) and set(book["text"]) == {"", "Mahadurah Tanina"}:
        return ["Daf", "Comment"]
    return book.get("sectionNames") or []


def main() -> None:
    with urllib.request.urlopen(INDEX, timeout=120) as r:
        index = json.load(r)["books"]

    def kind(b: dict) -> str:
        if b["language"] != "Hebrew" or b["versionTitle"] == "merged":
            return ""
        if b["categories"][:2] == ["Talmud", "Bavli"] and (m := COMMENTARY.fullmatch(b["title"])):
            return next(kind for kind, names in KINDS.items() if m[1] in names)
        if b["categories"][:2] == ["Talmud", "Bavli"] and b["versionTitle"] == TRACTATE:
            return "tractate"
        if b["categories"][:2] == ["Halakhah", "Mishneh Torah"] and b["title"].startswith("Mishneh Torah, "):
            return "mishneh-torah"
        return ""

    found = [(k, b) for b in index if (k := kind(b))]
    with concurrent.futures.ThreadPoolExecutor(max_workers=16) as pool:
        starts = list(pool.map(lambda f: start(f[1]["json_url"]), found))
    versions, category = collections.defaultdict(list), {}
    for (k, b), (text, size) in zip(found, starts):
        licence, source = value(text, "license"), value(text, "versionSource")
        if licence in LICENCES and not re.search(UNCERTAIN, b["versionTitle"] + source):
            versions[k, b["title"]].append({
                "path": b["json_url"].removeprefix(FILES), "version": b["versionTitle"].strip(),
                "source": source, "licence": licence, "bytes": size})
            category[b["title"]] = b["categories"][-1]
    # The largest, since the others are fragments. For the Mishneh Torah that is the text from Wikisource.
    chosen = {key: max(files, key=lambda v: v["bytes"]) for key, files in versions.items()}

    out = []
    commentaries = sorted(((k, title) for k, title in chosen if k in KINDS),
                          key=lambda c: (*(list(d).index(x) for d, x in ((KINDS, c[0]),
                                         (KINDS[c[0]], COMMENTARY.fullmatch(c[1])[1]))), c[1]))
    with concurrent.futures.ThreadPoolExecutor(max_workers=8) as pool:
        ordered = pool.map(lambda c: sections(FILES + chosen[c]["path"]), commentaries)
    for (collection, title), names in zip(commentaries, ordered):
        file = chosen[collection, title]
        who, tractate, recension = COMMENTARY.fullmatch(title).groups()
        files = {"": file}
        if names[:1] != ["Daf"] or (collection == "talmud-commentaries" and names[1:] != ["Line", "Comment"]):
            print(f"Left out, by {names}: {title}")
            continue
        if ("tractate", tractate) not in chosen:
            print(f"Left out, not on a whole tractate: {title}")
            continue
        if names[1:2] != ["Line"]:
            files["Talmud"] = chosen["tractate", tractate]
        if collection == "talmud-acharonim" and "Talmud" in files:
            files |= {text.lower(): chosen["talmud-commentaries", f"{text} on {tractate}"]
                      for text in ("Rashi", "Rashbam", "Tosafot")
                      if ("talmud-commentaries", f"{text} on {tractate}") in chosen}
        slug, author, before = KINDS[collection][who]
        name = " ".join(filter(None, [tractate, recension]))
        out.append({"collection": collection, "id": f"{slug}.{re.sub('[^a-z]+', '-', name.lower())}",
                    "author": author, "title": f"{before} {tractate}" + (f", {recension.lower()}" if recension else ""),
                    "licence": NAMES[file["licence"]], "files": files})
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
    for path, later in ((SNAPSHOT, False), (LATER, True)):
        works = [w for w in out if (w["collection"] == "talmud-acharonim") == later]
        with open(path, "w", encoding="utf-8") as f:
            json.dump({"index": INDEX, "files": FILES, "works": works}, f, ensure_ascii=False, indent=1)
            f.write("\n")


if __name__ == "__main__":
    main()
