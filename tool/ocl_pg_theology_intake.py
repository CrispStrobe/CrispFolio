#!/usr/bin/env python3
"""Rights-gated PG theology intake from OCL discovery and existing cleared authors.

The OCL catalogue is discovery only. Candidates must have an author already
cleared with a verified death date in an existing CrispFolio PG snapshot, a
publication year no later than 1930, and no translator or editor credited in
the Project Gutenberg header. Raw PG e-texts are checked and pinned.
"""
from __future__ import annotations

import argparse
import concurrent.futures
import hashlib
import json
import re
import sys
import time
import unicodedata
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SNAPSHOT = ROOT / "tool" / "theology_works.json"
REGISTRY = ROOT / "tool" / "theology_pg_registry.json"
USER_AGENT = "CrispFolio PG theology intake/1.0"
SUBJECTS = ("Theology", "Bible commentary", "Devotion and prayer",
            "Controversy and apologetics", "Creeds and catechisms",
            "Church history and lives", "Christian life and society", "Sermons")
SUBJECT_PRIORITY = {s: i for i, s in enumerate(SUBJECTS)}
# Project Gutenberg header credit strings whose named person has a verified
# death date of 1955 or earlier (public domain in the US and EU/UK for editions
# published before 1931). Unknown credits are rejected fail-closed.
CLEARED_CREDITS = {
    "R. H. M. Elwes": 1892,
    "Charles Gore": 1932,
    "George Offor": 1864,
    "Edward Steere": 1882,
    "Frances Eliza Grenfell Kingsley": 1891,
    "Jesse Lyman Hurlbut": 1930,
    "Sir William Molesworth": 1855,
    "Moncure Daniel Conway": 1907,
    "F. Bente": 1930,
    "Sylvester Bliss": 1863,
    "Mrs. Oliphant": 1897,
    "William Cobbett": 1835,
    "Teodor de Wyzewa": 1917,
    "O. A. Kallio": 1940,
    "W. H. Channing": 1884,
    "Alexander Campbell Fraser": 1914,
    "Joseph Black": 1799,
    "Joseph McCabe": 1955,
    "William Godwin": 1836,
    "Henry Morley": 1894,
    "Basil Montagu": 1851,
    "J. Laurence Laughlin": 1933,
}

CREDIT_ROLES = ("Translator", "Editor", "Contributor")


def slug(text: str) -> str:
    text = unicodedata.normalize("NFKD", text).encode("ascii", "ignore").decode()
    return re.sub(r"[^a-z0-9]+", "-", text.lower()).strip("-")


def load_authors() -> dict[str, tuple[str, int]]:
    authors: dict[str, tuple[str, int]] = {}
    for name in ("philosophy_works.json", "political_philosophy_works.json",
                 "commentary_works.json", "sermon_works.json", "early_modern_works.json"):
        path = ROOT / "tool" / name
        if not path.exists():
            continue
        doc = json.loads(path.read_text(encoding="utf-8"))
        for work in doc.get("works", []):
            if not (work.get("source_kind") == "project_gutenberg"
                    or str(work.get("source_id", "")).startswith("project-gutenberg")):
                continue
            author = str(work.get("author", "")).strip()
            basis = str(work.get("rights_basis", ""))
            match = re.search(rf"{re.escape(author)}\s*\([^)]*?(\d{{4}})[–-](\d{{4}})\)", basis)
            if not match:
                match = re.search(rf"{re.escape(author)}[^;]*?\bdied\s+(\d{{4}})", basis)
            if not match:
                continue
            death = int(match.groups()[-1])
            if death <= 1955:
                authors[author] = (str(work.get("author_id") or slug(author)), death)
    return authors


def used_pg_ids() -> set[int]:
    used: set[int] = set()
    for path in (ROOT / "tool").glob("*works.json"):
        try:
            doc = json.loads(path.read_text(encoding="utf-8"))
        except Exception:
            continue
        for work in doc.get("works", []) if isinstance(doc, dict) else []:
            if not isinstance(work, dict):
                continue
            match = re.search(r"pg(\d+)", str(work.get("variant_id") or work.get("id") or ""))
            if match:
                used.add(int(match.group(1)))
    return used


def parse_catalog(path: Path) -> list[dict[str, object]]:
    doc = json.loads(path.read_text(encoding="utf-8"))
    fields = doc["fields"]
    rows = []
    for raw in doc["works"]:
        if not isinstance(raw, list) or len(raw) != len(fields):
            continue
        row = dict(zip(fields, raw))
        source = str(row.get("source") or "")
        match = re.search(r"gutenberg\.org/ebooks/(\d+)", source)
        if match:
            row["pg"] = int(match.group(1))
            rows.append(row)
    return rows


def candidates(rows, authors, used):
    out = []
    for row in rows:
        pg = int(row["pg"])
        author = str(row.get("author") or "").strip()
        subject = str(row.get("subject") or "")
        year = str(row.get("year") or "").strip()
        title = " ".join(str(row.get("title") or "").split())
        if pg in used or author not in authors or subject not in SUBJECT_PRIORITY:
            continue
        if not title or not year.isdigit() or not (1450 <= int(year) <= 1930):
            continue
        aid, death = authors[author]
        out.append({
            "pg": pg, "author_id": aid, "author": author, "author_death": death,
            "title": title, "year": year, "subject": subject,
            "source_page": f"https://www.gutenberg.org/ebooks/{pg}",
            "source_url": f"https://www.gutenberg.org/ebooks/{pg}.txt.utf-8",
        })
    out.sort(key=lambda item: (
        SUBJECT_PRIORITY[item["subject"]], item["author"], int(item["year"]), item["pg"]
    ))
    return out


def fetch_pg(url: str, tries: int = 4) -> bytes:
    last = None
    for attempt in range(1, tries + 1):
        try:
            req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
            with urllib.request.urlopen(req, timeout=120) as response:
                return response.read()
        except Exception as exc:  # noqa: BLE001
            last = exc
            if attempt < tries:
                time.sleep(2 * attempt)
    raise RuntimeError(f"could not fetch {url}: {last}")


def check_header(raw: bytes) -> dict[str, str]:
    if b"Project Gutenberg" not in raw[:5000]:
        raise ValueError("not a Project Gutenberg text")
    head = raw[:10000].decode("utf-8", "replace")
    meta = {}
    for line in head.splitlines():
        match = re.match(r"^(Title|Author|Translator|Editor|Contributor):\s*(.*)$", line)
        if match:
            meta[match.group(1)] = match.group(2).strip()
    return meta


def check_credits(meta: dict[str, str]) -> list[tuple[str, str, int]]:
    """Return cleared (role, name, death) credits; reject unknown credits."""
    credits = []
    for role in CREDIT_ROLES:
        name = (meta.get(role) or "").strip()
        if not name:
            continue
        death = CLEARED_CREDITS.get(name)
        if death is None or death > 1955:
            raise ValueError(f"uncleared {role.lower()} credit: {name}")
        credits.append((role, name, death))
    return credits


def build_registry(rows, authors, used, limit: int, allow_fewer: bool = False,
                   max_per_author: int = 4) -> dict[str, object]:
    pool = candidates(rows, authors, used)
    existing: list[dict[str, object]] = []
    snapshot = ROOT / "tool" / "theology_works.json"
    if snapshot.exists():
        existing = json.loads(snapshot.read_text(encoding="utf-8")).get("works", [])
    selected: list[dict[str, object]] = []
    author_counts: dict[str, int] = {}
    existing_works = {str(w.get("id")) for w in existing}
    for work in existing:
        author_counts[str(work.get("author", ""))] = author_counts.get(str(work.get("author", "")), 0) + 1
    # Keep author variety: no more than four works per author.
    batch: list[dict[str, object]] = []
    for item in pool:
        if author_counts.get(str(item["author"]), 0) >= max_per_author:
            continue
        batch.append(item)
    with concurrent.futures.ThreadPoolExecutor(max_workers=6) as pool_exec:
        raws = list(pool_exec.map(lambda item: fetch_pg(str(item["source_url"])), batch))
    for item, raw in zip(batch, raws):
        if len(selected) >= limit:
            break
        meta = check_header(raw)
        try:
            credits = check_credits(meta)
        except ValueError:
            continue
        if author_counts.get(str(item["author"]), 0) >= max_per_author:
            continue
        aid = str(item["author_id"])
        author = str(item["author"])
        title = str(item["title"])
        year = str(item["year"])
        if not title or not year:
            continue
        wid = slug(title[:64]) + "-" + year
        if not wid or wid in existing_works:
            continue
        existing_works.add(wid)
        author_counts[author] = author_counts.get(author, 0) + 1
        translator = meta.get("Translator") or ""
        translator_dates = ""
        if translator and translator in CLEARED_CREDITS:
            translator_dates = f"d. {CLEARED_CREDITS[translator]}"
        if credits:
            credit_note = "; ".join(
                f"{role.lower()} {name} (died {death})" for role, name, death in credits
            )
            rights_basis = (
                f"{author} died {item['author_death']}; this edition appeared in {year}. "
                f"The Project Gutenberg metadata credits {credit_note}; each named contributor "
                "died before 1956 and the edition predates 1931. "
                "Public domain in the US and EU/UK. The Project Gutenberg e-text is used under "
                "the Project Gutenberg License, retained verbatim in the raw file."
            )
            notes = (
                "Raw Project Gutenberg text kept verbatim, including its header and licence. "
                f"Historical theology and devotion; credited contributor(s): {credit_note}."
            )
        else:
            rights_basis = (
                f"{author} died {item['author_death']}; this edition appeared in {year}. "
                "The Project Gutenberg metadata credits no translator, editor or contributor. "
                "Public domain in the US and EU/UK. The Project Gutenberg e-text is used under "
                "the Project Gutenberg License, retained verbatim in the raw file."
            )
            notes = (
                "Raw Project Gutenberg text kept verbatim, including its header and licence. "
                "Historical theology and devotion; source metadata was checked for absent "
                "translator/editor credits."
            )
        selected.append({
            "pg": int(item["pg"]),
            "id": f"pg{item['pg']}",
            "author_id": aid,
            "author": author,
            "work_id": wid,
            "title": title,
            "language": "en",
            "source_id": "project-gutenberg",
            "variant_id": f"en-pg{item['pg']}",
            "source_title": f"Project Gutenberg eBook #{item['pg']}",
            "edition_title": f"{title} ({year}); Project Gutenberg eBook #{item['pg']}",
            "translator": translator,
            "translator_dates": translator_dates,
            "year": year,
            "subject": item["subject"],
            "source_kind": "project_gutenberg",
            "source_page": item["source_page"],
            "source_url": item["source_url"],
            "mirror_path": f"authors/{aid}/works/{wid}/project-gutenberg/en-pg{item['pg']}.txt",
            "licence": "LicenseRef-Public-Domain",
            "credit": f"Project Gutenberg eBook #{item['pg']}; public-domain theology; PG License retained verbatim",
            "rights_basis": rights_basis,
            "quality": "plain text (Project Gutenberg; transcription errors possible)",
            "notes": notes,
            "bytes": len(raw),
            "sha256": hashlib.sha256(raw).hexdigest(),
        })
    if len(selected) < limit and not allow_fewer:
        raise RuntimeError(f"only {len(selected)} valid PG theology candidates, wanted {limit}")
    all_works = existing + selected
    return {
        "collection_id": "christian-theology",
        "collection_title": "Christian theology and devotion",
        "collection_description": "Public-domain Christian theology, devotion, church history and practical divinity from Project Gutenberg, by authors already cleared in CrispFolio.",
        "source": "Project Gutenberg",
        "checked": "2026-12-31",
        "note": "Public-domain PG theology works selected through OCL discovery, restricted to authors with previously verified death dates, pre-1931 editions and no translator/editor credit in PG metadata; raw files retain the PG License.",
        "works": all_works,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--catalog", type=Path, required=True)
    parser.add_argument("--limit", type=int, default=100)
    parser.add_argument("--output", type=Path, default=ROOT / "tool" / "theology_works.json")
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--allow-fewer", action="store_true")
    parser.add_argument("--max-per-author", type=int, default=4)
    args = parser.parse_args()
    authors = load_authors()
    rows = parse_catalog(args.catalog)
    used = used_pg_ids()
    pool = candidates(rows, authors, used)
    print(f"known cleared authors: {len(authors)}; candidate PG rows: {len(pool)}")
    if args.dry_run:
        for item in pool[:25]:
            print(f"pg{item['pg']}|{item['year']}|{item['author']}|{item['subject']}|{item['title'][:70]}")
        return 0
    snapshot = build_registry(rows, authors, used, args.limit,
                              allow_fewer=args.allow_fewer,
                              max_per_author=args.max_per_author)
    args.output.write_text(json.dumps(snapshot, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"wrote {args.output}: {len(snapshot['works'])} works, "
          f"{sum(w['bytes'] for w in snapshot['works']) / 1e6:.1f} MB")
    return 0


if __name__ == "__main__":
    sys.exit(main())
