#!/usr/bin/env python3
"""Convert downloaded BKV EPUBs for the Hugging Face mirror and the app index.

Reads the manifest written by ``tool/download_bkv.py`` (default
``tool/bkv-sample/manifest.json``), converts every complete EPUB with the same
BKV-to-text function as the HF aggregation (``tool/aggregate_hf.py``), audits
its rights conservatively, and updates ``tool/hf_clearance.json``:

* cleared items get ``mirror=true`` and a plain-text file under
  ``OUT/authors/<author>/works/<work>/<source>/<variant>.txt``; their EPUB is
  copied to the source cache so ``tool/aggregate_hf.py`` can rebuild offline.
* pending/excluded items stay in the registry (for later review) with
  ``mirror=false`` and a reason. Nothing is written to the HF output for them.

The run is idempotent: existing registry entries whose page URL is already
present are left alone, so it can be re-run as the bulk download grows.

    python3 tool/import_bkv.py
    python3 tool/generate_works.py public-domain
"""

from __future__ import annotations

import argparse
import hashlib
import html
import json
import os
import re
import shutil
import sys
import unicodedata
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from aggregate_hf import epub_to_text  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
DEFAULT_MANIFEST = ROOT / "tool/bkv-sample/manifest.json"
DEFAULT_EPUB_DIR = ROOT / "tool/bkv-sample/epub"
DEFAULT_REGISTRY = ROOT / "tool/hf_clearance.json"
DEFAULT_OUTPUT = ROOT / "build/hf-crispfolio-sources"
DEFAULT_CACHE = ROOT / "build/hf-source-cache"
CHECKED = "2026-12-31"

AUTHORS = {
    "Alexander von Alexandrien": ("Alexander of Alexandria", "alexander-of-alexandria"),
    "Ambrosius von Mailand": ("Ambrose of Milan", "ambrose-of-milan"),
    "Apokryphe Literatur": ("Apocrypha", "apocrypha"),
    "Aristides von Athen": ("Aristides of Athens", "aristides-of-athens"),
    "Arnobius der Ältere": ("Arnobius of Sicca", "arnobius-of-sicca"),
    "Armenische Väter": ("Armenian Fathers", "armenian-fathers"),
    "Athanasius von Alexandrien": ("Athanasius of Alexandria", "athanasius-of-alexandria"),
    "Athenagoras von Athen": ("Athenagoras of Athens", "athenagoras-of-athens"),
    "Augustinus von Hippo": ("Augustine of Hippo", "augustine-of-hippo"),
}

LANGUAGES = {
    "Deutsch": "de",
    "Französisch": "fr",
    "Englisch": "en",
    "Lateinisch": "la",
    "Griechisch": "grc",
    "Italienisch": "it",
    "Koptisch": "cop",
}

# Contributors whose death date has been checked (GND/catalogue/authority record).
# A person verified here may be named in a 1901–1930 edition; the death date
# must place life+70 in the past (by 2026: died no later than 1955).
VERIFIED = {
    "Franz Xaver Schulte": ("1833–1891", "https://d-nb.info/gnd/1053537611", ["franz xaver schulte"]),
    "Johann Ev. Niederhuber": ("1870–1932", "https://d-nb.info/gnd/172285100", ["niederhuber"]),
    "Kaspar Julius": ("1867–1940", "https://d-nb.info/gnd/1125561971", ["kaspar julius"]),
    "Gerhard Rauschen": ("1854–1917", "https://d-nb.info/gnd/116366346", ["gerhard rauschen"]),
    "Richard C. Kukula": ("1862–1919", "https://d-nb.info/gnd/116851333", ["kukula"]),
    "Johannes Flemming": ("1859–1914", "https://d-nb.info/gnd/116613556", ["j. flemming", "johannes flemming"]),
    "Adolf von Harnack": ("1851–1930", "https://d-nb.info/gnd/118546058", ["adolf von harnack"]),
    "Simon Weber": ("1866–1929", "https://d-nb.info/gnd/117170844", ["simon weber"]),
    "Franz Anton von Besnard": ("1796–1854", "", ["franz anton von bernard", "franz anton von besnard"]),
    "Alfred Hoffmann": ("1883–1929", "https://katalog.bibliothek.kit.edu/bib/557651", ["alfred hofmann", "alfred hoffmann"]),
    "Émile Saisset": ("1814–1863", "https://d-nb.info/gnd/115596410", ["saisset"]),
    "Marc Citoleux": ("1870–1937", "https://d-nb.info/gnd/1055220410", ["citoleux"]),
    "Augustin Devoille": ("1807–1870", "https://d-nb.info/gnd/1224613872", ["devoille"]),
    "Joseph Fisch": ("19th century", "", ["jos. fisch", "joseph fisch", "jos fisch"]),
    "Anton Richard": ("19th century", "", ["anton richard"]),
    "Thomas Specht": ("1847–1918", "https://d-nb.info/gnd/119539438", ["thomas specht"]),
    "Franz Zeller": ("1879–1953", "", ["franz zeller"]),
    "Robert Arnauld d'Andilly": ("1589–1674", "", ["andilly"]),
    # Translators of the 1860s–1890s Oeuvres complètes de Saint Augustin (ed. Raulx).
    "Jean-Baptiste Raulx": ("19th century", "", ["raulx"]),
    "Abbé Burleraux": ("19th century", "", ["burleraux", "burlereaux"]),
    "Abbé Tassin": ("19th century", "", ["tassin"]),
    "Abbé Duchassaing": ("19th century", "", ["duchassaing"]),
    "M. Pichenet": ("19th century", "", ["pichenet"]),
    "Eugène Joly": ("19th century", "", ["eug. joly"]),
    "Abbé Leclerc": ("19th century", "", ["leclerc"]),
    "Abbé Fresnois": ("19th century", "", ["fresnois"]),
    "Abbé Pognon": ("19th century", "", ["pognon"]),
    "Jean-Joseph-François Poujoulat": ("1803–1871", "", ["poujoulat"]),
    "Abbé Hussenot": ("19th century", "", ["hussenot"]),
    "Abbé Joyeux": ("19th century", "", ["joyeux"]),
    "Abbé Aubert": ("19th century", "", ["aubert"]),
    "Abbé Bardot": ("19th century", "", ["bardot"]),
    "Abbé Defourny": ("19th century", "", ["defourny"]),
    "Abbé Collery": ("19th century", "", ["collery"]),
    "M. Thénard": ("19th century", "", ["thenard"]),
    "M. Baissey": ("19th century", "", ["baissey"]),
    "M. Moreau": ("19th century", "", ["moreau"]),
    "Adrien de Riancey": ("19th century", "", ["riancey"]),
    # BKV 1st/2nd series translators verified against GND or biographical reference works.
    "Pius Bihlmeyer": ("1876–1931", "https://d-nb.info/gnd/116180412", ["pius bihlmeyer"]),
    "Hermann Bourier": ("1871–1949", "https://de.wikipedia.org/wiki/Hermann_Bourier", ["hermann bourier"]),
    "Sebastian Euringer": ("1865–1943", "https://de.wikipedia.org/wiki/Sebastian_Euringer", ["sebastian euringer"]),
    "Andreas Seider": ("1857–1935", "https://d-nb.info/gnd/127975357", ["andreas seider"]),
    "Adolf Rücker": ("1880–1948", "https://d-nb.info/gnd/116673060", ["adolf rücker", "adolf ruecker"]),
    "Karl Weiß": ("1853–1931", "https://d-nb.info/gnd/124031781", ["karl weiß", "karl weiss"]),
    "Eugen Stolz": ("1875–1936", "https://d-nb.info/gnd/13947305X", ["eugen stolz"]),
    "Joseph Schäfers": ("1878–1916", "https://d-nb.info/gnd/174135386", ["joseph schäfers", "joseph schaefers"]),
    "Leopold Cohn": ("1856–1915", "https://d-nb.info/gnd/128190043", ["leopold cohn"]),
    "Josef Stiglmayr": ("1851–1934", "https://d-nb.info/gnd/12765237X", ["josef stiglmayr", "joseph stiglmayr"]),
    "Josef Jatsch": ("1870–1932", "https://d-nb.info/gnd/127477950", ["josef jatsch", "joseph jatsch"]),
    "Wenzel Stoderl": ("1881–1953", "https://d-nb.info/gnd/1012008304", ["wenzel stoderl"]),
    "Ernst Klebba": ("1871–1930", "https://d-nb.info/gnd/127573879", ["ernst klebba", "e. klebba"]),
    "K. A. Heinrich Kellner": ("1837–1915", "https://d-nb.info/gnd/116126213", ["kellner"]),
    "Konstantin Gutberlet": ("1837–1928", "https://d-nb.info/gnd/11943976X", ["konstantin gutberlet"]),
    "Konrad Preysing": ("1880–1950", "https://d-nb.info/gnd/118596497", ["konrad preysing"]),
    "Georg Böhmer": ("1875–1943", "https://d-nb.info/gnd/1124022325", ["g. böhmer", "georg böhmer"]),
    "Ludwig Schade": ("1879–1937", "https://d-nb.info/gnd/1047660849", ["ludwig schade"]),
    "Paul Koetschau": ("1857–1939", "https://d-nb.info/gnd/116302011", ["paul koetschau"]),
    "Oskar Braun": ("1862–1931", "https://gedsh.bethmardutho.org/Braun-Oskar", ["oskar braun"]),
    "Dionys Stiefenhofer": ("1881–1953", "https://d-nb.info/gnd/13579658X", ["dionys stiefenhofer", "dionys steinhofer"]),
    "E.-A. de Genoude": (
        "1792–1849",
        "https://d-nb.info/gnd/117536032",
        ["genoude"],
    ),
    "Theodor Schermann": (
        "1878–1922",
        "https://d-nb.info/gnd/117221295",
        ["theodor schermann", "th. schermann"],
    ),
}

# Contributors with a known obstacle. They make an item pending for now.
BLOCKED = {
    "Anton Stegmann": (
        "1885–1974",
        "https://d-nb.info/gnd/1031777202",
        ["anton stegmann"],
        "translator Anton Stegmann died 1974; EU/UK copyright through 2044",
    ),
    "Hans Mertel": (
        "born 1882; death date unknown",
        "",
        ["hans mertel"],
        "translator Hans Mertel's death date is not verified",
    ),
    "Sigisbert Mitterer": (
        "1891–1968",
        "https://d-nb.info/gnd/11706405X",
        ["mitterer"],
        "translator Sigisbert Mitterer died 1968; EU/UK copyright through 2038",
    ),
    "Johannes Chrysostomus Baur": (
        "1876–1962",
        "https://d-nb.info/gnd/127481125",
        ["joh. chrysostomus baur", "johannes chrysostomus baur", "chrysostomus baur"],
        "translator Johannes Chrysostomus Baur died 1962; EU/UK copyright through 2032",
    ),
    "Philipp Haeuser": (
        "1876–1960",
        "https://d-nb.info/gnd/131565842",
        ["philipp haeuser", "phil. häuser", "philipp hauser", "phil. hauser"],
        "translator Philipp Haeuser died 1960; EU/UK copyright through 2030",
    ),
    "Andreas Bigelmair": (
        "1873–1962",
        "https://d-nb.info/gnd/101082878",
        ["andreas bigelmair"],
        "contributor Andreas Bigelmair died 1962; EU/UK copyright through 2032",
    ),
    "Simon Landersdorfer": (
        "1880–1971",
        "https://d-nb.info/gnd/118726196",
        ["s. landersdorfer", "simon landersdorfer"],
        "translator Simon Landersdorfer died 1971; EU/UK copyright through 2041",
    ),
    "Leonhard Fendt": (
        "1881–1957",
        "https://d-nb.info/gnd/116462744",
        ["l. fendt", "leonhard fendt"],
        "translator Leonhard Fendt died 1957; EU/UK copyright through 2027",
    ),
    "Josef Hörmann": (
        "1888–1969 (linked GND) or 1881–1951 (conflicting GND); identity unresolved",
        "https://d-nb.info/gnd/1181396190",
        ["josef hörmann", "joseph hörmann"],
        "translator Josef Hörmann's identity is unresolved; linked GND 1181396190 gives death 1969 (EU/UK copyright through 2039), while GND 1055493719 gives 1881–1951",
    ),
    "Remigius Storf": (
        "death date unknown",
        "https://d-nb.info/gnd/127652663",
        ["remigius storf", "rem. storf"],
        "translator Remigius Storf's death date is not verified",
    ),
    "Stephan Krottenthaler": (
        "born 1874; death date unknown",
        "https://d-nb.info/gnd/127637826",
        ["stephan krottenthaler", "s. krottenthaler"],
        "translator Stephan Krottenthaler's death date is not verified",
    ),
    "A. Lucot": (
        "death date unknown",
        "",
        ["a. lucot", "arthur lucot"],
        "translator A. Lucot's death date is not verified",
    ),
    "Anselm Eberhard": (
        "born 1866; death date not verified",
        "",
        ["anselm eberhard", "p. a. eberhard"],
        "translator Anselm Eberhard's death date is not verified",
    ),
}

# BKV bibliographic strings that omit the publication year (or translator) found
# in the printed volume / Wikisource index. Appended before parsing.
BIB_APPEND = {
    "a-scapula": " Traduit par E.-A. de Genoude, 1852.",
    "conferences-entre-saint-augustin-et-le-manicheen-fortunat": " 1869.",
    "de-la-vie-bienheureuse": " 1864.",
    "methode-pour-enseigner-aux-catechumenes-les-elements-du-christianisme": " 1868.",
    "de-limmortalite-de-lame": " 1864.",
    "des-moeurs-de-leglise-catholique-et-des-moeurs-des-manicheens": (
        " Traduction de M. l'abbé BURLERAUX. 1864."
    ),
    "traite-de-la-musique": " 1864.",
    "de-lordre": " 1864.",
    "de-la-trinite": " 1868.",
    "traites-sur-lepitre-de-saint-jean-aux-parthes": " 1872.",
    "les-soliloques": " 1864.",
}

# Printed-edition metadata missing or abbreviated in the BKV reference.
EDITION_OVERRIDES = {
    "a-scapula": "Tertullien, À Scapula (traduction E.-A. de Genoude, 1852)",
}

# Works whose underlying edition is public domain but whose BKV transcription
# adds modern editorial material needing separate review.
EDITORIAL_HOLDS = {
    "de-loraison-dominicale-2": (
        "Underlying 1852 Genoude translation is public domain, but the BKV text contains "
        "two modern [Note d’Internet] annotations; modern editorial contribution needs review."
    ),
}

# Volume-level translators omitted from individual BKV version references.
# Keys are matched case-insensitively against the full bibliographic string.
VOLUME_CONTRIBUTORS = [
    ("Bibliothek der Kirchenväter, 1. Reihe, Band 20", ["Pius Bihlmeyer"]),
    ("Bibliothek der Kirchenväter, 1. Reihe, Band 37", ["Sebastian Euringer"]),
    ("Bibliothek der Kirchenväter, 1. Reihe, Band 46", ["Anton Stegmann"]),
    ("Bibliothek der Kirchenväter, 1. Reihe, Band 47", ["Anton Stegmann"]),
    ("Bibliothek der Kirchenväter, 1. Reihe, Band 49", ["Sigisbert Mitterer"]),
    ("Bibliothek der Kirchenväter, 1. Reihe, Band 56", ["Karl Weiß", "Eugen Stolz"]),
    ("Bibliothek der Kirchenväter, 1. Reihe, Band 59", ["Philipp Haeuser"]),
    ("Bibliothek der Kirchenväter, 1. Reihe, Band 61", ["Adolf Rücker"]),
    ("Die Werke Philos von Alexandria. Erster Teil", ["Leopold Cohn"]),
]

# Per-work contributor corrections where the BKV volume reference names the
# volume's main translator/editor but the individual item has a different author.
# Keys are BKV version slugs (registry IDs without the ``bkv-`` prefix).
CONTRIBUTOR_OVERRIDES = {
    # Band 5 (Griechische Liturgien, 1912): Storf translated the liturgies;
    # Schermann wrote the introductions; Krottenthaler translated Palladius
    # and Gerontius. BKV attributes the latter to Storf by volume.
    "das-leben-der-heiligen-melania-bkv": ["Stephan Krottenthaler"],
    "einleitung-zur-vita-der-melania": ["Stephan Krottenthaler"],
    "leben-der-vater-bkv": ["Stephan Krottenthaler"],
    "einleitung-zur-historia-lausiaca": ["Stephan Krottenthaler"],
    "das-achte-buch-der-apostolischen-konstitutionen-bkv": ["Remigius Storf"],
    "die-griechische-jakobusliturgie-bkv": ["Remigius Storf"],
    "die-griechische-markusliturgie-bkv": ["Remigius Storf"],
    "die-messe-der-vorgeheiligten-elemente-bkv": ["Remigius Storf"],
    "das-euchologium-des-serapion-bkv": ["Remigius Storf"],
    "die-griechische-basiliusliturgie-bkv": ["Remigius Storf"],
    "die-griechische-chrysostomusliturgie-bkv": ["Remigius Storf"],
    "messe-der-sog-agyptischen-kirchenordnung-saec-ii-iii-bkv": ["Remigius Storf"],
    "messe-des-liturgischen-papyrus-saec-ii-bkv": ["Remigius Storf"],
    "einleitung-zu-den-liturgen": ["Remigius Storf", "Theodor Schermann"],
    "einleitung-das-achte-buch-der-apostolischen-konstitutionen": ["Theodor Schermann"],
    "einleitung-die-griechische-jakobusliturgie": ["Theodor Schermann"],
    "einleitung-die-griechische-markusliturgie": ["Theodor Schermann"],
    "einleitung-die-kleinasiatisch-byzantinischen-liturgien": ["Theodor Schermann"],
    "einleitung-die-orientalische-messe-der-vorgeheiligten-elemente": ["Theodor Schermann"],
    "einleitung-syrische-liturgien": ["Theodor Schermann"],
    "einleitung-zu-den-griechischen-liturgien": ["Theodor Schermann"],
    "einleitung-das-euchologium-des-bischofs-serapion-von-thmuis": ["Theodor Schermann"],
    "einleitung-die-griechische-basiliusliturgie": ["Theodor Schermann"],
    "einleitung-die-griechische-chrysostomusliturgie": ["Theodor Schermann"],
    "einleitung-agyptische-liturgien": ["Theodor Schermann"],
    "histoire-lausiaque-vies-dascetes-et-de-peres-du-desert": ["A. Lucot"],
}

# Editions whose translator is not in the BKV bibliographic string.
VOLUME_BLOCKS = [
    (
        "Athanasius Band 1; Bibliothek der Kirchenväter, 1. Reihe, Band 13",
        "band 13 translators include Anton Stegmann (1885–1974) and Hans Mertel (death date unknown)",
    ),
    (
        "Bibliothek der Kirchenväter, 1. Reihe, Band 13, 1913",
        "band 13 translators include Anton Stegmann (1885–1974) and Hans Mertel (death date unknown)",
    ),
    (
        "Des heiligen Kirchenvaters Aurelius Augustinus ausgewählte Schriften Bd. 8; Bibliothek der Kirchenväter, 1. Reihe, Band 49",
        "translator Sigisbert Mitterer (1891–1968); EU/UK copyright through 2038",
    ),
    (
        "Basilius des Grossen ausgewählte Schriften Bd. 2; Bibliothek der Kirchenväter, 1. Reihe, Band 47",
        "translator Anton Stegmann (1885–1974); EU/UK copyright through 2044",
    ),
]


def slugify(value: str, limit: int = 80) -> str:
    value = unicodedata.normalize("NFKD", value)
    value = "".join(c for c in value if not unicodedata.combining(c))
    value = value.lower()
    value = value.replace("ß", "ss").replace("ø", "o").replace("æ", "ae")
    value = re.sub(r"[^a-z0-9]+", "-", value).strip("-")
    if len(value) > limit:
        value = value[:limit].rsplit("-", 1)[0]
    return value or "untitled"


def author_identity(raw: str) -> tuple[str, str]:
    key = (raw or "").strip()
    stem = re.sub(r"\s+\d{2,4}-\d{2,4}$", "", key).strip()
    if key in AUTHORS:
        return AUTHORS[key]
    if stem in AUTHORS:
        return AUTHORS[stem]
    return stem or key, slugify(stem or key)


def parse_language_and_kind(bib: str) -> tuple[str, str]:
    m = re.search(r"\((Translation|Commentary|Edition),\s*([^)]+)\)\s*$", bib)
    if not m:
        return "de", "translation"
    kind = m.group(1).lower()
    lang = LANGUAGES.get(m.group(2).strip(), "de")
    return lang, kind


ROMAN_RE = re.compile(r"M{0,3}(CM|CD|D?C{0,3})(XC|XL|L?X{0,3})(IX|IV|V?I{0,3})")


def roman_year(token: str) -> int | None:
    if not token or not ROMAN_RE.fullmatch(token):
        return None
    values = {"I": 1, "V": 5, "X": 10, "L": 50, "C": 100, "D": 500, "M": 1000}
    total = 0
    prev = 0
    for ch in reversed(token):
        val = values[ch]
        total += -val if val < prev else val
        prev = max(prev, val)
    return total


def publication_year(bib: str) -> int | None:
    # Some French transcriptions append the abbey's postcode (CH-1897) after the year.
    bib = re.sub(r"\bCH-\d{4}\b", "", bib)
    # Modern BKV transcriptions of Genoude's translation append the transcription
    # year (2002–2005); use the underlying printed translation year instead.
    genoude = re.search(r"de Genoude[^0-9]{0,40}\b(18\d{2})\b", bib, re.I)
    if genoude:
        return int(genoude.group(1))
    years = re.findall(r"\b(1[5-9]\d{2}|20\d{2})\b", bib)
    if years:
        return int(years[-1])
    # The 1838 Paris edition of Jérôme prints its year as MDCCCXXXVIII.
    roman_years = [
        year for token in re.findall(r"\b[IVXLCDM]{4,15}\b", bib)
        if 1400 <= (year := roman_year(token) or 0) <= 2030
    ]
    return roman_years[-1] if roman_years else None


def matched_people(bib: str) -> list[tuple[str, tuple[str, str, list[str]]]]:
    low = bib.lower()
    found = []
    for name, info in VERIFIED.items():
        if any(alias in low for alias in info[2]):
            found.append((name, info))
    for name, info in BLOCKED.items():
        alias = info[2]
        if any(a in low for a in alias):
            found.append((name, info))
    return found


def volume_contributors(bib: str) -> list[str]:
    low = bib.lower()
    names = []
    for marker, contributors in VOLUME_CONTRIBUTORS:
        if marker.lower() in low:
            for name in contributors:
                if name not in names:
                    names.append(name)
    return names


def all_people(bib: str, slug: str = "") -> list[tuple[str, tuple[str, str, list[str]]]]:
    if slug in CONTRIBUTOR_OVERRIDES:
        people = []
        for name in CONTRIBUTOR_OVERRIDES[slug]:
            info = VERIFIED.get(name) or BLOCKED.get(name)
            if info:
                people.append((name, info))
        return people
    people = list(matched_people(bib))
    seen = {name for name, _ in people}
    for name in volume_contributors(bib):
        if name in seen:
            continue
        if name in VERIFIED:
            people.append((name, VERIFIED[name]))
            seen.add(name)
        elif name in BLOCKED:
            people.append((name, BLOCKED[name]))
            seen.add(name)
    return people


def extract_contributors(bib: str, slug: str = "") -> list[str]:
    if slug in CONTRIBUTOR_OVERRIDES:
        return list(CONTRIBUTOR_OVERRIDES[slug])
    names = []
    for name, _ in all_people(bib, slug):
        if name not in names:
            names.append(name)
    for name in volume_contributors(bib):
        if name not in names:
            names.append(name)
    # Keep unnamed 19th-century translators visible when the patterns identify them.
    if not names:
        for pat in [
            r"(?:übersetzt|übers\.?|übersetzung)(?:\s+und\s+(?:eingeleitet|erläutert))?\s+(?:von|durch)\s+([^.;()/]+)",
            r"Traduction\s+(?:de|par)\s+([^.;()]+)",
            r"[Tt]raduit(?:e|s)?\s+par\s+([^.;()]+)",
            r"[Tt]raduites?\s+par\s+([^.;()]+)",
            r"l[’']œuvre de\s+([^.;()]+)",
            r"due à\s+([^.;()]+)",
        ]:
            for m in re.finditer(pat, bib, re.I):
                name = re.sub(r"\s+", " ", m.group(1)).strip(" .,")
                name = re.sub(r"^(?:M\.|MM\.|Dr\.|P\.)\s*", "", name).strip()
                if name and len(name) < 80 and name not in names:
                    names.append(name)
                break
            if names:
                break
    return names


def edition_fields(bib: str, author_raw: str = "", slug: str = "") -> dict:
    year = publication_year(bib)
    contributors = extract_contributors(bib, slug)
    edition = None
    m = re.search(r"([^()]*Bibliothek der Kirchenväter[^()]*)", bib)
    if m:
        edition = m.group(1).strip(" ;,.")
    else:
        m = re.search(r"(Sämmtliche[^()]*Kirchen[- ]Väter[^()]*)", bib)
        if m:
            edition = m.group(1).strip(" ;,.")
    if not edition:
        if "Oeuvres complètes" in bib or "Oeuvres Complètes" in bib or "OEUVRES COMPLÈTES" in bib:
            edition = "Oeuvres complètes de Saint Augustin (Raulx)"
        elif "Ein jüdisch-christliches Psalmbuch" in bib:
            edition = "Ein jüdisch-christliches Psalmbuch aus dem ersten Jahrhundert (TU 35/4)"
        elif "Arnobius" in bib:
            edition = "Des Afrikaner's Arnobius sieben Bücher wider die Heiden"
        elif "Les Vies des saints Pères" in bib:
            edition = "Les Vies des saints Pères"
        elif "Les confessions de Saint Augustin" in bib:
            edition = "Les confessions de Saint Augustin (trad. Moreau)"
        elif "Augustinus" in author_raw and year is not None and year <= 1905:
            edition = "Oeuvres complètes de Saint Augustin (Raulx)"
    if not edition:
        # Fallback: the reference without its trailing type marker, kept short.
        edition = re.sub(r"\s*\((?:Translation|Commentary|Edition),[^)]*\)\s*$", "", bib).strip()
        edition = re.split(r"\s+In\s+", edition)[0].strip(" .;,")
        if len(edition) > 140:
            edition = edition[:137].rstrip() + "…"
    publisher = None
    place = None
    if "Kösel" in bib or "Bibliothek der Kirchenväter" in bib:
        publisher = "J. Kösel & F. Pustet" if ("Pustet" in bib or (year or 0) >= 1925) else "J. Kösel"
        place = "München" if "München :" in bib or (year or 0) >= 1911 else "Kempten; München"
        if "J. Kösel & F. Pustet" in bib:
            publisher = "J. Kösel & F. Pustet"
        elif re.search(r"J\.\s*Kösel", bib):
            publisher = "J. Kösel"
    elif "Guérin" in bib or "Bar-Le-Duc" in bib or "Bar-le-Duc" in bib or (
        "Augustinus" in author_raw and edition.startswith("Oeuvres complètes de Saint Augustin")
    ):
        publisher = "L. Guérin & Cie"
        place = "Bar-le-Duc"
    elif "Landshut" in bib:
        publisher = "v. Vogel'sche Verlagsbuchhandlung"
        place = "Landshut"
    elif "Leipzig" in bib:
        place = "Leipzig"
    elif "Louis Josse" in bib or "Chez Louis Josse" in bib:
        publisher = "Louis Josse"
        place = "Paris"
    elif "Paris" in bib:
        place = "Paris"
    contributor_dates = []
    for name in contributors:
        info = VERIFIED.get(name)
        if info and info[0] not in contributor_dates:
            contributor_dates.append(f"{name} ({info[0]})")
    return {
        "translator": ", ".join(contributors) if contributors else None,
        "translator_dates": "; ".join(contributor_dates) if contributor_dates else None,
        "editor": None,
        "editor_dates": None,
        "publisher": publisher,
        "place": place,
        "year": str(year) if year else None,
        "edition": edition,
    }


def rights_for(author_raw: str, bib: str, year: int | None, page_url: str, slug: str = "") -> dict:
    evidence = [page_url, "https://bkv.unifr.ch/about/copyrights"]
    base = {
        "us_public_domain": None,
        "eu_uk_public_domain": None,
        "license": "not cleared",
        "basis": "",
        "checked": CHECKED,
        "evidence": evidence,
    }
    if year is None:
        return {
            **base,
            "basis": "Publication year missing from the BKV bibliographic reference; hold for review.",
        }, "Publication year missing from BKV metadata."
    if year >= 1931:
        return {
            **base,
            "basis": f"Published {year}; US copyright not expired (pre-1931 required in 2026).",
        }, f"Published {year}; US copyright in force."
    for marker, reason in VOLUME_BLOCKS:
        if marker in bib:
            return {
                **base,
                "basis": f"Published {year}, but {reason}.",
            }, f"{reason}."
    people = all_people(bib, slug)
    blocked = [(name, info) for name, info in people if name in BLOCKED]
    if blocked:
        name, info = blocked[0]
        dates, gnd, _aliases, reason = info
        if gnd:
            evidence.append(gnd)
        return {
            **base,
            "basis": f"Published {year}; {reason} ({dates}).",
        }, f"{reason}."
    verified = [(name, info) for name, info in people if name in VERIFIED]
    for name, info in verified:
        dates, gnd, _aliases = info
        if gnd:
            evidence.append(gnd)
    if year <= 1900:
        names = [name for name, _ in verified]
        detail = (
            "translator(s): " + ", ".join(f"{n} ({VERIFIED[n][0]})" for n in names)
            if names
            else "19th-century translation/edition; anonymous or collective volume"
        )
        return {
            **base,
            "us_public_domain": True,
            "eu_uk_public_domain": True,
            "license": "BKV site statement (no formal licence); underlying edition public domain",
            "basis": (
                f"Published {year}; {detail}. US: pre-1931 publication. "
                "EU/UK: life+70 or 70 years from publication expired. "
                "BKV site says texts are free to use with source note."
            ),
        }, ""
    names = [name for name, _ in verified]
    if not names:
        return {
            **base,
            "basis": (
                f"Published {year}; no named translator/editor in the BKV reference and "
                "contributors could not be verified."
            ),
        }, "Translator/editor death dates not verified."
    # Every named contributor must be verified and not blocked; unknown co-contributors
    # in a volume reference make it pending.
    named_ok = ", ".join(f"{n} ({VERIFIED[n][0]})" for n in names)
    unknown_people = [
        n for n in extract_contributors(bib, slug)
        if n not in VERIFIED and n not in BLOCKED
    ]
    # Only 20th-century items reach here; unknown co-contributors are a risk.
    if unknown_people:
        return {
            **base,
            "basis": (
                f"Published {year}; verified contributors: {named_ok}; "
                f"unverified: {', '.join(unknown_people)}."
            ),
        }, "Some translators/editors not verified."
    return {
        **base,
        "us_public_domain": True,
        "eu_uk_public_domain": True,
        "license": "BKV site statement (no formal licence); underlying edition public domain",
        "basis": (
            f"Published {year}; translator(s): {named_ok}. US: pre-1931 publication. "
            "EU/UK: life+70 expired. BKV site says texts are free to use with source note."
        ),
    }, ""


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def clean_title(title: str | None, fallback: str) -> str:
    text = (title or "").strip()
    text = re.sub(r"\s*\((?:BKV|SWKV)\)\s*$", "", text).strip()
    return text or fallback


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--manifest", type=Path, default=DEFAULT_MANIFEST)
    ap.add_argument("--epub-dir", type=Path, default=DEFAULT_EPUB_DIR)
    ap.add_argument("--registry", type=Path, default=DEFAULT_REGISTRY)
    ap.add_argument("--output", type=Path, default=DEFAULT_OUTPUT)
    ap.add_argument("--cache", type=Path, default=DEFAULT_CACHE)
    ap.add_argument("--dry-run", action="store_true")
    ap.add_argument(
        "--refresh-pending",
        action="store_true",
        help="Re-evaluate existing pending BKV entries against the current clearance policy.",
    )
    args = ap.parse_args()

    manifest = json.loads(args.manifest.read_text(encoding="utf-8"))
    registry = json.loads(args.registry.read_text(encoding="utf-8"))
    items = registry["items"]
    existing_by_url = {
        it.get("source", {}).get("page_url"): it for it in items if it.get("source")
    }
    existing_urls = set(existing_by_url)
    existing_ids = {it["id"] for it in items}
    existing_paths = {it.get("mirror_path") for it in items if it.get("mirror_path")}
    seen_slugs: set[str] = set()
    existing_bkv_slugs = {
        it["source"]["page_url"].rsplit("/", 1)[-1]
        for it in items
        if it.get("source", {}).get("kind", "").startswith("bkv")
    }
    seen_slugs.update(existing_bkv_slugs)

    # Deterministic order from the manifest's works-listing order.
    order = [u for u, _w, _v in manifest.get("version_list", [])]
    rank = {u: i for i, u in enumerate(order)}
    entries = sorted(
        (
            (u, e)
            for u, e in manifest.get("versions", {}).items()
            if e.get("downloaded", {}).get("epub")
        ),
        key=lambda pair: (rank.get(pair[0], 10**9), pair[0]),
    )

    added = {
        "cleared": 0,
        "pending": 0,
        "skipped_existing": 0,
        "skipped_duplicate": 0,
        "converted": 0,
        "refreshed_pending": 0,
        "newly_cleared": 0,
    }
    converted_bytes = 0

    for page_url, entry in entries:
        slug = page_url.rsplit("/", 1)[-1]
        existing = existing_by_url.get(page_url)
        if existing is not None:
            if existing.get("status") != "pending" or not args.refresh_pending:
                added["skipped_existing"] += 1
                continue
        elif slug in seen_slugs:
            added["skipped_duplicate"] += 1
            continue
        else:
            seen_slugs.add(slug)
        work_slug_raw = page_url.split("/works/", 1)[1].split("/versions/", 1)[0]
        epub_info = entry["downloaded"]["epub"]
        local = args.manifest.parent / epub_info["path"]
        if not local.exists():
            local = args.epub_dir / local.name
        if not local.exists():
            print(f"missing EPUB for {page_url}: {epub_info['path']}", file=sys.stderr)
            continue
        src_sha = sha256_file(local)
        src_bytes = local.stat().st_size
        if epub_info.get("sha256") and epub_info["sha256"] != src_sha:
            print(f"source hash mismatch for {page_url}", file=sys.stderr)
            continue

        author_raw = entry.get("author") or "Unknown"
        author, author_slug = author_identity(author_raw)
        work_title = (entry.get("work_title") or "").strip()
        version_title = entry.get("version_title")
        if work_title.lower() == "none":
            work_title = ""
        bib = entry.get("bibliographic") or ""
        if slug in BIB_APPEND:
            marker = re.search(r"\s*\((?:Translation|Commentary|Edition),[^)]*\)\s*$", bib)
            if marker:
                bib = bib[: marker.start()].rstrip() + BIB_APPEND[slug] + " " + bib[marker.start() :].lstrip()
            else:
                bib = bib + BIB_APPEND[slug]
        lang, kind = parse_language_and_kind(bib)
        year = publication_year(bib)
        work_title_final = work_title or clean_title(version_title, slug)
        work_slug = slugify(work_title_final)
        title = clean_title(version_title, work_title_final)
        source_slug = slugify(slug)
        variant = f"{lang}-txt"
        item_id = existing["id"] if existing is not None else f"bkv-{slug}"
        if existing is None and item_id in existing_ids:
            item_id += f"-{work_slug}"
        if existing is not None and existing.get("catalog"):
            catalog = existing["catalog"]
        else:
            catalog = {
                "author": author_slug,
                "work": work_slug,
                "source": source_slug,
                "variant": variant,
            }
        mirror_path = f"authors/{catalog['author']}/works/{catalog['work']}/{catalog['source']}/{catalog['variant']}.txt"
        if existing is not None and existing.get("mirror_path"):
            mirror_path = existing["mirror_path"]
        elif mirror_path in existing_paths:
            mirror_path = f"authors/{catalog['author']}/works/{catalog['work']}/{catalog['source']}-{work_slug_raw}/{catalog['variant']}.txt"
        if mirror_path in existing_paths and existing is None:
            print(f"path collision for {page_url}: {mirror_path}", file=sys.stderr)
            continue

        edition = edition_fields(bib, author_raw, slug)
        if slug in EDITION_OVERRIDES:
            edition["edition"] = EDITION_OVERRIDES[slug]
        rights, reason = rights_for(author_raw, bib, year, page_url, slug)
        if slug in EDITORIAL_HOLDS:
            reason = EDITORIAL_HOLDS[slug]
            rights = {
                **rights,
                "us_public_domain": None,
                "eu_uk_public_domain": None,
                "license": "not cleared",
                "basis": reason,
            }
        cleared = not reason

        if existing is not None:
            old_reason = existing.get("mirror_reason")
            existing["edition"] = edition
            existing["rights"] = rights
            existing["mirror_reason"] = "" if cleared else reason
            added["refreshed_pending"] += 1
            if not cleared:
                existing["status"] = "pending"
                existing["mirror"] = False
                existing["mirror_path"] = None
                existing["mirror_bytes"] = 0
                added["pending"] += 1
                if reason != old_reason:
                    print(f"PENDING {item_id}: {reason}")
                continue
            header = (
                f"Source: Bibliothek der Kirchenväter, {page_url}\n"
                "Text converted from the BKV EPUB. The BKV asks users to name the source "
                "and report corrections back to the BKV.\n\n"
            )
            try:
                text = epub_to_text(str(local), header)
            except Exception as e:  # noqa: BLE001
                print(f"conversion failed for {page_url}: {e}", file=sys.stderr)
                continue
            data = text.encode("utf-8")
            existing["status"] = "cleared"
            existing["mirror"] = True
            existing["mirror_path"] = mirror_path
            existing["mirror_bytes"] = len(data)
            existing["catalog"] = catalog
            existing["source"] = {
                "kind": "bkv_epub",
                "id": item_id,
                "page_url": page_url,
                "download_url": epub_info["url"],
                "sha256": src_sha,
                "bytes": src_bytes,
            }
            existing["quality"] = "digital transcription (BKV; not proofread)"
            existing["notes"] = (
                "BKV EPUB converted to plain text. BKV asks users to name the source and contribute corrections."
            )
            if kind == "commentary":
                existing["notes"] += " Introduction/commentary from the same BKV volume."
            if not args.dry_run:
                dest = args.output / mirror_path
                dest.parent.mkdir(parents=True, exist_ok=True)
                dest.write_bytes(data)
                args.cache.mkdir(parents=True, exist_ok=True)
                cache_name = re.sub(r"[^A-Za-z0-9_.-]", "_", item_id) + ".epub"
                shutil.copyfile(local, args.cache / cache_name)
                existing_paths.add(mirror_path)
                registry["metadata"]["checked"] = CHECKED
            added["converted"] += 1
            added["cleared"] += 1
            added["newly_cleared"] += 1
            converted_bytes += len(data)
            continue

        notes = "BKV EPUB converted to plain text. BKV asks users to name the source and contribute corrections."
        if kind == "commentary":
            notes += " Introduction/commentary from the same BKV volume."
        item = {
            "id": item_id,
            "status": "cleared" if cleared else "pending",
            "mirror": cleared,
            "author": author,
            "attribution": "traditional" if author == "Apocrypha" else "authentic",
            "title": title,
            "work_title": work_title_final,
            "language": lang,
            "text_type": kind,
            "works": [work_title_final],
            "edition": edition,
            "source": {
                "kind": "bkv_epub",
                "id": item_id,
                "page_url": page_url,
                "download_url": epub_info["url"],
                "sha256": src_sha,
                "bytes": src_bytes,
            },
            "rights": rights,
            "quality": "digital transcription (BKV; not proofread)",
            "notes": notes,
            "mirror_path": mirror_path if cleared else None,
            "mirror_reason": "" if cleared else reason,
            "mirror_bytes": 0,
            "catalog": catalog,
        }

        if cleared:
            header = (
                f"Source: Bibliothek der Kirchenväter, {page_url}\n"
                "Text converted from the BKV EPUB. The BKV asks users to name the source "
                "and report corrections back to the BKV.\n\n"
            )
            try:
                text = epub_to_text(str(local), header)
            except Exception as e:  # noqa: BLE001
                print(f"conversion failed for {page_url}: {e}", file=sys.stderr)
                continue
            data = text.encode("utf-8")
            item["mirror_bytes"] = len(data)
            if not args.dry_run:
                dest = args.output / mirror_path
                dest.parent.mkdir(parents=True, exist_ok=True)
                dest.write_bytes(data)
                args.cache.mkdir(parents=True, exist_ok=True)
                cache_name = re.sub(r"[^A-Za-z0-9_.-]", "_", item_id) + ".epub"
                shutil.copyfile(local, args.cache / cache_name)
            added["converted"] += 1
            converted_bytes += len(data)
            added["cleared"] += 1
        else:
            added["pending"] += 1
            print(f"PENDING {item_id}: {reason}")

        if not args.dry_run:
            items.append(item)
            existing_urls.add(page_url)
            existing_ids.add(item_id)
            if cleared:
                existing_paths.add(mirror_path)
            registry["metadata"]["checked"] = CHECKED

    if not args.dry_run:
        registry["metadata"]["checked"] = CHECKED
        args.registry.write_text(
            json.dumps(registry, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
        )
    print(
        json.dumps(
            {**added, "converted_mb": round(converted_bytes / 1e6, 2)},
            ensure_ascii=False,
        )
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
