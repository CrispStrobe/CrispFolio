"""Reviewed historic commentary variants and exact partial recovery.

The Dicta grant covers OCR text and automatic marks, not the facsimiles.
"""
from argparse import ArgumentParser
from pathlib import Path
import json
from otzar_acquire import DICTA_GRANT, DICTA_MANIFEST
from otzar_dicta_historical import TARGETS as PRIOR, AUTHORS as PRIOR_AUTHORS, stage
from tc_dicta_ocr import README_SHA, MANIFEST_SHA, release

TARGETS={b:PRIOR[b] for b in ("reahketubot","tzlachbeitzah")}
AUTHORS=dict(PRIOR_AUTHORS)
PARTIALS={
    "reahketubot":([list(range(3,112)),list(range(3,112))],[[80],[80]]),
    "tzlachbeitzah":([list(range(3,57)),list(range(3,91))],[[],list(range(57,91))]),
}
def add(author,name,manifest_name,items):
    AUTHORS[author]=manifest_name
    for book,work,year in items:
        TARGETS[book]=(author,name,work,year)
add("nissim-of-gerona","Nissim of Gerona","Rabbi Nissim Gerondi (the Ran)",[
    ("ran","teshuvot-haran",1882),
    ("ranavodahzarah","chiddushei-haran-on-avodah-zarah",1903),
    ("ranbavametzia","chiddushei-haran-on-bava-metzia",1838),
    ("ranmegillah","chiddushei-haran-on-megillah",1858),
    ("ranroshhashanah","chiddushei-haran-on-rosh-hashanah",1871)])
add("yom-tov-ishbili","Yom Tov ben Abraham Ishbili (Ritva)","Rabbi Yom Tov ben Avraham Ishbili (the Ritva)",[
    ("ritvagittin","chiddushei-haritva-on-gittin",1835),
    ("ritvashabbat","chiddushei-haritva-on-shabbat",1878)])
add("asher-ben-jehiel","Asher ben Jehiel","Rabbi Asher ben Yechiel (the Rosh)",[
    ("tosfotroshberakhot","tosafot-harosh-on-berakhot",1863),
    ("tosfotroshgittin","tosafot-harosh-on-gittin",1927)])
add("judah-hehasid","Judah he-Hasid","Yehuda HeHasid",[
    ("tosafotrabinoyehudahachasidberachot","tosafot-rabbenu-yehudah-hehasid-on-berakhot",1863)])
add("issachar-baer-eilenburg","Issachar Baer Eilenburg","Rabbi Issachar Be'ar Eilenburg",[
    ("beersheva"+src,"beer-sheva-on-"+work,1890) for src,work in [
    ("chullin","chullin"),("horayot","horayot"),("kritot","keritot"),
    ("sanhedrin","sanhedrin"),("sotah","sotah"),("tamid","tamid")]])
add("moses-zacuto","Moses Zacuto","Rabbi Moshe Zacuto (the Ramaz)",[
    ("kolharamaz"+s,"kol-haramaz-"+s,1879) for s in ("kodashim","moed","nashim","nezikin","zeraim")])
add("joseph-teomim","Joseph Teomim","Rabbi Yosef Teomim (the Pri Megadim)",[
    ("roshyosefbeitzah","rosh-yosef-on-beitzah",1883),
    ("roshyosefberakhot","rosh-yosef-on-berakhot",1863),
    ("roshyosefchullin1","rosh-yosef-on-chullin-part-1",1910),
    ("roshyosefchullin2","rosh-yosef-on-chullin-part-2",1910),
    ("roshyosefpesachim","rosh-yosef-on-pesachim",1883)])

if __name__=="__main__":
    p=ArgumentParser()
    for k in ("output","cache","registry","audit","catalog","manifest"):p.add_argument("--"+k,type=Path,required=True)
    a=p.parse_args()
    grant=release(DICTA_GRANT,README_SHA,None)
    if b"https://creativecommons.org/licenses/by-sa/4.0/" not in grant:raise ValueError("Dicta licence missing")
    manifest=json.loads(release(DICTA_MANIFEST,MANIFEST_SHA,a.manifest))
    stage(manifest,a.output,a.cache,a.registry,a.audit,a.catalog,TARGETS,AUTHORS,PARTIALS)
