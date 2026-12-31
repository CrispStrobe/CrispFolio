#!/usr/bin/env python3
"""Mirror public-domain early modern philosophy and theology from Project Gutenberg.

    python3 tool/mirror_early_modern.py --output build/hf-crispfolio-sources

Every work is checked for public-domain status (author/translator death and
publication date) and the raw Project Gutenberg e-text is mirrored verbatim.
The snapshot with per-item clearance is tool/early_modern_works.json.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import sys
import time
import urllib.request
from pathlib import Path

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SNAPSHOT = os.path.join(ROOT, "tool", "early_modern_works.json")
USER_AGENT = "CrispFolio-mirror/1.0 (https://github.com/CrispStrobe/CrispFolio)"
CHECKED = "2026-12-27"

PG = [
    # pg, author_id, author, work_id, title, translator, translator_dates,
    # year, basis, edition_note
    (3600, "michel-de-montaigne", "Michel de Montaigne", "essays", "Essays",
     "Charles Cotton", "1630–1687", "1580–1595",
     "Michel de Montaigne died 1592; Charles Cotton died 1687; William Carew Hazlitt (editor, 1834–1913) published this edition in 1877. Public domain in the US (pre-1931) and EU/UK (life+70 expired 1984).",
     "Essays of Michel de Montaigne; tr. Charles Cotton (1630–1687), ed. William Carew Hazlitt (1877)"),
    (23306, "rene-descartes", "René Descartes", "meditationes-de-prima-philosophia", "Meditationes de prima philosophia",
     "", "", "1641",
     "René Descartes died 1650; Meditationes de prima philosophia first published 1641–1642. Public domain in the US and EU/UK.",
     "Meditationes de prima philosophia (1641)"),
    (70091, "rene-descartes", "René Descartes", "six-metaphysical-meditations", "Six Metaphysical Meditations",
     "William Molyneux", "1656–1698", "1680",
     "René Descartes died 1650; William Molyneux (1656–1698) published this English translation in 1680. Public domain in the US and EU/UK.",
     "Six Metaphysical Meditations; tr. William Molyneux (1656–1698), 1680"),
    (4650, "voltaire", "Voltaire", "candide", "Candide, ou l'optimisme",
     "", "", "1759",
     "Voltaire died 1778; Candide first published 1759. The Project Gutenberg text follows the nineteenth-century Beuchot edition of the Œuvres de Voltaire (Adrien-Jean-Quentin Beuchot, 1777–1851). Public domain in the US and EU/UK.",
     "Candide, ou l'optimisme (1759); Œuvres de Voltaire, ed. Beuchot"),
    (14913, "francois-de-la-rochefoucauld", "François de La Rochefoucauld", "reflexions-maximes", "Réflexions ou sentences et maximes morales",
     "", "", "1665",
     "François de La Rochefoucauld died 1680; Réflexions ou sentences et maximes morales first published 1665. Public domain in the US and EU/UK.",
     "Réflexions ou sentences et maximes morales (1665)"),
    (9105, "francois-de-la-rochefoucauld", "François de La Rochefoucauld", "reflections-maxims", "Reflections; or Sentences and Moral Maxims",
     "J. Hain Friswell (James Hain Friswell)", "1825–1878", "1665",
     "François de La Rochefoucauld died 1680; James Hain Friswell died 1878; this English translation appeared in the nineteenth century. Public domain in the US and EU/UK (life+70 expired 1949).",
     "Reflections; or Sentences and Moral Maxims; tr. J. Hain Friswell (1825–1878)"),
    (46921, "blaise-pascal", "Blaise Pascal", "pensees", "The Thoughts of Blaise Pascal",
     "C. Kegan Paul (Charles Kegan Paul)", "1828–1902", "1670",
     "Blaise Pascal died 1662; Pensées first published 1670. Charles Kegan Paul died 1902; this edition was edited by Auguste Molinier in the nineteenth century. Public domain in the US (pre-1931) and EU/UK (life+70 expired 1973).",
     "The Thoughts of Blaise Pascal; tr. C. Kegan Paul (1828–1902), ed. Auguste Molinier"),
    (45001, "jean-calvin", "John Calvin", "institutes-christian-religion-1", "Institutes of the Christian Religion, Volume 1",
     "John Allen", "1771–1843", "1536–1559",
     "John Calvin died 1564; the Institutes appeared 1536–1559. John Allen (1771–1843) published this English translation in the nineteenth century. Public domain in the US and EU/UK (life+70 expired 1914).",
     "Institutes of the Christian Religion, Volume 1; tr. John Allen (1771–1843)"),
    (64392, "jean-calvin", "John Calvin", "institutes-christian-religion-2", "Institutes of the Christian Religion, Volume 2",
     "John Allen", "1771–1843", "1536–1559",
     "John Calvin died 1564; the Institutes appeared 1536–1559. John Allen (1771–1843) published this English translation in the nineteenth century. Public domain in the US and EU/UK (life+70 expired 1914).",
     "Institutes of the Christian Religion, Volume 2; tr. John Allen (1771–1843)"),
    (19690, "john-henry-newman", "John Henry Newman", "apologia-pro-vita-sua", "Apologia pro vita sua",
     "", "", "1864",
     "John Henry Newman died 1890; Apologia pro vita sua first published 1864. Public domain in the US and EU/UK (life+70 expired 1961).",
     "Apologia pro vita sua (1864)"),
    (35110, "john-henry-newman", "John Henry Newman", "development-christian-doctrine", "An Essay on the Development of Christian Doctrine",
     "", "", "1845",
     "John Henry Newman died 1890; An Essay on the Development of Christian Doctrine first published 1845. Public domain in the US and EU/UK (life+70 expired 1961).",
     "An Essay on the Development of Christian Doctrine (1845)"),
    (24526, "john-henry-newman", "John Henry Newman", "idea-of-a-university", "The Idea of a University Defined and Illustrated",
     "", "", "1852",
     "John Henry Newman died 1890; The Idea of a University first published 1852. Public domain in the US and EU/UK (life+70 expired 1961).",
     "The Idea of a University Defined and Illustrated (1852)"),
    (1911, "martin-luther", "Martin Luther", "concerning-christian-liberty", "Concerning Christian Liberty",
     "", "", "1520",
     "Martin Luther died 1546; Concerning Christian Liberty was published in 1520. This English translation is from the Philadelphia edition of Works of Martin Luther (1915), public domain in the US (pre-1931); anonymous/corporate translation, 70 years from publication expired 1986.",
     "Concerning Christian Liberty; with Letter of Martin Luther to Pope Leo X (1520); Works of Martin Luther (Philadelphia, 1915)"),
    (274, "martin-luther", "Martin Luther", "ninety-five-theses", "Disputation on the Power and Efficacy of Indulgences",
     "", "", "1517",
     "Martin Luther died 1546; the Ninety-five Theses were published in 1517. This English translation is from the Philadelphia edition of Works of Martin Luther (1915), public domain in the US (pre-1931); anonymous/corporate translation, 70 years from publication expired 1986.",
     "Disputation of Doctor Martin Luther on the Power and Efficacy of Indulgences (1517); Works of Martin Luther (Philadelphia, 1915)"),
]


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
    for pg, aid, author, wid, title, tr, dates, year, basis, edition in PG:
        works.append({
            "id": f"pg{pg}",
            "author_id": aid,
            "author": author,
            "work_id": wid,
            "title": title,
            "language": "fr" if pg in (4650, 14913) else ("la" if pg == 23306 else "en"),
            "source_id": "project-gutenberg",
            "variant_id": f"en-pg{pg}" if pg not in (4650, 14913) else f"fr-pg{pg}",
            "source_title": f"Project Gutenberg eBook #{pg}",
            "edition_title": edition,
            "translator": tr,
            "translator_dates": dates,
            "year": year,
            "source_kind": "project_gutenberg",
            "source_page": f"https://www.gutenberg.org/ebooks/{pg}",
            "source_url": f"https://www.gutenberg.org/ebooks/{pg}.txt.utf-8",
            "mirror_path": f"authors/{aid}/works/{wid}/project-gutenberg/{(f'fr' if pg in (4650, 14913) else ('la' if pg == 23306 else 'en'))}-pg{pg}.txt",
            "licence": "LicenseRef-Public-Domain",
            "credit": f"Project Gutenberg eBook #{pg}; public-domain text; PG License retained verbatim",
            "rights_basis": basis + " The Project Gutenberg e-text is used under the Project Gutenberg License, retained verbatim in the raw file.",
            "quality": "plain text (Project Gutenberg; transcription errors possible)",
            "notes": "Raw Project Gutenberg text kept verbatim, including its header and licence. Text and edition are public domain.",
            "bytes": 0,
            "sha256": "",
        })
    return {
        "collection_id": "early-modern-thought",
        "collection_title": "Early modern philosophy and theology",
        "collection_description": "Montaigne, Descartes, Voltaire, La Rochefoucauld, Pascal, Calvin, Newman and Luther.",
        "source": "Project Gutenberg",
        "checked": CHECKED,
        "note": "Public-domain early modern philosophy and theology from Project Gutenberg. Each work's author and, where present, translator are cleared for the US and EU/UK; raw files are mirrored verbatim with the PG License.",
        "works": works,
    }


BATCH_DIR = os.path.join(ROOT, "tool", "early_modern_eebo_batches")


def batch_work(entry: dict) -> dict:
    tcp = str(entry["tcp"])
    low = tcp.lower()
    return {
        "id": f"eebo-{low}",
        "author_id": entry["author_id"],
        "author": entry["author"],
        "work_id": entry["work_id"],
        "title": entry["title"],
        "language": "en",
        "source_id": "eebo-tcp",
        "variant_id": f"en-eebo-{low}",
        "source_title": f"EEBO-TCP transcription {tcp} ({entry['tradition']}; {entry['subject']})",
        "edition_title": f"Early English Books Online – Text Creation Partnership (EEBO-TCP) transcription, {tcp}",
        "translator": "",
        "translator_dates": "",
        "year": entry["year"],
        "source_kind": "eebo_tcp",
        "source_page": f"https://github.com/textcreationpartnership/{tcp}",
        "source_url": entry["source_url"],
        "mirror_path": (
            f"authors/{entry['author_id']}/works/{entry['work_id']}/"
            f"eebo-tcp/en-{low}.xml"
        ),
        "licence": entry["licence"],
        "credit": (
            f"Text Creation Partnership, EEBO-TCP {tcp}, "
            f"https://github.com/textcreationpartnership/{tcp} (CC0 1.0)"
        ),
        "rights_basis": (
            f"The underlying early modern work was first published in {entry['year']}; "
            "its author died before 1700, so it is public domain in the US and EU/UK. "
            "The EEBO-TCP keyboarded and encoded transcription declares CC0 1.0 in its "
            "TEI header; original page images are not mirrored."
        ),
        "quality": (
            "TEI P5 XML (EEBO-TCP keyboarded transcription; old spelling and transcription "
            "errors possible; original page images not mirrored)"
        ),
        "notes": (
            "Raw EEBO-TCP TEI P5 XML mirrored verbatim, including header and CC0 declaration. "
            "Discovered via the Christian Open Library catalogue; fetched from the original "
            "Text Creation Partnership repository. Tradition: "
            f"{entry['tradition']}; subject: {entry['subject']}."
        ),
        "bytes": int(entry["bytes"]),
        "sha256": entry["sha256"],
    }


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--output", default=os.path.join(ROOT, "build", "hf-crispfolio-sources"))
    args = ap.parse_args()
    snapshot = json.load(open(SNAPSHOT, encoding="utf-8"))
    existing = {w["id"] for w in snapshot["works"]}
    if os.path.isdir(BATCH_DIR):
        for path in sorted(Path(BATCH_DIR).glob("*.json")):
            doc = json.load(open(path, encoding="utf-8"))
            for entry in doc.get("entries", []):
                row = batch_work(entry)
                if row["id"] not in existing:
                    snapshot["works"].append(row)
                    existing.add(row["id"])

    os.makedirs(args.output, exist_ok=True)
    for w in snapshot["works"]:
        dest = os.path.join(args.output, w["mirror_path"])
        if os.path.exists(dest):
            raw = open(dest, "rb").read()
            if (not w.get("bytes") or len(raw) == w["bytes"]) and (
                not w.get("sha256") or sha256_bytes(raw) == w["sha256"]
            ):
                continue
        raw = fetch(w["source_url"])
        if w.get("source_kind") == "eebo_tcp":
            low = raw[:20000].lower()
            if b"<TEI" not in raw[:5000] or not (
                b"cc0 1.0" in low or b"creativecommons.org/publicdomain/zero/1.0" in low
            ):
                raise RuntimeError(f"EEBO-TCP file lacks CC0 TEI marker: {w['id']}")
        elif b"Project Gutenberg" not in raw[:5000]:
            raise RuntimeError(f"not a Project Gutenberg text: {w['id']}")
        if w.get("bytes") and len(raw) != w["bytes"]:
            raise RuntimeError(f"size differs from snapshot for {w['id']}")
        digest = sha256_bytes(raw)
        if w.get("sha256") and digest != w["sha256"]:
            raise RuntimeError(f"sha256 differs from snapshot for {w['id']}")
        os.makedirs(os.path.dirname(dest), exist_ok=True)
        with open(dest, "wb") as f:
            f.write(raw)
        w["bytes"] = len(raw)
        w["sha256"] = digest
        print(f"{w['id']}: {len(raw)/1000:.0f} kB")
    with open(SNAPSHOT, "w", encoding="utf-8") as f:
        json.dump(snapshot, f, ensure_ascii=False, indent=2)
        f.write("\n")
    print(f"Mirrored {len(snapshot['works'])} early modern works, "
          f"{sum(w['bytes'] for w in snapshot['works'])/1e6:.1f} MB")
    return 0


if __name__ == "__main__":
    sys.exit(main())
