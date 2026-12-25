#!/usr/bin/env python3
"""Mirror public-domain philosophical translations: Project Gutenberg and
Schleiermacher's German Plato (Internet Archive OCR).

    python3 tool/mirror_philosophy.py --output build/hf-crispfolio-sources

Each work is checked here for public-domain status (translator death and
publication date, or Project Gutenberg's e-text licence) and the raw source is
mirrored verbatim.  The snapshot with per-item clearance is
tool/philosophy_works.json.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import sys
import time
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SNAPSHOT = os.path.join(ROOT, "tool", "philosophy_works.json")
USER_AGENT = "CrispFolio-mirror/1.0 (https://github.com/CrispStrobe/CrispFolio)"
CHECKED = "2026-12-25"

PG = [
    # pg, author_id, author, work_id, title, translator, translator_dates,
    # translation_year, basis
    (1974, "aristotle", "Aristotle", "poetics", "Poetics",
     "S. H. Butcher (Samuel Henry Butcher)", "1850–1910", "1895",
     "S. H. Butcher died 1910; translation first published 1895. Public domain in the US (pre-1931) and EU/UK (life+70 expired 1980)."),
    (6762, "aristotle", "Aristotle", "politics", "Politics: A Treatise on Government",
     "William Ellis", "1730–1801", "1778",
     "William Ellis died 1801; translation first published 1778. Public domain in the US and EU/UK."),
    (26095, "aristotle", "Aristotle", "athenian-constitution", "The Athenian Constitution",
     "Frederic G. Kenyon", "1863–1952", "1891",
     "Frederic G. Kenyon died 1952; translation first published 1891. Public domain in the US (pre-1931) and EU/UK (life+70 expired 2022)."),
    (10661, "epictetus", "Epictetus", "discourses-and-encheiridion", "A Selection from the Discourses of Epictetus with the Encheiridion",
     "George Long", "1800–1879", "1877",
     "George Long died 1879; translation first published 1877. Public domain in the US and EU/UK (life+70 expired 1949)."),
    (6920, "marcus-aurelius", "Marcus Aurelius", "meditations", "Thoughts of Marcus Aurelius (Meditations)",
     "George Long", "1800–1879", "1862",
     "George Long died 1879; translation first published 1862. Public domain in the US and EU/UK (life+70 expired 1949)."),
    (3794, "seneca", "Seneca", "de-beneficiis", "On Benefits",
     "Aubrey Stewart", "1844–1918", "1887",
     "Aubrey Stewart died 1918; translation first published 1887. Public domain in the US (pre-1931) and EU/UK (life+70 expired 1988)."),
    (64576, "seneca", "Seneca", "minor-dialogues", "Minor Dialogues, Together With the Dialogue on Clemency",
     "Aubrey Stewart", "1844–1918", "1889",
     "Aubrey Stewart died 1918; translation first published 1889. Public domain in the US (pre-1931) and EU/UK (life+70 expired 1988)."),
    (785, "lucretius", "Lucretius", "de-rerum-natura", "On the Nature of Things",
     "William Ellery Leonard", "1876–1944", "1916",
     "William Ellery Leonard died 1944; translation first published 1916. Public domain in the US (pre-1931) and EU/UK (life+70 expired 2014)."),
    (59, "descartes", "René Descartes", "discourse-on-method", "Discourse on the Method of Rightly Conducting One's Reason",
     "John Veitch", "1829–1894", "1850",
     "John Veitch died 1894; translation first published 1850. Public domain in the US and EU/UK (life+70 expired 1964)."),
    (4391, "descartes", "René Descartes", "principles-of-philosophy", "Selections from the Principles of Philosophy",
     "John Veitch", "1829–1894", "1850–1901",
     "John Veitch died 1894; his selection from the Principles was published in the 19th century. Public domain in the US and EU/UK (life+70 expired 1964)."),
    (3800, "spinoza", "Benedictus de Spinoza", "ethics", "Ethics",
     "R. H. M. Elwes (Robert Harvey Monro Elwes)", "1853–1892", "1883",
     "R. H. M. Elwes died 1892; translation first published 1883. Public domain in the US and EU/UK (life+70 expired 1962)."),
    (1016, "spinoza", "Benedictus de Spinoza", "tractatus-de-intellectus-emendatione", "On the Improvement of the Understanding",
     "R. H. M. Elwes", "1853–1892", "1883",
     "R. H. M. Elwes died 1892; translation first published 1883. Public domain in the US and EU/UK (life+70 expired 1962)."),
    (4280, "kant", "Immanuel Kant", "critique-of-pure-reason", "The Critique of Pure Reason",
     "J. M. D. Meiklejohn (John Miller Dow Meiklejohn)", "1830–1902", "1855",
     "J. M. D. Meiklejohn died 1902; translation first published 1855. Public domain in the US and EU/UK (life+70 expired 1972)."),
    (5682, "kant", "Immanuel Kant", "groundwork-of-the-metaphysic-of-morals", "Fundamental Principles of the Metaphysic of Morals",
     "Thomas Kingsmill Abbott", "1829–1913", "1873",
     "Thomas Kingsmill Abbott died 1913; translation first published 1873. Public domain in the US and EU/UK (life+70 expired 1983)."),
    (5683, "kant", "Immanuel Kant", "critique-of-practical-reason", "The Critique of Practical Reason",
     "Thomas Kingsmill Abbott", "1829–1913", "1873",
     "Thomas Kingsmill Abbott died 1913; translation first published 1873. Public domain in the US and EU/UK (life+70 expired 1983)."),
    (4320, "hume", "David Hume", "enquiry-principles-of-morals", "An Enquiry Concerning the Principles of Morals",
     "", "", "1751",
     "David Hume died 1776; first published 1751. Public domain in the US and EU/UK."),
    (4583, "hume", "David Hume", "dialogues-natural-religion", "Dialogues Concerning Natural Religion",
     "", "", "1779",
     "David Hume died 1776; first published 1779. Public domain in the US and EU/UK."),
    (4705, "hume", "David Hume", "treatise-of-human-nature", "A Treatise of Human Nature",
     "", "", "1739–1740",
     "David Hume died 1776; first published 1739–1740. Public domain in the US and EU/UK."),
    (9662, "hume", "David Hume", "enquiry-human-understanding", "An Enquiry Concerning Human Understanding",
     "L. A. Selby-Bigge (editor)", "1860–1951", "1893",
     "David Hume died 1776; this edition edited by L. A. Selby-Bigge (died 1951) was published 1893. Public domain in the US (pre-1931) and EU/UK (life+70 expired 2021)."),
    (4363, "nietzsche", "Friedrich Nietzsche", "beyond-good-and-evil", "Beyond Good and Evil",
     "Helen Zimmern", "1846–1934", "1907",
     "Helen Zimmern died 1934; translation first published 1907. Public domain in the US (pre-1931) and EU/UK (life+70 expired 2004)."),
    (1998, "nietzsche", "Friedrich Nietzsche", "thus-spake-zarathustra", "Thus Spake Zarathustra",
     "Thomas Common", "1850–1919", "1909",
     "Thomas Common died 1919; translation first published 1909. Public domain in the US (pre-1931) and EU/UK (life+70 expired 1989)."),
]

SCHLEIERMACHER = [
    # suffix, title, contents, year, archive.org identifier
    ("1-1", "Platons Werke, Erster Theil, Erster Band", "Phaidros, Lysis, Protagoras, Laches",
     "1804", "platonswerke11plat"),
    ("1-2", "Platons Werke, Erster Theil, Zweiter Band",
     "Charmides, Euthyphron, Parmenides, Apologie, Kriton, Ion, Hippias minor, Hipparchos, Minos, Alkibiades",
     "1805", "platonswerke12plat"),
    ("2-1", "Platons Werke, Zweiter Theil, Erster Band", "Gorgias, Theaitetos, Menon, Euthydemos",
     "1805", "platonswerke21plat"),
    ("2-2", "Platons Werke, Zweiter Theil, Zweiter Band",
     "Kratylos, Der Sophist, Der Staatsmann, Das Gastmahl", "1807", "platonswerke22plat"),
    ("2-3", "Platons Werke, Zweiter Theil, Dritter Band",
     "Phaidon, Philebos, Theages, Die Nebenbuhler, Der erste Alkibiades, Menexenos, Hippias, Kleitophon",
     "1809", "platonswerke23plat"),
    ("3-1", "Platons Werke, Dritter Theil, Erster Band", "Der Staat",
     "1828", "bub_gb_DXU3AAAAMAAJ"),
]


def edition_of(title, translator, dates):
    """Hume wrote in English: his works have an editor at most."""
    if not translator:
        return title
    years = f" ({dates})" if dates else ""
    if translator.endswith(" (editor)"):
        return f"{title}; ed. {translator.removesuffix(' (editor)')}{years}"
    return f"{title}; tr. {translator}{years}"


def sha256_bytes(raw: bytes) -> str:
    return hashlib.sha256(raw).hexdigest()


def fetch(url: str, tries: int = 4) -> bytes:
    last = None
    for attempt in range(1, tries + 1):
        try:
            req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
            with urllib.request.urlopen(req, timeout=180) as r:
                return r.read()
        except Exception as e:  # noqa: BLE001
            last = e
            if attempt < tries:
                time.sleep(2 * attempt)
    raise RuntimeError(f"could not download {url}: {last}")


def make_snapshot() -> dict:
    works = []
    for pg, aid, author, wid, title, tr, dates, year, basis in PG:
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
            "edition_title": edition_of(title, tr, dates),
            "translator": tr,
            "translator_dates": dates,
            "year": year,
            "source_kind": "project_gutenberg",
            "source_page": f"https://www.gutenberg.org/ebooks/{pg}",
            "source_url": f"https://www.gutenberg.org/ebooks/{pg}.txt.utf-8",
            "mirror_path": f"authors/{aid}/works/{wid}/project-gutenberg/en-pg{pg}.txt",
            "licence": "LicenseRef-Public-Domain",
            "credit": f"Project Gutenberg eBook #{pg}; translation public domain; PG License retained verbatim",
            "rights_basis": basis + " The Project Gutenberg e-text is used under the Project Gutenberg License, retained verbatim in the raw file.",
            "quality": "plain text (Project Gutenberg; transcription errors possible)",
            "notes": "Raw Project Gutenberg text kept verbatim, including its header and licence. Translation and edition public domain.",
            "bytes": 0,
            "sha256": "",
        })
    for suffix, title, contents, year, ident in SCHLEIERMACHER:
        wid = f"platons-werke-{suffix}"
        works.append({
            "id": f"schleiermacher-{suffix}",
            "author_id": "plato",
            "author": "Plato",
            "work_id": wid,
            "title": title,
            "contents": contents,
            "language": "de",
            "source_id": "schleiermacher-ocr",
            "variant_id": "de-ocr",
            "source_title": f"Internet Archive scan {ident}",
            "edition_title": "Friedrich Schleiermacher, Platons Werke (Berlin, 1804–1828); Internet Archive OCR",
            "translator": "Friedrich Daniel Ernst Schleiermacher",
            "translator_dates": "1768–1834",
            "year": year,
            "source_kind": "archive.org",
            "source_page": f"https://archive.org/details/{ident}",
            "source_url": f"https://archive.org/download/{ident}/{ident}_djvu.txt",
            "mirror_path": f"authors/plato/works/{wid}/schleiermacher-ocr/de-ocr.txt",
            "licence": "LicenseRef-Public-Domain",
            "credit": "Plato, Platons Werke, tr. Friedrich Schleiermacher (1768–1834), Berlin 1804–1828; Internet Archive OCR of a public-domain edition; https://archive.org/details/" + ident,
            "rights_basis": "Schleiermacher died 1834; the translation was published 1804–1828. Public domain in the US and EU/UK; the Internet Archive scan is of a public-domain edition. Raw OCR is not a new copyright work.",
            "quality": "OCR (Internet Archive/Google; not proofread; bound in Fraktur, errors remain)",
            "notes": "Raw Internet Archive OCR of a public-domain edition. Not proofread; OCR errors and page headers remain. Volume-level works: dialogues are listed in the title, without Stephanus section alignment.",
            "bytes": 0,
            "sha256": "",
        })
    return {
        "source": "Project Gutenberg and Internet Archive",
        "checked": CHECKED,
        "note": "Public-domain translations of philosophy: Project Gutenberg e-texts (PG License retained verbatim) and Schleiermacher's German Plato from Internet Archive OCR. Every item is cleared for its underlying translation and edition; raw files are mirrored verbatim.",
        "works": works,
    }


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--output", default=os.path.join(ROOT, "build", "hf-crispfolio-sources"))
    ap.add_argument("--refresh-metadata", action="store_true")
    args = ap.parse_args()
    snapshot = make_snapshot() if args.refresh_metadata or not os.path.exists(SNAPSHOT) else json.load(open(SNAPSHOT, encoding="utf-8"))
    existing = {w["id"]: w for w in snapshot["works"]}
    for w in make_snapshot()["works"]:
        existing.setdefault(w["id"], w)
    snapshot["works"] = [existing[w["id"]] for w in make_snapshot()["works"]]

    os.makedirs(args.output, exist_ok=True)
    for w in snapshot["works"]:
        raw = fetch(w["source_url"])
        if w["source_kind"] == "project_gutenberg" and b"Project Gutenberg" not in raw[:5000]:
            raise RuntimeError(f"not a Project Gutenberg text: {w['id']}")
        dest = os.path.join(args.output, w["mirror_path"])
        os.makedirs(os.path.dirname(dest), exist_ok=True)
        with open(dest, "wb") as f:
            f.write(raw)
        w["bytes"] = len(raw)
        w["sha256"] = sha256_bytes(raw)
        print(f"{w['id']}: {len(raw)/1000:.0f} kB")
    with open(SNAPSHOT, "w", encoding="utf-8") as f:
        json.dump(snapshot, f, ensure_ascii=False, indent=2)
        f.write("\n")
    print(f"Mirrored {len(snapshot['works'])} philosophy translations, {sum(w['bytes'] for w in snapshot['works'])/1e6:.1f} MB")
    return 0


if __name__ == "__main__":
    sys.exit(main())
