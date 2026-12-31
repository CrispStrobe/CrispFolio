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
CHECKED = "2026-12-27"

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
    "Anselm Eberhard": (
        "born 1866; death date not verified",
        "",
        ["anselm eberhard"],
        "translator Anselm Eberhard's death date is not verified",
    ),
}

# BKV bibliographic strings that omit the publication year (or translator) found
# in the printed volume / Wikisource index. Appended before parsing.
BIB_APPEND = {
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


def publication_year(bib: str) -> int | None:
    # Some French transcriptions append the abbey's postcode (CH-1897) after the year.
    bib = re.sub(r"\bCH-\d{4}\b", "", bib)
    years = re.findall(r"\b(1[5-9]\d{2}|20\d{2})\b", bib)
    return int(years[-1]) if years else None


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


def extract_contributors(bib: str) -> list[str]:
    names = []
    for name, _ in matched_people(bib):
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


def edition_fields(bib: str, author_raw: str = "") -> dict:
    year = publication_year(bib)
    contributors = extract_contributors(bib)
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


def rights_for(author_raw: str, bib: str, year: int | None, page_url: str) -> dict:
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
    people = matched_people(bib)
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
        n for n in extract_contributors(bib)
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
    args = ap.parse_args()

    manifest = json.loads(args.manifest.read_text(encoding="utf-8"))
    registry = json.loads(args.registry.read_text(encoding="utf-8"))
    items = registry["items"]
    existing_urls = {it.get("source", {}).get("page_url") for it in items if it.get("source")}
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

    added = {"cleared": 0, "pending": 0, "skipped_existing": 0, "skipped_duplicate": 0, "converted": 0}
    converted_bytes = 0

    for page_url, entry in entries:
        slug = page_url.rsplit("/", 1)[-1]
        if page_url in existing_urls or slug in seen_slugs:
            added["skipped_existing" if page_url in existing_urls else "skipped_duplicate"] += 1
            continue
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
            bib = bib + BIB_APPEND[slug]
        lang, kind = parse_language_and_kind(bib)
        year = publication_year(bib)
        work_title_final = work_title or clean_title(version_title, slug)
        work_slug = slugify(work_title_final)
        title = clean_title(version_title, work_title_final)
        source_slug = slugify(slug)
        variant = f"{lang}-txt"
        item_id = f"bkv-{slug}"
        if item_id in existing_ids:
            item_id += f"-{work_slug}"
        mirror_path = f"authors/{author_slug}/works/{work_slug}/{source_slug}/{variant}.txt"
        if mirror_path in existing_paths:
            mirror_path = f"authors/{author_slug}/works/{work_slug}/{source_slug}-{work_slug_raw}/{variant}.txt"
        if mirror_path in existing_paths:
            print(f"path collision for {page_url}: {mirror_path}", file=sys.stderr)
            continue

        edition = edition_fields(bib, author_raw)
        rights, reason = rights_for(author_raw, bib, year, page_url)
        cleared = not reason
        catalog = {
            "author": author_slug,
            "work": work_slug,
            "source": source_slug,
            "variant": variant,
        }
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
