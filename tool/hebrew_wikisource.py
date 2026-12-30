#!/usr/bin/env python3
"""Find Hebrew books that Sefaria lacks in Wikimedia's dump of Hebrew Wikisource.

    python3 tool/hebrew_wikisource.py FOLDER

Writes tool/hebrew_wikisource.json. FOLDER keeps the dump, as for tool/mishneh_torah_gaps.py. The app gets the pages by their numbers
in the dump from the interface of Hugging Face, and checks them by a digest.

PARTS has the pages of a book in the order for reading: `Name=page`, or `Name=path/*` for all the pages below with a number for their
name, which then have the places `Name.1`, `Name.2`… Left out are pages with nothing but a table of contents, an index of the
printed pages, or the text of others once more.
"""
from __future__ import annotations

import hashlib
import json
import os
import re
import sys

import pyarrow.parquet as pq

from mishneh_torah_gaps import DUMP, HERE, VALUES, fetch

WEEKS = {
    "Bereshit": "בראשית", "Noach": "נח", "Lech Lecha": "לך לך", "Vayera": "וירא", "Chayei Sarah": "חיי שרה", "Toldot": "תולדות",
    "Vayetzei": "ויצא", "Vayishlach": "וישלח", "Vayeshev": "וישב", "Miketz": "מקץ", "Vayigash": "ויגש", "Vayechi": "ויחי",
    "Shemot": "שמות", "Vaera": "וארא", "Bo": "בא", "Beshalach": "בשלח", "Yitro": "יתרו", "Mishpatim": "משפטים",
    "Terumah": "תרומה", "Tetzaveh": "תצוה", "Ki Tisa": "כי תשא", "Vayakhel": "ויקהל", "Pekudei": "פקודי", "Vayikra": "ויקרא",
    "Tzav": "צו", "Shmini": "שמיני", "Tazria": "תזריע", "Metzora": "מצורע", "Achrei Mot": "אחרי", "Kedoshim": "קדושים",
    "Emor": "אמור", "Behar": "בהר", "Bechukotai": "בחוקתי", "Bamidbar": "במדבר", "Nasso": "נשא", "Behaalotecha": "בהעלותך",
    "Shelach": "שלח", "Korach": "קרח", "Chukat": "חקת", "Balak": "בלק", "Pinchas": "פנחס", "Matot": "מטות", "Masei": "מסעי",
    "Devarim": "דברים", "Vaetchanan": "ואתחנן", "Eikev": "עקב", "Re'eh": "ראה", "Shoftim": "שופטים", "Ki Teitzei": "כי תצא",
    "Ki Tavo": "כי תבא", "Nitzavim": "נצבים", "Vayeilech": "וילך", "Ha'azinu": "האזינו", "V'Zot HaBerachah": "וזאת הברכה",
}
BOOKS = {"בראשית": ("Bereshit", "Vayechi"), "שמות": ("Shemot", "Pekudei"), "ויקרא": ("Vayikra", "Bechukotai"),
         "במדבר": ("Bamidbar", "Masei"), "דברים": ("Devarim", "V'Zot HaBerachah")}
BIBLE = ("Genesis=בראשית|Exodus=שמות|Leviticus=ויקרא|Numbers=במדבר|Deuteronomy=דברים|Joshua=יהושע|Judges=שופטים|I Samuel=שמואל א|"
         "II Samuel=שמואל ב|I Kings=מלכים א|II Kings=מלכים ב|Jeremiah=ירמיהו|Ezekiel=יחזקאל|Isaiah=ישעיהו|Hosea=הושע|Joel=יואל|"
         "Amos=עמוס|Obadiah=עובדיה|Jonah=יונה|Micah=מיכה|Nahum=נחום|Habakkuk=חבקוק|Zephaniah=צפניה|Haggai=חגי|Zechariah=זכריה|"
         "Malachi=מלאכי|Ruth=רות|Psalms=תהלים|Job=איוב|Proverbs=משלי|Ecclesiastes=קהלת|Song of Songs=שיר השירים|Lamentations=איכה|"
         "Esther=אסתר|Daniel=דניאל|Ezra=עזרא|Nehemiah=נחמיה|I Chronicles=דברי הימים א|II Chronicles=דברי הימים ב")


def meshekh() -> str:
    names, out = list(WEEKS), []
    for book, (first, last) in BOOKS.items():
        out += [f"{n}=ספר {book}/פרשת {WEEKS[n]}" for n in names[names.index(first):names.index(last) + 1]]
    return "|".join([*out, "Haftarot=הפטרות", "Ruth=מגילת רות", "Lamentations=מגילת איכה", "Esther=מגילת אסתר",
                     "First Kedushah=דרוש קדושה ראשונה"])


def kedushat() -> str:
    other = {"Achrei Mot": "אחרי מות", "Ki Tavo": "כי תבוא", "Chukat": "חוקת"}
    after = {"Miketz": "For Hanukkah=דרושים לחנוכה", "Tetzaveh": "For Purim=דרוש לפורים",
             "Ki Tisa": "Sabbath of Shekalim=שבת שקלים|Sabbath of Parah=שבת פרה",
             "Shmini": "For Passover=דרוש לפסח|Song of Songs=שיר השירים",
             "Nasso": "Counting of the Omer=ספירת העומר|For Shavuot=דרוש לשבועות", "Devarim": "Lamentations=איכה",
             "Vaetchanan": "Sabbath of Comfort=שבת נחמו", "Nitzavim": "For Rosh Hashanah=ראש השנה"}
    return "|".join(["Approbations=הסכמות", *(f"{n}={other.get(n, h)}" + (f"|{after[n]}" if n in after else "") for n, h in WEEKS.items()),
                     "Gleanings=ליקוטים", "Principles of Miracles=כללות הניסים", "On Aggadot=פירושי אגדות",
                     "Kedushot for Purim=קדושות לפורים", "Kedushot for Hanukkah=קדושות לחנוכה", "Words of the Author's Son=דברי בני המחבר"])


def tochachat() -> str:
    other = {"Achrei Mot": "אחרי מות", "Bechukotai": "בחקתי", "Shelach": "שלח לך", "Pinchas": "פינחס", "Chukat": "חוקת",
             "Ki Tavo": "כי תבוא"}
    before = {"Shemot": "Opening to Exodus=פתיחה לכרך שמות", "Vayikra": "Opening to Leviticus=פתיחה לכרך ג'|"}
    lacking = {"Shemot", "Vaera", "Bo", "Beshalach", "Yitro"}
    parts = (before.get(n, "") + ("" if n in lacking else f"{n}=פרשת {other.get(n, h)}") for n, h in WEEKS.items())
    return "|".join([*filter(None, parts),
                     "For Passover=לחג הפסח|For Shavuot=לחג השבועות|For Sukkot=לחג הסוכות|For a Circumcision=למילה|"
                     "For the Birth of a Daughter=לזבד הבת|Midbar Kedemot=מדבר קדמות"])


def chana() -> str:
    other = {"Behaalotecha": "בהעלתך", "Chukat": "חוקת", "Behar": "בהר בחקתי"}
    lacking = {"Miketz", "Pekudei", "Metzora", "Achrei Mot", "Kedoshim", "Bechukotai", "Vayeilech"}
    names = {"Behar": "Behar and Bechukotai"}
    return "|".join([*(f"{names.get(n, n)}={other.get(n, h)}" for n, h in WEEKS.items() if n not in lacking),
                     'For Lag BaOmer=ל"ג בעומר|For Hanukkah=חנוכה|The Exodus=יציאת מצרים|Matzah and the Cups=מאמר מצה וכוסות|'
                     "Humility and Joy=השפלות והשמחה/*"])


GATES = "ראשון|שני|שלישי|רביעי|חמישי|ששי|שביעי".split("|")
WORDS = ("ראשון|שני|שלישי|רביעי|חמישי|שישי|שביעי|שמיני|התשיעי|עשירי|אחד עשר|שנים עשר|שלשה עשר|ארבעה עשר|חמשה עשר|ששה עשר|"
         "שבעה עשר|שמונה עשר|תשעה עשר|עשרים|עשרים ואחד|עשרים ושנים|עשרים ושלשה|עשרים וארבעה|עשרים וחמשה|עשרים וששה|"
         "עשרים ושבעה|עשרים ושמונה|עשרים ותשעה|שלשים").split("|")
# id: page at Wikisource, author, title, kind, the edition or a remark, parts.
WORKS = {
    "yalkut-shimoni": ("ילקוט שמעוני", "", "Yalkut Shimoni", "midrash", "",
                       "|".join(f"{n}={h}/*" for n, h in (p.split("=") for p in BIBLE.split("|")))),
    "menorat-hamaor": ("מנורת המאור (אבוהב)", "Isaac Aboab", "Menorat HaMaor", "thought", "pointed", "*"),
    "maharal-gevurot-hashem": ("גבורות ה'", "Judah Loew of Prague", "Gevurot Hashem", "thought", "",
                               "Introduction 1=הקדמה ראשונה|Introduction 2=הקדמה שניה|Introduction 3=הקדמה שלישית|=*|"
                               "Laws of Passover=הלכות פסח בקצרה|Laws of Wine=הלכות יין נסך"),
    "maharal-derekh-chaim": ('דרך חיים (מהר"ל)', "Judah Loew of Prague", "Derekh Chaim on Avot", "thought", "",
                             "Author's Introduction=הקדמת המחבר|Introduction to the Mishnah=הקדמת המשנה|"
                             + "|".join(f"{i}=פרק {h} משנה *" for i, h in enumerate("אבגדהו", 1))),
    "maharal-beer-hagolah": ('באר הגולה (מהר"ל)', "Judah Loew of Prague", "Be'er HaGolah", "thought", "",
                             "Introduction=הקדמת המחבר|" + "|".join(
                                 f"Well {i}=הבאר ה{h}" for i, h in enumerate("ראשון שני שלישי רביעי חמישי שישי שביעי".split(), 1))),
    "maharal-or-chadash": ("אור חדש", "Judah Loew of Prague", "Or Chadash on Esther", "thought", "",
                           "Introduction=הקדמה|Openings=פתיחות|" + "|".join(
                               f"{i}=פרק {h}/*" for i, h in enumerate("אבגדהוזחטי", 1))),
    "nefesh-hachayim": ("נפש החיים", "Chaim of Volozhin", "Nefesh HaChayim", "thought", "",
                        "Gate 1=שער א/*|Gate 2=שער ב/*|Gate 3=שער ג/*|Chapters before Gate 4=שער ג*/*|Gate 4=שער ד/*"),
    "sefer-hayashar": ("ספר הישר - מוסר", "", "Sefer HaYashar (ethics)", "thought", "", "Introduction=הקדמה|=*"),
    "tomer-devorah": ("תומר דבורה", "Moses Cordovero", "Tomer Devorah", "thought", "", "Introductions=הקדמות|=*"),
    "daat-tevunot": ("דעת תבונות שלם", "Moshe Chaim Luzzatto", "Da'at Tevunot", "thought", "", ""),
    "emunat-chakhamim": ("אמונת חכמים", "Aviad Sar-Shalom Basilea", "Emunat Chakhamim", "thought", "",
                         "Approbations=הסכמות|Introduction=הקדמה|" + "|".join(f"{i}=פרק {w}" for i, w in enumerate(WORDS, 1))
                         + "|On Gentile Wine=שאלה על סתם יינם"),
    "meshekh-chokhmah": ("משך חכמה", "Meir Simcha of Dvinsk", "Meshekh Chokhmah", "bible", "", meshekh()),
    "chanukat-hatorah": ("חנוכת התורה", "Abraham Joshua Heschel of Krakow", "Chanukat HaTorah", "bible", "Piotrków 1900",
                         "Genesis=בראשית|Exodus=שמות|Leviticus=ויקרא|Numbers=במדבר|Deuteronomy=דברים|Passover Haggadah=הגדה של פסח|"
                         'Psalms=תהילים|Prophets and Writings=נ"ך|On Sayings of the Sages=ליקוטים בדברי חז"ל'),
    "torat-habayit-haarokh": ("תורת הבית הארוך", "Solomon ben Aderet", "Torat HaBayit HaArokh", "law", "",
                              "Introduction=הקדמה|" + "|".join(f"House {i}=בית {h}/*" for i, h in enumerate(GATES, 1))
                              .replace("House 7=", "House 7 Introduction=בית שביעי/הקדמה|House 7=")),
    "avodat-hakodesh-rashba": ("עבודת הקדש", "Solomon ben Aderet", "Avodat HaKodesh (Rashba)", "law", "",
                               "House of Paths Introduction=בית נתיבות/הקדמה|House of Paths=בית נתיבות/*|House of Assembly=בית מועד/*"),
    # Chapters 1 to 8 have a page for each leaf of the Talmud, and the others one for the chapter. Two chapters can share a leaf.
    "shitah-mekubetzet-ketubot": ('שיטה מקובצת על הש"ס/כתובות', "Bezalel Ashkenazi", "Shita Mekubetzet on Ketubot", "talmud", "",
                                  "|".join([*(f"Chapter {i} Leaf=פרק {c}/דף *" for i, c in enumerate("אבגדהוזח", 1)),
                                            *(f"Chapter {i}=פרק {c}" for i, c in enumerate("ט י יא יב יג".split(), 9))])),
    "chananel-shabbat": ('רבינו חננאל על הש"ס/שבת', "Chananel ben Chushiel", "Rabbeinu Chananel on Shabbat", "talmud", "", "=פרק *"),
    "tosafot-yeshanim": ('תוספות ישנים על הש"ס', "", "Tosafot Yeshanim on Yoma, Yevamot and Keritot", "talmud", "",
                         "Yoma=יומא/פרק *|Yevamot=יבמות/פרק *|Keritot=כריתות/פרק *"),
    "abarbanel-torah": ("אברבנאל על התורה", "Isaac Abarbanel", "Abarbanel on the Torah", "bible", "",
                        "Genesis=בראשית *|Exodus=שמות *|Leviticus Introduction=ויקרא הקדמה|Leviticus=ויקרא *|"
                        "Numbers Introduction=במדבר הקדמה|Numbers=במדבר *|Deuteronomy Introduction=דברים הקדמה|Deuteronomy=דברים *"),
    "tochachat-chayim": ("תוכחת חיים", "Chaim Palagi", "Tochachat Chayim", "bible", "", tochachat()),
    "chana-ariel": ("חנה אריאל", "Yitzchak Eizik Epstein of Homel", "Chana Ariel", "mysticism", "", chana()),
    "drashot-haran": ('דרשות הר"ן', "Nissim of Gerona", "Derashot HaRan", "thought", "", "=*"),
    "moed-lekhol-chai": ("מועד לכל חי", "Chaim Palagi", "Moed LeKhol Chai", "law", "", "Opening=פתיחת הספר|=סימן *|Omission=השמטה"),
    "chafetz-chaim-sifra": ("חפץ חיים על ספרא", "Israel Meir Kagan", "Chafetz Chaim on Sifra", "midrash", "", ""),
    "asarah-maamarot": ("עשרה מאמרות", "Menahem Azariah da Fano", "Asarah Maamarot, Part 1", "mysticism", "", "|".join([
        *(f"Chikkur Din {i}=מאמר חקור דין {h} *" for i, h in enumerate("אבגדה", 1)),
        *(f"Em Kol Chai {i}=מאמר אם כל חי {h} *" for i, h in enumerate("אבג", 1)),
        "On the Middot=מאמר המידות *|Olam Katan=מאמר עולם קטן *|On the Times=מאמר העיתים *"])),
    "berit-menuchah": ("ברית מנוחה", "", "Berit Menuchah", "mysticism", "", "Introduction=הקדמה|" + "|".join(
        f"Way {i}=הדרך ה{h}" for i, h in enumerate("ראשונה שניה שלישית רביעית חמישית שישית שביעית שמינית תשיעית עשירית".split(), 1)
        if i != 9)),
    "yosher-divrei-emet": ("יושר דברי אמת", "Meshullam Feivush Heller", "Yosher Divrei Emet", "mysticism", "",
                           "Introduction=הקדמה|Part 1=קונטרס ראשון *|Part 2=קונטרס השני *"),
    "ner-mitzvah": ("נר מצוה", "Judah Loew of Prague", "Ner Mitzvah", "thought", "",
                    "The Four Kingdoms=ענייני ארבע מלכויות|The Miracle=נס חנוכה|Lighting the Candles=הדלקת נרות חנוכה"),
    "mechir-yayin": ("מחיר יין", "Moses Isserles", "Mechir Yayin on Esther", "bible", "", ""),
    "yesod-mora": ("יסוד מורא", "Abraham ibn Ezra", "Yesod Mora", "thought", "", "Introduction=הקדמה|Gate=*"),
    "tikkun-middot": ("תיקון מידות הנפש", "Solomon ibn Gabirol", "The Improvement of the Moral Qualities", "thought", "",
                      "Introduction=הקדמה|" + "|".join(f"Part {i}=חלק {h}" for i, h in enumerate(GATES[:5], 1))),
    "tzori-hayagon": ("צרי היגון", "Shem-Tov ibn Falaquera", "Tzori HaYagon", "thought", "Prague 1612", ""),
    "tzurat-haolam": ("צורת העולם", "Isaac ibn Latif", "Tzurat HaOlam", "thought", "", ""),
    "megillat-eivah": ("מגילת איבה", "Yom-Tov Lipmann Heller", "Megillat Eivah", "history", "",
                       "=תוכן|Addition by the Author's Son=הוספה מבן המחבר"),
    "chavot-yair": ("חות יאיר", "Yair Chaim Bacharach", "Chavot Yair", "law", "", "=*|Prayers and Poems=נספח תפילות ופיוטים"),
    "kaf-hachayim-palagi": ("כף החיים (פאלאג'י)", "Chaim Palagi", "Kaf HaChayim", "law", "", "Opening=פתיחת הספר|=*"),
    "chayim-beyad": ("חיים ביד", "Chaim Palagi", "Chayim BeYad", "law", "", "Opening=פתיחת הספר|=*"),
    "halikhot-olam": ("הליכות עולם (ישועה בן יוסף הלוי)", "Jeshua ben Joseph HaLevi", "Halikhot Olam", "law", "",
                      "|".join(f"Gate {i}=שער {h}" for i, h in enumerate("ראשון שני שלישי רביעי חמישי".split(), 1))),
    "avodat-hakodesh-gabbai": ("עבודת הקדש (גבאי)", "Meir ibn Gabbai", "Avodat HaKodesh (Gabbai)", "mysticism", "",
                               "Introduction=הקדמה|" + "|".join(f"Part {i}=חלק {h}/*" for i, h in enumerate("אבגד", 1))),
    "sefer-hapeliah": ("ספר הפליאה", "", "Sefer HaPeliah", "mysticism", "", "=*"),
    "sefer-hatemunah": ("ספר התמונה", "", "Sefer HaTemunah", "mysticism", "", ""),
    "shoshan-sodot": ("שושן סודות (שלם)", "Moses ben Jacob of Kiev", "Shoshan Sodot", "mysticism", "", ""),
    "kedushat-levi": ("קדושת לוי", "Levi Yitzchak of Berditchev", "Kedushat Levi", "mysticism", "", kedushat()),
    "tanya-likkutei-amarim": ("תניא מנוקד", "Shneur Zalman of Liadi", "Tanya, Parts 1 and 3", "mysticism", "pointed",
                              "Title Page=חלק א|Introduction=חלק א/הקדמה|Part 1=חלק א/*|Part 3=חלק ג/*"),
    "torah-or": ('תורה אור (חב"ד)', "Shneur Zalman of Liadi", "Torah Or", "mysticism", "", "*"),
    "noam-elimelech": ("נועם אלימלך", "Elimelech of Lizhensk", "Noam Elimelech", "mysticism", "", "*"),
    "likkutei-etzot": ("לקוטי עצות", "Nathan of Breslov", "Likkutei Etzot", "mysticism", "", "*"),
    "shut-radvaz": ('שו"ת רדב"ז', "David ibn Zimra (Radvaz)", "Responsa Radvaz (She'elot u-Teshuvot)", "law", "", "*"),
    "yefeh-toar-bereshit": ("יפה תואר על בראשית רבה", "Samuel Jaffe Ashkenazi", "Yefeh Toar on Bereshit Rabbah", "midrash", "", "*"),
    "zohar-chadash-pointed": ("זהר חדש (מנוקד)", "", "Zohar Chadash (vocalized)", "mysticism", "pointed",
                              "Genesis=בראשית|Exodus to Deuteronomy=שמות-דברים|Song of Songs=שיר השירים|Ruth=רות|Lamentations=איכה|Tikkunim=תיקונים"),
    "likkutei-halakhot": ("ליקוטי הלכות", "Nathan of Breslov", "Likkutei Halakhot", "mysticism", "", "*"),
}
# Pages of the book that are left out: contents, indexes, downloads, and texts that are there twice.
LEFT = {
    "yalkut-shimoni": "", "avodat-hakodesh-gabbai": "דף שער|חלק א|חלק ב|חלק ג|חלק ד|מפתח",
    "maharal-or-chadash": "פרק ב|פרק ו", "nefesh-hachayim": "להורדה", "tomer-devorah": "כל הספר במהדורה מנוקדת",
    "chayim-beyad": "מפתחות|להורדה", "kaf-hachayim-palagi": "מפתחות", "emunat-chakhamim": "להורדה",
    "torat-habayit-haarokh": "בית שביעי",
    # In the page of the chapter, too.
    "abarbanel-torah": "בראשית|שמות|במדבר|ויקרא|הגדה של פסח|דברים פרשת שופטים|"
                       + "|".join(f"דברים {p}" for p in "טז יח|טז יט|טז כ|טז כא|טז כב|יז א|יז יד|יז טו".split("|")),
    "tosafot-yeshanim": "שבת/פרק א", "moed-lekhol-chai": "באי מועד - מפתחות הסימנים|להורדה",
    "shitah-mekubetzet-ketubot": "פרק א|פרק ג|פרק ד|פרק ה",
    "noam-elimelech": "הקדמת ויקיטקסט",
    "shut-radvaz": "חלק ד|חלק ז/ה",
}

# Books without a path for their pages: `דרשות הר"ן א`, not `דרשות הר"ן/א`.
SERIES = {
    "אברבנאל על": "abarbanel-torah", "תוכחת חיים": "tochachat-chayim", 'דרשות הר"ן': "drashot-haran",
    "מועד לכל חי": "moed-lekhol-chai", "עשרה מאמרות": "asarah-maamarot", "ספר ברית מנוחה": "berit-menuchah",
    "יושר דברי אמת": "yosher-divrei-emet", "נר מצוה": "ner-mitzvah",
}

# Pointed poems, each on a page of its own, by the numbers of their pages in the dump. The import takes only the pointed lines, so
# that notes and links stay out. Those of the prayer books, the dirges and the penitential prayers are in the library already.
POEMS = {
    "ibn-gabirol": ("Solomon ibn Gabirol", "Poems", [1181, 1185, 1240, *range(1262, 1270), 75880]),
    "judah-halevi": ("Judah Halevi", "Poems", [32895, 82555, 32896, 32897, 2109, 1276, 97352, 99014, 104320, 104321]),
    "abraham-ibn-ezra": ("Abraham ibn Ezra", "Poems", [588, 1168, 1302, 47730, 104122, 47774, 99016, 104322]),
    "moses-ibn-ezra": ("Moses ibn Ezra", "Poems", [299, 1243, 100993]),
    "duran": ("Simeon ben Zemah Duran", "Poems", [*range(45646, 45654)]),
    "najara": ("Israel Najara", "Poems", [1219, 1235, 1239, 84109, 95288, 107111]),
    "shabazi": ("Shalom Shabazi", "Poems", [14730, 15402, 37099, 37102]),
    "various": ("", "Poems by Dunash, Samuel ha-Nagid, Isaac ibn Ghiyyat, Baruch of Mainz and Solomon Alkabetz",
                [1298, 1161, 100990, 1246, 1409]),
}


def number(name: str) -> int | None:
    name = re.sub("^(פרק|סימן|רמז|שער|פסוק) ", "", name).replace('"', "").replace("'", "")
    return sum(VALUES[c] for c in name) if name and len(name) < 6 and all(c in VALUES for c in name) else None


def menorat(pages: dict) -> list:
    """The seven lamps, each with its rules, in the order of their numbers."""
    lamps = "הראשון השני השלישי הרביעי החמישי השישי השביעי".split()
    rules = "הראשון השני השלישי הרביעי החמישי הששי השביעי השמיני התשיעי העשירי".split()
    out = [("Introduction", None, "הקדמה")] if "הקדמה" in pages else []
    for i, lamp in enumerate(lamps, 1):
        top = f"הנר {lamp}"
        out.append((f"Lamp {i}", None, top))
        below = [p for p in pages if p.startswith(top + "/")]
        def place(p):
            last = p.split("/")[1]
            rule = next((k for k, r in enumerate(rules, 1) if re.match(f"הכלל {r}(:|$)", last)), None)
            return rule or (0 if last.startswith("הקדמה") else 99), last
        for p in sorted(below, key=place):
            k, last = place(p)
            out.append((f"Lamp {i} " + (f"Rule {k}" if 0 < k < 99 else "Introduction" if k == 0 else "Conclusion"), None, p))
    return out + [("Conclusion", None, "חתימה")]


def sifra(pages: dict) -> list:
    """The parts of the Sifra, each with its sections and chapters in the order of the contents on the first page."""
    names = ("Vayikra Nedavah=ויקרא נדבה|Vayikra Chovah=ויקרא חובה|Tzav=צו|Shemini=שמיני|Tazria Yoledet=תזריע יולדת|"
             "Tazria Negaim=תזריע נגעים|Metzora=מצורע מצורע|Metzora Zavim=מצורע זבים|Acharei Mot=אחרי מות|Kedoshim=קדושים|Emor=אמור|"
             "Behar=בהר|Bechukotai=בחקותי").split("|")
    out = [("Introduction", None, "הקדמה"), ("The Thirteen Rules", None, 'י"ג מדות דר\' ישמעאל')]
    lines = [m[0] for m in re.finditer(r"פרשה/ ?פרק.*|(?:פרשה|פרק) [א-ת]+\*?", pages[""][2])]
    starts = [i for i, line in enumerate(lines) if line == "פרשה א" or line.startswith("פרשה/")] + [len(lines)]
    assert len(starts) == len(names) + 1
    for part, first, last in zip(names, starts, starts[1:]):
        name, path = part.split("=")
        if name == "Shemini":
            out.append(("Shemini Mekhilta", None, "שמיני/מכילתא דמלואים"))
        for line in lines[first:last]:
            line = "פרק א" if "/" in line else line
            n = number(line.split(" ")[1].rstrip("*"))
            kind = "Chapter" if line.startswith("פרק") else "Section"
            page = f"{path}/{line}"
            if line.endswith("*"):
                out.append((f"{name} {kind} {n}b", None, page))
            elif page in pages:
                out.append((f"{name} {kind}", n, page))
            else:
                print("chafetz-chaim-sifra lacks", page)
        if name == "Tzav":
            out.append(("Tzav Mekhilta", None, "צו/מכילתא דמלואים"))
    return out


def order(slug: str, spec: str, pages: dict) -> list[tuple[str, int | None, str]]:
    """Name, number and page of each part, in the order for reading."""
    if slug == "menorat-hamaor":
        return menorat(pages)
    if slug == "chafetz-chaim-sifra":
        return sifra(pages)
    if slug == "torah-or":
        out = []
        for en, he in WEEKS.items():
            if he in pages:
                out.append((en, None, he))
            if he == "ויחי" and "הוספות ויחי" in pages:
                out.append(("Vayechi Additions", None, "הוספות ויחי"))
        for en, he in [("Parashat Zakhor", "פרשת זכור"), ("Esther", "מגלת אסתר"), ("Esther Additions", "הוספות מגלת אסתר")]:
            if he in pages:
                out.append((en, None, he))
        return out
    if slug == "noam-elimelech":
        out = [(en, None, he) for en, he in [
            ("Approbations", "הסכמות"), ("Author's Son's Apology", "התנצלות בן המחבר"),
            ("Conduct of Man", "הנהגות האדם"), ("Tzetel Katan", "הצעטיל הקטן"),
        ] if he in pages]
        other = {"Achrei Mot": "אחרי מות"}
        for en, he in WEEKS.items():
            p = f"פרשת {other.get(en, he)}"
            if p in pages:
                out.append((en, None, p))
        for en, he in [("Likkutei Shoshanah", "ליקוטי שושנה"), ("Holy Epistle", "אגרת הקודש"), ("Letters", "אגרות")]:
            if he in pages:
                out.append((en, None, he))
        return out
    if slug == "likkutei-etzot":
        front = [("First Edition Introduction", None, "הקדמה מדפוס ראשון"),
                 ("Second Edition Introduction", None, "הקדמה מדפוס שני")]
        topics = sorted(p for p in pages if p and not p.startswith("הקדמה"))
        return front + [(p, None, p) for p in topics]
    if slug == "shut-radvaz":
        items = []
        for p in pages:
            if not p or p in ("חלק ד", "חלק ז/ה"):
                continue
            n = 1000 + number(p.removeprefix("אלף ")) if p.startswith("אלף ") else number(p)
            assert n is not None, (slug, p)
            items.append(("", n, p))
        return sorted(items, key=lambda x: x[1])
    if slug == "yefeh-toar-bereshit":
        items = []
        for p in pages:
            if not p:
                continue
            if "/" in p:
                a, b = p.split("/", 1)
                na, nb = number(a), number(b)
                assert na is not None and nb is not None, (slug, p)
                items.append((na, nb, f"Parashah {na}", nb, p))
            else:
                na = number(p)
                assert na is not None, (slug, p)
                items.append((na, 0, f"Parashah {na}", None, p))
        return [(name, num, p) for _, _, name, num, p in sorted(items)]
    if slug == "likkutei-halakhot":
        sec_order = {"אורח חיים": (0, "Orach Chaim"), "יורה דעה": (1, "Yoreh Deah"),
                     "אבן העזר": (2, "Even HaEzer"), "חושן משפט": (3, "Choshen Mishpat")}
        has_children = {p.rsplit("/", 1)[0] for p in pages if "/" in p}
        items = []
        for p in pages:
            if not p or (p in has_children and len(pages[p][2].encode()) < 1500):
                continue
            parts = p.split("/")
            sec_rank, sec_en = sec_order.get(parts[0], (9, parts[0]))
            law = parts[1] if len(parts) > 1 else ""
            hal_num = number(parts[2].removeprefix("הלכה ")) if len(parts) > 2 else 0
            items.append((sec_rank, law, hal_num or 0, p, f"{sec_en} {law}".strip(), hal_num or None))
        return [(name, num, p) for _, _, _, p, name, num in sorted(items)]
    if not spec:
        return [("", None, "")]
    out = []
    for part in spec.split("|"):
        name, page = part.split("=")
        if not page.endswith("*"):
            out.append((name, None, page))
            continue
        path = page[:-1]
        below = {p: n for p in pages if p.startswith(path) and "/" not in p[len(path):] and (n := number(p[len(path):]))
                 and p[len(path):] not in ("הקדמה", "הקדמות", "חתימה")}
        assert below, (slug, part)
        assert len(set(below.values())) == len(below), (slug, part)
        out += [(name, n, p) for p, n in sorted(below.items(), key=lambda b: b[1])]
    return out


def main(folder: str) -> None:
    books = {page: slug for slug, (page, *_) in WORKS.items()}
    found: dict[str, dict] = {slug: {} for slug in WORKS}
    poems: dict[int, tuple[str, str]] = {row: ("", "") for *_, rows in POEMS.values() for row in rows}
    before = 0
    for i in range(3):
        file = pq.ParquetFile(fetch(folder, f"p{i}.parquet", DUMP % i))
        for group in range(file.num_row_groups):
            for row, page in enumerate(file.read_row_group(group, columns=["title", "text"]).to_pylist(), before):
                book, _, path = page["title"].partition("/")
                tractate, _, below = path.partition("/")
                if f"{book}/{tractate}" in books:
                    book, path = f"{book}/{tractate}", below
                series = next((s for s in SERIES if page["title"].startswith((s + " ", s + "/"))), "")
                if series:
                    found[SERIES[series]][page["title"][len(series) + 1:]] = (row, page["title"], page["text"])
                elif book in books and books[book] not in SERIES.values():
                    found[books[book]][path] = (row, page["title"], page["text"])
                if row in poems:
                    poems[row] = page["title"], page["text"]
            before += file.metadata.row_group(group).num_rows
    works = []
    for slug, (page, author, title, kind, edition, spec) in WORKS.items():
        pages = found[slug]
        if slug == "yalkut-shimoni":
            # The name of this page has lost its number, 247.
            pages["מלכים ב/רמז רמז"] = pages.pop("מלכים ב/רמז/רמז")
        if slug == "asarah-maamarot":
            pages["מאמר חקור דין א א"] = pages.pop("מאמר חקור דין/חלק א/ פרק א")
        parts = order(slug, spec, pages)
        if slug == "yalkut-shimoni":
            # Another section has this number, too. It begins the laws of Mishpatim.
            parts.insert(parts.index(("Exodus", 308, "שמות/רמז שח")), ("Exodus", 308, "שמות /רמז שח"))
        digest = hashlib.sha256()
        for _, _, p in parts:
            digest.update(f"{pages[p][1]}\n{pages[p][2]}\n".encode())
        rest = set(pages) - {p for *_, p in parts} - {""} - set(LEFT.get(slug, "").split("|"))
        if slug != "tanya-likkutei-amarim" and rest:
            print(slug, "not used:", sorted(rest))
        runs: list[list] = []
        for name, n, p in parts:
            row = pages[p][0]
            if runs and runs[-1][0] == name and n and runs[-1][2] and runs[-1][1] + runs[-1][3] == row and runs[-1][2] + runs[-1][3] == n:
                runs[-1][3] += 1
            else:
                runs.append([name, row, n, 1])
        works.append({"id": slug, "author": author, "title": title, "kind": kind, "edition": edition, "page": page,
                      "sha256": digest.hexdigest(), "bytes": sum(len(pages[p][2].encode()) for *_, p in parts), "parts": runs})
        print(slug, len(parts), "pages", len(runs), "runs", works[-1]["bytes"] // 1000, "kB")
    for slug, (author, title, rows) in POEMS.items():
        digest = hashlib.sha256("".join(f"{name}\n{text}\n" for name, text in map(poems.get, rows)).encode())
        works.append({"id": f"poems-{slug}", "author": author, "title": title, "kind": "poetry", "edition": "pointed",
                      "page": poems[rows[0]][0], "sha256": digest.hexdigest(), "bytes": sum(len(poems[r][1].encode()) for r in rows),
                      "parts": [["", row, i, 1] for i, row in enumerate(rows, 1)]})
        print(slug, " ; ".join(poems[r][0] for r in rows))
    with open(os.path.join(HERE, "hebrew_wikisource.json"), "w", encoding="utf-8") as f:
        f.write('{"works": [\n' + ",\n".join(json.dumps(w, ensure_ascii=False) for w in works) + "\n]}\n")


if __name__ == "__main__":
    main(sys.argv[1])
