#!/usr/bin/env python3
"""Choose the works of Jewish law, thought and mysticism, and commentaries on the Mishnah and the
Jerusalem Talmud, to offer from Sefaria.

    python3 tool/sefaria_library_works.py

Writes tool/sefaria_library_works.json. The rules for rights (docs/SOURCES.md):

- The licence at the start of the file is one of tool/sefaria_bible_works.py, and the text is not after Torat Emet,
  or another edition of our time.
- All authors died by 1955. Sefaria's catalogue has their years; what it lacks is in AUTHORS.
- The edition is of 1930 or earlier. Where none is named, the authors died by 1925, or the work was out by 1910.

Of the versions of a work, the longest is taken. PARTS has the works with a version for each volume.
"""
from __future__ import annotations

import collections
import concurrent.futures
import json
import os
import re
import time
import urllib.parse
import urllib.request

from sefaria_bible_works import FILES, INDEX, LICENCES, NAMES, start, value

SNAPSHOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "sefaria_library_works.json")
# Apart, since a longer file would not count as one that people read.
ON_JERUSALEM_SNAPSHOT = SNAPSHOT.replace("library", "yerushalmi")
WORKS = os.path.join(os.path.dirname(SNAPSHOT), "..", "packages", "folio_import", "lib", "src", "works")
API = "https://www.sefaria.org/api/v2/"

LAW, RESPONSA, THOUGHT, MYSTICISM, MISHNAH, JERUSALEM = (
    "hebrew-law", "hebrew-responsa", "hebrew-thought", "hebrew-mysticism", "mishnah-commentaries",
    "yerushalmi-commentaries")
SHELVES = {
    "Halakhah": LAW, "Responsa": RESPONSA, "Jewish Thought": THOUGHT, "Musar": THOUGHT, "Reference": THOUGHT,
    "Second Temple": THOUGHT, "Midrash": THOUGHT, "Liturgy": THOUGHT, "Kabbalah": MYSTICISM, "Chasidut": MYSTICISM,
}
UNCERTAIN = "(?i)torat.?emet|gerlitz|footnotes and annot|metsudah|rabenubook|shechem|-- TE$"
# A name of the Vilna print of the Talmud, of 1880 to 1886, and of texts that Sefaria had typed for it.
UNDATED = "(?i)vilna ed"

# Names as elsewhere in CrispFolio.
SAME = {
    "Bachya ben Asher": "Bahya ben Asher",
    "Dov Baer of Mezeritch [Maggid of Mezeritch]": "Dov Baer of Mezeritch",
    "Isaiah d'Trani": "Isaiah di Trani (Rid)",
    "Joseph Ibn Migash (Ri Migash)": "Joseph ibn Migash (Ri Migash)",
    "Maharach Ohr Zarua": "Hayyim ben Isaac Or Zarua",
    "Maharam of Padua": "Meir Katzenellenbogen (Maharam of Padua)",
    "Maharshal": "Solomon Luria (Maharshal)",
    "Meir ben Barukh (Maharam) of Rothenburg": "Meir of Rothenburg (Maharam)",
    "Moses Chaim Luzzatto (Ramchal)": "Moshe Chaim Luzzatto",
    "Moses ben Maimon (Rambam)": "Moses Maimonides",
    "Moses ben Nachman (Ramban)": "Nachmanides (Ramban)",
    "Naphtali Tzvi Yehudah Berlin (Netziv)": "Naftali Zvi Yehuda Berlin",
    "Ra'avad": "Abraham ben David of Posquières (Raavad)",
    "Rabbeinu Yonah Gerondi": "Yonah of Gerona",
    "Rabbenu Asher ben Yechiel (Rosh)": "Asher ben Jehiel (Rosh)",
    "Ralbag": "Levi ben Gerson",
    "Ritva": "Yom Tov Asevilli (Ritva)",
    "Shlomo ibn Adret (Rashba)": "Solomon ibn Adret (Rashba)",
}
# What the catalogue does not say, with the year by which the author was dead.
AUTHORS = {
    "Be'er Yitzchak": ("Isaac Elchanan Spektor", 1896),
    "Chatam Sofer on Shulchan Arukh, Choshen Mishpat": ("Moses Sofer (Chatam Sofer)", 1839),
    "Footnotes on Mekhilta DeRabbi Shimon Ben Yochai": ("David Zvi Hoffmann", 1921),
    "Ginzei Mitzrayim, Hilkhot Sefer Torah": ("Anonymous", 1200),
    "Halakhot Gedolot": ("Simeon Kayyara", 900),
    "Issur VeHeter HaArokh": ("Anonymous (Issur VeHeter HaArokh)", 1500),
    "Kerakh shel Romi": ("Israel Moses Hazan", 1862),
    "Kol Bo": ("Anonymous (Kol Bo)", 1500),
    "Leket Yosher": ("Joseph ben Moses", 1490),
    "Ma'aneh Lashon Chabad": ("Jewish liturgy", 1827),
    "Megillat Ta'anit": ("Anonymous (Megillat Ta'anit)", 200),
    "Midrash Tannaim on Deuteronomy": ("Midrash", 500),
    "Mikdash Melekh, RaMaZ Commentary on Zohar": ("Moses Zacuto", 1697),
    "Peri Etz Hadar": ("Anonymous", 1750),
    "Seder Olam Rabbah": ("Midrash", 500),
    "Seder Troyes": ("Menahem ben Joseph of Troyes", 1300),
    "Sefer HaKanah": ("Anonymous (Sefer HaKanah)", 1500),
    "Sefer HaParnas": ("Moses Parnas of Rothenburg", 1400),
    "Sefer Yetzirah": ("Anonymous (Sefer Yetzirah)", 900),
    "Sefer Yetzirah Gra Version": ("Anonymous (Sefer Yetzirah)", 900),
    "Selichot Nusach Ashkenaz Lita": ("Jewish liturgy", 1850),
    "Selichot Nusach Polin": ("Jewish liturgy", 1850),
    "Siddur Edot HaMizrach": ("Jewish liturgy", 1850),
    "Sifrei Bamidbar": ("Midrash", 500),
    "Sifrei Zuta": ("Midrash", 500),
    "Teshuvot HaGeonim": ("Geonim", 1100),
    "Teshuvot HaGeonim (Harkavy)": ("Geonim", 1100),
    "Teshuvot HaGeonim (Shaarei Teshuva)": ("Geonim", 1100),
    "Toratan shel Rishonim": ("Geonim", 1200),
    "Yesod HaYirah": ("Anonymous", 1400),
    **{title: ("Apocrypha", 100) for title in (
        "Book of Judith", "Book of Tobit", "The Book of Maccabees I", "The Book of Maccabees II",
        "The Book of Susanna")},
    # Alive after the years of these works, and dead long before 1925.
    **{name: (name, 1900) for name in (
        "Abraham Abba Schiff", "Dov Baer ben Samuel", "Isaac Leon ibn Tzur", "Issachar Berman ben Naphtali Ha-Kohen",
        "Jacob of Marvege", "Moses Samuel Horowitz", "Moses of Coucy", "Moshe ben Machir", "Moshe of Brussels",
        "Naftali ben Shimon Hertz Ginzburg", "Natan ben Yehuda", "Nissim Chaim Moshe Mizrachi",
        "Raphael ben Zechariah Mendel", "Yeshaya M'Yanov", "Yissachar Eilenburg", "Yitzchak Adarbi",
        "Yitzchak bar Yekutiel Zalman")},
}
# Works that a check of the rules does not see.
LEFT_OUT = {
    "Kol HaTor": "first printed in 1947, and doubtful whether by Rivlin",
    "Likutei Moharan": "only parts have a licence that we take",
    "Moreh Nevukhei HaZeman": "in ben-yehuda-classics",
    "Ein Yaakov (Glick Edition)": "in sefaria-pointed after another edition",
    "Brit Moshe": "the years of its author are not known",
    "Birkat Hamazon": "additions only",
    "Midbar Shur": "printed long after its author died, in an edition that is not named",
    "Letter of Aristeas": "names no translator",
    "The Testaments of the Twelve Patriarchs": "names no translator",
}
# Titles that say what the file has.
TITLES = {"Mishnah Berurah": "Mishnah Berurah, chapters 187–697"}
FEWEST = 12_000  # Bytes: about a thousand words.

# The beginnings of the versions to take, with what they have of the work.
VILNA = {"Tur Orach": "Orach Chayim", "Tur Yoreh": "Yoreh De'ah", "Tur Even": "Even HaEzer", "Tur Choshen": "Choshen Mishpat"}
PARTS = {
    **{title: VILNA for title in ("Bach", "Beit Yosef", "Darkhei Moshe", "Drisha", "Prisha")},
    "Tur": {key.removeprefix("Tur "): part for key, part in VILNA.items()},
    "Arukh HaShulchan": {
        "Arukh HaShulchan, Orach": "Orach Chayim", "Arukh HaShulchan, Yoreh": "Yoreh De'ah, part 1",
        "Aruch HaShulchan, Vilna": "Yoreh De'ah, part 2, and Even HaEzer",
        "Aruch HaShulchan, Choshen": "Choshen Mishpat"},
    "Ben Ish Hai": {"Ben Ish Chai, Jerusalem": "Sermons", "Ben Ish Hai -- Wikisource": "Laws"},
    "Chiddushei HaRim on Torah": {"Chidushei HaRim": "", "Sefer HaZchut": "Sefer HaZekhut"},
    "Commentary on Sefer Hamitzvot of Rasag": {
        "Sefer Hamitzvot L'Rasag, Warsaw, 1914 -- vol. 1": "volume 1",
        "Sefer Hamitzvot L'Rasag, Warsaw, 1914 -- vol. 2": "volume 2",
        "Sefer Hamitzvot L'Rasag, Warsaw, 1914 -- vol. 3": "volume 3"},
    "Hafla'ah ShebaArakhin on Sefer HeArukh": {"Sefer HeArukh": "Alef to Kaf", "Wien": "Lamed to Tav"},
    "Machatzit HaShekel on Orach Chayim": {
        "Maginei Eretz Shulchan Aruch Orach Chaim, Lemberg, 1893, Vol 1": "volume 1",
        "Maginei Eretz Shulchan Aruch Orach Chaim, Lemberg, 1893, Vol 2": "volume 2"},
    "Megillat Esther on Sefer HaMitzvot": {"Sefer HaMitzvot, Warsaw 1883 new": ""},
    "Peri HaAretz": {"Pri Haaretz, Kopyst": ""},
    "Shenei Luchot HaBerit": {
        f"Shenei Luchot HaBrit, based on Amsterdam, 1698 ed. Part {n}$": f"part {n}" for n in ("I", "II", "III")},
    "Shevet Musar": {"Shevet Musar, Wilhermsdorf": "Wilhermsdorf 1738", "Shevet Musar, Fiyorda": "Fürth 1761"},
    "Teshuvot Maharam": {
        "Sefer She'elot": "Cremona edition", "Teshuvot Maharam bar Barukh, Lemberg": "Lemberg edition",
        "Shaarei Teshuvot": "Berlin edition", "Teshuvot Maharam bar Barukh, Budapest": "Prague edition"},
    "Urim VeTumim, Tumim": {"Urim veTumim, Warsaw 1881, Vol 1": "volume 1", "Urim veTumim, Warsaw 1881, Vol 2": "volume 2"},
}

RABBAH = "Bereshit Shemot Vayikra Bamidbar Devarim Shir-HaShirim Ruth Eichah Kohelet Esther".split()
TRACTATES = (
    "Berakhot|Peah|Demai|Kilayim|Sheviit|Terumot|Maasrot|Maaser Sheni|Challah|Orlah|Bikkurim|Shabbat|Eruvin|Pesachim|"
    "Shekalim|Yoma|Sukkah|Beitzah|Rosh Hashanah|Taanit|Megillah|Moed Katan|Chagigah|Yevamot|Ketubot|Nedarim|Nazir|"
    "Sotah|Gittin|Kiddushin|Bava Kamma|Bava Metzia|Bava Batra|Sanhedrin|Makkot|Shevuot|Eduyot|Avodah Zarah|Avot|"
    "Horayot|Zevachim|Menachot|Chullin|Bekhorot|Arakhin|Temurah|Keritot|Meilah|Tamid|Middot|Kinnim|Kelim|Oholot|"
    "Negaim|Parah|Tahorot|Mikvaot|Niddah|Makhshirin|Zavim|Tevul Yom|Yadayim|Oktzin").split("|")
# Works with a file for each part: id, collection, author, title, which of Sefaria's titles they have with the part in
# brackets, and the order of the parts.
GROUPS = [
    *((f"{work}-on-midrash-rabbah", THOUGHT, author, f"{title} on Midrash Rabbah", f"{name} on (.*) Rabbah", RABBAH)
      for work, author, title, name in (
        ("matnot-kehunah", "Issachar Berman ben Naphtali Ha-Kohen", "Matnot Kehunah", "Matnot Kehunah"),
        ("yefeh-toar", "Shmuel Yaffe Ashkenazi", "Yefeh To'ar", "Yefeh To'ar"),
        ("yefeh-anaf", "Shmuel Yaffe Ashkenazi", "Yefeh Anaf", "Yefeh Anaf"),
        ("yedei-moshe", "Yaakov Moshe Ashkenazi", "Yedei Moshe", "Yedei Moshe"),
        ("mishnat-derabbi-eliezer", "Eliezer bar Yehudah of Pintshov", "Mishnat DeRabbi Eliezer", "Mishnat DeRabbi Eliezer"),
        ("maharzu", "Zev Wolf Einhorn", "Maharzu", "Perush Maharzu"),
        ("etz-yosef", "Chanokh Zundel ben Yosef", "Etz Yosef", "Etz Yosef"))),
    *((work, MISHNAH, author, f"{title} on the Mishnah", rf"{name}(?: on)? (?:Mishnah |Pirkei )?(.*)",
       ["Introduction", *TRACTATES, "Introduction to Seder Kodashim", "Introduction to Seder Tahorot"])
      for work, author, title, name in (
        ("rambam", "Moses Maimonides", "Rambam", "Rambam"),
        ("rash", "Samson of Sens (Rash)", "Rash MiShantz", "Rash MiShantz"),
        ("bartenura", "Obadiah of Bertinoro", "Bartenura", "Bartenura"),
        ("melekhet-shelomoh", "Shelomoh Adeni", "Melekhet Shelomoh", "Melekhet Shelomoh"),
        ("tosafot-yom-tov", "Yom Tov Lipmann Heller", "Tosafot Yom Tov", "Tos[ae]fot Yom Tov"),
        ("ikar-tosafot-yom-tov", "Yom Tov Lipmann Heller", "Ikar Tosafot Yom Tov", "Ikar Tosafot Yom Tov"),
        ("hon-ashir", "Immanuel Hai Ricchi", "Hon Ashir", "Hon Ashir"),
        ("akiva-eiger", "Akiva Eiger", "Tosafot Rabbi Akiva Eiger", "Tosafot Rabbi Akiva Eiger"),
        ("yachin", "Israel Lipschitz", "Yachin", "Yachin"),
        ("boaz", "Israel Lipschitz", "Boaz", "Boaz"),
        ("rashash", "Samuel Strashun (Rashash)", "Rashash", "Rashash"),
        ("eliyahu-rabbah", "Vilna Gaon", "Eliyahu Rabbah", "Eliyahu Rabbah"),
        ("haggahot-yaavetz", "Yaakov Emden", "Haggahot Ya'avetz", "Haggahot Ya'avetz"),
        ("raavad", "Abraham ben David of Posquières (Raavad)", "Ra'avad", "Ra'avad"),
        ("yesh-seder", "Isaiah Berlin", "Yesh Seder LaMishnah", "Yesh Seder LaMishnah"))),
    ("rif", LAW, "Isaac Alfasi (Rif)", "Halakhot of the Rif", r"Rif (.*)", TRACTATES),
    *((f"{work}-on-the-rif", LAW, author, f"{title} on the Rif", name, ["Introduction", *TRACTATES])
      for work, author, title, name in (
        ("ran", "Nissim of Gerona (Ran)", "Ran", r"Ran on (.*)"),
        ("nimukei-yosef", "Joseph Haviva", "Nimukei Yosef", r"Nimukei Yosef on (.*)"),
        ("baal-hamaor", "Zerachiah HaLevi of Gerona", "Ba'al HaMaor", r"(?:HaMaor Ha(?:Katan|Gadol) on|Introdution to) (.*)"),
        ("milchemet-hashem", "Nachmanides (Ramban)", "Milchemet Hashem", r"(?:Introdution to )?Milchemet Hashem(?: on)? ?(.*)"),
        ("sefer-hazekhut", "Nachmanides (Ramban)", "Sefer HaZekhut", r"Sefer HaZekhut on (.*)"),
        ("hasagot-haraavad", "Abraham ben David of Posquières (Raavad)", "Hasagot HaRa'avad", r"Hasagot HaRa'avad (?:on )?(.*)"),
        ("katuv-sham", "Abraham ben David of Posquières (Raavad)", "Katuv Sham", r"Katuv Sham on (.*)"),
        ("rabbeinu-yonah", "Yonah of Gerona", "Rabbeinu Yonah", r"Rabbeinu Yonah on (Berakhot)"),
        ("rabbeinu-yehonatan", "Jonathan of Lunel", "Rabbeinu Yehonatan", r"Rabbeinu Yehonatan of Lunel on (.*)"),
        ("shiltei-hagiborim", "Joshua Boaz", "Shiltei HaGiborim", r"Shiltei HaGiborim on (.*)"),
        ("hagahot-habach", "Yoel ben Shmuel Sirkes", "Hagahot HaBach", r"Hagahot HaBach on (?:Rif )?(.*)"),
        ("hagahot-chavot-yair", "Yair Chaim Bacharach", "Hagahot Chavot Yair", r"Hagahot Chavot Yair on (.*)"),
        ("chiddushei-anshei-shem", "Anonymous (Anshei Shem)", "Chiddushei Anshei Shem", r"Chiddushei Anshei Shem on (.*)"))),
    ("rosh", LAW, "Asher ben Jehiel (Rosh)", "Halakhot of the Rosh", r"Rosh on (.*)", TRACTATES),
    *((f"{work}-on-the-rosh", LAW, author, f"{title} on the Rosh", rf"{title} on (.*)", TRACTATES)
      for work, author, title in (
        ("korban-netanel", "Nathaniel Weil", "Korban Netanel"),
        ("maadaney-yom-tov", "Yom Tov Lipmann Heller", "Maadaney Yom Tov"),
        ("divrey-chamudot", "Yom Tov Lipmann Heller", "Divrey Chamudot"),
        ("pilpula-charifta", "Yom Tov Lipmann Heller", "Pilpula Charifta"),
        ("tiferet-shmuel", "Aaron Samuel Kaidanover", "Tiferet Shmuel"))),
]
# On the Jerusalem Talmud, with a text for each tractate: id, author, title and name at Sefaria.
ON_JERUSALEM = {
    "Penei Moshe": ("penei-moshe", "Moses Margolies", "Penei Moshe"),
    "Mareh HaPanim": ("mareh-hapanim", "Moses Margolies", "Mareh HaPanim"),
    "Korban HaEdah": ("korban-haedah", "David Fraenkel", "Korban HaEdah"),
    "Sheyarei Korban": ("sheyarei-korban", "David Fraenkel", "Sheyarei Korban"),
    "Chiddushei Ridbaz": ("ridbaz", "Jacob David Willowski (Ridbaz)", "Ridbaz"),
    "Tosafot HaRid": ("tosafot-harid", "Jacob David Willowski (Ridbaz)", "Tosafot HaRid"),
    "Beur HaGra": ("gra", "Vilna Gaon", "Vilna Gaon"),
    "Kikar LaAden": ("kikar-laaden", "Hayyim Joseph David Azulai (Chida)", "Kikar LaAden"),
    "Chidushei Chatam Sofer": ("chatam-sofer", "Moses Sofer (Chatam Sofer)", "Chatam Sofer"),
    "Chidushei Rabbi Eliyahu of Greiditz": ("eliyahu-of-greiditz", "Elijah Guttmacher", "Eliyahu of Greiditz"),
    "Haggahot Rabbi Menachem di Lonzano": ("lonzano", "Menahem di Lonzano", "Menachem di Lonzano"),
    "Haggahot RaDO": ("rado", "David Oppenheim", "Haggahot RaDO"),
    "Haggahot YaFeM": ("yafem", "Mordechai Yafeh Margaliyot", "Haggahot YaFeM"),
}
# Commentaries on the Shulchan Arukh whose numbers stand as marks in its Lemberg edition, with their names in these. The
# import takes the places from there.
MARKED = {
    "Orach Chayim": ["Ateret Zekenim", "Be'er HaGolah", "Chok Yaakov", "Eshel Avraham", "Magen Avraham", "Mishnah Berurah",
                     "Sha'arei Teshuvah", "Turei Zahav"],
    "Yoreh De'ah": ["Be'er HaGolah", "Beur HaGra", "Chiddushei Hilkhot Niddah", "Kereti", "Peleti", "Pitchei Teshuva",
                    "Siftei Kohen", "Torat HaShlamim", "Turei Zahav"],
    "Even HaEzer": ["Be'er HaGolah", "Beit Shmuel", "Beur HaGra", "Chelkat Mechokek", "Pitchei Teshuva", "Turei Zahav"],
    "Choshen Mishpat": ["Be'er HaGolah", "Beur HaGra", "Ketzot HaChoshen", "Me'irat Einayim", "Netivot HaMishpat, Beurim",
                        "Netivot HaMishpat, Hidushim", "Pitchei Teshuva", "Siftei Kohen", "Urim VeTumim, Tumim",
                        "Urim VeTumim, Urim"],
}
# Glosses that say at their beginning what they explain, and the commentary that most of them are on. The import finds the
# section by that (packages/folio_import/lib/src/glosses.dart). Left out are those of which it finds too few: Beit Meir,
# Dagul MeRevava, Eliyah Rabbah, Ezer MiKodesh; and Tiferet Yisrael, whose numbers are not those of the sections.
GLOSSES = {
    "Orach Chayim": {"Chatam Sofer": "", "Chokhmat Shlomo": "", "Levushei Serad": "Magen Avraham", "Netiv Chayim": "",
                     "Rabbi Akiva Eiger": "", "Yad Ephraim": "Magen Avraham"},
    "Yoreh De'ah": {"Mateh Yehonatan": "", "Nekudot HaKesef": "Turei Zahav", "Rabbi Akiva Eiger": "", "Yad Avraham": "",
                    "Yad Ephraim": ""},
    "Even HaEzer": {"Chokhmat Shlomo": "", "Rabbi Akiva Eiger": ""},
    "Choshen Mishpat": {"Chatam Sofer": "", "Chokhmat Shlomo": "", "Haggahot Imrei Barukh": "", "Kessef HaKodashim": "",
                        "Rabbi Akiva Eiger": ""},
}
ONE_TRACTATE = [
    ("rashi-on-avot", "Rashi", "Rashi on Avot", "Rashi on Avot"),
    ("shemaiah-on-middot", "Shemaiah of Troyes", "Rabbi Shemaiah on Middot", "R' Shemaiah on Mishnah Middot"),
    ("magen-avot", "Shimon ben Tzemach Duran", "Magen Avot", "Magen Avot on Avot"),
    ("midrash-shmuel-on-avot", "Samuel de Uceda", "Midrash Shmuel on Avot", "Midrash Shmuel on Avot"),
    ("pirkei-moshe", "Moses Almosnino", "Pirkei Moshe on Avot", "Pirkei Moshe on Avot"),
    ("yonah-on-avot", "Yonah of Gerona", "Rabbeinu Yonah on Avot", "Rabbeinu Yonah on Pirkei Avot"),
    ("gra-on-avot", "Vilna Gaon", "Vilna Gaon on Avot", "Gra on Pirkei Avot"),
    ("lechem-shamayim-on-avot", "Yaakov Emden", "Lechem Shamayim on Avot", "Lechem Shamayim on Pirkei Avot"),
]


def api(path: str) -> dict:
    for attempt in range(4):
        try:
            with urllib.request.urlopen(API + urllib.parse.quote(path), timeout=60) as r:
                return json.load(r)
        except OSError:
            time.sleep(2 ** attempt)
    raise SystemExit(f"No answer for {path}")


def every(function, items) -> dict:
    items = sorted(set(items))
    with concurrent.futures.ThreadPoolExecutor(max_workers=8) as pool:
        return dict(zip(items, pool.map(function, items)))


def year(text: object) -> int | None:
    found = re.search(r"\d{3,4}", str(text or ""))
    return int(found[0]) if found else None


def slug(title: str) -> str:
    return re.sub(r"[^a-z0-9]+", "-", re.sub("['’()]", "", title.lower())).strip("-")


def offered() -> tuple[set[str], str]:
    """The titles of the works in Hebrew that CrispFolio has already, and their places."""
    titles, places = set(), []
    for name in os.listdir(WORKS):
        if name.startswith(("hebrew_", "mishnah_commentaries", "yerushalmi_")):
            continue
        with open(os.path.join(WORKS, name), encoding="utf-8") as f:
            for line in f:
                row = line.split("\t")
                if len(row) > 6 and row[1] in ("he", "arc"):
                    titles.add(row[4])
                    places.append(urllib.parse.unquote(row[6]))
    return titles, "\n".join(places)


def main() -> None:
    with urllib.request.urlopen(INDEX, timeout=120) as r:
        index = json.load(r)["books"]
    titles, places = offered()

    def wanted(b: dict) -> bool:
        shelf, below = b["categories"][0], b["categories"][1:4]
        return b["language"] == "Hebrew" and b["versionTitle"] != "merged" and not re.search(UNCERTAIN, b["versionTitle"]) and (
            shelf in SHELVES and below[:1] != ["Mishneh Torah"]
            or shelf == "Mishnah" and below[0] in ("Rishonim on Mishnah", "Acharonim on Mishnah")
            or below[:2] == ["Yerushalmi", "Commentary"]
            or below[0] == "Bavli" and below[2:] in (["Rif"], ["Rosh"]))

    found = [b for b in index if wanted(b)]
    with concurrent.futures.ThreadPoolExecutor(max_workers=24) as pool:
        starts = list(pool.map(lambda b: start(b["json_url"]), found))
    versions = collections.defaultdict(list)
    for b, (text, size) in zip(found, starts):
        licence, source, name = value(text, "license"), value(text, "versionSource"), b["versionTitle"].strip()
        years = [int(y) for y in re.findall(r"(?<!\d)(?:1[4-9]|20)\d\d(?!\d)", name)]
        if licence in LICENCES and size > 400 and not re.search(UNCERTAIN, source) and max(years, default=0) <= 1930:
            versions[b["title"]].append({
                "path": b["json_url"].removeprefix(FILES), "version": name, "source": source, "licence": licence,
                "bytes": size, "dated": bool(years) or bool(re.search(UNDATED, name)), "shelf": b["categories"][0]})

    out = []

    def add(collection: str, work: str, author: str, title: str, files: dict) -> None:
        licence = max((f["licence"] for f in files.values()), key=LICENCES.index)
        out.append({"collection": collection, "id": work, "author": author, "title": title, "licence": NAMES[licence],
                    "files": {code: {k: v for k, v in f.items() if k not in ("dated", "shelf")} for code, f in files.items()}})

    def marks(title: str, of: str = "") -> dict:
        """The part of the Shulchan Arukh or the Tur that has the marks of this commentary, after its name there."""
        # In Choshen Mishpat, the comments have the numbers of the sections themselves, but those of Darkhei Moshe.
        if title in ("Bach", "Beit Yosef", "Darkhei Moshe", "Drisha", "Prisha") and of != "Choshen Mishpat":
            [begin] = [begin for begin, part in PARTS["Tur"].items() if part == of]
            [file] = [f for f in versions["Tur"] if (f["version"] + "$").startswith(begin)]
            return {title: file}
        for part, names in MARKED.items():
            if (name := title.removesuffix(f" on Shulchan Arukh, {part}")) in names and (name != title or " on " not in title):
                if name == title and sum(title in names for names in MARKED.values()) > 1:
                    continue
                [file] = [f for f in versions[f"Shulchan Arukh, {part}"] if "Lemberg" in f["version"]]
                return {name.replace("Pitchei", "Pithei"): file}
        for part, names in GLOSSES.items():
            if (name := title.replace("Yoreh Deah", "Yoreh De'ah").removesuffix(f" on Shulchan Arukh, {part}")) in names:
                [file] = [f for f in versions[f"Shulchan Arukh, {part}"] if "Lemberg" in f["version"]]
                return {f"Glosses on {names[name]}".removesuffix(" on "): file}
        return {}

    grouped = set()
    for work, collection, author, title, pattern, order in GROUPS:
        files = {}
        for name in versions:
            shelf = versions[name][0]["shelf"]
            if (shelf in ("Mishnah", "Talmud")) != (order != RABBAH) or not (m := re.fullmatch(pattern, name)):
                continue
            code = m[1].replace("Ta'anit", "Taanit").replace("Bereishit", "Bereshit").replace(" ", "-")
            code = re.sub(r"^(?:HaMaor|Introduction-to-the-Mishnah)?$", "Introduction", re.sub(r".*\((.*)\)$", r"\1", code))
            if code not in (codes := [c.replace(" ", "-") for c in order]):
                print(f"  {title}: no place for {name}")
                continue
            best = max(versions[name], key=lambda f: f["bytes"])
            if code in files:
                raise SystemExit(f"{title}: two files for {code}")
            files[code] = best
            grouped.add(name)
        if files:
            add(collection, work, author, title, {c: files[c] for c in codes if c in files})
        else:
            print(f"  {title}: no version that we take")
    for work, author, title, name in ONE_TRACTATE:
        if name not in versions:
            print(f"  {title}: no version that we take")
            continue
        add(MISHNAH, work, author, title, {"Middot" if "Middot" in name else "Avot": max(versions[name], key=lambda f: f["bytes"])})

    for name in versions:
        if (m := re.fullmatch(r"(.*) on Jerusalem Talmud (.*)", name)) and m[1] in ON_JERUSALEM:
            work, author, title = ON_JERUSALEM[m[1]]
            add(JERUSALEM, f"{work}.{slug(m[2])}", author, f"{title} on Jerusalem Talmud, {m[2]}",
                {"": max(versions[name], key=lambda f: f["bytes"])})

    single = [t for t in versions if versions[t][0]["shelf"] in SHELVES and t not in grouped | titles | set(LEFT_OUT)
              and f"/{t}/Hebrew/" not in places and max(f["bytes"] for f in versions[t]) >= FEWEST]
    catalogue = every(lambda t: api("raw/index/" + t.replace(" ", "_")), single)
    people = every(lambda a: api("topics/" + a), [a for c in catalogue.values() for a in c.get("authors") or []])
    refused = collections.Counter()
    for title in sorted(single):
        authors = []
        for a in catalogue[title].get("authors") or []:
            person = people[a]
            name = " ".join(person["primaryTitle"]["en"].split())
            life = {k: year((v or {}).get("value")) for k, v in (person.get("properties") or {}).items()
                    if k in ("birthYear", "deathYear")}
            died = life.get("deathYear") or (life["birthYear"] + 90 if life.get("birthYear") else None)
            authors.append((SAME.get(name, name), died) if died else AUTHORS.get(name) or (name, None))
        if not authors and title in AUTHORS:
            authors = [AUTHORS[title]]
        if not authors or any(died is None for _, died in authors):
            print(f"  author not known: {title} {authors}")
            refused["author not known"] += 1
            continue
        died = max(d for _, d in authors)
        out_by = max(catalogue[title].get("compDate") or [9999])
        fit = [f for f in versions[title] if died <= 1925 or died <= 1955 and (f["dated"] or out_by <= 1910)]
        if not fit:
            refused["author died too late"] += 1
            print(f"  {title}: {authors}")
            continue
        author, shelf = "; ".join(n for n, _ in authors), SHELVES[fit[0]["shelf"]]
        if title not in PARTS:
            add(shelf, slug(title), author, TITLES.get(title, title), {"": max(fit, key=lambda f: f["bytes"])} | marks(title))
            continue
        for begin, part in PARTS[title].items():
            [file] = [f for f in fit if (f["version"] + "$").startswith(begin)]
            whole = f"{title}, {part}" if part else title
            add(shelf, slug(whole), author, whole, {"": file} | marks(title, part))
    ids = collections.Counter((w["collection"], w["id"]) for w in out)
    if twice := [i for i, n in ids.items() if n > 1]:
        raise SystemExit(f"Two works with one id: {twice}")
    out.sort(key=lambda w: ([LAW, RESPONSA, THOUGHT, MYSTICISM, MISHNAH, JERUSALEM].index(w["collection"]), w["title"]))
    for collection in dict.fromkeys(w["collection"] for w in out):
        of = [w for w in out if w["collection"] == collection]
        print(f"{collection}: {len(of)} works, {sum(f['bytes'] for w in of for f in w['files'].values()) / 1e6:.0f} MB")
    print(dict(refused))
    for snapshot, some in ((SNAPSHOT, [w for w in out if w["collection"] != JERUSALEM]),
                           (ON_JERUSALEM_SNAPSHOT, [w for w in out if w["collection"] == JERUSALEM])):
        with open(snapshot, "w", encoding="utf-8") as f:
            # A work on each line keeps the file short.
            works = ",\n".join(json.dumps(w, ensure_ascii=False, separators=(",", ":")) for w in some)
            f.write(f'{{"index": "{INDEX}",\n"files": "{FILES}",\n"works": [\n{works}\n]}}\n')


if __name__ == "__main__":
    main()
