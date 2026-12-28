#!/usr/bin/env python3
"""Choose classical Arabic books from Wikimedia's dump of Arabic Wikisource.

    python3 tool/arabic_wikisource.py FOLDER

Writes tool/arabic_wikisource.json. FOLDER keeps the dump (470 MB), as for tool/mishneh_torah_gaps.py. The app gets the pages by
their numbers in the dump from the interface of Hugging Face, and checks them by a digest.

A book is a page, or all the pages below it in the order of the dump, which is that of the typing and mostly that for reading.
ORDINALS has those that are out of order: they are sorted by the numbers in their names. Without names in English, the pages have
only their numbers: `3.12` is paragraph 12 of page 3.
"""
from __future__ import annotations

import hashlib
import json
import os
import re
import sys

import pyarrow.parquet as pq

from mishneh_torah_gaps import DUMP, HERE, fetch

# id: page at Wikisource (or the beginning of the names of several, with *), author, title, kind.
WORKS = {
    "tabari-tarikh": ("تاريخ الطبري", "Abū Ǧaʿfar al-Ṭabarī", "Tārīḫ al-rusul wa-l-mulūk", "history"),
    "miskawayh-tajarib": ("تجارب الأمم", "Miskawayh", "Taǧārib al-umam", "history"),
    "futuh-al-sham": ("فتوح الشام", "Muḥammad ibn ʿUmar al-Wāqidī (attributed)", "Futūḥ al-Šām", "history"),
    "abu-l-arab-mihan": ("المحن", "Abū l-ʿArab al-Tamīmī", "Kitāb al-miḥan", "history"),
    "abu-nuaym-isbahan": ("ذكر أخبار أصبهان", "Abū Nuʿaym al-Iṣfahānī", "Ḏikr aḫbār Iṣbahān", "history"),
    "dhahabi-ibar": ("العبر في خبر من غبر", "Šams al-Dīn al-Ḏahabī", "al-ʿIbar fī ḫabar man ġabar", "history"),
    "dhahabi-tadhkira": ("تذكرة الحفاظ", "Šams al-Dīn al-Ḏahabī", "Taḏkirat al-ḥuffāẓ", "history"),
    "suyuti-khulafa": ("تاريخ الخلفاء", "Ǧalāl al-Dīn al-Suyūṭī", "Tārīḫ al-ḫulafāʾ", "history"),
    "suyuti-huffaz": ("طبقات الحفاظ", "Ǧalāl al-Dīn al-Suyūṭī", "Ṭabaqāt al-ḥuffāẓ", "history"),
    "usama-itibar": ("كتاب الاعتبار", "Usāma ibn Munqiḏ", "Kitāb al-iʿtibār", "history"),
    "ibn-khaldun-muqaddima": ("مقدمة ابن خلدون*", "Ibn Ḫaldūn", "al-Muqaddima", "history"),
    "halabi-sira": ("السيرة الحلبية", "Nūr al-Dīn al-Ḥalabī", "al-Sīra al-Ḥalabiyya", "history"),
    "ibn-khurradadhbih-masalik": ("المسالك والممالك (ابن خرداذبة)", "Ibn Ḫurradāḏbih", "al-Masālik wa-l-mamālik", "geography"),
    "idrisi-nuzha": ("نزهة المشتاق في اختراق الآفاق", "al-Šarīf al-Idrīsī", "Nuzhat al-muštāq", "geography"),
    "ibn-jubayr-rihla": ("رحلة ابن جبير", "Ibn Ǧubayr", "Riḥla", "geography"),
    "kalila-wa-dimna": ("كليلة ودمنة", "Ibn al-Muqaffaʿ", "Kalīla wa-Dimna", "literature"),
    "jahiz-bukhala": ("البخلاء", "al-Ǧāḥiẓ", "al-Buḫalāʾ", "literature"),
    "jahiz-taj": ("التاج في أخلاق الملوك", "al-Ǧāḥiẓ (attributed)", "al-Tāǧ fī aḫlāq al-mulūk", "literature"),
    "mubarrad-kamil": ("الكامل في اللغة", "al-Mubarrad", "al-Kāmil fī l-luġa wa-l-adab", "literature"),
    "mubarrad-taazi": ("التعازي والمراثي والمواعظ والوصايا", "al-Mubarrad", "al-Taʿāzī wa-l-marāṯī", "literature"),
    "ibn-dawud-zahra": ("كتاب الزهرة", "Ibn Dāwūd al-Iṣfahānī", "Kitāb al-zahra", "literature"),
    "qudama-naqd": ("كتاب نقد الشعر", "Qudāma ibn Ǧaʿfar", "Naqd al-šiʿr", "literature"),
    "ibn-abd-rabbih-iqd": ("العقد الفريد", "Ibn ʿAbd Rabbih", "al-ʿIqd al-farīd", "literature"),
    "ibn-hibban-rawda": ("روضة العقلاء ونزهة الفضلاء", "Ibn Ḥibbān al-Bustī", "Rawḍat al-ʿuqalāʾ", "literature"),
    "khatib-tatfil": ("التطفيل وحكايات الطفيليين وأخبارهم ونوادر كلامهم وأشعارهم", "al-Ḫaṭīb al-Baġdādī", "al-Taṭfīl", "literature"),
    "ibn-al-jawzi-hamqa": ("أخبار الحمقى والمغفلين", "Ibn al-Ǧawzī", "Aḫbār al-ḥamqā wa-l-muġaffalīn", "literature"),
    "qartajanni-minhaj": ("مناهج البلغاء وسراج الأدباء", "Ḥāzim al-Qarṭāǧannī", "Minhāǧ al-bulaġāʾ", "literature"),
    "sibawayh-kitab": ("الكتاب (سيبويه)", "Sībawayh", "al-Kitāb", "language"),
    "khalil-jumal": ("الجمل في النحو", "al-Ḫalīl ibn Aḥmad (attributed)", "al-Ǧumal fī l-naḥw", "language"),
    "ibn-al-sikkit-islah": ("إصلاح المنطق", "Ibn al-Sikkīt", "Iṣlāḥ al-manṭiq", "language"),
    "mubarrad-muqtadab": ("المقتضب", "al-Mubarrad", "al-Muqtaḍab", "language"),
    "ibn-jinni-khasais": ("خصائص ابن جني - *", "Ibn Ǧinnī", "al-Ḫaṣāʾiṣ", "language"),
    "ibn-faris-sahibi": ("الصاحبي في فقه اللغة - *", "Ibn Fāris", "al-Ṣāḥibī fī fiqh al-luġa", "language"),
    "thaalibi-fiqh": ("فقه اللغة وسر العربية", "Abū Manṣūr al-Ṯaʿālibī", "Fiqh al-luġa, part 1", "language"),
    "razi-mukhtar": ("مختار الصحاح", "Muḥammad ibn Abī Bakr al-Rāzī", "Muḫtār al-Ṣiḥāḥ", "language"),
    "fayyumi-misbah": ("المصباح المنير", "Aḥmad al-Fayyūmī", "al-Miṣbāḥ al-munīr", "language"),
    "jurjani-tarifat": ("التعريفات", "al-Šarīf al-Ǧurǧānī", "al-Taʿrīfāt", "language"),
    "suyuti-muzhir": ("المزهر", "Ǧalāl al-Dīn al-Suyūṭī", "al-Muzhir fī ʿulūm al-luġa", "language"),
    "shafii-risala": ("رسالة الشافعي", "Muḥammad ibn Idrīs al-Šāfiʿī", "al-Risāla", "thought"),
    "ibn-qutayba-mukhtalif": ("تأويل مختلف الحديث", "Ibn Qutayba", "Taʾwīl muḫtalif al-ḥadīṯ", "thought"),
    "ashari-maqalat": ("مقالات الإسلاميين واختلاف المصلين", "Abū l-Ḥasan al-Ašʿarī", "Maqālāt al-Islāmiyyīn", "thought"),
    "ashari-ibana": ("الإبانة عن أصول الديانة", "Abū l-Ḥasan al-Ašʿarī", "al-Ibāna", "thought"),
    "niffari-mawaqif": ("كتاب المواقف", "al-Niffarī", "al-Mawāqif", "thought"),
    "miskawayh-tahdhib": ("تهذيب الأخلاق وتطهير الأعراق", "Miskawayh", "Tahḏīb al-aḫlāq", "thought"),
    "baghdadi-farq": ("الفرق بين الفرق", "ʿAbd al-Qāhir al-Baġdādī", "al-Farq bayna l-firaq", "thought"),
    "isfarayini-tabsir": ("التبصير في الدين وتمييز الفرقة الناجية عن الفرق الهالكين", "Abū l-Muẓaffar al-Isfarāyīnī",
                          "al-Tabṣīr fī l-dīn", "thought"),
    "ghazali-tahafut": ("تهافت الفلاسفة (الغزالي)", "Abū Ḥāmid al-Ġazālī", "Tahāfut al-falāsifa", "thought"),
    "ghazali-miyar": ("معيار العلم في فن المنطق", "Abū Ḥāmid al-Ġazālī", "Miʿyār al-ʿilm", "thought"),
    "ghazali-mihakk": ("محك النظر (الغزالي)", "Abū Ḥāmid al-Ġazālī", "Miḥakk al-naẓar", "thought"),
    "ghazali-mizan": ("ميزان العمل", "Abū Ḥāmid al-Ġazālī", "Mīzān al-ʿamal", "thought"),
    "ghazali-fadaih": ("فضائح الباطنية", "Abū Ḥāmid al-Ġazālī", "Faḍāʾiḥ al-bāṭiniyya", "thought"),
    "ghazali-maqsad": ("المقصد الأسنى", "Abū Ḥāmid al-Ġazālī", "al-Maqṣad al-asnā", "thought"),
    "ghazali-mustasfa": ("المستصفى", "Abū Ḥāmid al-Ġazālī", "al-Mustaṣfā", "thought"),
    "ibn-rushd-khataba": ("تلخيص الخطابة", "Ibn Rušd", "Talḫīṣ al-ḫaṭāba (Middle Commentary on the Rhetoric)", "thought"),
    "ibn-rushd-bidaya": ("بداية المجتهد - *", "Ibn Rušd", "Bidāyat al-muǧtahid", "thought"),
    "ibn-taymiyya-mantiqiyyin": ("الرد على المنطقيين", "Ibn Taymiyya", "al-Radd ʿalā l-manṭiqiyyīn", "thought"),
    "ibn-al-nadim-fihrist": ("الفهرست", "Ibn al-Nadīm", "al-Fihrist", "science"),
    "khwarizmi-mafatih": ("مفاتيح العلوم", "Abū ʿAbd Allāh al-Ḫwārizmī", "Mafātīḥ al-ʿulūm", "science"),
    "biruni-jamahir": ("الجماهر في معرفة الجواهر", "al-Bīrūnī", "al-Ǧamāhir fī maʿrifat al-ǧawāhir", "science"),
    "ibn-al-nafis-tashrih": ("شرح تشريح القانون لابن سينا", "Ibn al-Nafīs", "Šarḥ tašrīḥ al-Qānūn", "science"),
    "kashi-miftah": ("مفتاح الحساب", "Ǧamšīd al-Kāšī", "Miftāḥ al-ḥisāb", "science"),
    "nabulusi-filaha": ("علم الملاحة في علم الفلاحة", "ʿAbd al-Ġanī al-Nābulusī", "ʿAlam al-malāḥa fī ʿilm al-filāḥa", "science"),
}
# Ibn Kathīr's history has a page for each section, and each volume once more on a single page. The years are those of the Hijra.
BIDAYA = "البداية والنهاية"
YEARS = ["creation to Moses", "prophets and Arabs before Islam", "to the year 2", "3–8", "9–11", "the Prophet, 11–12", "13–40", "41–73", "74–125",
         "126–248", "249–405", "406–588", "589–697", "698–767"]
ORDINALS = {"idrisi-nuzha", "dhahabi-tadhkira", "ibn-dawud-zahra", "sibawayh-kitab", "ghazali-mustasfa", "ibn-al-nafis-tashrih",
            "kashi-miftah"}
# The first two chapters of the Muqaddima have a page for each section, the others one for each chapter.
MUQADDIMA = ("القسم الأول من المقدمة", "القسم الثاني من المقدمة", "الكتاب الأول", "الباب الأول من", "القسم الأول من تفصيل", "المقدمة ",
             "الفصل ", " - الجزء ")
# Pages that are left out: bare lists of the others, or their text once more.
LEFT = {
    "halabi-sira": r"(?!الجزء \S+$|مقدمة$)", "ibn-khaldun-muqaddima": "الباب الثالث من الكتاب الأول| - الجزء (الأول|الثاني)$|$", "ibn-rushd-bidaya": "$",
    "razi-mukhtar": "فهرس", "fayyumi-misbah": "فهرس", "dhahabi-tadhkira": "مقدمة",
}

# Vowel points throughout: more than eight for ten letters.
POINTED = {"ghazali-mustasfa", "fayyumi-misbah", "razi-mukhtar", "abu-l-arab-mihan"}

ONES = "الأول الثاني الثالث الرابع الخامس السادس السابع الثامن التاسع العاشر".split()
TENS = "العشرون الثلاثون الأربعون الخمسون الستون السبعون الثمانون التسعون المائة".split()
VOLUMES = [*ONES, "الحادي عشر", "الثاني عشر", "الثالث عشر", "الرابع عشر"]
WORKS |= {f"ibn-kathir-bidaya-{i:02}": (f"{BIDAYA}/الجزء {volume}", "Ibn Kaṯīr", f"al-Bidāya wa-l-nihāya {i} ({years})", "history")
          for i, (volume, years) in enumerate(zip(VOLUMES, YEARS), 1)}
WORKS["ibn-kathir-fitan"] = (f"{BIDAYA}/كتاب الفتن والملاحم", "Ibn Kaṯīr", "al-Fitan wa-l-malāḥim (the end times)", "history")
# The single page, a remark on Umayya of today, and a biography that is there twice.
LEFT |= {slug: r"صفحة واحدة$|أخبار أمية بن أبي الصلت الثقفي/$|موسى بن نصير أبو عبد الرحمن البلوي$" for slug in WORKS if "bidaya-" in slug}

NUMBERS = {**{w: i for i, w in enumerate(ONES, 1)}, "الأولى": 1, "الثانية": 2, "الحادي": 1, "الحادية": 1, "الاول": 1, "الاولى": 1,
           **{w + "ة": i for i, w in enumerate(ONES[2:], 3)}, **{w: 10 * i for i, w in enumerate(TENS, 2)}}


def number(name: str) -> int | None:
    """The number in a name such as الباب الحادي والعشرون."""
    found = None
    for word in name.split()[1:]:
        value = 10 if word in ("عشر", "عشرة") else NUMBERS.get(word) or NUMBERS.get(word.removeprefix("و"))
        if value is None:
            if found is not None or word != "و":
                break
            continue
        found = (found or 0) + value
    return found


def main(folder: str) -> None:
    found: dict[str, list] = {slug: [] for slug in WORKS}
    names = {page: slug for slug, (page, *_) in WORKS.items() if not page.endswith("*")}
    begin = [(page[:-1], slug) for slug, (page, *_) in WORKS.items() if page.endswith("*")]
    before = 0
    for i in range(3):
        file = pq.ParquetFile(fetch(folder, f"p{i}.parquet", DUMP.replace(".he/", ".ar/") % i))
        for group in range(file.num_row_groups):
            for row, page in enumerate(file.read_row_group(group, columns=["title", "text"]).to_pylist(), before):
                book, _, path = page["title"].partition("/")
                if book == BIDAYA and path:
                    volume, _, path = path.partition("/")
                    book += "/" + volume
                slug = names.get(book)
                if slug is None:
                    prefix, slug = next(((p, s) for p, s in begin if book.startswith(p)), ("", None))
                    path = book.removeprefix(prefix) + path
                if slug:
                    found[slug].append((path, row, page["title"], page["text"]))
            before += file.metadata.row_group(group).num_rows
    works = []
    for slug, (page, author, title, kind) in WORKS.items():
        pages = [p for p in found[slug] if not re.match(LEFT.get(slug, "(?!)"), p[0])]
        if len(pages) > 1:
            # The page of the book itself has only a list, unless it has a text of its own.
            pages = [p for p in pages if p[0]]
        if slug == "ibn-khaldun-muqaddima":
            pages.sort(key=lambda p: (next(i for i, m in enumerate(MUQADDIMA) if p[0].startswith(m)), number(p[0].removeprefix(" - ")) or 0))
        if slug == "ibn-kathir-bidaya-11":
            # The year 317 was typed last.
            at = next(i for i, p in enumerate(pages) if p[0].endswith("سنة ثمان عشرة وثلاثمائة"))
            pages.insert(at, pages.pop())
        if slug == "ibn-kathir-fitan":
            # The page of the book has its sections in their order.
            letters = lambda name: re.sub("[^ء-ي]", "", name)[:24]
            contents = [letters(line) for line in next(p[3] for p in found[slug] if not p[0]).split("\n")]
            pages.sort(key=lambda p: contents.index(letters(p[0])))
        if slug in ORDINALS:
            def place(entry):
                key = []
                for name in entry[0].split("/"):
                    n = number(name)
                    first = "مقدمة" in name and n is None
                    last = "خاتمة" in name or "شيوخ" in name
                    key.append((0 if first else 2 if last else 1, n or 0))
                return key
            pages.sort(key=place)
        digest = hashlib.sha256()
        for _, _, name, text in pages:
            digest.update(f"{name}\n{text}\n".encode())
        runs: list[list] = []
        for i, (_, row, *_) in enumerate(pages, 1):
            if runs and runs[-1][1] + runs[-1][3] == row:
                runs[-1][3] += 1
            else:
                runs.append(["", row, i if len(pages) > 1 else None, 1])
        works.append({"id": slug, "author": author, "title": title, "kind": kind, "edition": "pointed" if slug in POINTED else "",
                      "page": page.removesuffix("*").removesuffix(" - "), "sha256": digest.hexdigest(),
                      "bytes": sum(len(p[3].encode()) for p in pages), "parts": runs})
        print(slug, len(pages), "pages", len(runs), "runs", works[-1]["bytes"] // 1000, "kB",
              " ; ".join(p[0][:40] for p in pages) if slug in ORDINALS else "")
    with open(os.path.join(HERE, "arabic_wikisource.json"), "w", encoding="utf-8") as f:
        f.write('{"works": [\n' + ",\n".join(json.dumps(w, ensure_ascii=False) for w in works) + "\n]}\n")
    print(len(works), "works,", sum(w["bytes"] for w in works) // 10**6, "MB")


if __name__ == "__main__":
    main(sys.argv[1])
