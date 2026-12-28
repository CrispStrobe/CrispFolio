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
    "shafii-ahkam": ("أحكام القرآن للشافعي", "Muḥammad ibn Idrīs al-Šāfiʿī, compiled by al-Bayhaqī", "Aḥkām al-Qurʾān", "law"),
    "jassas-fusul": ("أصول الجصاص - *", "Abū Bakr al-Ǧaṣṣāṣ", "al-Fuṣūl fī l-uṣūl", "law"),
    "ibn-hazm-ihkam": ("ابن حزم - الإحكام في أصول الأحكام", "Ibn Ḥazm", "al-Iḥkām fī uṣūl al-aḥkām", "law"),
    "ibn-hazm-maratib": ("مراتب الإجماع", "Ibn Ḥazm", "Marātib al-iǧmāʿ", "law"),
    "sarakhsi-mabsut": ("مبسوط السرخسي - *", "Šams al-Aʾimma al-Saraḫsī", "al-Mabsūṭ", "law"),
    "ghazali-mankhul": ("المنخول", "Abū Ḥāmid al-Ġazālī", "al-Manḫūl min taʿlīqāt al-uṣūl", "law"),
    "amidi-ihkam": ("إحكام الآمدي - *", "Sayf al-Dīn al-Āmidī", "al-Iḥkām fī uṣūl al-aḥkām", "law"),
    "izz-al-din-qawaid": ("قواعد الأحكام في مصالح الأنام - *", "ʿIzz al-Dīn ibn ʿAbd al-Salām", "Qawāʿid al-aḥkām fī maṣāliḥ al-anām", "law"),
    "shatibi-muwafaqat": ("موافقات الشاطبي - *", "Abū Isḥāq al-Šāṭibī", "al-Muwāfaqāt", "law"),
    "shatibi-itisam": ("كتاب الاعتصام", "Abū Isḥāq al-Šāṭibī", "al-Iʿtiṣām", "law"),
    "ibn-al-mubarak-zuhd": ("كتاب الزهد لابن المبارك", "Ibn al-Mubārak", "Kitāb al-zuhd", "hadith"),
    "shafii-musnad": ("مسند الشافعي", "Muḥammad ibn Idrīs al-Šāfiʿī", "al-Musnad", "hadith"),
    "bukhari-adab": ("الأدب المفرد", "Muḥammad ibn Ismāʿīl al-Buḫārī", "al-Adab al-mufrad", "hadith"),
    "bukhari-kabir": ("التاريخ الكبير", "Muḥammad ibn Ismāʿīl al-Buḫārī", "al-Tārīḫ al-kabīr", "hadith"),
    "bukhari-saghir": ("التاريخ الصغير", "Muḥammad ibn Ismāʿīl al-Buḫārī", "al-Tārīḫ al-ṣaġīr", "hadith"),
    "ibn-khuzayma-sahih": ("صحيح ابن خزيمة", "Ibn Ḫuzayma", "al-Ṣaḥīḥ", "hadith"),
    "daraqutni-sunan": ("سنن الدارقطني", "al-Dāraquṭnī", "al-Sunan", "hadith"),
    "khatib-faqih": ("الفقيه والمتفقه", "al-Ḫaṭīb al-Baġdādī", "al-Faqīh wa-l-mutafaqqih", "hadith"),
    "ibn-abd-al-barr-jami": ("جامع بيان العلم وفضله", "Ibn ʿAbd al-Barr", "Ǧāmiʿ bayān al-ʿilm wa-faḍlihi", "hadith"),
    "ibn-al-salah-muqaddima": ("مقدمة ابن الصلاح", "Ibn al-Ṣalāḥ", "al-Muqaddima", "hadith"),
    "ibn-kathir-ikhtisar": ("اختصار علوم الحديث", "Ibn Kaṯīr", "Iḫtiṣār ʿulūm al-ḥadīṯ", "hadith"),
    "ibn-rajab-jami": ("جامع العلوم والحكم", "Ibn Raǧab al-Ḥanbalī", "Ǧāmiʿ al-ʿulūm wa-l-ḥikam", "hadith"),
    "ibn-hajar-tahdhib": ("تهذيب التهذيب", "Ibn Ḥaǧar al-ʿAsqalānī", "Tahḏīb al-Tahḏīb", "hadith"),
    "ibn-hajar-lisan": ("لسان الميزان", "Ibn Ḥaǧar al-ʿAsqalānī", "Lisān al-Mīzān", "hadith"),
    "ibn-hajar-nuzha": ("نزهة النظر في توضيح نخبة الفكر في مصطلح أهل الأثر", "Ibn Ḥaǧar al-ʿAsqalānī", "Nuzhat al-naẓar", "hadith"),
    "nawbakhti-firaq": ("فرق الشيعة للنوبختي", "al-Ḥasan ibn Mūsā al-Nawbaḫtī", "Firaq al-šīʿa", "thought"),
    "razi-tibb-ruhani": ("الطب الروحاني", "Abū Bakr al-Rāzī", "al-Ṭibb al-rūḥānī", "thought"),
    "farabi-huruf": ("كتاب رسائل الحروف", "al-Fārābī", "Kitāb al-ḥurūf", "thought"),
    "baqillani-tamhid": ("تمهيد الأوائل وتلخيص الدلائل", "al-Bāqillānī", "Tamhīd al-awāʾil", "thought"),
    "abd-al-jabbar-tathbit": ("تثبيت دلائل النبوة", "al-Qāḍī ʿAbd al-Ǧabbār", "Taṯbīt dalāʾil al-nubuwwa", "thought"),
    "mawardi-alam": ("أعلام النبوة للماوردي", "Abū al-Ḥasan al-Māwardī", "Aʿlām al-nubuwwa", "thought"),
    "isfahani-dalail": ("دلائل النبوة للأصبهاني", "Ismāʿīl ibn Muḥammad al-Iṣfahānī", "Dalāʾil al-nubuwwa", "thought"),
    "ibn-hazm-akhlaq": ("الأخلاق والسير في مداواة النفوس", "Ibn Ḥazm", "al-Aḫlāq wa-l-siyar", "thought"),
    "ghazali-ihya": ("إحياء علوم الدين", "Abū Ḥāmid al-Ġazālī", "Iḥyāʾ ʿulūm al-dīn, books 1–28", "thought"),
    "ghazali-tibr": ("التبر المسبوك في نصيحة الملوك", "Abū Ḥāmid al-Ġazālī", "al-Tibr al-masbūk fī naṣīḥat al-mulūk", "thought"),
    "ibn-bajja-rasail": ("رسائل فلسفية لابن باجة", "Ibn Bāǧǧa", "Philosophical Epistles", "thought"),
    "ibn-asakir-tabyin": ("كتاب تبيين كذب المفتري", "Ibn ʿAsākir", "Tabyīn kaḏib al-muftarī", "thought"),
    "ibn-al-jawzi-talbis": ("تلبيس إبليس", "Ibn al-Ǧawzī", "Talbīs Iblīs", "thought"),
    "ibn-al-jawzi-sayd": ("صيد الخاطر", "Ibn al-Ǧawzī", "Ṣayd al-ḫāṭir", "thought"),
    "ibn-rushd-qiyas": ("القياس", "Ibn Rušd", "Talḫīṣ al-qiyās (Middle Commentary on the Prior Analytics)", "thought"),
    "ibn-rushd-safsata": ("تلخيص السفسطة", "Ibn Rušd", "Talḫīṣ al-safsaṭa (Middle Commentary on the Sophistical Refutations)", "thought"),
    "ibn-rushd-nafs": ("رسالة النفس", "Ibn Rušd", "Risālat al-nafs (Epitome of On the Soul)", "thought"),
    "qurtubi-ilam": ("الإعلام بما في دين النصارى", "al-Qurṭubī", "al-Iʿlām bi-mā fī dīn al-naṣārā", "thought"),
    "ibn-taymiyya-minhaj": ("منهاج السنة النبوية", "Ibn Taymiyya", "Minhāǧ al-sunna al-nabawiyya", "thought"),
    "ibn-taymiyya-nubuwwat": ("النبوات", "Ibn Taymiyya", "al-Nubuwwāt", "thought"),
    "ibn-al-qayyim-zad": ("زاد المعاد", "Ibn Qayyim al-Ǧawziyya", "Zād al-maʿād", "thought"),
    "ibn-al-qayyim-ighatha": ("إغاثة اللهفان", "Ibn Qayyim al-Ǧawziyya", "Iġāṯat al-lahfān", "thought"),
    "ibn-al-qayyim-rawda": ("كتاب روضة المحبين", "Ibn Qayyim al-Ǧawziyya", "Rawḍat al-muḥibbīn", "thought"),
    "ibn-al-qayyim-hidaya": ("هداية الحيارى", "Ibn Qayyim al-Ǧawziyya", "Hidāyat al-ḥayārā", "thought"),
    "ibn-al-qayyim-udda": ("عدة الصابرين", "Ibn Qayyim al-Ǧawziyya", "ʿUddat al-ṣābirīn", "thought"),
    "zajjaji-lamat": ("كتاب اللامات", "Abū l-Qāsim al-Zaǧǧāǧī", "al-Lāmāt", "language"),
    "ibn-khalawayh-laysa": ("ليس في كلام العرب", "Ibn Ḫālawayh", "Laysa fī kalām al-ʿarab", "language"),
    "marzuqi-amali": ("الأمالي (الأصفهاني)", "Abū ʿAlī al-Marzūqī", "al-Amālī", "language"),
    "zamakhshari-asas": ("أساس البلاغة - *", "al-Zamaḫšarī", "Asās al-balāġa", "language"),
    "ibn-malik-kafiya": ("الكافية الشافية (ابن مالك)", "Ibn Mālik", "al-Kāfiya al-šāfiya", "language"),
    "suyuti-tartib": ("أسرار ترتيب القرآن", "Ǧalāl al-Dīn al-Suyūṭī", "Asrār tartīb al-Qurʾān", "language"),
    "ibn-waki-munsif": ("المنصف للسارق والمسروق منه", "Ibn Wakīʿ al-Tinnīsī", "al-Munṣif li-l-sāriq wa-l-masrūq minhu", "literature"),
    "ibn-ishaq-sira": ("سيرة ابن إسحاق", "Ibn Isḥāq, transmitted by Yūnus ibn Bukayr", "al-Sīra, parts 1–4", "history"),
    "ibn-abd-al-hakam-umar": ("سيرة عمر بن عبد العزيز", "Ibn ʿAbd al-Ḥakam", "Sīrat ʿUmar ibn ʿAbd al-ʿAzīz", "history"),
    "rudhrawari-dhayl": ("ذيل تجارب الأمم", "Abū Šuǧāʿ al-Rūḏrāwarī", "Ḏayl Taǧārib al-umam", "history"),
    "battani-zij": ("زيج الصابئ", "al-Battānī", "al-Zīǧ al-Ṣābiʾ", "science"),
    "ibn-sina-qanun": ("القانون في الطب - *", "Ibn Sīnā", "al-Qānūn fī l-ṭibb, books 1 and 3", "science"),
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
ORDINALS = {"sarakhsi-mabsut", "izz-al-din-qawaid", "jassas-fusul", "shatibi-muwafaqat", "shatibi-itisam", "ibn-taymiyya-minhaj",
            "ibn-taymiyya-nubuwwat", "idrisi-nuzha", "dhahabi-tadhkira", "ibn-dawud-zahra", "sibawayh-kitab", "ghazali-mustasfa", "ibn-al-nafis-tashrih",
            "kashi-miftah"}
# The first two chapters of the Muqaddima have a page for each section, the others one for each chapter.
MUQADDIMA = ("القسم الأول من المقدمة", "القسم الثاني من المقدمة", "الكتاب الأول", "الباب الأول من", "القسم الأول من تفصيل", "المقدمة ",
             "الفصل ", " - الجزء ")
# Pages that are left out: bare lists of the others, or their text once more.
LEFT = {
    "halabi-sira": r"(?!الجزء \S+$|مقدمة$)", "ibn-khaldun-muqaddima": "الباب الثالث من الكتاب الأول| - الجزء (الأول|الثاني)$|$", "ibn-rushd-bidaya": "$",
    "razi-mukhtar": "فهرس", "fayyumi-misbah": "فهرس", "dhahabi-tadhkira": "مقدمة", "ibn-al-qayyim-zad": "فهرس",
}

# Vowel points throughout: more than eight for ten letters.
POINTED = {"jassas-fusul", "izz-al-din-qawaid", "ghazali-mustasfa", "fayyumi-misbah", "razi-mukhtar", "abu-l-arab-mihan"}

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
            pages = [p for p in pages if p[0] or slug == "ghazali-ihya"]
        if slug == "ibn-khaldun-muqaddima":
            pages.sort(key=lambda p: (next(i for i, m in enumerate(MUQADDIMA) if p[0].startswith(m)), number(p[0].removeprefix(" - ")) or 0))
        if slug == "ibn-kathir-bidaya-11":
            # The year 317 was typed last.
            at = next(i for i, p in enumerate(pages) if p[0].endswith("سنة ثمان عشرة وثلاثمائة"))
            pages.insert(at, pages.pop())
        if slug == "ibn-hajar-tahdhib":
            # The names from ʿUbayd Allāh on are in the letter ʿAyn, up to number 442; the next letter begins with 443.
            moved = pages.pop(next(i for i, p in enumerate(pages) if p[0] == "من اسمه عبيد الله مصغرا"))
            pages.insert(next(i for i, p in enumerate(pages) if p[0] == "حرف العين المهملة") + 1, moved)
        if slug == "ibn-kathir-fitan":
            # The page of the book has its sections in their order.
            letters = lambda name: re.sub("[^ء-ي]", "", name)[:24]
            contents = [letters(line) for line in next(p[3] for p in found[slug] if not p[0]).split("\n")]
            pages.sort(key=lambda p: contents.index(letters(p[0])))
        if slug in ORDINALS:
            def place(entry):
                key = []
                for name in entry[0].split("/"):
                    # The second half of a part has a 2 at the end; some pages have a number only.
                    half = re.search(r"\d*$", name)[0]
                    n = number(name.removesuffix(half).replace(" و ال", " وال"))
                    first = "مقدمة" in name and n is None
                    last = "خاتمة" in name or "شيوخ" in name
                    key.append((0 if first else 2 if last else 1, n or 0, int(half or 0)))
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
        # A book in pages without a path has no page of its own.
        link = pages[0][2] if page.endswith(" - *") else page.removesuffix("*")
        works.append({"id": slug, "author": author, "title": title, "kind": kind, "edition": "pointed" if slug in POINTED else "",
                      "page": link, "sha256": digest.hexdigest(),
                      "bytes": sum(len(p[3].encode()) for p in pages), "parts": runs})
        print(slug, len(pages), "pages", len(runs), "runs", works[-1]["bytes"] // 1000, "kB",
              " ; ".join(p[0][:40] for p in pages) if slug in ORDINALS else "")
    with open(os.path.join(HERE, "arabic_wikisource.json"), "w", encoding="utf-8") as f:
        f.write('{"works": [\n' + ",\n".join(json.dumps(w, ensure_ascii=False) for w in works) + "\n]}\n")
    print(len(works), "works,", sum(w["bytes"] for w in works) // 10**6, "MB")


if __name__ == "__main__":
    main(sys.argv[1])
