#!/usr/bin/env python3
"""Mirror public-domain political philosophy from Project Gutenberg.

    python3 tool/mirror_political_philosophy.py --output build/hf-crispfolio-sources

Every work is checked for public-domain status (author/translator death and
publication date) and the raw Project Gutenberg e-text is mirrored verbatim.
The snapshot with per-item clearance is tool/political_philosophy_works.json.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import sys
import time
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SNAPSHOT = os.path.join(ROOT, "tool", "political_philosophy_works.json")
USER_AGENT = "CrispFolio-mirror/1.0 (https://github.com/CrispStrobe/CrispFolio)"
CHECKED = "2026-12-27"

# pg, author_id, author, work_id, title, translator, translator_dates,
# edition_year, publication_year, basis, edition_note
PG = [
    (1232, "niccolo-machiavelli", "Niccolò Machiavelli", "the-prince", "The Prince",
     "W. K. Marriott (William Kenaz Marriott)", "1862–1927", "1908", "1908",
     "Niccolò Machiavelli died 1527; W. K. Marriott (1862–1927) translation first published 1908. Public domain in the US (pre-1931) and EU/UK (life+70 expired 1998).", ""),
    (3207, "thomas-hobbes", "Thomas Hobbes", "leviathan", "Leviathan",
     "", "", "1651", "1651",
     "Thomas Hobbes died 1679; Leviathan first published 1651. Public domain in the US and EU/UK.", ""),
    (7370, "john-locke", "John Locke", "second-treatise-of-government", "Second Treatise of Government",
     "", "", "1689", "1689",
     "John Locke died 1704; Second Treatise first published 1689. Public domain in the US and EU/UK.", ""),
    (3300, "adam-smith", "Adam Smith", "wealth-of-nations", "An Inquiry into the Nature and Causes of the Wealth of Nations",
     "", "", "1776", "1776",
     "Adam Smith died 1790; The Wealth of Nations first published 1776. Public domain in the US and EU/UK.", ""),
    (34901, "john-stuart-mill", "John Stuart Mill", "on-liberty", "On Liberty",
     "", "", "1859", "1859",
     "John Stuart Mill died 1873; On Liberty first published 1859. The Project Gutenberg edition has an introduction by W. L. Courtney (1850–1928), whose contribution is also public domain in the US and EU/UK (life+70 expired 1999).", "On Liberty (1859); introduction by W. L. Courtney (1850–1928)"),
    (61, "karl-marx", "Karl Marx and Friedrich Engels", "communist-manifesto", "The Communist Manifesto",
     "Samuel Moore", "1830–1912", "1888", "1848",
     "Karl Marx died 1883 and Friedrich Engels died 1895; the English edition of 1888 was translated by Samuel Moore (1830–1912) and edited by Engels. Public domain in the US (pre-1931) and EU/UK (life+70 expired 1982).", "English edition of 1888, translated by Samuel Moore and edited by Friedrich Engels"),
    (147, "thomas-paine", "Thomas Paine", "common-sense", "Common Sense",
     "", "", "1776", "1776",
     "Thomas Paine died 1809; Common Sense first published 1776. Public domain in the US and EU/UK.", ""),
    (3420, "mary-wollstonecraft", "Mary Wollstonecraft", "vindication-rights-of-woman", "A Vindication of the Rights of Woman",
     "", "", "1792", "1792",
     "Mary Wollstonecraft died 1797; A Vindication of the Rights of Woman first published 1792. Public domain in the US and EU/UK.", ""),
    (10827, "niccolo-machiavelli", "Niccolò Machiavelli", "discourses-on-livy", "Discourses on the First Decade of Titus Livius",
     "Ninian Hill Thomson", "1830–1921", "1883", "1883",
     "Niccolò Machiavelli died 1527; Ninian Hill Thomson (1830–1921) translation first published 1883. Public domain in the US (pre-1931) and EU/UK (life+70 expired 1992).", ""),
    (62757, "mary-wollstonecraft", "Mary Wollstonecraft", "vindication-rights-of-men", "A Vindication of the Rights of Men",
     "", "", "1790", "1790",
     "Mary Wollstonecraft died 1797; A Vindication of the Rights of Men first published 1790. Public domain in the US and EU/UK.", ""),
    (11224, "john-stuart-mill", "John Stuart Mill", "utilitarianism", "Utilitarianism",
     "", "", "1861", "1861",
     "John Stuart Mill died 1873; Utilitarianism first published in Fraser's Magazine in 1861. The Project Gutenberg text is the 1879 seventh edition, public domain in the US (pre-1931) and EU/UK (life+70 expired 1944).", "Utilitarianism (1861; seventh edition, 1879)"),
    (67363, "adam-smith", "Adam Smith", "theory-of-moral-sentiments", "The Theory of Moral Sentiments",
     "", "", "1759", "1759",
     "Adam Smith died 1790; The Theory of Moral Sentiments first published 1759. Public domain in the US and EU/UK.", "The Theory of Moral Sentiments (1759)"),
    (3742, "thomas-paine", "Thomas Paine", "rights-of-man", "Rights of Man",
     "Moncure Daniel Conway (editor)", "1832–1907", "1894–1896", "1791–1792",
     "Thomas Paine died 1809; Rights of Man first published 1791–1792. The Project Gutenberg edition is The Writings of Thomas Paine, Volume II (1894–1896), edited by Moncure Daniel Conway (1832–1907); both are public domain in the US (pre-1931) and EU/UK (life+70 expired 1978).", "The Writings of Thomas Paine, Volume II: The Rights of Man (1791–1792); ed. Moncure Daniel Conway (1832–1907)"),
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
    for pg, aid, author, wid, title, tr, dates, ed_year, year, basis, edition_note in PG:
        if edition_note:
            edition_title = edition_note
        elif tr:
            edition_title = f"{title}; tr. {tr} ({dates})"
        else:
            edition_title = f"{title} ({year})"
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
            "edition_title": edition_title,
            "translator": tr,
            "translator_dates": dates,
            "year": year,
            "source_kind": "project_gutenberg",
            "source_page": f"https://www.gutenberg.org/ebooks/{pg}",
            "source_url": f"https://www.gutenberg.org/ebooks/{pg}.txt.utf-8",
            "mirror_path": f"authors/{aid}/works/{wid}/project-gutenberg/en-pg{pg}.txt",
            "licence": "LicenseRef-Public-Domain",
            "credit": f"Project Gutenberg eBook #{pg}; public-domain text; PG License retained verbatim",
            "rights_basis": basis + " The Project Gutenberg e-text is used under the Project Gutenberg License, retained verbatim in the raw file.",
            "quality": "plain text (Project Gutenberg; transcription errors possible)",
            "notes": "Raw Project Gutenberg text kept verbatim, including its header and licence. Text and edition are public domain.",
            "bytes": 0,
            "sha256": "",
        })
    return {
        "collection_id": "political-philosophy",
        "collection_title": "Political philosophy in English",
        "collection_description": "Machiavelli, Hobbes, Locke, Adam Smith, Mill, Marx and Engels, Paine and Wollstonecraft.",
        "source": "Project Gutenberg",
        "checked": CHECKED,
        "note": "Public-domain political philosophy in English from Project Gutenberg. Each work's author and, where present, translator are cleared for the US and EU/UK; raw files are mirrored verbatim with the PG License.",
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
        if b"Project Gutenberg" not in raw[:5000]:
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
    print(f"Mirrored {len(snapshot['works'])} political philosophy works, {sum(w['bytes'] for w in snapshot['works'])/1e6:.1f} MB")
    return 0


if __name__ == "__main__":
    sys.exit(main())
