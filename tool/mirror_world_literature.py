#!/usr/bin/env python3
"""Mirror public-domain English e-texts of world and medieval classics from Project Gutenberg.

    ~/miconda3/bin/python tool/mirror_world_literature.py

The raw Project Gutenberg e-texts are kept verbatim with the Project Gutenberg
License retained. The snapshot is tool/world_literature_works.json.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tool"))
import mirror_classical_history as base

SNAPSHOT = ROOT / "tool" / "world_literature_works.json"
CHECKED = "2026-12-31"

PG = [
    # pg, author_id, author, work_id, title, year, edition, basis,
    # translator, translator_dates
    (981, "beowulf-poet", "Anonymous (Anglo-Saxon)", "beowulf",
     "Beowulf", "1910",
     "Beowulf, tr. Francis Barton Gummere (1910)",
     "The Old English epic was composed c.700–1000; Francis Barton Gummere (1855–1919) published this translation in 1910. Public domain in the US and EU/UK.",
     "Francis Barton Gummere", "1855–1919"),
    (391, "song-of-roland", "Anonymous (Old French)", "song-of-roland",
     "The Song of Roland", "1920",
     "The Song of Roland, tr. C. K. Scott-Moncrieff (1920)",
     "The Old French epic was composed c.1100; Charles Kenneth Scott-Moncrieff (1889–1930) published this translation in 1920. Public domain in the US and EU/UK.",
     "C. K. Scott-Moncrieff", "1889–1930"),
    (750, "high-history-of-the-holy-graal", "Anonymous (Old French)", "high-history-of-the-holy-graal",
     "The High History of the Holy Graal", "1898",
     "The High History of the Holy Graal, tr. Sebastian Evans (1898)",
     "The Old French romance was composed in the thirteenth century; Sebastian Evans (1830–1909) published this translation in 1898. Public domain in the US and EU/UK.",
     "Sebastian Evans", "1830–1909"),
    (831, "chretien-de-troyes", "Chrétien de Troyes", "four-arthurian-romances",
     "Four Arthurian Romances", "1914",
     "Four Arthurian Romances, tr. W. W. Comfort (1914)",
     "Chrétien de Troyes flourished in the twelfth century; William Wistar Comfort (1874–1955) published this translation in 1914. Public domain in the US and EU/UK.",
     "W. W. Comfort", "1874–1955"),
    (1578, "aucassin-and-nicolete", "Anonymous (Old French)", "aucassin-and-nicolete",
     "Aucassin and Nicolete", "1887",
     "Aucassin and Nicolete, tr. Andrew Lang (1887)",
     "The Old French romance was composed in the twelfth or thirteenth century; Andrew Lang (1844–1912) published this translation in 1887. Public domain in the US and EU/UK.",
     "Andrew Lang", "1844–1912"),
    (1152, "volsunga-saga", "Anonymous (Norse)", "volsunga-saga",
     "The Story of the Volsungs (Volsunga Saga)", "1888",
     "The Story of the Volsungs, tr. Eiríkr Magnússon and William Morris (1888)",
     "The Völsunga saga was composed in thirteenth-century Iceland; Eiríkr Magnússon (1833–1913) and William Morris (1834–1896) published this translation in 1888. Public domain in the US and EU/UK.",
     "Eiríkr Magnússon; William Morris", "1833–1913; 1834–1896"),
    (3636, "nibelungenlied", "Anonymous (German)", "fall-of-the-nibelungs",
     "The Fall of the Nibelungs", "1897",
     "The Fall of the Nibelungs, tr. Margaret Armour (1897)",
     "The Middle High German epic was composed c.1200; Margaret Armour (1860–1943) published this translation in 1897. Public domain in the US and EU/UK.",
     "Margaret Armour", "1860–1943"),
    (5160, "mabinogion", "Anonymous (Welsh)", "mabinogion",
     "The Mabinogion", "1877",
     "The Mabinogion, tr. Lady Charlotte Schreiber (1877)",
     "The Welsh tales were composed in the medieval period; Lady Charlotte Schreiber (1812–1895) published this translation in 1877. Public domain in the US and EU/UK.",
     "Lady Charlotte Schreiber", "1812–1895"),
    (1004, "dante-alighieri", "Dante Alighieri", "divine-comedy-longfellow",
     "The Divine Comedy", "1867",
     "The Divine Comedy, tr. Henry Wadsworth Longfellow (1867)",
     "Dante Alighieri died 1321; Henry Wadsworth Longfellow (1807–1882) published this translation in 1867. Public domain in the US and EU/UK.",
     "Henry Wadsworth Longfellow", "1807–1882"),
    (1008, "dante-alighieri", "Dante Alighieri", "divine-comedy-cary",
     "The Divine Comedy", "1814",
     "The Divine Comedy, tr. Henry Francis Cary (1814)",
     "Dante Alighieri died 1321; Henry Francis Cary (1772–1844) published this translation in 1814. Public domain in the US and EU/UK.",
     "Henry Francis Cary", "1772–1844"),
    (392, "torquato-tasso", "Torquato Tasso", "jerusalem-delivered",
     "Jerusalem Delivered", "1600",
     "Jerusalem Delivered, tr. Edward Fairfax (1600)",
     "Torquato Tasso died 1595; Edward Fairfax (died 1635) published this translation in 1600. Public domain in the US and EU/UK.",
     "Edward Fairfax", "died 1635"),
    (615, "ludovico-ariosto", "Ludovico Ariosto", "orlando-furioso",
     "Orlando Furioso", "1823–1831",
     "Orlando Furioso, tr. William Stewart Rose (1823–1831)",
     "Ludovico Ariosto died 1533; William Stewart Rose (1775–1843) published this translation in 1823–1831. Public domain in the US and EU/UK.",
     "William Stewart Rose", "1775–1843"),
    (996, "miguel-de-cervantes", "Miguel de Cervantes", "don-quixote",
     "Don Quixote", "1885",
     "Don Quixote, tr. John Ormsby (1885)",
     "Miguel de Cervantes died 1616; John Ormsby (1829–1895) published this translation in 1885. Public domain in the US and EU/UK.",
     "John Ormsby", "1829–1895"),
    (5668, "arabian-nights", "Anonymous (Arabic)", "arabian-nights-scott",
     "The Arabian Nights Entertainments", "1811",
     "The Arabian Nights Entertainments, tr. Jonathan Scott (1811)",
     "The collection was compiled in the medieval Islamic world; Jonathan Scott (1754–1829) published this translation in 1811. Public domain in the US and EU/UK.",
     "Jonathan Scott", "1754–1829"),
    (5245, "tales-from-the-arabic", "Anonymous (Arabic)", "tales-from-the-arabic",
     "Tales from the Arabic", "1881–1884",
     "Tales from the Arabic, tr. John Payne (1881–1884)",
     "The tales derive from medieval Arabic collections; John Payne (1842–1916) published this translation in 1881–1884. Public domain in the US and EU/UK.",
     "John Payne", "1842–1916"),
    (17150, "hammurabi", "Hammurabi", "code-of-hammurabi",
     "The Oldest Code of Laws in the World", "1903",
     "The Code of Hammurabi, tr. C. H. W. Johns (1903)",
     "Hammurabi reigned c.1792–1750 BC; Claude Hermann Walter Johns (1857–1920) published this translation in 1903. Public domain in the US and EU/UK.",
     "C. H. W. Johns", "1857–1920"),
    (3330, "confucius", "Confucius", "analects",
     "The Analects of Confucius", "1893",
     "The Analects of Confucius, tr. James Legge (1893)",
     "Confucius died 479 BC; James Legge (1815–1897) published this translation in 1893. Public domain in the US and EU/UK.",
     "James Legge", "1815–1897"),
    (216, "laozi", "Laozi", "tao-teh-king",
     "The Tao Teh King", "1891",
     "The Tao Teh King, tr. James Legge (1891)",
     "Laozi traditionally flourished in the sixth century BC; James Legge (1815–1897) published this translation in 1891. Public domain in the US and EU/UK.",
     "James Legge", "1815–1897"),
    (2388, "bhagavad-gita", "Anonymous (Sanskrit)", "song-celestial",
     "The Song Celestial; or, Bhagavad-Gita", "1885",
     "The Song Celestial; or, Bhagavad-Gita, tr. Edwin Arnold (1885)",
     "The Bhagavad Gita was composed in antiquity; Edwin Arnold (1832–1904) published this translation in 1885. Public domain in the US and EU/UK.",
     "Edwin Arnold", "1832–1904"),
    (33815, "confucius", "Confucius", "wisdom-of-confucius",
     "The Wisdom of Confucius", "1900s",
     "The Wisdom of Confucius, tr. William Jennings (1900s)",
     "Confucius died 479 BC; William Jennings (1847–1927) published this translation in the early twentieth century. Public domain in the US and EU/UK.",
     "William Jennings", "1847–1927"),
    (44024, "sunzi-and-wu-qi", "Sunzi and Wu Qi", "book-of-war",
     "The Book of War", "1908",
     "The Book of War, tr. Everard Ferguson Calthrop (1908)",
     "Sunzi and Wu Qi flourished in the first millennium BC; Everard Ferguson Calthrop (1876–1915) published this translation in 1908. Public domain in the US and EU/UK.",
     "Everard Ferguson Calthrop", "1876–1915"),
    (40588, "somadeva", "Somadeva", "katha-sarit-sagara",
     "The Kathá Sarit Ságara", "1880–1884",
     "The Kathá Sarit Ságara, tr. C. H. Tawney (1880–1884)",
     "Somadeva flourished in eleventh-century Kashmir; Charles Henry Tawney (1838–1922) published this translation in 1880–1884. Public domain in the US and EU/UK.",
     "C. H. Tawney", "1838–1922"),
    (11738, "dandin", "Dandin", "hindoo-tales",
     "Hindoo Tales; or, The Adventures of Ten Princes", "1873",
     "Hindoo Tales, tr. P. W. Jacob (1873)",
     "Dandin flourished in seventh-century India; Philip Whittington Jacob (1805–1889) published this translation in 1873. Public domain in the US and EU/UK.",
     "P. W. Jacob", "1805–1889"),
    (14981, "benjamin-of-tudela", "Benjamin of Tudela", "itinerary",
     "The Itinerary of Benjamin of Tudela", "1907",
     "The Itinerary of Benjamin of Tudela, tr. Marcus Nathan Adler (1907)",
     "Benjamin of Tudela travelled in the twelfth century; Marcus Nathan Adler (1837–1911) published this translation in 1907. Public domain in the US and EU/UK.",
     "Marcus Nathan Adler", "1837–1911"),
    (246, "omar-khayyam", "Omar Khayyam", "rubaiyat",
     "The Rubaiyat of Omar Khayyam", "1859",
     "The Rubaiyat of Omar Khayyam, tr. Edward FitzGerald (1859)",
     "Omar Khayyam died 1131; Edward FitzGerald (1809–1883) published this translation in 1859. Public domain in the US and EU/UK.",
     "Edward FitzGerald", "1809–1883"),
    (10636, "marco-polo", "Marco Polo", "travels-volume-1",
     "The Travels of Marco Polo — Volume 1", "1903",
     "The Travels of Marco Polo, tr. Henry Yule, ed. Henri Cordier (1903)",
     "Marco Polo died 1324; Henry Yule (1820–1889) translated and Henri Cordier (1849–1925) edited this edition, published in 1903. Public domain in the US and EU/UK.",
     "Henry Yule; Henri Cordier (ed.)", "1820–1889; 1849–1925"),
    (12410, "marco-polo", "Marco Polo", "travels-volume-2",
     "The Travels of Marco Polo — Volume 2", "1903",
     "The Travels of Marco Polo, tr. Henry Yule, ed. Henri Cordier (1903)",
     "Marco Polo died 1324; Henry Yule (1820–1889) translated and Henri Cordier (1849–1925) edited this edition, published in 1903. Public domain in the US and EU/UK.",
     "Henry Yule; Henri Cordier (ed.)", "1820–1889; 1849–1925"),
    (7145, "egyptian-book-of-the-dead", "Anonymous (Ancient Egyptian)", "book-of-the-dead",
     "The Book of the Dead", "1895",
     "The Book of the Dead, tr. E. A. Wallis Budge (1895)",
     "The ancient Egyptian funerary text was compiled in the second millennium BC; Ernest Alfred Wallis Budge (1857–1934) published this translation in 1895. Public domain in the US and EU/UK.",
     "E. A. Wallis Budge", "1857–1934"),
]


def make_snapshot() -> dict:
    works = []
    for pg, aid, author, wid, title, year, edition, basis, translator, dates in PG:
        works.append({
            "id": f"pg{pg}",
            "author_id": aid,
            "author": author,
            "work_id": wid,
            "title": title,
            "language": "en",
            "source_id": "project-gutenberg",
            "variant_id": f"en-pg{pg}",
            "source_title": f"Project Gutenberg eBook #{pg}",
            "edition_title": edition,
            "translator": translator,
            "translator_dates": dates,
            "year": year,
            "source_kind": "project_gutenberg",
            "source_page": f"https://www.gutenberg.org/ebooks/{pg}",
            "source_url": f"https://www.gutenberg.org/ebooks/{pg}.txt.utf-8",
            "mirror_path": f"authors/{aid}/works/{wid}/project-gutenberg/en-pg{pg}.txt",
            "licence": "LicenseRef-Public-Domain",
            "credit": f"Project Gutenberg eBook #{pg}; public-domain English translation; PG License retained verbatim",
            "rights_basis": basis + " The Project Gutenberg e-text is used under the Project Gutenberg License, retained verbatim in the raw file.",
            "quality": "plain text (Project Gutenberg; transcription errors possible)",
            "notes": "Raw Project Gutenberg text kept verbatim, including its header and licence. Historical translation; editorial matter remains that of the PG source edition.",
            "bytes": 0,
            "sha256": "",
        })
    return {
        "collection_id": "world-literature",
        "collection_title": "World literature in English",
        "collection_description": "Public-domain English translations of medieval and world classics from Project Gutenberg: Beowulf, Song of Roland, Arthurian romances, Dante, Tasso, Ariosto, Cervantes, Arabian Nights, Hammurabi, Confucius, Laozi, Bhagavad Gita, Somadeva, Benjamin of Tudela, Omar Khayyam, Marco Polo and the Egyptian Book of the Dead.",
        "source": "Project Gutenberg",
        "checked": CHECKED,
        "note": "Public-domain English translations of medieval and world classics from Project Gutenberg. Translators' death dates were individually checked; raw files are mirrored verbatim with the PG License.",
        "works": works,
    }


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--output", default=os.path.join(ROOT, "build", "hf-crispfolio-sources"))
    args = ap.parse_args()
    snapshot = make_snapshot()
    os.makedirs(args.output, exist_ok=True)
    for w in snapshot["works"]:
        dest = os.path.join(args.output, w["mirror_path"])
        if os.path.exists(dest):
            cached = open(dest, "rb").read()
            w["bytes"] = len(cached)
            w["sha256"] = hashlib.sha256(cached).hexdigest()
            continue
        raw = base.fetch(w["source_url"])
        if b"Project Gutenberg" not in raw[:5000]:
            raise RuntimeError(f"not a Project Gutenberg text: {w['id']}")
        os.makedirs(os.path.dirname(dest), exist_ok=True)
        with open(dest, "wb") as f:
            f.write(raw)
        w["bytes"] = len(raw)
        w["sha256"] = hashlib.sha256(raw).hexdigest()
        print(f"{w['id']}: {len(raw)/1000:.0f} kB")
    with open(SNAPSHOT, "w", encoding="utf-8") as f:
        json.dump(snapshot, f, ensure_ascii=False, indent=2)
        f.write("\n")
    print(f"Mirrored {len(snapshot['works'])} world literature works, {sum(w['bytes'] for w in snapshot['works'])/1e6:.1f} MB")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
